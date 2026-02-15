import SwiftUI
import SwiftData

struct FeaturedDocumentView: View {
    let document: PDFDocument
    let onTap: () -> Void
    let onOptions: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 16) {
                thumbnailView
                    .frame(width: 120, height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topTrailing) {
                        optionsButton
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text(document.filename)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.appPrimaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(document.documentDescription ?? "No description")
                        .font(.subheadline)
                        .foregroundStyle(Color.appSecondaryText)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 4)

                    progressView
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color.appCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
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
            Rectangle()
                .fill(Color.appSecondaryAccent.opacity(0.15))
                .overlay {
                    VStack(spacing: 8) {
                        Image(systemName: iconForFileType)
                            .font(.system(size: 36))
                            .foregroundStyle(Color.appSecondaryAccent.opacity(0.6))
                    }
                }
        }
    }

    private var optionsButton: some View {
        Button(action: onOptions) {
            Image(systemName: "ellipsis")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.appPrimaryText)
                .padding(8)
                .background(Color.appBackground.opacity(0.8))
                .clipShape(Circle())
        }
        .padding(6)
    }

    private var progressView: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.appSecondaryAccent.opacity(0.2))
                        .frame(height: 6)
                        .clipShape(Capsule())

                    Rectangle()
                        .fill(Color.appPrimaryAccent)
                        .frame(width: geometry.size.width * document.readingProgress, height: 6)
                        .clipShape(Capsule())
                }
            }
            .frame(height: 6)

            Text("\(Int(document.readingProgress * 100))% completed")
                .font(.caption)
                .foregroundStyle(Color.appSecondaryText)
        }
    }

    private var iconForFileType: String {
        let ext = (document.filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf":
            return "doc.text.fill"
        case "doc", "docx":
            return "doc.fill"
        case "xls", "xlsx":
            return "tablecells.fill"
        case "ppt", "pptx":
            return "rectangle.fill.on.rectangle.angled.fill"
        default:
            return "doc.fill"
        }
    }
}
