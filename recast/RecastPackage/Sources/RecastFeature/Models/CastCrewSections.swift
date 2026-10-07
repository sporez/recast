import Foundation

/// One person on the Cast & Crew screen.
struct CreditRow: Identifiable, Equatable, Sendable {
    let id: String
    let personID: Int
    let name: String
    let profilePath: String?
    /// Character for cast, merged jobs for crew ("Director, Writer")
    let role: String?
    /// TV cast only
    let episodeCount: Int?
    let isCast: Bool
}

/// "Cast" then each crew department, in a fixed order.
struct CreditSection: Identifiable, Equatable, Sendable {
    let title: String
    let rows: [CreditRow]

    var id: String { title }
}

enum CastCrewSections {
    static let departmentOrder = [
        "Directing", "Writing", "Production", "Camera", "Editing", "Sound", "Art",
        "Costume & Make-Up", "Visual Effects", "Crew", "Lighting",
    ]

    static func build(cast: [CastMember], crew: [CrewMember]) -> [CreditSection] {
        var sections: [CreditSection] = []
        if !cast.isEmpty {
            let rows = cast.map { member in
                CreditRow(id: "cast-\(member.id)", personID: member.id, name: member.name, profilePath: member.profilePath,
                          role: member.displayRole.isEmpty ? nil : member.displayRole,
                          episodeCount: member.episodeCount > 0 ? member.episodeCount : nil, isCast: true)
            }
            sections.append(CreditSection(title: "Cast", rows: rows))
        }

        var byDepartment: [String: [CrewMember]] = [:]
        for member in crew {
            byDepartment[member.department.isEmpty ? "Crew" : member.department, default: []].append(member)
        }
        let departments = departmentOrder.filter { byDepartment[$0] != nil }
            + byDepartment.keys.filter { !departmentOrder.contains($0) }.sorted()
        for department in departments {
            var order: [Int] = []
            var jobsByPerson: [Int: [String]] = [:]
            var members: [Int: CrewMember] = [:]
            for member in byDepartment[department] ?? [] {
                if members[member.id] == nil {
                    order.append(member.id)
                    members[member.id] = member
                }
                // Movie credits have one job per entry; TV aggregate credits list several
                let jobs = member.jobs?.map(\.job) ?? [member.job].compactMap { $0 }
                for job in jobs where !job.isEmpty && !(jobsByPerson[member.id] ?? []).contains(job) {
                    jobsByPerson[member.id, default: []].append(job)
                }
            }
            let rows = order.compactMap { id -> CreditRow? in
                guard let member = members[id] else { return nil }
                let jobs = jobsByPerson[id] ?? []
                return CreditRow(id: "\(department)-\(id)", personID: id, name: member.name, profilePath: member.profilePath,
                                 role: jobs.isEmpty ? nil : jobs.joined(separator: ", "), episodeCount: nil, isCast: false)
            }
            sections.append(CreditSection(title: department, rows: rows))
        }
        return sections
    }

    /// Sections whose rows match the query by name, character or job; empty sections drop.
    static func filter(_ sections: [CreditSection], query: String) -> [CreditSection] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return sections }
        return sections.compactMap { section in
            let rows = section.rows.filter { row in
                row.name.localizedStandardContains(query) || (row.role?.localizedStandardContains(query) ?? false)
            }
            return rows.isEmpty ? nil : CreditSection(title: section.title, rows: rows)
        }
    }
}
