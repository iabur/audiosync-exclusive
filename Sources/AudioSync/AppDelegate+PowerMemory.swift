// SoloSync: the power switch remembers itself.
//
// Whatever the user left the switch at when SoloSync quit (or the Mac shut
// down) is what it is at the next launch: on starts streaming once a speaker
// is ready, off stays off. Only the user's own clicks on the switch change it.

import AppKit

enum PowerMemory {
    static let key = "streamingWanted"

    /// nil until the user has used the switch once.
    static func load() -> Bool? { UserDefaults.standard.object(forKey: key) as? Bool }
    static func save(_ on: Bool) { UserDefaults.standard.set(on, forKey: key) }
}

extension AppDelegate {
    func restorePowerAtLaunch() {
        switch PowerMemory.load() {
        case false?:
            userStopped = true
            DebugTrace.log("[AudioSync] power: off at quit, stays off")
        case true?:
            powerRestorePending = true
            DebugTrace.log("[AudioSync] power: on at quit, starts once a speaker is ready")
        case nil:
            break
        }
    }

    /// Starts streaming for a switch that was on at quit, once it can: a
    /// speaker is ready and, for an app source, one of its apps is open. No
    /// timed retries: a speaker appearing (the device list, AirPlay
    /// discovery) or a source app opening (`sourceAppLaunched`) calls this
    /// again. It stays pending until streaming runs or the user switches off.
    func resumePowerIfPending() {
        guard powerRestorePending else { return }
        if engine.isRunning || userStopped {
            powerRestorePending = false
            return
        }
        guard !engine.isStarting, pauseState == nil else { return }
        let hasSpeaker = StreamingPolicy.hasSpeaker(enabledAirPlay: playableAirPlay.union(castSwitchedOn),
                                                    enabledLocal: enabledLocal)
        guard hasSpeaker else { return }
        let apps = audioSource.capturedApps
        if !apps.isEmpty {
            let open = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
            guard apps.contains(where: open.contains) else {
                DebugTrace.log("[AudioSync] power: waiting for \(apps.joined(separator: ", ")) to open")
                return
            }
        }
        autoStartFailed = false
        DebugTrace.log("[AudioSync] power: starting, as it was on at quit")
        startEngine(origin: .automatic)
    }

    /// An app opened: if it is one of the source's apps, a pending switch starts.
    func sourceAppLaunched(_ bundleID: String?) {
        guard powerRestorePending, let bundleID, audioSource.capturedApps.contains(bundleID) else { return }
        DebugTrace.log("[AudioSync] power: \(bundleID) opened")
        // A moment for the app to finish opening.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.resumePowerIfPending() }
    }
}
