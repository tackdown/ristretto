import Foundation

/// Plage horaire de déclenchement automatique.
/// Une plage appartient au jour où elle commence : 22:00 → 06:00 le vendredi
/// court du vendredi 22:00 au samedi 06:00.
struct Schedule: Codable, Equatable {
    var enabled = false
    /// Minutes depuis minuit (0...1439).
    var startMinutes = 9 * 60
    var endMinutes = 18 * 60
    /// Jours actifs, numérotés comme `Calendar.weekday` (1 = dimanche … 7 = samedi).
    var weekdays: Set<Int> = [2, 3, 4, 5, 6]

    var isValid: Bool { startMinutes != endMinutes && !weekdays.isEmpty }
    var spansMidnight: Bool { endMinutes < startMinutes }

    /// Si `date` tombe dans une plage, renvoie la fin de cette plage.
    func activeWindowEnd(at date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in [-1, 0] {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let window = window(startingOn: day, calendar: calendar) else { continue }
            if window.start <= date && date < window.end { return window.end }
        }
        return nil
    }

    /// Début de la prochaine plage strictement après `date`.
    func nextWindowStart(after date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let window = window(startingOn: day, calendar: calendar) else { continue }
            if window.start > date { return window.start }
        }
        return nil
    }

    private func window(startingOn day: Date, calendar: Calendar) -> (start: Date, end: Date)? {
        guard isValid, weekdays.contains(calendar.component(.weekday, from: day)) else { return nil }
        guard let start = calendar.date(bySettingHour: startMinutes / 60, minute: startMinutes % 60, second: 0, of: day),
              let endDay = spansMidnight ? calendar.date(byAdding: .day, value: 1, to: day) : day,
              let end = calendar.date(bySettingHour: endMinutes / 60, minute: endMinutes % 60, second: 0, of: endDay)
        else { return nil }
        return (start, end)
    }
}
