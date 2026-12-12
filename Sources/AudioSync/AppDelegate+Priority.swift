// SoloSync: Speaker Priority.
//
// The user puts speakers in an order (first, second, third…). While Play by
// Priority is on, SoloSync plays only on the highest speaker in that order
// that is available now: AirPods first, then the external speaker, then the
// HomePod, for example. When the speakers that are available change (one
// connects, leaves, or shows up on the network), SoloSync picks again.
// Between those changes the user's own clicks stand. Speakers outside the
// list are left alone.

import Foundation

enum SpeakerPriority {
    static let listKey = "speakerPriority"
    static let onKey = "speakerPriorityOn"

    static func loadList() -> [String] { UserDefaults.standard.stringArray(forKey: listKey) ?? [] }
    static func saveList(_ keys: [String]) { UserDefaults.standard.set(keys, forKey: listKey) }
    static func loadOn() -> Bool { UserDefaults.standard.bool(forKey: onKey) }
    static let namesKey = "speakerPriorityNames"
    static func loadNames() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: namesKey) as? [String: String] ?? [:]
    }
    static func saveOn(_ on: Bool) { UserDefaults.standard.set(on, forKey: onKey) }

    /// The first key in `order` that is available.
    static func top(order: [String], available: (String) -> Bool) -> String? {
        order.first(where: available)
    }
}

extension AppDelegate {
    var priorityActive: Bool { speakerPriorityOn && !speakerPriority.isEmpty }

    func setSpeakerPriority(_ keys: [String]) {
        var seen = Set<String>()
        speakerPriority = keys.filter { seen.insert($0).inserted }
        SpeakerPriority.saveList(speakerPriority)
        priorityLastAvailable = nil   // pick again with the new order
        applyPriority()
        pushModel()
    }

    func setSpeakerPriorityOn(_ on: Bool) {
        speakerPriorityOn = on
        SpeakerPriority.saveOn(on)
        priorityLastAvailable = nil
        applyPriority()
        pushModel()
    }

    /// Keeps the names of the listed speakers, so a speaker that is away
    /// (AirPods in their case) still shows by name in the Priority section.
    func rememberPriorityNames(_ rows: [AppModel.Speaker]) {
        var names = priorityNames.filter { speakerPriority.contains($0.key) }
        for row in rows where speakerPriority.contains(row.key) { names[row.key] = row.name }
        guard names != priorityNames else { return }
        priorityNames = names
        UserDefaults.standard.set(names, forKey: SpeakerPriority.namesKey)
    }

    /// Whether a speaker in the list can play now: a local output macOS lists,
    /// or an AirPlay speaker the sender sees on the network.
    func priorityAvailable(_ key: String) -> Bool {
        guard let (id, kind) = SpeakerKey.parseAny(key) else { return false }
        switch kind {
        case .local: return localPresent.contains(id)
        case .airplay: return airplayOrder.contains(id)
        case .cast: return false
        }
    }

    /// Picks the speaker to play when the available speakers in the list
    /// changed since the last pick; otherwise leaves the switches as they are.
    func applyPriority() {
        guard priorityActive else { priorityLastAvailable = nil; return }
        let available = speakerPriority.filter(priorityAvailable)
        guard available != priorityLastAvailable else { return }
        priorityLastAvailable = available
        guard let top = available.first else {
            DebugTrace.log("[AudioSync] priority: none of \(speakerPriority) is available")
            return
        }
        DebugTrace.log("[AudioSync] priority: playing \(top), available \(available)")
        var changed = false
        for key in speakerPriority {
            guard let (id, kind) = SpeakerKey.parseAny(key) else { continue }
            let on = key == top
            switch kind {
            case .local:
                if on ? enabledLocal.insert(id).inserted : enabledLocal.remove(id) != nil { changed = true }
            case .airplay:
                if on, refusedByHomeTheater(id, origin: .automatic) { continue }
                if on ? enabledAirPlay.insert(id).inserted : enabledAirPlay.remove(id) != nil { changed = true }
            case .cast:
                continue
            }
        }
        guard changed else { return }
        if engine.isRunning {
            applyAirPlaySelection()
            syncLocalOutputs(origin: .automatic)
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
