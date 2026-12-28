@preconcurrency import AVFoundation
import Foundation
import Observation
import Vision

/// On-device shoulder-surfing detector using the front camera and Apple Vision.
/// Runs strictly while the app is active in the foreground. Frames are processed
/// purely in memory at low resolution (~5 FPS) and are never saved or uploaded.
@MainActor
@Observable
final class ShoulderSurfingMonitor {
    private(set) var detectedFaceCount: Int = 0
    private(set) var isExtraPersonDetected: Bool = false
    private(set) var isMonitoring: Bool = false
    private(set) var permissionStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    private(set) var errorMessage: String?

    var cooldownSeconds: Double = 1.5

    private let sessionQueue = DispatchQueue(label: "com.privacydisplay.shoulder.session")
    private let processor = CameraFrameProcessor()
    private var captureSession: AVCaptureSession?
    private var releaseWorkItem: DispatchWorkItem?

    init() {
        processor.onFaceCount = { [weak self] count in
            Task { @MainActor in
                self?.handleDetectedFaceCount(count)
            }
        }
    }

    /// Requests camera access if needed, then starts front-camera face counting.
    func start() {
        permissionStatus = AVCaptureDevice.authorizationStatus(for: .video)
        errorMessage = nil

        switch permissionStatus {
        case .authorized:
            beginCaptureSession()
        case .notDetermined:
            Task { @MainActor in
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                self.permissionStatus = AVCaptureDevice.authorizationStatus(for: .video)
                if granted {
                    self.beginCaptureSession()
                } else {
                    self.errorMessage = "Camera permission is required for second-person detection."
                }
            }
        case .denied, .restricted:
            errorMessage = "Camera access denied. Enable it in Settings to detect extra viewers."
            stop()
        @unknown default:
            stop()
        }
    }

    func stop() {
        releaseWorkItem?.cancel()
        releaseWorkItem = nil
        isMonitoring = false
        detectedFaceCount = 0
        isExtraPersonDetected = false

        let session = captureSession
        sessionQueue.async {
            if let session, session.isRunning {
                session.stopRunning()
            }
        }
    }

    /// Manually dismisses the shield temporarily (will re-trigger on next multi-face frame).
    func dismissTemporarily() {
        releaseWorkItem?.cancel()
        releaseWorkItem = nil
        isExtraPersonDetected = false
    }

    private func beginCaptureSession() {
        guard !isMonitoring else { return }
        isMonitoring = true
        let existingSession = captureSession

        sessionQueue.async { [weak self] in
            guard let self else { return }
            let sessionToStart: AVCaptureSession

            if let existingSession {
                sessionToStart = existingSession
            } else {
                let result = self.configureSessionOnQueue()
                switch result {
                case .success(let newSession):
                    sessionToStart = newSession
                    Task { @MainActor in
                        self.captureSession = newSession
                    }
                case .failure(let reason):
                    Task { @MainActor in
                        self.errorMessage = reason.message
                        self.isMonitoring = false
                    }
                    return
                }
            }

            if !sessionToStart.isRunning {
                sessionToStart.startRunning()
            }
        }
    }

    private struct CameraSetupError: Error {
        let message: String
    }

    nonisolated private func configureSessionOnQueue() -> Result<AVCaptureSession, CameraSetupError> {
        let session = AVCaptureSession()
        session.beginConfiguration()
        // Low resolution keeps Vision fast and battery impact minimal.
        if session.canSetSessionPreset(.vga640x480) {
            session.sessionPreset = .vga640x480
        }

        guard let frontCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            session.commitConfiguration()
            return .failure(CameraSetupError(message: "No front camera available on this device (simulator cannot scan faces)."))
        }

        do {
            let input = try AVCaptureDeviceInput(device: frontCamera)
            guard session.canAddInput(input) else {
                session.commitConfiguration()
                return .failure(CameraSetupError(message: "Could not attach front camera input."))
            }
            session.addInput(input)
        } catch {
            session.commitConfiguration()
            return .failure(CameraSetupError(message: error.localizedDescription))
        }

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(processor, queue: processor.processingQueue)

        guard session.canAddOutput(output) else {
            session.commitConfiguration()
            return .failure(CameraSetupError(message: "Could not attach video data output."))
        }
        session.addOutput(output)

        if let connection = output.connection(with: .video), connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }

        session.commitConfiguration()
        return .success(session)
    }

    private func handleDetectedFaceCount(_ count: Int) {
        guard isMonitoring else { return }
        detectedFaceCount = count

        if count >= 2 {
            releaseWorkItem?.cancel()
            releaseWorkItem = nil
            if !isExtraPersonDetected {
                isExtraPersonDetected = true
            }
        } else if isExtraPersonDetected && releaseWorkItem == nil {
            let hold = max(0.5, cooldownSeconds)
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor in
                    self?.isExtraPersonDetected = false
                    self?.releaseWorkItem = nil
                }
            }
            releaseWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + hold, execute: work)
        }
    }
}

/// Non-isolated helper handling AVCapture sample buffers off the main thread.
private final class CameraFrameProcessor: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let processingQueue = DispatchQueue(label: "com.privacydisplay.shoulder.vision", qos: .utility)
    var onFaceCount: ((Int) -> Void)?

    private var lastProcessedTimestamp: CFTimeInterval = 0
    private let minimumFrameInterval: CFTimeInterval = 0.20 // ~5 FPS for low battery use

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastProcessedTimestamp >= minimumFrameInterval else { return }
        lastProcessedTimestamp = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .leftMirrored, options: [:])
        do {
            try handler.perform([request])
            let count = request.results?.count ?? 0
            onFaceCount?(count)
        } catch {
            // Silently skip transient frame errors to avoid spamming UI.
        }
    }
}
