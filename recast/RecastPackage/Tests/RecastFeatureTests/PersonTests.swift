import Foundation
import Testing
@testable import RecastFeature

@Suite("Person lifespan")
struct PersonTests {
    private func person(birthday: String?, deathday: String?) -> Person {
        Person(id: 1, name: "Someone", biography: nil, birthday: birthday, deathday: deathday,
               placeOfBirth: nil, profilePath: nil, knownForDepartment: nil)
    }

    private var today: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: 2026, month: 10, day: 6, hour: 12))!
    }

    private func date(_ string: String) -> String { DateUtils.formattedDate(string)! }

    @Test("A person who has died shows both dates and their age at death")
    func deceased() {
        let text = person(birthday: "1969-08-19", deathday: "2023-10-28").lifespanText(today: today)
        #expect(text == "\(date("1969-08-19")) – \(date("2023-10-28")) (aged 54)")
    }

    @Test func living() {
        let text = person(birthday: "1975-04-10", deathday: nil).lifespanText(today: today)
        #expect(text == "Born \(date("1975-04-10")) (age 51)")
    }

    @Test("Age doesn't tick over until the birthday")
    func birthdayLaterInTheYear() {
        let text = person(birthday: "1980-12-25", deathday: nil).lifespanText(today: today)
        #expect(text == "Born \(date("1980-12-25")) (age 45)")
    }

    @Test func onlyDeathDateKnown() {
        #expect(person(birthday: nil, deathday: "2001-01-01").lifespanText(today: today) == "Died \(date("2001-01-01"))")
    }

    @Test func noDates() {
        #expect(person(birthday: nil, deathday: nil).lifespanText(today: today) == nil)
        #expect(person(birthday: "", deathday: "").lifespanText(today: today) == nil)
    }
}
