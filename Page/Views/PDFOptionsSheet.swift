import SwiftUI
import SwiftData

struct PDFOptionsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let document: PDFDocument
    let onDelete: () -> Void

    @State private var showRenameAlert = false
    @State private var showDeleteAlert = false
    @State private var showImagePicker = false
    @State private var showDescriptionEditor = false
    @State private var showAddToCollection = false
    @State private var newFilename: String = ""
    @State private var newDescription: String = ""
    @State private var isViewReady = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    thumbnailRow
                }
                .listRowBackground(Color.appCard)

                Section {
                    Button {
                        newDescription = document.documentDescription ?? ""
                        showDescriptionEditor = true
                    } label: {
                        Label("Edit Description", systemImage: "text.quote")
                            .foregroundStyle(Color.appPrimaryText)
                    }

                    Button {
                        newFilename = document.filename
                        showRenameAlert = true
                    } label: {
                        Label("Rename", systemImage: "pencil")
                            .foregroundStyle(Color.appPrimaryText)
                    }

                    Button {
                        showAddToCollection = true
                    } label: {
                        Label("Add to Collection", systemImage: "folder.badge.plus")
                            .foregroundStyle(Color.appPrimaryText)
                    }
                }
                .listRowBackground(Color.appCard)

                Section {
                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .foregroundStyle(Color.red)
                    }
                }
                .listRowBackground(Color.appCard)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .navigationTitle("Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Edit Description", isPresented: $showDescriptionEditor) {
                TextField("Description", text: $newDescription, axis: .vertical)
                    .lineLimit(3...6)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    document.documentDescription = newDescription.isEmpty ? nil : newDescription
                }
            } message: {
                Text("Add a description for this document")
            }
            .alert("Rename", isPresented: $showRenameAlert) {
                TextField("Filename", text: $newFilename)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    saveNewFilename()
                }
            } message: {
                Text("Enter a new name for this PDF")
            }
            .alert("Delete PDF", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    deletePDF()
                }
            } message: {
                Text("Are you sure you want to delete \"\(document.filename)\"? This action cannot be undone.")
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker { imageData in
                    document.thumbnailData = imageData
                }
            }
            .sheet(isPresented: $showAddToCollection) {
                AddToCollectionSheet(document: document)
            }
        }
        .onAppear {
            isViewReady = true
        }
    }

    private var thumbnailRow: some View {
        HStack(spacing: 16) {
            if let thumbnailData = document.thumbnailData,
               let uiImage = UIImage(data: thumbnailData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 60, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.appSecondaryAccent.opacity(0.15))
                    .frame(width: 60, height: 80)
                    .overlay {
                        Image(systemName: "doc.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
                    }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(document.filename)
                    .font(.headline)
                    .foregroundStyle(Color.appPrimaryText)
                    .lineLimit(2)

                if let description = document.documentDescription, !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(Color.appSecondaryText)
                        .lineLimit(2)
                }
            }

            Spacer()

            Button {
                showImagePicker = true
            } label: {
                Text("Change")
                    .font(.subheadline)
                    .foregroundStyle(Color.appPrimaryAccent)
            }
        }
        .padding(.vertical, 8)
    }

    private func saveNewFilename() {
        guard !newFilename.isEmpty else { return }

        let ext = (document.filename as NSString).pathExtension
        let nameWithoutExt = (newFilename as NSString).deletingPathExtension
        let finalName = ext.isEmpty ? newFilename : "\(nameWithoutExt).\(ext)"

        guard let oldURL = PDFManager.shared.getFileURL(for: document) else { return }
        let newURL = oldURL.deletingLastPathComponent().appendingPathComponent(finalName)

        do {
            try FileManager.default.moveItem(at: oldURL, to: newURL)
            document.filename = finalName
            document.fileBookmark = try? newURL.bookmarkData(
                options: .minimalBookmark,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        } catch {
            print("Failed to rename file: \(error)")
        }
    }

    private func deletePDF() {
        do {
            try PDFManager.shared.deletePDF(document)
            modelContext.delete(document)
            onDelete()
        } catch {
            print("Failed to delete PDF: \(error)")
        }
    }
}
