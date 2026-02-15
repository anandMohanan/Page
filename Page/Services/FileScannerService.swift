import Foundation
import UniformTypeIdentifiers
import QuickLookThumbnailing
import UIKit
import PDFKit

struct ScannedDocument: Identifiable {
    let id = UUID()
    let url: URL
    let filename: String
    let fileType: UTType?
    var thumbnailData: Data?
}

@MainActor
final class FileScannerService {
    static let shared = FileScannerService()

    private let supportedExtensions = ["pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "rtf", "png", "jpg", "jpeg", "gif", "mp4", "mov", "mp3", "m4a"]

    private let fileManager = FileManager.default

    private var documentsDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func scanDocumentsFromFilesApp() async -> [ScannedDocument] {
        var scannedDocs: [ScannedDocument] = []
        
        let locations: [URL] = [
            fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!,
            fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first,
            fileManager.urls(for: .desktopDirectory, in: .userDomainMask).first,
        ].compactMap { $0 }

        for location in locations {
            let docs = await scanDirectory(at: location)
            scannedDocs.append(contentsOf: docs)
        }

        return scannedDocs
    }

    private func scanDirectory(at url: URL) async -> [ScannedDocument] {
        var results: [ScannedDocument] = []

        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.contentTypeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return results
        }

        for case let fileURL as URL in enumerator {
            guard let resourceValues = try? fileURL.resourceValues(forKeys: [.contentTypeKey, .isRegularFileKey]),
                  resourceValues.isRegularFile == true else {
                continue
            }

            let ext = fileURL.pathExtension.lowercased()
            guard isSupported(extension: ext) else { continue }

            var scannedDoc = ScannedDocument(
                url: fileURL,
                filename: fileURL.lastPathComponent,
                fileType: resourceValues.contentType
            )

            scannedDoc.thumbnailData = await generateThumbnail(for: fileURL)
            results.append(scannedDoc)
        }

        return results
    }

    private func isSupported(extension ext: String) -> Bool {
        let supportedExtensions = ["pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "rtf", "png", "jpg", "jpeg", "gif", "mp4", "mov", "mp3", "m4a"]
        return supportedExtensions.contains(ext)
    }

    private func generateThumbnail(for url: URL) async -> Data? {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            return generatePDFThumbnail(for: url)
        }

        return await withCheckedContinuation { continuation in
            let request = QLThumbnailGenerator.Request(
                fileAt: url,
                size: CGSize(width: 160, height: 160),
                scale: UIScreen.main.scale,
                representationTypes: .thumbnail
            )

            QLThumbnailGenerator.shared.generateRepresentations(for: request) { thumbnail, _, error in
                if let thumbnail = thumbnail {
                    continuation.resume(returning: thumbnail.uiImage.jpegData(compressionQuality: 0.7))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private func generatePDFThumbnail(for url: URL) -> Data? {
        guard let pdfDocument = PDFKit.PDFDocument(url: url),
              let page = pdfDocument.page(at: 0) else {
            return nil
        }

        let pageRect = page.bounds(for: .mediaBox)
        let targetSize = CGSize(width: 160, height: 160)

        let scale = min(targetSize.width / pageRect.width, targetSize.height / pageRect.height)
        let scaledSize = CGSize(
            width: pageRect.width * scale,
            height: pageRect.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: scaledSize)
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: scaledSize))

            context.cgContext.translateBy(x: 0, y: scaledSize.height)
            context.cgContext.scaleBy(x: scale, y: -scale)

            page.draw(with: .mediaBox, to: context.cgContext)
        }

        return image.jpegData(compressionQuality: 0.7)
    }
}
