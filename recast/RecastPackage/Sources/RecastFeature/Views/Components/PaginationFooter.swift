import SwiftUI

/// Placed after a paginated grid: loads the next page when it scrolls into view,
/// or offers a retry if the last page failed.
struct PaginationFooter<Item>: View {
    let results: PagedResults<Item>

    var body: some View {
        if let error = results.errorMessage, !results.items.isEmpty {
            VStack(spacing: 8) {
                Text("Couldn't load more")
                    .font(.subheadline.bold())
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Retry") {
                    Task { await results.loadNextPage() }
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
            .padding()
        } else if results.canLoadMore && results.hasLoaded {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding()
                // Re-runs after each page so a short page keeps filling the screen
                .task(id: results.items.count) {
                    await results.loadNextPage()
                }
        }
    }
}

/// Loading, error and empty states for a paginated screen before its first page arrives.
struct PagedResultsPlaceholder<Item, Empty: View>: View {
    let results: PagedResults<Item>
    @ViewBuilder let empty: () -> Empty

    var body: some View {
        if let error = results.errorMessage {
            ContentUnavailableView {
                Label("Couldn't Load", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error)
            } actions: {
                Button("Try Again") {
                    Task { await results.loadNextPage() }
                }
                .buttonStyle(.borderedProminent)
            }
        } else if results.hasLoaded {
            empty()
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 300)
        }
    }
}
