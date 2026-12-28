import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct DocumentViewerView: View {
    @State private var selectedURL: URL?
    @State private var showImporter: Bool = false
    @State private var importError: String?

    var body: some View {
        VStack {
            if let url = selectedURL {
                PDFKitContainer(url: url)
                    .overlay(alignment: .topTrailing) {
                        Button {
                            showImporter = true
                        } label: {
                            Label("Change PDF", systemImage: "doc.badge.plus")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .padding(12)
                    }
            } else {
                ContentUnavailableView {
                    Label("Private PDF Viewer", systemImage: "doc.text.magnifyingglass")
                } description: {
                    Text("Import any PDF document to read it under your customized Privacy Display filter and screen-capture shield.")
                } actions: {
                    Button("Import PDF") {
                        showImporter = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                }
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let picked = urls.first else { return }
                let accessing = picked.startAccessingSecurityScopedResource()
                defer { if accessing { picked.stopAccessingSecurityScopedResource() } }
                let dest = FileManager.default.temporaryDirectory.appendingPathComponent(picked.lastPathComponent)
                try? FileManager.default.removeItem(at: dest)
                do {
                    try FileManager.default.copyItem(at: picked, to: dest)
                    selectedURL = dest
                } catch {
                    importError = error.localizedDescription
                }
            case .failure(let error):
                importError = error.localizedDescription
            }
        }
        .alert("Could Not Open PDF", isPresented: Binding(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "Unknown error")
        }
    }
}

private struct PDFKitContainer: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url {
            uiView.document = PDFDocument(url: url)
        }
    }
}
