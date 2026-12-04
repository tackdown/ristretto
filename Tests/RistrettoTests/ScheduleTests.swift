import Foundation
import Testing
@testable import Ristretto

struct ScheduleTests {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return c
    }()

    /// 2026-12-04 est un vendredi.
    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test func disabledNeverActive() {
        let s = Schedule(enabled: false)
        #expect(s.activeWindowEnd(at: date(4, 10), calendar: calendar) == nil)
        #expect(s.nextWindowStart(after: date(4, 10), calendar: calendar) == nil)
    }

    @Test func daytimeWindow() {
        let s = Schedule(enabled: true, startMinutes: 9 * 60, endMinutes: 18 * 60, weekdays: [2, 3, 4, 5, 6])
        #expect(s.activeWindowEnd(at: date(4, 8, 59), calendar: calendar) == nil)
        #expect(s.activeWindowEnd(at: date(4, 9), calendar: calendar) == date(4, 18))
        #expect(s.activeWindowEnd(at: date(4, 17, 59), calendar: calendar) == date(4, 18))
        #expect(s.activeWindowEnd(at: date(4, 18), calendar: calendar) == nil)
        // Samedi : pas de plage, la suivante est lundi 7 à 9 h.
        #expect(s.activeWindowEnd(at: date(5, 10), calendar: calendar) == nil)
        #expect(s.nextWindowStart(after: date(4, 18), calendar: calendar) == date(7, 9))
    }

    @Test func overnightWindowBelongsToStartDay() {
        // Vendredi uniquement, 22:00 → 06:00.
        let s = Schedule(enabled: true, startMinutes: 22 * 60, endMinutes: 6 * 60, weekdays: [6])
        #expect(s.activeWindowEnd(at: date(4, 23), calendar: calendar) == date(5, 6))
        #expect(s.activeWindowEnd(at: date(5, 3), calendar: calendar) == date(5, 6))
        #expect(s.activeWindowEnd(at: date(5, 6), calendar: calendar) == nil)
        // Jeudi 3 → vendredi 4 à 2 h : le jeudi n'est pas coché.
        #expect(s.activeWindowEnd(at: date(4, 2), calendar: calendar) == nil)
        #expect(s.activeWindowEnd(at: date(5, 23), calendar: calendar) == nil)
    }

    @Test func invalidWindows() {
        let same = Schedule(enabled: true, startMinutes: 600, endMinutes: 600, weekdays: [6])
        #expect(same.activeWindowEnd(at: date(4, 10), calendar: calendar) == nil)
        let noDays = Schedule(enabled: true, startMinutes: 0, endMinutes: 600, weekdays: [])
        #expect(noDays.activeWindowEnd(at: date(4, 5), calendar: calendar) == nil)
    }
}
