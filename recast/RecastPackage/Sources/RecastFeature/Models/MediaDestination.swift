import SwiftUI

/// What's already known about a title when it's opened (from the card that was tapped), so
/// its page can draw a header straight away.
struct MediaPreview: Hashable, Sendable {
    let title: String
    let posterPath: String?
    let backdropPath: String?
    let date: String?

    init(title: String, posterPath: String?, backdropPath: String? = nil, date: String? = nil) {
        self.title = title
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.date = date
    }
}

/// The title a person page was opened from, so it can show "In Friends as Chandler Bing".
struct CreditContext: Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case cast, crew
    }

    let titleID: Int
    let titleType: MediaType
    let title: String
    /// Character for cast, job for crew
    let role: String?
    let episodeCount: Int?
    var kind: Kind = .cast

    /// "In Friends as Chandler Bing · 236 episodes", or "Thor: Ragnarok · Director" for crew.
    /// Spoiler settings can hide TV character names and episode counts.
    func summary(hidingCharacterNames: Bool = false, hidingEpisodeCounts: Bool = false) -> String {
        let episodes = hidingEpisodeCounts ? nil : episodeCount.map { $0 == 1 ? "1 episode" : "\($0) episodes" }
        switch kind {
        case .cast:
            let showsCharacter = !(hidingCharacterNames && titleType == .tv)
            let lead = [showsCharacter ? role.map { "In \(title) as \($0)" } : nil].compactMap { $0 }.first ?? "In \(title)"
            return [lead, episodes].compactMap { $0 }.joined(separator: " · ")
        case .crew:
            return [title, role, episodes].compactMap { $0 }.joined(separator: " · ")
        }
    }
}

/// The title whose credits are listed (e.g. a cast row), used to build `CreditContext`.
struct CreditSource: Hashable, Sendable {
    let id: Int
    let type: MediaType
    let title: String

    func context(role: String?, episodeCount: Int?, kind: CreditContext.Kind = .cast) -> CreditContext {
        CreditContext(titleID: id, titleType: type, title: title,
                      role: role?.isEmpty == false ? role : nil,
                      episodeCount: (episodeCount ?? 0) > 0 ? episodeCount : nil,
                      kind: kind)
    }
}

/// A screen to push. Equality and hashing use the IDs only, so the extra preview or context
/// never makes the same title count as a different destination.
enum MediaDestination: Hashable {
    case movie(Int, preview: MediaPreview? = nil)
    case tv(Int, preview: MediaPreview? = nil)
    case person(Int, context: CreditContext? = nil)

    init(id: Int, type: MediaType, preview: MediaPreview? = nil) {
        switch type {
        case .movie: self = .movie(id, preview: preview)
        case .tv: self = .tv(id, preview: preview)
        case .person: self = .person(id)
        case .mixed:
            // Mixed sections must pass each item's real type
            assertionFailure("MediaDestination needs a concrete media type")
            self = .movie(id, preview: preview)
        }
    }

    private var identity: String {
        switch self {
        case .movie(let id, _): "movie-\(id)"
        case .tv(let id, _): "tv-\(id)"
        case .person(let id, _): "person-\(id)"
        }
    }

    static func == (lhs: MediaDestination, rhs: MediaDestination) -> Bool {
        lhs.identity == rhs.identity
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(identity)
    }
}

/// The screen for a destination; shared by every tab's navigation stack.
struct MediaDestinationView: View {
    let destination: MediaDestination

    var body: some View {
        switch destination {
        case .movie(let id, let preview):
            MovieDetailView(id: id, preview: preview)
        case .tv(let id, let preview):
            TVDetailView(id: id, preview: preview)
        case .person(let id, let context):
            PersonDetailView(id: id, context: context)
        }
    }
}

/// The full Cast & Crew screen for a title.
struct CastCrewDestination: Hashable {
    let source: CreditSource
}

/// A franchise's films.
struct CollectionDestination: Hashable {
    let id: Int
    let name: String
}

extension View {
    /// Pushes movie, TV and person pages for `MediaDestination` values, and Cast & Crew.
    func mediaDestinations() -> some View {
        navigationDestination(for: MediaDestination.self) { destination in
            MediaDestinationView(destination: destination)
        }
        .navigationDestination(for: CastCrewDestination.self) { destination in
            CastCrewView(source: destination.source)
        }
        .navigationDestination(for: CollectionDestination.self) { destination in
            CollectionView(collectionID: destination.id, name: destination.name)
        }
        // See All grids, used by Discover rows and More Like This on any tab
        .navigationDestination(for: CategoryDestination.self) { destination in
            CategoryView(title: destination.title, endpoint: destination.endpoint)
        }
    }
}
