import AppKit
import Foundation
import Observation
import ServiceManagement

enum Session: Equatable {
    case idle
    /// Déclenchement manuel ; `until == nil` signifie illimité.
    case manual(until: Date?)
    case scheduled(until: Date)
}

@MainActor
@Observable
final class AppState {
    private(set) var session: Session = .idle
    /// Si l'utilisateur arrête pendant une plage, on ne la relance pas avant sa fin.
    private(set) var scheduleSuspendedUntil: Date?
    private(set) var errorMessage: String?
    private(set) var launchAtLogin = false
    private(set) var loginItemMessage: String?

    var schedule: Schedule {
        didSet {
            guard schedule != oldValue else { return }
            scheduleSuspendedUntil = nil
            if let data = try? JSONEncoder().encode(schedule) {
                UserDefaults.standard.set(data, forKey: Keys.schedule)
            }
            evaluate()
        }
    }

    var customDurationMinutes: Int {
        didSet { UserDefaults.standard.set(customDurationMinutes, forKey: Keys.customDuration) }
    }

    var isActive: Bool { session != .idle }

    @ObservationIgnored private let caffeinate = CaffeinateController()
    @ObservationIgnored private var timer: Timer?

    private enum Keys {
        static let schedule = "schedule"
        static let customDuration = "customDurationMinutes"
    }

    init() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Keys.schedule),
           let saved = try? JSONDecoder().decode(Schedule.self, from: data) {
            schedule = saved
        } else {
            schedule = Schedule()
        }
        let savedDuration = defaults.integer(forKey: Keys.customDuration)
        customDurationMinutes = savedDuration > 0 ? savedDuration : 90

        refreshLaunchAtLogin()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluate() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluate() }
        }

        evaluate()
    }

    // MARK: - Actions

    /// `minutes == nil` → illimité.
    func startManual(minutes: Int?) {
        let until = minutes.map { Date().addingTimeInterval(TimeInterval($0 * 60)) }
        session = .manual(until: until)
        sync()
    }

    func stop() {
        if let end = schedule.activeWindowEnd(at: Date()) {
            scheduleSuspendedUntil = end
        }
        session = .idle
        sync()
    }

    func resumeSchedule() {
        scheduleSuspendedUntil = nil
        evaluate()
    }

    func shutdown() {
        timer?.invalidate()
        caffeinate.stop()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginItemMessage = "Impossible de modifier l'ouverture au démarrage : \(error.localizedDescription)"
        }
        refreshLaunchAtLogin()
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    // MARK: - Logique

    /// Appelée chaque seconde : fait expirer les sessions et applique la plage horaire.
    func evaluate() {
        let now = Date()

        if let suspended = scheduleSuspendedUntil, suspended <= now {
            scheduleSuspendedUntil = nil
        }

        switch session {
        case .manual(let until?) where until <= now:
            session = .idle
        case .scheduled(let currentEnd):
            if let end = schedule.activeWindowEnd(at: now) {
                if end != currentEnd { session = .scheduled(until: end) }
            } else {
                session = .idle
            }
        default:
            break
        }

        if session == .idle, scheduleSuspendedUntil == nil,
           let end = schedule.activeWindowEnd(at: now) {
            session = .scheduled(until: end)
        }

        sync()
    }

    /// Aligne le processus caffeinate sur l'état voulu (et le relance s'il a été tué).
    private func sync() {
        var newError: String?
        if isActive {
            do {
                try caffeinate.start()
            } catch {
                newError = "Impossible de lancer caffeinate : \(error.localizedDescription)"
            }
        } else {
            caffeinate.stop()
        }
        if newError != errorMessage { errorMessage = newError }
    }

    private func refreshLaunchAtLogin() {
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled
        if status == .requiresApproval {
            loginItemMessage = "À autoriser dans Réglages Système › Ouverture."
        } else if status == .enabled || status == .notRegistered {
            loginItemMessage = nil
        }
    }
}
