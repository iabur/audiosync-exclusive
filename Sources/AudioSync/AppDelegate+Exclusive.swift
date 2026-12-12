// Local change: "Turn Others Off When Connected".
//
// A local speaker marked exclusive (for example AirPods) switches every other
// speaker off when it connects, and switches them back on when it leaves.

import Foundation

/// The speakers an exclusive speaker switched off, to switch back on later.
struct ExclusiveRestore {
    let uid: String
    let airplay: Set<String>
    let local: Set<String>
}

enum ExclusiveSpeakers {
    static let key = "exclusiveSpeakers"

    static func load() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func save(_ keys: Set<String>) {
        UserDefaults.standard.set(keys.sorted(), forKey: key)
    }
}

extension AppDelegate {
    func isExclusive(_ key: String) -> Bool { exclusiveSpeakers.contains(key) }

    func setExclusive(_ key: String, _ on: Bool) {
        if on {
            exclusiveSpeakers.insert(key)
            autoConnect.insert(key)   // it must switch itself on when it connects
        } else {
            exclusiveSpeakers.remove(key)
        }
        ExclusiveSpeakers.save(exclusiveSpeakers)
        pushModel()
    }

    /// Called from `reconcileLocal` with the UIDs of every output macOS lists
    /// now, before the local outputs are synced.
    func handleExclusiveLocal(present: Set<String>) {
        let exclusiveLocal = Set(exclusiveSpeakers.compactMap { key -> String? in
            guard let (id, kind) = SpeakerKey.parseAny(key), kind == .local else { return nil }
            return id
        })
        let nowPresent = exclusiveLocal.intersection(present)
        let arrived = nowPresent.subtracting(exclusivePresent)
        let left = exclusivePresent.subtracting(nowPresent)
        exclusivePresent = nowPresent

        if let restore = exclusiveRestore, left.contains(restore.uid) {
            DebugTrace.log("[AudioSync] exclusive \(restore.uid) left: restoring \(restore.airplay) \(restore.local)")
            enabledLocal.remove(restore.uid)
            enabledAirPlay.formUnion(restore.airplay)
            enabledLocal.formUnion(restore.local)
            exclusiveRestore = nil
            applyExclusiveChange()
        } else if exclusiveRestore == nil, let uid = arrived.sorted().first {
            let offAirPlay = enabledAirPlay
            let offLocal = enabledLocal.subtracting([uid])
            DebugTrace.log("[AudioSync] exclusive \(uid) arrived: switching off \(offAirPlay) \(offLocal)")
            exclusiveRestore = ExclusiveRestore(uid: uid, airplay: offAirPlay, local: offLocal)
            enabledAirPlay.subtract(offAirPlay)
            enabledLocal.subtract(offLocal)
            enabledLocal.insert(uid)
            applyExclusiveChange()
        }
    }

    private func applyExclusiveChange() {
        if engine.isRunning {
            applyAirPlaySelection()
        } else {
            let hasSpeaker = StreamingPolicy.hasSpeaker(enabledAirPlay: playableAirPlay.union(castSwitchedOn),
                                                        enabledLocal: enabledLocal)
            if StreamingPolicy.autoConnectStarts(hasSpeaker: hasSpeaker, streaming: false,
                                                 userStopped: userStopped, autoStartFailed: autoStartFailed) {
                startEngine(origin: .automatic)
            }
        }
    }
}
