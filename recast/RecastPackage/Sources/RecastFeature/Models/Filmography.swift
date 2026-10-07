import Foundation

/// One title in a person's filmography, with all their roles or jobs on it merged.
struct FilmographyEntry: Identifiable, Hashable, Sendable {
    let id: String
    let mediaID: Int
    let type: MediaType
    let title: String
    let date: String?
    let posterPath: String?
    let backdropPath: String?
    /// Character(s) for acting, job(s) for crew: "Director, Writer"
    let role: String?
    /// TV credits only
    let episodeCount: Int?

    var preview: MediaPreview {
        MediaPreview(title: title, posterPath: posterPath, backdropPath: backdropPath, date: date)
    }
}

/// Year (or "Upcoming") heading with its titles, newest first.
struct FilmographyGroup: Identifiable, Sendable {
    let title: String
    let entries: [FilmographyEntry]

    var id: String { title }
}

/// Builds a person's filmography by department (Acting, Directing, Writing, …), grouped by year.
enum Filmography {
    static let upcomingTitle = "Upcoming"

    /// Departments in the order they're offered; any TMDB adds later go at the end.
    static let departmentOrder = [
        "Acting", "Directing", "Writing", "Creator", "Production", "Editing", "Camera",
        "Sound", "Art", "Costume & Make-Up", "Visual Effects", "Lighting", "Crew",
    ]

    /// The departments this person has credits in.
    static func departments(cast: [PersonCreditItem], crew: [PersonCreditItem]) -> [String] {
        var present = Set(crew.compactMap(\.department))
        if !cast.isEmpty {
            present.insert("Acting")
        }
        let known = departmentOrder.filter(present.contains)
        let others = present.subtracting(departmentOrder).sorted()
        return known + others
    }

    /// The department to open on: the one they're known for, if they have credits there.
    static func defaultDepartment(knownFor: String?, in departments: [String]) -> String? {
        if let knownFor, departments.contains(knownFor) {
            return knownFor
        }
        return departments.first
    }

    /// One entry per title in a department, merging repeat roles or jobs.
    static func entries(for department: String, cast: [PersonCreditItem], crew: [PersonCreditItem]) -> [FilmographyEntry] {
        let credits = department == "Acting" ? cast : crew.filter { $0.department == department }
        var order: [String] = []
        var byKey: [String: [PersonCreditItem]] = [:]
        for credit in credits where credit.isValid {
            if byKey[credit.creditKey] == nil {
                order.append(credit.creditKey)
            }
            byKey[credit.creditKey, default: []].append(credit)
        }
        return order.compactMap { key in
            guard let credits = byKey[key], let first = credits.first else { return nil }
            let roles = credits.compactMap { department == "Acting" ? $0.character : $0.job }
                .filter { !$0.isEmpty }
            var uniqueRoles: [String] = []
            for role in roles where !uniqueRoles.contains(role) {
                uniqueRoles.append(role)
            }
            let date = credits.compactMap(\.releaseDateOrFirstAirDate).first { !$0.isEmpty }
            let episodes = credits.compactMap(\.episodeCount).max()
            return FilmographyEntry(
                id: key, mediaID: first.id, type: first.type, title: first.titleOrName,
                date: date, posterPath: credits.compactMap(\.posterPath).first,
                backdropPath: credits.compactMap(\.backdropPath).first,
                role: uniqueRoles.isEmpty ? nil : uniqueRoles.joined(separator: ", "),
                episodeCount: (episodes ?? 0) > 0 ? episodes : nil)
        }
    }

    /// "Upcoming" first (future or undated), then each year, newest first.
    static func groups(_ entries: [FilmographyEntry], today: Date = Date()) -> [FilmographyGroup] {
        var upcoming: [(Date?, FilmographyEntry)] = []
        var byYear: [Int: [(Date, FilmographyEntry)]] = [:]
        let calendar = Calendar(identifier: .gregorian)
        for entry in entries {
            guard let date = entry.date.flatMap({ DateUtils.inputFormatter.date(from: $0) }), date <= today else {
                upcoming.append((entry.date.flatMap { DateUtils.inputFormatter.date(from: $0) }, entry))
                continue
            }
            byYear[calendar.component(.year, from: date), default: []].append((date, entry))
        }

        var groups: [FilmographyGroup] = []
        if !upcoming.isEmpty {
            // Soonest first; undated last
            let sorted = upcoming.sorted { ($0.0 ?? .distantFuture) < ($1.0 ?? .distantFuture) }
            groups.append(FilmographyGroup(title: upcomingTitle, entries: sorted.map(\.1)))
        }
        for year in byYear.keys.sorted(by: >) {
            let entries = (byYear[year] ?? []).sorted { $0.0 > $1.0 }.map(\.1)
            groups.append(FilmographyGroup(title: String(year), entries: entries))
        }
        return groups
    }
}
