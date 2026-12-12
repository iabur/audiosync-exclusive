// SoloSync: while macOS plays to the SoloSync virtual device, what the
// session doesn't send to the speakers plays straight to a local output
// (`DirectPass`): apps left out of the source, and apps on a call, which the
// whole-system source leaves out so they never echo through a speaker.

import AppKit
import CoreAudio

extension AppDelegate {
    /// Event-driven: Core Audio tells when the default output, the device
    /// list, the audio processes or the SoloSync device's volume change, and
    /// the app's own state changes come through `pushModel`. Nothing polls.
    func startDirectPass() {
        stopDirectPassListeners()
        let system = AudioObjectID(kAudioObjectSystemObject)
        listenDirectPass(system, kAudioHardwarePropertyDefaultOutputDevice) { [weak self] in
            DebugTrace.log("[AudioSync] direct pass: the default output changed")
            self?.scheduleDirectPassUpdate()
        }
        listenDirectPass(system, kAudioHardwarePropertyDevices) { [weak self] in
            self?.listenVirtualDeviceVolume()   // the device may have a new object ID
            self?.scheduleDirectPassUpdate()
        }
        listenDirectPass(system, kAudioHardwarePropertyProcessObjectList) { [weak self] in
            // The capture follows new processes first; look once it has.
            self?.scheduleDirectPassUpdate(after: 0.3)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self?.updateDirectPass() }
        }
        listenVirtualDeviceVolume()
        updateDirectPass()
    }

    /// Volume and mute of the SoloSync device: the Mac's main Sound slider.
    private func listenVirtualDeviceVolume() {
        directPassVolumeListeners.forEach(Self.removeListener)
        directPassVolumeListeners = []
        guard let device = DirectPass.device(uid: DirectPass.virtualDeviceUID) else { return }
        for selector in [kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyMute] {
            if let entry = Self.addListener(device, selector, scope: kAudioObjectPropertyScopeOutput, {
                DirectPass.followVolume(of: DirectPass.virtualDeviceUID)
            }) { directPassVolumeListeners.append(entry) }
        }
        DirectPass.followVolume(of: DirectPass.virtualDeviceUID)
    }

    private func listenDirectPass(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector,
                                  _ handler: @escaping () -> Void) {
        if let entry = Self.addListener(object, selector, scope: kAudioObjectPropertyScopeGlobal, handler) {
            directPassListeners.append(entry)
        }
    }

    func stopDirectPassListeners() {
        (directPassListeners + directPassVolumeListeners).forEach(Self.removeListener)
        directPassListeners = []
        directPassVolumeListeners = []
    }

    typealias HALListener = (object: AudioObjectID, address: AudioObjectPropertyAddress,
                             block: AudioObjectPropertyListenerBlock)

    private static func addListener(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector,
                                     scope: AudioObjectPropertyScope,
                                     _ handler: @escaping () -> Void) -> HALListener? {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: scope,
                                                 mElement: kAudioObjectPropertyElementMain)
        let block: AudioObjectPropertyListenerBlock = { _, _ in handler() }
        let status = AudioObjectAddPropertyListenerBlock(object, &address, DispatchQueue.main, block)
        guard status == noErr else {
            DebugTrace.log("[AudioSync] direct pass: listener \(selector) not added (\(status))")
            return nil
        }
        return (object, address, block)
    }

    private static func removeListener(_ entry: HALListener) {
        var address = entry.address
        AudioObjectRemovePropertyListenerBlock(entry.object, &address, DispatchQueue.main, entry.block)
    }

    /// Coalesces a burst of events into one look, after the last of them.
    func scheduleDirectPassUpdate(after delay: TimeInterval = 0.25) {
        directPassUpdateToken &+= 1
        let token = directPassUpdateToken
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, token == self.directPassUpdateToken else { return }
            self.updateDirectPass()
        }
    }

    func updateDirectPass() {
        // The senders read their core less often while nothing streams.
        let idle = !engine.isRunning
        nativeAirPlay?.setIdle(idle)
        castSender?.setIdle(idle)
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

    /// After Core Audio's restart every object the pass held is gone, its
    /// listeners included.
    func restartDirectPass() {
        directPass.forget()
        directPassListeners = []
        directPassVolumeListeners = []
        startDirectPass()
    }
}
