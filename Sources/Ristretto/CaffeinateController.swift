import Foundation

/// Lance et arrête `/usr/bin/caffeinate -dimsu` en arrière-plan.
///
/// `-w <pid de l'app>` lie caffeinate à Ristretto : si l'app plante ou est
/// tuée, caffeinate s'arrête de lui-même et le Mac peut à nouveau dormir.
final class CaffeinateController {
    private var process: Process?

    var isRunning: Bool { process?.isRunning == true }

    func start() throws {
        guard !isRunning else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = ["-dimsu", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        process = p
    }

    func stop() {
        guard let p = process else { return }
        if p.isRunning { p.terminate() }
        process = nil
    }
}
