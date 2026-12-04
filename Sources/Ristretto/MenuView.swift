import SwiftUI

let frenchLocale = Locale(identifier: "fr_FR")

struct MenuView: View {
    @Bindable var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            StatusHeader(state: state)
            Divider()
            ManualSection(state: state)
            Divider()
            ScheduleSection(state: state)
            Divider()
            Footer(state: state)
        }
        .padding(16)
        .frame(width: 310)
        .environment(\.locale, frenchLocale)
    }
}

// MARK: - État

private struct StatusHeader: View {
    let state: AppState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: state.isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(state.isActive ? .white : .secondary)
                    .frame(width: 38, height: 38)
                    .background(state.isActive ? Color.brown : Color.secondary.opacity(0.15), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(state.isActive ? "Mac maintenu éveillé" : "Veille normale")
                        .font(.headline)
                    Text(subtitle(now: context.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 0)

                if state.isActive {
                    Button("Arrêter", role: .destructive) { state.stop() }
                        .controlSize(.regular)
                }
            }
        }
    }

    private func subtitle(now: Date) -> String {
        switch state.session {
        case .manual(nil):
            return "Manuel · illimité"
        case .manual(let until?):
            return "Manuel · \(remaining(until, now: now)) · jusqu'à \(time(until))"
        case .scheduled(let until):
            return "Plage horaire · jusqu'à \(time(until))"
        case .idle:
            if let suspended = state.scheduleSuspendedUntil {
                return "Plage suspendue jusqu'à \(time(suspended))"
            }
            if let next = state.schedule.nextWindowStart(after: now) {
                return "Prochaine plage \(relativeDay(next)) à \(time(next))"
            }
            return "caffeinate est arrêté"
        }
    }
}

// MARK: - Manuel

private struct ManualSection: View {
    @Bindable var state: AppState

    private let presets: [(label: String, minutes: Int?)] = [
        ("15 min", 15), ("30 min", 30), ("1 h", 60), ("2 h", 120), ("∞", nil),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Déclenchement manuel")

            HStack(spacing: 6) {
                ForEach(presets, id: \.label) { preset in
                    Button {
                        state.startManual(minutes: preset.minutes)
                    } label: {
                        Text(preset.label).frame(maxWidth: .infinity)
                    }
                    .help(preset.minutes == nil ? "Illimité, jusqu'à l'arrêt" : "Pendant \(preset.label)")
                }
            }

            HStack {
                Stepper(value: $state.customDurationMinutes, in: 15...1440, step: 15) {
                    Text(durationLabel(state.customDurationMinutes))
                        .monospacedDigit()
                }
                Spacer()
                Button("Lancer") { state.startManual(minutes: state.customDurationMinutes) }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
}

// MARK: - Plage horaire

private struct ScheduleSection: View {
    @Bindable var state: AppState

    private let days: [(weekday: Int, letter: String, name: String)] = [
        (2, "L", "Lundi"), (3, "M", "Mardi"), (4, "M", "Mercredi"), (5, "J", "Jeudi"),
        (6, "V", "Vendredi"), (7, "S", "Samedi"), (1, "D", "Dimanche"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $state.schedule.enabled) {
                SectionTitle("Plage horaire automatique")
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            if state.schedule.enabled {
                HStack(spacing: 8) {
                    Text("De")
                    DatePicker("Début", selection: timeBinding(\.startMinutes), displayedComponents: .hourAndMinute)
                        .labelsHidden()
                    Text("à")
                    DatePicker("Fin", selection: timeBinding(\.endMinutes), displayedComponents: .hourAndMinute)
                        .labelsHidden()
                    Spacer(minLength: 0)
                }

                HStack(spacing: 4) {
                    ForEach(days, id: \.weekday) { day in
                        dayButton(day)
                    }
                }

                if state.schedule.startMinutes == state.schedule.endMinutes {
                    Hint("Le début et la fin sont identiques.", warning: true)
                } else if state.schedule.weekdays.isEmpty {
                    Hint("Aucun jour sélectionné.", warning: true)
                } else if state.schedule.spansMidnight {
                    Hint("Se termine le lendemain.")
                }

                if state.scheduleSuspendedUntil != nil {
                    Button("Reprendre la plage en cours") { state.resumeSchedule() }
                        .controlSize(.small)
                }
            }
        }
    }

    private func dayButton(_ day: (weekday: Int, letter: String, name: String)) -> some View {
        let isOn = state.schedule.weekdays.contains(day.weekday)
        return Button {
            if isOn {
                state.schedule.weekdays.remove(day.weekday)
            } else {
                state.schedule.weekdays.insert(day.weekday)
            }
        } label: {
            Text(day.letter)
                .font(.system(size: 12, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 24)
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .background(isOn ? Color.brown : Color.secondary.opacity(0.15),
                            in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(day.name)
    }

    private func timeBinding(_ keyPath: WritableKeyPath<Schedule, Int>) -> Binding<Date> {
        Binding(
            get: {
                let minutes = state.schedule[keyPath: keyPath]
                return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                state.schedule[keyPath: keyPath] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }
}

// MARK: - Pied

private struct Footer: View {
    let state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Ouvrir à l'ouverture de session", isOn: Binding(
                get: { state.launchAtLogin },
                set: { state.setLaunchAtLogin($0) }
            ))
            .toggleStyle(.checkbox)

            if let message = state.loginItemMessage {
                HStack {
                    Hint(message, warning: true)
                    Button("Ouvrir") { state.openLoginItemsSettings() }
                        .controlSize(.small)
                }
            }
            if let error = state.errorMessage {
                Hint(error, warning: true)
            }

            HStack {
                Text("caffeinate -dimsu")
                    .font(.caption.monospaced())
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Quitter") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
    }
}

// MARK: - Petits composants & formatage

private struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
    }
}

private struct Hint: View {
    let text: String
    var warning = false
    init(_ text: String, warning: Bool = false) {
        self.text = text
        self.warning = warning
    }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(warning ? Color.orange : Color.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private func time(_ date: Date) -> String {
    date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(frenchLocale))
}

private func relativeDay(_ date: Date) -> String {
    let calendar = Calendar.current
    if calendar.isDateInToday(date) { return "aujourd'hui" }
    if calendar.isDateInTomorrow(date) { return "demain" }
    return date.formatted(Date.FormatStyle().weekday(.wide).locale(frenchLocale))
}

private func remaining(_ until: Date, now: Date) -> String {
    let seconds = max(0, Int(until.timeIntervalSince(now).rounded(.up)))
    let h = seconds / 3600, m = (seconds % 3600) / 60, s = seconds % 60
    return h > 0
        ? String(format: "%d:%02d:%02d restantes", h, m, s)
        : String(format: "%d:%02d restantes", m, s)
}

func durationLabel(_ minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    switch (h, m) {
    case (0, _): return "\(m) min"
    case (_, 0): return "\(h) h"
    default: return String(format: "%d h %02d", h, m)
    }
}
