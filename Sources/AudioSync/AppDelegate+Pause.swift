// SoloSync: "Pause SoloSync When Connected".
//
// For headphones such as AirPods that also switch between an iPhone and the
// Mac. While SoloSync streams, it keeps the AirPods busy and points macOS's
// sound elsewhere, so Apple's automatic switching stops working. With this
// option on, SoloSync steps aside while the AirPods are connected: streaming
// stops, every app plays straight to the AirPods as macOS normally does, and
// the AirPods are free to move to the iPhone and back. When the AirPods leave
// (back in the case), macOS's output goes back to what it was and SoloSync
// streams again.

import CoreAudio
import Foundation

/// What SoloSync was doing when a pause speaker connected.
struct PauseState {
    let uid: String
    /// The user had switched streaming off before: keep it off afterwards.
    let wasUserStopped: Bool
    /// macOS's output before it moved to the headphones.
    let previousOutput: String?
}

enum PauseSpeakers {
    static let key = "pauseSpeakers"

    static func load() -> Set<String> { Set(UserDefaults.standard.stringArray(forKey: key) ?? []) }
    static func save(_ keys: Set<String>) { UserDefaults.standard.set(keys.sorted(), forKey: key) }

    /// Makes `uid` macOS's default output; false when it isn't listed or macOS refuses.
    static func setDefaultOutput(uid: String, devices: AudioDevices) -> Bool {
        guard let device = devices.allOutputDevices().first(where: { $0.uid == uid }) else { return false }
        var id = device.id
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        let status = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil,
                                                UInt32(MemoryLayout<AudioDeviceID>.size), &id)
        return status == noErr
    }
}

extension AppDelegate {
    func isPauseSpeaker(_ key: String) -> Bool { pauseSpeakers.contains(key) }

    func setPauseSpeaker(_ key: String, _ on: Bool) {
        if on { pauseSpeakers.insert(key) } else { pauseSpeakers.remove(key) }
        PauseSpeakers.save(pauseSpeakers)
        pausePresent = []   // look again at the next device list
        pushModel()
        reconcileLocal()
    }

    /// From `reconcileLocal`, with the outputs macOS lists now. Pauses when a
    /// pause speaker connects and resumes when the one that paused leaves.
    func handlePauseSpeakers(present: Set<String>) {
        let uids = Set(pauseSpeakers.compactMap { key -> String? in
            guard let (id, kind) = SpeakerKey.parseAny(key), kind == .local else { return nil }
            return id
        })
        let nowPresent = uids.intersection(present)
        let arrived = nowPresent.subtracting(pausePresent)
        let left = pausePresent.subtracting(nowPresent)
        pausePresent = nowPresent

        if let state = pauseState, left.contains(state.uid) {
            resumeAfterPause(state)
        } else if pauseState == nil, let uid = arrived.sorted().first {
            pauseFor(uid)
        }
    }

    private func pauseFor(_ uid: String) {
        let previous = devices.defaultOutputDevice()?.uid
        pauseState = PauseState(uid: uid, wasUserStopped: userStopped,
                                previousOutput: previous == uid ? nil : previous)
        DebugTrace.log("[AudioSync] pause: \(uid) connected, SoloSync steps aside (output was \(previous ?? "none"))")
        // Like the power switch: nothing starts streaming on its own until it resumes.
        userStopped = true
        if engine.isRunning || engine.isStarting {
            stopEngine(.powerSwitch, detail: "a pause speaker connected")
        }
        // Let macOS play to the headphones itself, as it does without SoloSync.
        if !PauseSpeakers.setDefaultOutput(uid: uid, devices: devices) {
            DebugTrace.log("[AudioSync] pause: couldn't make \(uid) the default output")
        }
        pushModel()
    }

    private func resumeAfterPause(_ state: PauseState) {
        pauseState = nil
        userStopped = state.wasUserStopped
        DebugTrace.log("[AudioSync] pause: \(state.uid) left, SoloSync streams again (output back to \(state.previousOutput ?? "macOS's choice"))")
        if let previous = state.previousOutput {
            _ = PauseSpeakers.setDefaultOutput(uid: previous, devices: devices)
        }
        // After this device list is handled (auto-connect, priority), start
        // streaming to whatever is switched on.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.pauseState == nil, !self.userStopped,
                  !self.engine.isRunning, !self.engine.isStarting else { return }
            let hasSpeaker = StreamingPolicy.hasSpeaker(enabledAirPlay: self.playableAirPlay.union(self.castSwitchedOn),
                                                        enabledLocal: self.enabledLocal)
            if hasSpeaker { self.startEngine(origin: .automatic) }
            self.pushModel()
        }
    }
}
