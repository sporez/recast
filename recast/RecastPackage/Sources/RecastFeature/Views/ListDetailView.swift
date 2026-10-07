import SwiftUI

/// A custom list's titles, sortable and filterable; long-press a title to remove it.
struct ListDetailView: View {
    let listId: Int
    let title: String
    @State private var sort: ListSortOrder = .newestAdded
    @State private var loadedSort: ListSortOrder = .newestAdded
    @State private var filter: ListFilter = .all
    @State private var results: PagedResults<TMDBListItem>
    @State private var removeError: String?
    @State private var showListAccessInfo = false
    private var authManager = AuthManager.shared

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    init(listId: Int, title: String) {
        self.listId = listId
        self.title = title
        _results = State(initialValue: ListDetailFeed.results(listId: listId))
    }

    var body: some View {
        ScrollView {
            Picker("Show", selection: $filter) {
                ForEach(ListFilter.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            let items = results.items.filter(filter.includes)
            if results.items.isEmpty {
                PagedResultsPlaceholder(results: results) {
                    ContentUnavailableView("Empty List", systemImage: "tray",
                                           description: Text("Add titles with the bookmark on any title page."))
                }
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(items, id: \.listKey) { item in
                        let isMovie = item.mediaTypeOrDefault == "movie"
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: DateUtils.cardDate(isMovie ? item.releaseDate : item.firstAirDate),
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage ?? 0,
                            type: isMovie ? .movie : .tv,
                            id: item.id,
                            showRating: true,
                            showMediaType: filter == .all,
                            removeTitle: "Remove from \(title)",
                            onRemove: { remove(item) }
                        )
                    }
                }
                .padding()

                PaginationFooter(results: results)
            }
        }
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort By", selection: $sort) {
                        ForEach(ListSortOrder.allCases) { Text($0.title).tag($0) }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .accessibilityLabel("Sort")
            }
        }
        .refreshable {
            await results.refresh()
        }
        .task(id: sort) {
            if loadedSort != sort {
                loadedSort = sort
                results = ListDetailFeed.results(listId: listId, sort: sort)
            }
            await results.loadFirstPageIfNeeded()
        }
        .alert("Couldn't Remove", isPresented: Binding(get: { removeError != nil }, set: { if !$0 { removeError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(removeError ?? "")
        }
        .alert("Lists Need Access", isPresented: $showListAccessInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Removing titles from your lists needs list access. You can authorize it from the Lists tab.")
        }
    }

    private func remove(_ item: TMDBListItem) {
        guard authManager.hasV4WriteAccess, let session = AccountSession.current else {
            showListAccessInfo = true
            return
        }
        Task {
            do {
                try await ListEditing.remove(item, from: .custom(listID: listId), session: session, client: TMDBService.shared)
                withAnimation { results.remove { $0.listKey == item.listKey } }
            } catch {
                removeError = "Couldn't remove \(item.titleOrName) from \(title). \(error.localizedDescription)"
            }
        }
    }
}
