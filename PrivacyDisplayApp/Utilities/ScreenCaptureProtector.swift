import SwiftUI
import UIKit

/// Protects sensitive in-app workspace views during screenshots and screen recording.
/// Uses SwiftUI's official `.privacySensitive()` modifier plus an optional
/// `UITextField(isSecureTextEntry: true)` secure container layer for workspace masking.
struct ScreenCaptureShield<Content: View>: View {
    let isProtected: Bool
    let isCaptured: Bool
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            if isProtected {
                SecureScreenshotContainer {
                    content
                }
                .privacySensitive(true)
            } else {
                content
            }

            if isProtected && isCaptured {
                CaptureBlockedPlaceholder()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isCaptured)
    }
}

private struct CaptureBlockedPlaceholder: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Color.black.opacity(0.65)
            VStack(spacing: 12) {
                Image(systemName: "eye.slash.circle.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(.white)
                Text("Screen Recording Detected")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Workspace content is automatically hidden while recording or mirroring.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .ignoresSafeArea()
    }
}

/// Wraps SwiftUI content inside a secure UITextField canvas subview so iOS excludes
/// the protected view hierarchy from screenshots and screen recordings.
/// Note: Because iOS view internals can change between OS releases, always test on
/// real devices running your target iOS version.
private struct SecureScreenshotContainer<Content: View>: UIViewControllerRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeUIViewController(context: Context) -> SecureHostingController<Content> {
        SecureHostingController(rootView: content)
    }

    func updateUIViewController(_ uiViewController: SecureHostingController<Content>, context: Context) {
        uiViewController.hostingController.rootView = content
    }
}

private final class SecureHostingController<Content: View>: UIViewController {
    let hostingController: UIHostingController<Content>
    private let secureTextField = UITextField()

    init(rootView: Content) {
        self.hostingController = UIHostingController(rootView: rootView)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        secureTextField.isSecureTextEntry = true
        secureTextField.isUserInteractionEnabled = true
        secureTextField.backgroundColor = .clear
        secureTextField.translatesAutoresizingMaskIntoConstraints = false

        addChild(hostingController)
        hostingController.view.backgroundColor = .clear
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false

        if let secureContainer = secureTextField.subviews.first {
            secureContainer.isUserInteractionEnabled = true
            secureContainer.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(secureTextField)
            NSLayoutConstraint.activate([
                secureTextField.topAnchor.constraint(equalTo: view.topAnchor),
                secureTextField.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                secureTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                secureTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
            secureContainer.addSubview(hostingController.view)
            NSLayoutConstraint.activate([
                hostingController.view.topAnchor.constraint(equalTo: secureContainer.topAnchor),
                hostingController.view.bottomAnchor.constraint(equalTo: secureContainer.bottomAnchor),
                hostingController.view.leadingAnchor.constraint(equalTo: secureContainer.leadingAnchor),
                hostingController.view.trailingAnchor.constraint(equalTo: secureContainer.trailingAnchor)
            ])
        } else {
            // Safe fallback if UIKit changes secure subview hierarchy in a future iOS release.
            view.addSubview(hostingController.view)
            NSLayoutConstraint.activate([
                hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
                hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        }
        hostingController.didMove(toParent: self)
    }
}
