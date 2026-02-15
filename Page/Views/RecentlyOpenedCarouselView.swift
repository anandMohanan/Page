import SwiftUI
import SwiftData

struct RecentlyOpenedCarouselView: View {
    let documents: [PDFDocument]
    let onDocumentTap: (PDFDocument) -> Void
    let onOptionsTap: (PDFDocument) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader

            if documents.isEmpty {
                emptyState
            } else {
                carouselContent
            }
        }
        .padding(.horizontal, 16)
    }

    private var sectionHeader: some View {
        HStack {
            Text("Recently Opened")
                .font(.headline)
                .foregroundStyle(Color.appPrimaryText)

            Spacer()

            if !documents.isEmpty {
                NavigationLink {
                    AllRecentDocumentsView(documents: documents)
                } label: {
                    Text("See All")
                        .font(.subheadline)
                        .foregroundStyle(Color.appPrimaryAccent)
                }
            }
        }
    }

    private var carouselContent: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(documents.prefix(10)) { document in
                    DocumentCardView(
                        document: document,
                        size: .carousel,
                        onTap: { onDocumentTap(document) },
                        onOptions: { onOptionsTap(document) }
                    )
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
    }

    private var emptyState: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: "clock")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
                Text("No recent documents")
                    .font(.subheadline)
                    .foregroundStyle(Color.appSecondaryText)
            }
            .padding(.vertical, 24)
            Spacer()
        }
    }
}

struct AllRecentDocumentsView: View {
    let documents: [PDFDocument]
    @State private var navigateToPDF: PDFDocument?
    @State private var selectedDocument: PDFDocument?
    @State private var showOptions = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(documents) { document in
                    DocumentCardView(
                        document: document,
                        size: .carousel,
                        onTap: { navigateToPDF = document },
                        onOptions: {
                            selectedDocument = document
                            showOptions = true
                        }
                    )
                }
            }
            .padding(16)
        }
        .navigationTitle("Recent")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(item: $navigateToPDF) { document in
            DocumentViewerView(document: document)
        }
        .sheet(isPresented: $showOptions) {
            if let document = selectedDocument {
                PDFOptionsSheet(document: document) {
                    navigateToPDF = nil
                }
                .presentationDetents([.height(220)])
                .presentationDragIndicator(.hidden)
            }
        }
    }
}
