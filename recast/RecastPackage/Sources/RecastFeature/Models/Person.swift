import Foundation

struct Person: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let biography: String?
    let birthday: String?
    let deathday: String?
    let placeOfBirth: String?
    let profilePath: String?
    let knownForDepartment: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, biography, birthday, deathday
        case placeOfBirth = "place_of_birth"
        case profilePath = "profile_path"
        case knownForDepartment = "known_for_department"
    }
}

extension Person {
    /// "Born Apr 10, 1975 (age 51)", "Aug 19, 1969 – Oct 28, 2023 (aged 54)" or "Died Oct 28, 2023";
    /// nil when TMDB has neither date.
    func lifespanText(today: Date = Date(), calendar: Calendar = .current) -> String? {
        let born = birthday.flatMap { DateUtils.inputFormatter.date(from: $0) }
        let died = deathday.flatMap { DateUtils.inputFormatter.date(from: $0) }
        let bornText = DateUtils.formattedDate(birthday)
        let diedText = DateUtils.formattedDate(deathday)

        func age(from start: Date, to end: Date) -> Int? {
            calendar.dateComponents([.year], from: start, to: end).year
        }

        switch (born, died, bornText, diedText) {
        case let (born?, died?, bornText?, diedText?):
            let aged = age(from: born, to: died).map { " (aged \($0))" } ?? ""
            return "\(bornText) – \(diedText)\(aged)"
        case let (born?, nil, bornText?, _):
            let current = age(from: born, to: today).map { " (age \($0))" } ?? ""
            return "Born \(bornText)\(current)"
        case let (nil, _?, _, diedText?):
            return "Died \(diedText)"
        default:
            return nil
        }
    }
}
