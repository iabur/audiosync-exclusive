// The direct pass: while macOS plays to the SoloSync virtual device, the
// sound that device swallows and the session doesn't send to the speakers
// (apps left out of the source, apps on a call) plays straight to a local
// output, with no delay. Without it those apps would be silent.
//
// One process tap of the left-out processes and one private aggregate device
// holding that tap and the output device; Core Audio keeps the two in step
// (drift compensation), and the IOProc copies the tap's two channels to the
// device's first two. Everything here runs on the main thread except the
// IOProc, which neither allocates nor logs.

import CoreAudio
import Foundation

final class DirectPass {
    /// The SoloSync virtual device's UID: the pass runs only while macOS plays to it.
    static let virtualDeviceUID = "SoloSync_UID"

    /// What the running pass plays, and to where.
    struct Plan: Equatable {
        let deviceUID: String
        let processes: [AudioObjectID]
        let excluding: Bool
    }

    private struct Objects {
        let tap: AudioObjectID
        let aggregate: AudioObjectID
        let proc: AudioDeviceIOProcID
        let uuid: UUID
    }

    private(set) var plan: Plan?
    private var objects: Objects?
    /// The gain the IOProc applies: the Mac's volume on the SoloSync device,
    /// so the menu bar's Sound slider turns the direct sound up and down.
    /// One aligned Float the IOProc reads; a torn read is harmless.
    private static let gain: UnsafeMutablePointer<Float> = {
        let p = UnsafeMutablePointer<Float>.allocate(capacity: 1)
        p.initialize(to: 1)
        return p
    }()

    /// Sets the gain from the SoloSync device's volume and mute.
    static func followVolume(of deviceUID: String) {
        guard let device = device(uid: deviceUID) else { return }
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar,
                                                 mScope: kAudioObjectPropertyScopeOutput,
                                                 mElement: kAudioObjectPropertyElementMain)
        var volume: Float32 = 1
        var size = UInt32(MemoryLayout<Float32>.size)
        if AudioObjectGetPropertyData(device, &address, 0, nil, &size, &volume) != noErr { volume = 1 }
        address.mSelector = kAudioDevicePropertyMute
        var muted: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        if AudioObjectGetPropertyData(device, &address, 0, nil, &size, &muted) != noErr { muted = 0 }
        // The slider is a loudness scale: square it, as macOS's own curve roughly does.
        let level = max(0, min(1, volume))
        gain.pointee = muted != 0 ? 0 : level * level
    }

    deinit { stop() }

    /// Runs the pass for `plan`, or stops it for nil. A plan that only
    /// changes the processes changes the tap in place.
    func apply(_ next: Plan?) {
        guard next != plan else { return }
        guard let next else { stop(); return }
        // Always built afresh: a tap changed in place after Core Audio's
        // restart can go on playing what it no longer should, twice over.
        stop()
        do {
            objects = try Self.open(next)
            plan = next
            DebugTrace.log("[AudioSync] direct pass: \(next.excluding ? "everything but" : "only") "
                           + "\(next.processes.count) process(es) to \(next.deviceUID)")
        } catch {
            DebugTrace.log("[AudioSync] direct pass: can't start on \(next.deviceUID): \(error)")
            plan = nil
        }
    }

    /// Drops the objects without touching Core Audio, after its restart destroyed them.
    func forget() {
        objects = nil
        plan = nil
    }

    func stop() {
        guard let objects else { plan = nil; return }
        AudioDeviceStop(objects.aggregate, objects.proc)
        AudioDeviceDestroyIOProcID(objects.aggregate, objects.proc)
        AudioHardwareDestroyAggregateDevice(objects.aggregate)
        AudioHardwareDestroyProcessTap(objects.tap)
        self.objects = nil
        plan = nil
        DebugTrace.log("[AudioSync] direct pass: stopped")
    }

    // MARK: - Building

    struct Failure: Error, CustomStringConvertible {
        let step: String, status: OSStatus
        var description: String { "\(step) failed (\(status))" }
    }

    private static func describe(_ plan: Plan) -> CATapDescription {
        let setup = plan.excluding
            ? CATapDescription(stereoGlobalTapButExcludeProcesses: plan.processes)
            : CATapDescription(stereoMixdownOfProcesses: plan.processes)
        setup.name = "SoloSync Direct"
        setup.isPrivate = true
        // Never muted: what it taps plays to the virtual device, which is silent anyway.
        setup.muteBehavior = .unmuted
        return setup
    }

    private static func open(_ plan: Plan) throws -> Objects {
        guard let device = Self.device(uid: plan.deviceUID) else {
            throw Failure(step: "finding the device", status: kAudioHardwareBadDeviceError)
        }
        // The device's own inputs come first in the aggregate; the tap's channels follow them.
        let inputOffset = channelCount(of: device, scope: kAudioObjectPropertyScopeInput)
        let setup = describe(plan)
        setup.uuid = UUID()
        var tap = AudioObjectID(kAudioObjectUnknown)
        var status = AudioHardwareCreateProcessTap(setup, &tap)
        guard status == noErr, tap != kAudioObjectUnknown else { throw Failure(step: "the tap", status: status) }
        let tapUID = Self.tapUID(tap) ?? setup.uuid.uuidString
        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "SoloSync Direct",
            kAudioAggregateDeviceUIDKey: "\(Bundle.main.bundleIdentifier ?? "AudioSync").direct.\(UUID().uuidString)",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceMainSubDeviceKey: plan.deviceUID,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: plan.deviceUID]],
            kAudioAggregateDeviceTapListKey: [
                [kAudioSubTapUIDKey: tapUID, kAudioSubTapDriftCompensationKey: true] as [String: Any]
            ],
        ]
        var aggregate = AudioObjectID(kAudioObjectUnknown)
        status = AudioHardwareCreateAggregateDevice(settings as CFDictionary, &aggregate)
        guard status == noErr, aggregate != kAudioObjectUnknown else {
            AudioHardwareDestroyProcessTap(tap)
            throw Failure(step: "the aggregate device", status: status)
        }
        var proc: AudioDeviceIOProcID?
        status = AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, nil) { _, input, _, output, _ in
            DirectPass.copy(input, to: output, inputOffset: inputOffset)
        }
        guard status == noErr, let proc else {
            AudioHardwareDestroyAggregateDevice(aggregate)
            AudioHardwareDestroyProcessTap(tap)
            throw Failure(step: "the IOProc", status: status)
        }
        status = AudioDeviceStart(aggregate, proc)
        guard status == noErr else {
            AudioDeviceDestroyIOProcID(aggregate, proc)
            AudioHardwareDestroyAggregateDevice(aggregate)
            AudioHardwareDestroyProcessTap(tap)
            throw Failure(step: "starting", status: status)
        }
        return Objects(tap: tap, aggregate: aggregate, proc: proc, uuid: setup.uuid)
    }

    private static func tapUID(_ tap: AudioObjectID) -> String? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyUID,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }

    /// The device with this UID, if one is present.
    static func device(uid: String) -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var qualifier = uid as CFString
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = withUnsafeMutablePointer(to: &qualifier) {
            AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address,
                                       UInt32(MemoryLayout<CFString>.size), $0, &size, &device)
        }
        guard status == noErr, device != kAudioObjectUnknown else { return nil }
        return device
    }

    /// The channels a device has in `scope`, over all its streams.
    static func channelCount(of device: AudioObjectID, scope: AudioObjectPropertyScope) -> Int {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreamConfiguration,
                                                 mScope: scope, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, raw) == noErr else { return 0 }
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    // MARK: - IO thread

    /// Channel `n` of a buffer list of Float32 samples: its first sample,
    /// the step between samples and the frame count.
    private static func channel(_ list: UnsafeMutableAudioBufferListPointer,
                                _ n: Int) -> (UnsafeMutablePointer<Float>, Int, Int)? {
        var base = 0
        for buffer in list {
            let count = Int(buffer.mNumberChannels)
            if n < base + count {
                guard let data = buffer.mData, count > 0 else { return nil }
                let frames = Int(buffer.mDataByteSize) / (MemoryLayout<Float>.size * count)
                return (data.assumingMemoryBound(to: Float.self) + (n - base), count, frames)
            }
            base += count
        }
        return nil
    }

    /// Clears the output, then copies the tap's left and right into the
    /// device's first two channels (mono to both).
    private static func copyChannel(_ source: (UnsafeMutablePointer<Float>, Int, Int),
                                    into target: (UnsafeMutablePointer<Float>, Int, Int)?) {
        guard let target else { return }
        let frames = min(target.2, source.2)
        let level = gain.pointee
        var i = 0
        while i < frames {
            target.0[i * target.1] = source.0[i * source.1] * level
            i += 1
        }
    }

    static func copy(_ input: UnsafePointer<AudioBufferList>,
                     to output: UnsafeMutablePointer<AudioBufferList>, inputOffset: Int) {
        let outs = UnsafeMutableAudioBufferListPointer(output)
        for buffer in outs {
            if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
        }
        let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        guard let left = channel(ins, inputOffset) else { return }
        let right = channel(ins, inputOffset + 1) ?? left
        copyChannel(left, into: channel(outs, 0))
        copyChannel(right, into: channel(outs, 1))
    }
}
