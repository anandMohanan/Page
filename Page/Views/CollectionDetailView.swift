import SwiftUI
import SwiftData

struct CollectionDetailView: View {
    let collection: Collection
    
    @Environment(\.modelContext) private var modelContext
    @State private var viewerDocument: PDFDocument?
    @State private var selectedDocument: PDFDocument?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            if collection.pdfDocuments.isEmpty {
                emptyState
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(collection.pdfDocuments) { document in
                        DocumentCardView(
                            document: document,
                            size: .grid,
                            onTap: {
                                viewerDocument = document
                            },
                            onOptions: {
                                selectedDocument = document
                            }
                        )
                    }
                }
                .padding(16)
            }
        }
        .background(Color.appBackground)
        .navigationTitle(collection.name)
        .navigationBarTitleDisplayMode(.large)
        .fullScreenCover(item: $viewerDocument) { document in
            DocumentViewerView(document: document)
        }
        .sheet(item: $selectedDocument) { document in
            PDFOptionsSheet(document: document) {
                selectedDocument = nil
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
            
            Text("No Documents")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.appPrimaryText)
            
            Text("Add documents to this collection\nfrom the Home screen")
                .font(.subheadline)
                .foregroundStyle(Color.appSecondaryText)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .background(Color.appCard)
    }
}
