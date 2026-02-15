import SwiftUI
import SwiftData

struct AddToCollectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    let document: PDFDocument?
    @Query(sort: \Collection.dateCreated, order: .reverse) private var collections: [Collection]
    
    @State private var showCreateNew = false
    @State private var newCollectionName = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showCreateNew = true
                    } label: {
                        Label("Create New Collection", systemImage: "folder.badge.plus")
                            .foregroundStyle(Color.appPrimaryText)
                    }
                }
                .listRowBackground(Color.appCard)

                if !collections.isEmpty {
                    Section("Existing Collections") {
                        ForEach(collections) { collection in
                            Button {
                                addToCollection(collection)
                            } label: {
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundStyle(Color.appPrimaryAccent)
                                    
                                    VStack(alignment: .leading) {
                                        Text(collection.name)
                                            .foregroundStyle(Color.appPrimaryText)
                                        Text("\(collection.pdfDocuments.count) items")
                                            .font(.caption)
                                            .foregroundStyle(Color.appSecondaryText)
                                    }
                                    
                                    Spacer()
                                    
                                    if document?.collection?.id == collection.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.appPrimaryAccent)
                                    }
                                }
                            }
                        }
                    }
                    .listRowBackground(Color.appCard)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .navigationTitle("Add to Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("New Collection", isPresented: $showCreateNew) {
                TextField("Collection Name", text: $newCollectionName)
                Button("Cancel", role: .cancel) {}
                Button("Create") {
                    createAndAdd()
                }
            } message: {
                Text("Enter a name for the new collection")
            }
        }
    }

    private func addToCollection(_ collection: Collection) {
        if let doc = document {
            doc.collection = collection
            modelContext.processPendingChanges()
        }
        dismiss()
    }

    private func createAndAdd() {
        guard !newCollectionName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        let collection = Collection(name: newCollectionName.trimmingCharacters(in: .whitespaces))
        modelContext.insert(collection)
        
        if let doc = document {
            doc.collection = collection
            modelContext.processPendingChanges()
        }
        
        newCollectionName = ""
        dismiss()
    }
}

struct AddDocumentToCollectionButton: View {
    let document: PDFDocument
    
    @State private var showSheet = false

    var body: some View {
        Button {
            showSheet = true
        } label: {
            Label("Add to Collection", systemImage: "folder.badge.plus")
        }
        .sheet(isPresented: $showSheet) {
            AddToCollectionSheet(document: document)
        }
    }
}
