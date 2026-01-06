import SwiftUI

struct FavoritesView: View {
    @StateObject private var favoritesManager = FavoritesManager.shared
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if favoritesManager.favorites.isEmpty {
                    ContentUnavailableView(
                        "No Favorites",
                        systemImage: "heart.slash",
                        description: Text("Mark movies and TV shows as favorites to see them here.")
                    )
                    .padding(.top, 100)
                } else {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(favoritesManager.favorites, id: \.uid) { item in
                            PosterCard(
                                title: item.title,
                                subtitle: item.type == .movie ? DateUtils.formatMonthDay(item.releaseDate) : nil,
                                posterPath: item.posterPath,
                                voteAverage: item.voteAverage,
                                releaseDate: item.releaseDate,
                                type: item.type,
                                id: item.id,
                                showRating: true
                            )
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Favorites")
            .navigationDestination(for: MediaDestination.self) { destination in
                 switch destination {
                case .movie(let id):
                    MovieDetailView(id: id)
                case .tv(let id):
                    TVDetailView(id: id)
                case .person(let id):
                    PersonDetailView(id: id)
                }
            }
        }
    }
}
