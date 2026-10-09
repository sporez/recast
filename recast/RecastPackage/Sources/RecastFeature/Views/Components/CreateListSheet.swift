import SwiftUI

/// Creates a custom TMDB list (needs list access).
struct CreateListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var listName = ""
    @State private var listDescription = ""
    @State private var isPublic = false
    @State private var isCreating = false
    @State private var errorMessage: String?

    let onCreated: (TMDBList) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("List Name", text: $listName)
                    TextField("Description (optional)", text: $listDescription, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Toggle("Public List", isOn: $isPublic)
                } footer: {
                    Text("Public lists can be viewed by anyone on TMDB.")
                }

                if let error = errorMessage {
                    Section {
                        Label {
                            Text(error)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .navigationTitle("New List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await createList() }
                } label: {
                    Group {
                        if isCreating {
                            ProgressView()
                        } else {
                            Text("Create List")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(listName.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
            .interactiveDismissDisabled(isCreating)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func createList() async {
        isCreating = true
        errorMessage = nil

        do {
            let request = CreateListRequest(
                name: listName.trimmingCharacters(in: .whitespaces),
                description: listDescription.trimmingCharacters(in: .whitespaces),
                isPublic: isPublic
            )

            let response: CreateListResponse = try await TMDBService.shared.post(
                endpoint: .v4CreateList,
                body: request
            )

            if response.success, let listId = response.id {
                let newList = TMDBList(
                    id: listId,
                    name: listName,
                    description: listDescription,
                    posterPath: nil,
                    backdropPath: nil,
                    itemCount: 0,
                    averageRating: nil,
                    runtime: nil,
                    isPublic: isPublic
                )
                await TMDBService.shared.invalidateUserCache()
                onCreated(newList)
                dismiss()
            } else {
                errorMessage = response.statusMessage
            }
        } catch {
            errorMessage = "Failed to create list: \(error.localizedDescription)"
        }

        isCreating = false
    }
}
