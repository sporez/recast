import SwiftUI

/// A franchise's films in release order.
struct CollectionView: View {
    let collectionID: Int
    let name: String
    @State private var details: CollectionDetails?
    @State private var error: String?

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        ScrollView {
            if let details {
                VStack(alignment: .leading, spacing: 16) {
                    if let overview = details.overview, !overview.isEmpty {
                        Text(overview)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    LazyVGrid(columns: PosterGrid.columns(for: horizontalSizeClass), spacing: 20) {
                        ForEach(details.partsInReleaseOrder) { movie in
                            PosterCard(title: movie.title, subtitle: DateUtils.formatYear(movie.releaseDate),
                                       posterPath: movie.posterPath, voteAverage: movie.voteAverage,
                                       releaseDate: movie.releaseDate, type: .movie, id: movie.id, showRating: false)
                        }
                    }
                }
                .padding()
            } else if let error {
                ContentUnavailableView {
                    Label("Couldn't Load", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error)
                } actions: {
                    Button("Try Again") {
                        Task { await load() }
                    }
                    .buttonStyle(.glassProminent)
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 300)
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        guard details == nil else { return }
        error = nil
        do {
            details = try await TMDBService.shared.fetch(.collection(collectionID))
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }
}

/// "Part of the Thor Collection" on a movie page.
struct CollectionCard: View {
    let collection: CollectionSummary

    var body: some View {
        NavigationLink(value: CollectionDestination(id: collection.id, name: collection.name)) {
            // The text sets the height (at least 120 pt), so large text sizes still fit
            VStack(alignment: .leading, spacing: 2) {
                Text("Part of the")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                Text(collection.name)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .bottomLeading)
            .background {
                ZStack {
                    Color.clear
                        .overlay {
                            CachedAsyncImage(url: TMDBConfig.imageURL(path: collection.backdropPath ?? collection.posterPath, size: .w780)) { image in
                                image.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Rectangle().fill(.quaternary)
                            }
                        }
                        .clipped()
                    LinearGradient(colors: [.black.opacity(0.75), .clear], startPoint: .bottom, endPoint: .top)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Part of the \(collection.name)")
            .accessibilityHint("Shows every film in the series")
        }
        .buttonStyle(.plain)
    }
}
