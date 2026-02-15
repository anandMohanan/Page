import SwiftUI
import PDFKit
import QuickLook

struct DocumentViewerView: View {
    let document: PDFDocument
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var currentPage = 1
    @State private var totalPages = 0
    @State private var pdfDocument: PDFKit.PDFDocument?
    @State private var showPageIndicator = false

    private var isPDF: Bool {
        document.filename.lowercased().hasSuffix(".pdf")
    }

    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            if isPDF {
                if let pdfDocument {
                    PDFKitView(
                        pdfDocument: pdfDocument,
                        currentPage: $currentPage,
                        lastPageRead: document.lastPageRead,
                        totalPages: totalPages,
                        onPageChange: { page in
                            updateProgress(page: page)
                        }
                    )
                    .ignoresSafeArea(edges: .bottom)

                    if showPageIndicator {
                        pageIndicator
                            .transition(.opacity)
                    }
                } else {
                    ProgressView()
                        .scaleEffect(1.5)
                }
            } else {
                if let url = PDFManager.shared.getFileURL(for: document) {
                    QuickLookView(url: url)
                        .ignoresSafeArea(edges: .bottom)
                }
            }
            
            // Floating close button
            VStack {
                HStack {
                    closeButton
                    Spacer()
                }
                Spacer()
            }
            .padding(.top, 8)
            .padding(.leading, 8)
            
            // Page indicator at bottom
            if isPDF && totalPages > 0 {
                VStack {
                    Spacer()
                    bottomBar
                }
            }
        }
        .onAppear {
            if isPDF && pdfDocument == nil {
                loadPDF()
            }
        }
    }

    // MARK: - Close Button
    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                Text("Close")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
        }
    }

    // MARK: - Bottom Bar
    private var bottomBar: some View {
        HStack(spacing: 12) {
            // Document icon
            Image(systemName: "doc.text.fill")
                .font(.system(size: 16))
                .foregroundStyle(Color.appPrimaryAccent)
            
            // Document name - more visible
            Text(document.filename)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(Color.appPrimaryText)
                .lineLimit(1)
            
            Spacer()
            
            // Page count
            Text("\(currentPage) / \(totalPages)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.appPrimaryAccent)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: -2)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var pageIndicator: some View {
        Text("Page \(currentPage) of \(totalPages)")
            .font(.caption)
            .fontWeight(.medium)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.7))
            .clipShape(Capsule())
            .padding(.bottom, 8)
    }

    private func loadPDF() {
        guard let url = PDFManager.shared.getFileURL(for: document) else { return }
        pdfDocument = PDFKit.PDFDocument(url: url)
        totalPages = pdfDocument?.pageCount ?? 0
        document.totalPages = totalPages
        currentPage = max(1, document.lastPageRead)
    }

    private func updateProgress(page: Int) {
        currentPage = page
        document.lastPageRead = page
        document.lastOpenedDate = Date()
    }

    private func saveProgress() {
        document.lastPageRead = currentPage
        document.lastOpenedDate = Date()
    }
}

struct QuickLookView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, QLPreviewControllerDataSource {
        let parent: QuickLookView

        init(_ parent: QuickLookView) {
            self.parent = parent
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
            return 1
        }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            return parent.url as QLPreviewItem
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let pdfDocument: PDFKit.PDFDocument
    @Binding var currentPage: Int
    let lastPageRead: Int
    let totalPages: Int
    let onPageChange: (Int) -> Void

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = pdfDocument
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = UIColor(Color.appBackground)

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.pageChanged(_:)),
            name: .PDFViewPageChanged,
            object: pdfView
        )

        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        context.coordinator.currentPage = currentPage
        context.coordinator.onPageChange = onPageChange

        if lastPageRead > 0 && lastPageRead <= totalPages,
           let page = pdfDocument.page(at: lastPageRead - 1) {
            pdfView.go(to: page)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject {
        var parent: PDFKitView
        var currentPage: Int = 1
        var onPageChange: ((Int) -> Void)?

        init(_ parent: PDFKitView) {
            self.parent = parent
        }

        @objc func pageChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView,
                  let currentPage = pdfView.currentPage,
                  let pageIndex = pdfView.document?.index(for: currentPage) else { return }
            let page = pageIndex + 1
            DispatchQueue.main.async {
                self.currentPage = page
                self.onPageChange?(page)
            }
        }
    }
}
