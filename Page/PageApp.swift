import SwiftUI
import SwiftData

@main
struct PageApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [PDFDocument.self, Collection.self])
    }
}
