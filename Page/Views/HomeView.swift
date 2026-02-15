import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PDFDocument.lastOpenedDate, order: .reverse) private var allDocuments: [PDFDocument]

    @State private var showDocumentPicker = false
    @State private var selectedDocument: PDFDocument?
    @State private var viewerDocument: PDFDocument?
    @State private var hasLoadedSamples = false
    @State private var viewMode: ViewMode = .grid

    enum ViewMode {
        case grid
        case list
    }

    private var featuredDocument: PDFDocument? {
        allDocuments.first(where: { $0.readingProgress > 0 && $0.readingProgress < 1 })
            ?? allDocuments.first
    }

    private var continueReadingDocuments: [PDFDocument] {
        guard let featured = featuredDocument else { return [] }
        return Array(allDocuments.filter { $0.id != featured.id }.prefix(8))
    }

    var body: some View {
        mainContent
            .fullScreenCover(item: $viewerDocument) { document in
                DocumentViewerView(document: document)
            }
            .sheet(item: $selectedDocument) { document in
                PDFOptionsSheet(document: document) {
                    selectedDocument = nil
                }
            }
            .sheet(isPresented: $showDocumentPicker) {
                DocumentPickerView { url in
                    importDocument(from: url)
                }
            }
            .task {
                if !hasLoadedSamples && allDocuments.isEmpty {
                    await loadSampleDocuments()
                    hasLoadedSamples = true
                }
            }
    }

    @ViewBuilder
    private var mainContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let featured = featuredDocument {
                    FeaturedDocumentSection(
                        document: featured,
                        onTap: {
                            viewerDocument = featured
                        },
                        onOptions: {
                            selectedDocument = featured
                        }
                    )
                }

                if !continueReadingDocuments.isEmpty {
                    ContinueReadingSection(
                        documents: continueReadingDocuments,
                        viewMode: viewMode,
                        onDocumentTap: { doc in
                            viewerDocument = doc
                        },
                        onOptionsTap: { doc in
                            selectedDocument = doc
                        },
                        onAddTap: {
                            showDocumentPicker = true
                        },
                        onViewModeChange: { newMode in
                            viewMode = newMode
                        }
                    )
                }
            }
            .padding(.vertical, 16)
        }
        .background(Color.appBackground)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showDocumentPicker = true
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.medium)
                }
            }
        }
    }

    private func importDocument(from url: URL) {
        Task {
            do {
                let pdfDocument = try await PDFManager.shared.importPDF(from: url)
                pdfDocument.lastOpenedDate = Date()
                modelContext.insert(pdfDocument)
            } catch {
                print("Failed to import document: \(error)")
            }
        }
    }

    private func loadSampleDocuments() async {
        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let pdfsURL = documentsURL.appendingPathComponent("PDFs", isDirectory: true)

        if !fileManager.fileExists(atPath: pdfsURL.path) {
            try? fileManager.createDirectory(at: pdfsURL, withIntermediateDirectories: true)
        }

        let sampleFiles = [
            ("Graylark-Report-2026-02-09", "pdf"),
            ("Anand Mohanan (2) - evaluation sheet", "docx")
        ]

        for (name, ext) in sampleFiles {
            if let bundleURL = Bundle.main.url(forResource: name, withExtension: ext) {
                let destinationURL = pdfsURL.appendingPathComponent("\(name).\(ext)")

                do {
                    if fileManager.fileExists(atPath: destinationURL.path) {
                        try fileManager.removeItem(at: destinationURL)
                    }
                    try fileManager.copyItem(at: bundleURL, to: destinationURL)

                    let thumbnailData = PDFManager.shared.generateThumbnail(for: destinationURL)
                    let bookmarkData = try? destinationURL.bookmarkData(
                        options: .minimalBookmark,
                        includingResourceValuesForKeys: nil,
                        relativeTo: nil
                    )

                    let pdfDocument = PDFDocument(
                        filename: "\(name).\(ext)",
                        thumbnailData: thumbnailData,
                        fileBookmark: bookmarkData,
                        lastOpenedDate: Date(),
                        isSuggested: false,
                        lastPageRead: 0,
                        totalPages: 0,
                        documentDescription: "Sample document for testing"
                    )
                    modelContext.insert(pdfDocument)
                } catch {
                    print("Failed to load sample \(name): \(error)")
                }
            }
        }
    }
}

struct FeaturedDocumentSection: View {
    let document: PDFDocument
    let onTap: () -> Void
    let onOptions: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Featured")
                .font(.headline)
                .foregroundStyle(Color.appPrimaryText)
                .padding(.horizontal, 16)

            FeaturedDocumentView(
                document: document,
                onTap: onTap,
                onOptions: onOptions
            )
            .padding(.horizontal, 16)
        }
    }
}

struct ContinueReadingSection: View {
    let documents: [PDFDocument]
    let viewMode: HomeView.ViewMode
    let onDocumentTap: (PDFDocument) -> Void
    let onOptionsTap: (PDFDocument) -> Void
    let onAddTap: () -> Void
    let onViewModeChange: (HomeView.ViewMode) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Continue Reading")
                    .font(.headline)
                    .foregroundStyle(Color.appPrimaryText)

                Spacer()

                HStack(spacing: 16) {
                    Button {
                        onViewModeChange(viewMode == .grid ? .list : .grid)
                    } label: {
                        Image(systemName: viewMode == .grid ? "list.bullet" : "square.grid.2x2")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.appPrimaryAccent)
                    }
                }
            }
            .padding(.horizontal, 16)

            if viewMode == .grid {
                // Grid View
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(documents) { document in
                        DocumentCardView(
                            document: document,
                            size: .grid,
                            onTap: { onDocumentTap(document) },
                            onOptions: { onOptionsTap(document) }
                        )
                    }
                }
                .padding(.horizontal, 16)
            } else {
                // List View
                LazyVStack(spacing: 8) {
                    ForEach(documents) { document in
                        DocumentListRow(
                            document: document,
                            onTap: { onDocumentTap(document) },
                            onOptions: { onOptionsTap(document) }
                        )
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}

// MARK: - List Row View
struct DocumentListRow: View {
    let document: PDFDocument
    let onTap: () -> Void
    let onOptions: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Thumbnail
                thumbnailView
                    .frame(width: 44, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.filename)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.appPrimaryText)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        // Page count
                        if document.totalPages > 0 {
                            Text("Page \(document.lastPageRead) of \(document.totalPages)")
                                .font(.caption)
                                .foregroundStyle(Color.appSecondaryText)
                        } else {
                            Text("Not started")
                                .font(.caption)
                                .foregroundStyle(Color.appSecondaryText.opacity(0.6))
                        }
                    }
                }

                Spacer()

                // Options button
                Button(action: onOptions) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.appSecondaryText)
                        .padding(8)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appCard)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var thumbnailView: some View {
        if let thumbnailData = document.thumbnailData,
           let uiImage = UIImage(data: thumbnailData) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.appSecondaryAccent.opacity(0.15))
                .overlay {
                    Image(systemName: iconForFileType)
                        .font(.system(size: 16))
                        .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
                }
        }
    }

    private var iconForFileType: String {
        let ext = (document.filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.text.fill"
        case "doc", "docx": return "doc.fill"
        case "xls", "xlsx": return "tablecells.fill"
        case "ppt", "pptx": return "rectangle.fill.on.rectangle.angled.fill"
        default: return "doc.fill"
        }
    }
}

struct DocumentPickerView: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let pdfType = UTType.pdf
        let docxType = UTType(filenameExtension: "docx") ?? .data
        let xlsxType = UTType(filenameExtension: "xlsx") ?? .data
        let pptxType = UTType(filenameExtension: "pptx") ?? .data

        let supportedTypes: [UTType] = [pdfType, docxType, xlsxType, pptxType, .plainText, .rtf, .image, .movie, .audio]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: supportedTypes)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerView

        init(_ parent: DocumentPickerView) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            parent.onPick(url)
        }
    }
}
