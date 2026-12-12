// SoloSync: while macOS plays to the SoloSync virtual device, what the
// session doesn't send to the speakers plays straight to a local output
// (`DirectPass`): apps left out of the source, and apps on a call, which the
// whole-system source leaves out so they never echo through a speaker.

import AppKit
import CoreAudio

extension AppDelegate {
    /// Looks once a second; a change of device or source shows within that.
    func startDirectPass() {
        directPassTimer?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.updateDirectPass() }
        RunLoop.main.add(timer, forMode: .common)
        directPassTimer = timer
        updateDirectPass()
    }

    func updateDirectPass() {
        let devices = AudioDevices()
        guard devices.defaultOutputDevice()?.uid == DirectPass.virtualDeviceUID,
              let target = directPassTarget(devices) else {
            directPass.apply(nil)
            return
        }
        let left: (processes: [AudioObjectID], excluding: Bool)
        if let uncovered = engine.uncovered {
            left = uncovered
        } else if let own = AudioProcesses.processObject(for: getpid()) {
            left = ([own], true)   // nothing captured: everything plays directly
        } else {
            directPass.apply(nil)
            return
        }
        guard left.excluding || !left.processes.isEmpty else {
            directPass.apply(nil)
            return
        }
        DirectPass.followVolume(of: DirectPass.virtualDeviceUID)
        directPass.apply(.init(deviceUID: target, processes: left.processes, excluding: left.excluding))
    }

    /// The local output the direct pass plays to: the highest local speaker
    /// in the priority list, else a local speaker that is on, else the
    /// built-in output. Only real devices without inputs: opening a
    /// headset's microphone would switch it to call quality.
    private func directPassTarget(_ devices: AudioDevices) -> String? {
        let outputs = devices.allOutputDevices().filter {
            $0.uid != DirectPass.virtualDeviceUID && !AudioDevices.isVirtual(transport: $0.transport)
                && DirectPass.channelCount(of: $0.id, scope: kAudioObjectPropertyScopeInput) == 0
        }
        let present = Set(outputs.map(\.uid))
        let ranked = speakerPriority.compactMap { SpeakerKey.parseAny($0) }.filter { $0.kind == .local }.map(\.id)
            + enabledLocal.sorted()
        if let pick = ranked.first(where: present.contains) { return pick }
        return outputs.first { $0.transport == kAudioDeviceTransportTypeBuiltIn }?.uid ?? outputs.first?.uid
    }

    /// Priority's pick moves macOS's output too: an AirPlay or Cast speaker
    /// plays through the SoloSync virtual device, whose reported latency lets
    /// video wait for the sound; a local speaker becomes the output itself.
    /// Left alone while a pause speaker holds the output.
    func followPriorityWithOutput(_ top: String) {
        guard pauseState == nil, let (id, kind) = SpeakerKey.parseAny(top) else { return }
        let uid = kind == .local ? id : DirectPass.virtualDeviceUID
        guard devices.defaultOutputDevice()?.uid != uid else { return }
        let moved = PauseSpeakers.setDefaultOutput(uid: uid, devices: devices)
        DebugTrace.log("[AudioSync] priority: macOS output \(moved ? "moved to" : "couldn't move to") \(uid)")
        updateDirectPass()
    }

    /// After Core Audio's restart every object the pass held is gone.
    func restartDirectPass() {
        directPass.forget()
        updateDirectPass()
    }
}
