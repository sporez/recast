import SwiftUI

struct AddToListSheet: View {
    let mediaId: Int
    let mediaType: MediaType
    let title: String

    @State private var account: MediaAccountModel
    @Environment(\.dismiss) private var dismiss
    @State private var showListAccessInfo = false

    init(mediaId: Int, mediaType: MediaType, title: String) {
        self.mediaId = mediaId
        self.mediaType = mediaType
        self.title = title
        _account = State(initialValue: MediaAccountModel(mediaId: mediaId, mediaType: mediaType))
    }

    var body: some View {
        NavigationStack {
            List {
                if let error = account.errorMessage {
                    Section {
                        Label {
                            Text(error)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }

                Section("System Lists") {
                    Button {
                        Task { await account.toggleFavorite() }
                    } label: {
                        Label(account.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                              systemImage: account.isFavorite ? "heart.fill" : "heart")
                            .foregroundStyle(account.isFavorite ? .red : .primary)
                    }
                    .disabled(account.isPending(.favorite))

                    Button {
                        Task { await account.toggleWatchlist() }
                    } label: {
                        Label(account.isWatchlist ? "Remove from Watchlist" : "Add to Watchlist",
                              systemImage: account.isWatchlist ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(.primary)
                    }
                    .disabled(account.isPending(.watchlist))
                }

                if !account.hasListAccess && !account.isLoading {
                    Section("My Lists") {
                        Button {
                            showListAccessInfo = true
                        } label: {
                            Label("Enable Lists…", systemImage: "list.bullet")
                        }
                        .foregroundStyle(.primary)
                    }
                } else if !account.customLists.isEmpty {
                    Section("My Lists") {
                        ForEach(account.customLists) { list in
                            Button {
                                Task { await account.toggleListMembership(list) }
                            } label: {
                                HStack {
                                    Label(list.name, systemImage: "list.bullet")
                                    Spacer()
                                    if account.isPending(.list(list.id)) {
                                        ProgressView()
                                    } else if account.isInList(list.id) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.tint)
                                            .accessibilityHidden(true)
                                    }
                                }
                            }
                            .foregroundStyle(.primary)
                            .disabled(account.isPending(.list(list.id)))
                            .accessibilityValue(account.isInList(list.id) ? "Added" : "Not added")
                        }
                    }
                } else if account.isLoading {
                    Section {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("Add to List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await account.load()
            }
            .listAccessAlert(isPresented: $showListAccessInfo)
        }
        .presentationDetents([.medium, .large])
    }
}
