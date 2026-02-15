import SwiftUI
import SwiftData

enum CardSize {
    case carousel
    case grid
    
    var dimensions: CGSize {
        switch self {
        case .carousel:
            return CGSize(width: 100, height: 140)
        case .grid:
            return CGSize(width: 120, height: 160)
        }
    }
    
    var thumbnailSize: CGSize {
        switch self {
        case .carousel:
            return CGSize(width: 100, height: 100)
        case .grid:
            return CGSize(width: 120, height: 120)
        }
    }
}

struct DocumentCardView: View {
    let document: PDFDocument
    let size: CardSize
    let onTap: () -> Void
    let onOptions: () -> Void

    @State private var isPressed = false

    private var dimensions: CGSize { size.dimensions }
    private var thumbnailSize: CGSize { size.thumbnailSize }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    thumbnailView
                        .frame(width: thumbnailSize.width, height: thumbnailSize.height)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    optionsButton
                        .opacity(size == .grid ? 1 : 0)
                }

                if size == .carousel {
                    Text(document.filename)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.appPrimaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(width: dimensions.width, alignment: .leading)
                }
            }
            .frame(width: dimensions.width)
        }
        .buttonStyle(CardButtonStyle(isPressed: $isPressed))
    }

    private var optionsButton: some View {
        Button(action: onOptions) {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.appPrimaryText)
                .padding(6)
                .background(Color.appCard.opacity(0.9))
                .clipShape(Circle())
        }
        .padding(4)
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
                    documentIcon
                }
        }
    }

    private var documentIcon: some View {
        VStack(spacing: 4) {
            Image(systemName: iconForFileType)
                .font(.system(size: iconFontSize))
                .foregroundStyle(Color.appSecondaryAccent.opacity(0.6))
            
            if size == .carousel {
                Text(document.filename)
                    .font(.caption2)
                    .foregroundStyle(Color.appSecondaryText)
                    .lineLimit(1)
            }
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

    private var iconFontSize: CGFloat {
        size == .carousel ? 28 : 22
    }
}

struct CardButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : (isPressed ? 0.95 : 1.0))
            .animation(.spring(duration: 0.3), value: configuration.isPressed)
            .onLongPressGesture(minimumDuration: 0.3, pressing: { pressing in
                isPressed = pressing
            }, perform: {})
    }
}
