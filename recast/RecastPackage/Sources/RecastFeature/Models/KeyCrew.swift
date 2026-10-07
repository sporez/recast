import Foundation

/// "Directed by …", "Written by …" or "Created by …" with the people on each line.
struct KeyCrewLine: Identifiable, Equatable, Sendable {
    struct Person: Identifiable, Equatable, Sendable {
        let id: Int
        let name: String
        /// Job shown on their page when opened from here, e.g. "Director"
        let role: String
    }

    let label: String
    let people: [Person]

    var id: String { label }
}

enum KeyCrew {
    /// Writing jobs in the order they're worth showing.
    private static let writingJobs = ["Screenplay", "Writer", "Teleplay", "Story", "Novel", "Characters"]

    /// Movies: everyone who directed, and up to three writers. TV: the creators.
    static func lines(crew: [CrewMember], creators: [Creator] = []) -> [KeyCrewLine] {
        var lines: [KeyCrewLine] = []
        if !creators.isEmpty {
            lines.append(KeyCrewLine(label: "Created by",
                                     people: creators.map { .init(id: $0.id, name: $0.name, role: "Creator") }))
        }
        let directors = unique(crew.directors.map { KeyCrewLine.Person(id: $0.id, name: $0.name, role: "Director") })
        if !directors.isEmpty {
            lines.append(KeyCrewLine(label: "Directed by", people: directors))
        }
        let writers = crew
            .filter { $0.department == "Writing" }
            .sorted { rank($0.job) < rank($1.job) }
            .map { KeyCrewLine.Person(id: $0.id, name: $0.name, role: $0.job ?? "Writer") }
        let topWriters = Array(unique(writers).prefix(3))
        if !topWriters.isEmpty {
            lines.append(KeyCrewLine(label: "Written by", people: topWriters))
        }
        return lines
    }

    private static func rank(_ job: String?) -> Int {
        job.flatMap { writingJobs.firstIndex(of: $0) } ?? writingJobs.count
    }

    private static func unique(_ people: [KeyCrewLine.Person]) -> [KeyCrewLine.Person] {
        var seen = Set<Int>()
        return people.filter { seen.insert($0.id).inserted }
    }
}
