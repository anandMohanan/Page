import Foundation
import SwiftData

@Model
final class PDFDocument: Hashable {
    var id: UUID
    var filename: String
    var dateAdded: Date
    var thumbnailData: Data?
    var fileBookmark: Data?
    var lastOpenedDate: Date?
    var isSuggested: Bool
    var lastPageRead: Int
    var totalPages: Int
    var documentDescription: String?
    var collection: Collection?

    var readingProgress: Double {
        guard totalPages > 0 else { return 0 }
        return Double(lastPageRead) / Double(totalPages)
    }

    init(
        filename: String,
        dateAdded: Date = Date(),
        thumbnailData: Data? = nil,
        fileBookmark: Data? = nil,
        lastOpenedDate: Date? = nil,
        isSuggested: Bool = false,
        lastPageRead: Int = 0,
        totalPages: Int = 0,
        documentDescription: String? = nil,
        collection: Collection? = nil
    ) {
        self.id = UUID()
        self.filename = filename
        self.dateAdded = dateAdded
        self.thumbnailData = thumbnailData
        self.fileBookmark = fileBookmark
        self.lastOpenedDate = lastOpenedDate
        self.isSuggested = isSuggested
        self.lastPageRead = lastPageRead
        self.totalPages = totalPages
        self.documentDescription = documentDescription
        self.collection = collection
    }
    
    static func == (lhs: PDFDocument, rhs: PDFDocument) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
