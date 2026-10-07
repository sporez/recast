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
    let titleID: Int
    let titleType: MediaType
    let title: String
    /// Character or job on that title
    let role: String?
    let episodeCount: Int?
}

/// The title whose credits are listed (e.g. a cast row), used to build `CreditContext`.
struct CreditSource: Hashable, Sendable {
    let id: Int
    let type: MediaType
    let title: String

    func context(role: String?, episodeCount: Int?) -> CreditContext {
        CreditContext(titleID: id, titleType: type, title: title,
                      role: role?.isEmpty == false ? role : nil,
                      episodeCount: (episodeCount ?? 0) > 0 ? episodeCount : nil)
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
        case .movie(let id, _):
            MovieDetailView(id: id)
        case .tv(let id, _):
            TVDetailView(id: id)
        case .person(let id, _):
            PersonDetailView(id: id)
        }
    }
}

extension View {
    /// Pushes movie, TV and person pages for `MediaDestination` values.
    func mediaDestinations() -> some View {
        navigationDestination(for: MediaDestination.self) { destination in
            MediaDestinationView(destination: destination)
        }
    }
}
