import SwiftUI

struct EmptyStateView: View {
    let onImport: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "doc.text.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.appSecondaryAccent.opacity(0.6))

            VStack(spacing: 8) {
                Text("No PDFs Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.appPrimaryText)

                Text("Import PDFs from Files or AirDrop\nto get started")
                    .font(.subheadline)
                    .foregroundStyle(Color.appSecondaryText)
                    .multilineTextAlignment(.center)
            }

            Button(action: onImport) {
                Label("Import PDF", systemImage: "plus")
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
        .padding()
    }
}
