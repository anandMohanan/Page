import SwiftUI
import SwiftData
import UIKit

struct CollectionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Collection.dateCreated, order: .reverse) private var collections: [Collection]
    
    @State private var showCreateSheet = false
    @State private var navigateToCollection: Collection?

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if collections.isEmpty {
                        emptyState
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(collections) { collection in
                                CollectionCardView(collection: collection)
                                    .onTapGesture {
                                        navigateToCollection = collection
                                    }
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            deleteCollection(collection)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.appBackground)
            .navigationTitle("Collections")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                }
            }
            .navigationDestination(item: $navigateToCollection) { collection in
                CollectionDetailView(collection: collection)
            }
            .sheet(isPresented: $showCreateSheet) {
                CreateCollectionSheet()
            }
        }
    }

    private var sectionHeader: some View {
        HStack {
            Text("Collections")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(Color.appPrimaryText)

            Spacer()

            Button("New") {
                showCreateSheet = true
            }
            .font(.subheadline)
            .foregroundStyle(Color.appPrimaryAccent)
        }
        .padding(.horizontal, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 64))
                .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
            
            Text("No Collections Yet")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(Color.appPrimaryText)
            
            Text("Create folders to organize\nyour documents")
                .font(.subheadline)
                .foregroundStyle(Color.appSecondaryText)
                .multilineTextAlignment(.center)
            
            Button {
                showCreateSheet = true
            } label: {
                Text("Create Collection")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Color.appPrimaryAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.top, 8)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, minHeight: 400)
    }

    private func deleteCollection(_ collection: Collection) {
        for doc in collection.pdfDocuments {
            doc.collection = nil
        }
        modelContext.delete(collection)
    }
}

struct CollectionCardView: View {
    let collection: Collection

    var body: some View {
        ZStack {
            // Layer 1: Background Images (z-index: -1)
            // Images positioned behind glass, partially visible from top
            backgroundThumbnails
            
            // Layer 2: Glass Container (z-index: 0)
            // Main card with glassmorphism effect
            glassContainer
        }
        .frame(height: 160)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Background Thumbnails Layer
    @ViewBuilder
    private var backgroundThumbnails: some View {
        if collection.pdfDocuments.isEmpty {
            // Empty folder - show folder icon behind glass
            emptyBackground
        } else {
            // Show document thumbnails peeking from top
            HStack(alignment: .top, spacing: 4) {
                ForEach(Array(collection.pdfDocuments.prefix(3).enumerated()), id: \.element.id) { index, document in
                    thumbnailPeeking(document: document, index: index)
                }
                
                // Fill remaining slots
                if collection.pdfDocuments.count < 3 {
                    ForEach(0..<(3 - collection.pdfDocuments.count), id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.appSecondaryAccent.opacity(0.1))
                            .frame(width: 50, height: 65)
                    }
                }
            }
            .padding(.top, -30) // Push thumbnails up to peek out
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var emptyBackground: some View {
        VStack {
            Spacer()
            Image(systemName: "folder.fill")
                .font(.system(size: 48))
                .foregroundStyle(Color.appSecondaryAccent.opacity(0.2))
        }
        .padding(.top, -20)
    }

    private func thumbnailPeeking(document: PDFDocument, index: Int) -> some View {
        Group {
            if let thumbnailData = document.thumbnailData,
               let uiImage = UIImage(data: thumbnailData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.appSecondaryAccent.opacity(0.15))
                    .overlay {
                        Image(systemName: "doc.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.appSecondaryAccent.opacity(0.4))
                    }
            }
        }
        .frame(width: 50, height: 65)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }

    // MARK: - Glass Container Layer
    private var glassContainer: some View {
        VStack(spacing: 0) {
            // Content section with thumbnails inside glass
            if !collection.pdfDocuments.isEmpty {
                contentSection
            }
            
            Spacer()
            
            // Title & Count Section (z-index: 1)
            // Sits inside glass container at bottom, text crisp above glass
            titleSection
        }
        .frame(height: 100)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.ultraThinMaterial)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.3), lineWidth: 0.5)
        }
    }

    // MARK: - Content Section (Thumbnails inside glass)
    private var contentSection: some View {
        HStack(spacing: 6) {
            ForEach(Array(collection.pdfDocuments.prefix(4).enumerated()), id: \.element.id) { index, document in
                thumbnailInsideGlass(document: document)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private func thumbnailInsideGlass(document: PDFDocument) -> some View {
        Group {
            if let thumbnailData = document.thumbnailData,
               let uiImage = UIImage(data: thumbnailData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.appSecondaryAccent.opacity(0.2))
                    .overlay {
                        Image(systemName: "doc.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.appSecondaryAccent.opacity(0.5))
                    }
            }
        }
        .frame(width: 36, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // MARK: - Title & Count Section
    private var titleSection: some View {
        VStack(spacing: 2) {
            Text(collection.name)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.appPrimaryText)
                .lineLimit(1)

            Text("\(collection.pdfDocuments.count) items")
                .font(.caption)
                .foregroundStyle(Color.appSecondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

struct CreateCollectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var collectionName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Collection Name", text: $collectionName)
                }
            }
            .navigationTitle("New Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createCollection()
                    }
                    .disabled(collectionName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func createCollection() {
        let collection = Collection(name: collectionName.trimmingCharacters(in: .whitespaces))
        modelContext.insert(collection)
        dismiss()
    }
}
