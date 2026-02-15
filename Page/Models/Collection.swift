import Foundation
import SwiftData

@Model
final class Collection: Hashable {
    var id: UUID
    var name: String
    var dateCreated: Date
    var pdfDocuments: [PDFDocument]

    init(name: String, dateCreated: Date = Date()) {
        self.id = UUID()
        self.name = name
        self.dateCreated = dateCreated
        self.pdfDocuments = []
    }
    
    static func == (lhs: Collection, rhs: Collection) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
