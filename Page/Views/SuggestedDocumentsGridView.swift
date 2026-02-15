import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SuggestedDocumentsGridView: View {
    let scannedDocuments: [ScannedDocument]
    let existingFilenames: Set<String>
    let onDocumentTap: (ScannedDocument) -> Void

    private var newDocuments: [ScannedDocument] {
        scannedDocuments.filter { !existingFilenames.contains($0.filename) }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader

            if newDocuments.isEmpty {
                emptyState
            } else {
                gridContent
            }
        }
        .padding(.horizontal, 16)
    }

    private var sectionHeader: some View {
        Text("Suggested for You")
            .font(.headline)
            .foregroundStyle(Color.appPrimaryText)
    }

    private var gridContent: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(newDocuments) { doc in
                SuggestedDocumentCard(
                    document: doc,
                    onTap: { onDocumentTap(doc) }
                )
            }
        }
    }

    private var emptyState: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: "doc.badge.plus")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
                Text("No new suggestions")
                    .font(.subheadline)
                    .foregroundStyle(Color.appSecondaryText)
                Text("Import more documents to see suggestions")
                    .font(.caption)
                    .foregroundStyle(Color.appSecondaryText.opacity(0.7))
            }
            .padding(.vertical, 24)
            Spacer()
        }
    }
}

struct SuggestedDocumentCard: View {
    let document: ScannedDocument
    let onTap: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                thumbnailView
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Text(document.filename)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.appPrimaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(width: 80)
        }
        .buttonStyle(CardButtonStyle(isPressed: $isPressed))
    }

    @ViewBuilder
    private var thumbnailView: some View {
        if let thumbnailData = document.thumbnailData,
           let uiImage = UIImage(data: thumbnailData) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.appSecondaryAccent.opacity(0.15))
                .overlay {
                    Image(systemName: iconForFileType)
                        .font(.system(size: 22))
                        .foregroundStyle(Color.appSecondaryAccent.opacity(0.6))
                }
        }
    }

    private var iconForFileType: String {
        let ext = (document.filename as NSString).pathExtension.lowercased()
        
        switch ext {
        case "pdf":
            return "doc.text.fill"
        case "xls", "xlsx":
            return "tablecells.fill"
        case "ppt", "pptx":
            return "rectangle.fill.on.rectangle.angled.fill"
        case "doc", "docx":
            return "doc.fill"
        default:
            return "doc.fill"
        }
    }
}
