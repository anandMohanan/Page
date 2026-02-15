import Foundation
import PDFKit
import UIKit
import SwiftData
import QuickLookThumbnailing

enum PDFManagerError: Error {
    case fileNotFound
    case copyFailed
    case thumbnailGenerationFailed
}

@MainActor
final class PDFManager {
    static let shared = PDFManager()

    private let fileManager = FileManager.default

    private var documentsDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private var pdfsDirectory: URL {
        let url = documentsDirectory.appendingPathComponent("PDFs", isDirectory: true)
        if !fileManager.fileExists(atPath: url.path) {
            try? fileManager.createDirectory(at: pdfsDirectory, withIntermediateDirectories: true)
        }
        return url
    }

    private var thumbnailCache = NSCache<NSURL, UIImage>()

    func importPDF(from sourceURL: URL) async throws -> PDFDocument {
        let shouldStopAccessing = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if shouldStopAccessing {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let filename = sourceURL.lastPathComponent
        var finalFilename = filename
        var counter = 1

        while fileManager.fileExists(atPath: pdfsDirectory.appendingPathComponent(finalFilename).path) {
            let nameWithoutExtension = (filename as NSString).deletingPathExtension
            let ext = (filename as NSString).pathExtension
            finalFilename = "\(nameWithoutExtension) (\(counter)).\(ext)"
            counter += 1
        }

        let destinationURL = pdfsDirectory.appendingPathComponent(finalFilename)

        try fileManager.copyItem(at: sourceURL, to: destinationURL)

        let thumbnailData = await generateThumbnailAsync(for: destinationURL)

        let bookmarkData = try? destinationURL.bookmarkData(
            options: .minimalBookmark,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )

        let pdfDocument = PDFDocument(
            filename: finalFilename,
            thumbnailData: thumbnailData,
            fileBookmark: bookmarkData
        )

        return pdfDocument
    }

    func generateThumbnail(for url: URL) -> Data? {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            return generatePDFThumbnail(for: url)
        }

        return generateQuickLookThumbnail(for: url)
    }

    func generateThumbnailAsync(for url: URL) async -> Data? {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            return generatePDFThumbnail(for: url)
        }

        return await withCheckedContinuation { continuation in
            generateQuickLookThumbnailAsync(for: url) { data in
                continuation.resume(returning: data)
            }
        }
    }

    private func generatePDFThumbnail(for url: URL) -> Data? {
        guard let pdfDocument = PDFKit.PDFDocument(url: url),
              let page = pdfDocument.page(at: 0) else {
            return nil
        }

        let pageRect = page.bounds(for: .mediaBox)
        let targetSize = CGSize(width: 300, height: 400)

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

        return image.jpegData(compressionQuality: 0.8)
    }

    private func generateQuickLookThumbnail(for url: URL) -> Data? {
        let semaphore = DispatchSemaphore(value: 0)
        var result: Data?

        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: CGSize(width: 300, height: 400),
            scale: UIScreen.main.scale,
            representationTypes: .thumbnail
        )

        QLThumbnailGenerator.shared.generateRepresentations(for: request) { thumbnail, _, error in
            if let thumbnail = thumbnail {
                result = thumbnail.uiImage.jpegData(compressionQuality: 0.8)
            }
            semaphore.signal()
        }

        _ = semaphore.wait(timeout: .now() + 5)
        return result
    }

    private func generateQuickLookThumbnailAsync(for url: URL, completion: @escaping (Data?) -> Void) {
        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: CGSize(width: 300, height: 400),
            scale: UIScreen.main.scale,
            representationTypes: .thumbnail
        )

        QLThumbnailGenerator.shared.generateRepresentations(for: request) { thumbnail, _, error in
            if let thumbnail = thumbnail {
                completion(thumbnail.uiImage.jpegData(compressionQuality: 0.8))
            } else {
                completion(nil)
            }
        }
    }

    func getFileURL(for document: PDFDocument) -> URL? {
        if let bookmarkData = document.fileBookmark {
            var isStale = false
            if let url = try? URL(
                resolvingBookmarkData: bookmarkData,
                options: .withoutUI,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                if isStale {
                    let newBookmark = try? url.bookmarkData(
                        options: .minimalBookmark,
                        includingResourceValuesForKeys: nil,
                        relativeTo: nil
                    )
                    document.fileBookmark = newBookmark
                }
                return url
            }
        }

        return pdfsDirectory.appendingPathComponent(document.filename)
    }

    func deletePDF(_ document: PDFDocument) throws {
        if let url = getFileURL(for: document) {
            try? fileManager.removeItem(at: url)
        }
    }

    func regenerateThumbnail(for document: PDFDocument) {
        guard let url = getFileURL(for: document) else { return }
        document.thumbnailData = generateThumbnail(for: url)
    }
}
