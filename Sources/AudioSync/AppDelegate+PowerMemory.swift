// SoloSync: the power switch remembers itself.
//
// Whatever the user left the switch at when SoloSync quit (or the Mac shut
// down) is what it is at the next launch: on starts streaming once a speaker
// is ready, off stays off. Only the user's own clicks on the switch change it.

import Foundation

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

    /// Starts streaming for a switch that was on at quit. While the Mac is
    /// still starting up a start can fail; it is tried again for about two
    /// minutes (on the 30 s safety net and 10 s after a failure).
    func resumePowerIfPending() {
        guard powerRestorePending else { return }
        if engine.isRunning || userStopped || powerRestoreTries >= 12 {
            powerRestorePending = false
            return
        }
        guard !engine.isStarting, pauseState == nil else { return }
        let hasSpeaker = StreamingPolicy.hasSpeaker(enabledAirPlay: playableAirPlay.union(castSwitchedOn),
                                                    enabledLocal: enabledLocal)
        guard hasSpeaker else { return }
        powerRestoreTries += 1
        autoStartFailed = false
        DebugTrace.log("[AudioSync] power: starting, as it was on at quit (try \(powerRestoreTries))")
        startEngine(origin: .automatic)
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.powerRestorePending else { return }
            if self.engine.isRunning { self.powerRestorePending = false } else { self.resumePowerIfPending() }
        }
    }
}
