import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                HomeView().navigationTitle("Shelf").navigationBarTitleDisplayMode(.large)
            }
            .tabItem {
                Label("Books", systemImage: "book.fill")
            }

            CollectionsView()
                .tabItem {
                    Label("Collections", systemImage: "folder.fill")
                }
        }
        .tint(Color.appPrimaryAccent)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [PDFDocument.self, Collection.self], inMemory: true)
}
