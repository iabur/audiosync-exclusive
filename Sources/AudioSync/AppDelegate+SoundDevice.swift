// SoloSync: the app carries its virtual sound device (Resources/SoloSync.driver,
// built from driver/) and offers to install it, so one app sets everything up.
// macOS asks for the password in its own dialog; SoloSync never sees it.

import AppKit

enum SoundDevice {
    static let installedPath = "/Library/Audio/Plug-Ins/HAL/SoloSync.driver"
    /// Set when the user chose Don't Ask Again, to the revision they declined.
    static let declinedKey = "soundDeviceDeclinedRevision"

    static var bundledURL: URL? { Bundle.main.url(forResource: "SoloSync", withExtension: "driver") }

    /// The `SoloSyncDeviceRevision` in a device bundle's Info.plist; 0 when it has none.
    static func revision(at url: URL) -> Int {
        let plist = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist"))
        return plist?["SoloSyncDeviceRevision"] as? Int ?? 0
    }

    /// The bundled device's revision when it is newer than the installed one; nil otherwise.
    static func pendingRevision() -> Int? {
        guard let bundled = bundledURL else { return nil }
        let want = revision(at: bundled)
        let have = revision(at: URL(fileURLWithPath: installedPath))
        return want > have ? want : nil
    }

    /// Copies the device into place as root and restarts Core Audio, through
    /// macOS's own password dialog. Calls `done` on the main queue with nil
    /// on success, else what went wrong.
    static func install(from source: URL, done: @escaping (String?) -> Void) {
        func quoted(_ text: String) -> String {
            "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
        }
        let target = installedPath
        let shell = "/bin/mkdir -p /Library/Audio/Plug-Ins/HAL"
            + " && /bin/rm -rf '\(target)'"
            + " && /usr/bin/ditto \" & quoted form of \(quoted(source.path)) & \" '\(target)'"
            + " && /usr/sbin/chown -R root:wheel '\(target)'"
            + " && (/usr/bin/killall coreaudiod || true)"
        let script = "do shell script \"\(shell)\" with administrator privileges"
            + " with prompt \"SoloSync wants to install its sound device.\""
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", script]
            let errors = Pipe()
            process.standardError = errors
            var failure: String?
            do {
                try process.run()
                process.waitUntilExit()
                if process.terminationStatus != 0 {
                    let text = String(data: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                    failure = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if failure?.isEmpty ?? true { failure = "osascript exited with \(process.terminationStatus)" }
                }
            } catch {
                failure = error.localizedDescription
            }
            DispatchQueue.main.async { done(failure) }
        }
    }
}

extension AppDelegate {
    /// At launch: offers the bundled sound device when it isn't installed or
    /// is older, unless the user declined this revision.
    func offerSoundDeviceIfNeeded() {
        guard let revision = SoundDevice.pendingRevision(), let source = SoundDevice.bundledURL,
              UserDefaults.standard.integer(forKey: SoundDevice.declinedKey) < revision else { return }
        let updating = FileManager.default.fileExists(atPath: SoundDevice.installedPath)
        let prompt = NSAlert()
        prompt.messageText = updating ? "Update the SoloSync sound device?" : "Install the SoloSync sound device?"
        prompt.informativeText = "It keeps video and sound in step when SoloSync plays to AirPlay speakers, "
            + "and lets SoloSync switch the Mac's output for you. macOS asks for your password once. "
            + "Sound stops for a few seconds while it installs."
        prompt.addButton(withTitle: updating ? "Update" : "Install")
        prompt.addButton(withTitle: "Not Now").keyEquivalent = "\u{1b}"
        prompt.addButton(withTitle: "Don't Ask Again")
        NSApp.activate(ignoringOtherApps: true)
        switch prompt.runModal() {
        case .alertFirstButtonReturn:
            DebugTrace.log("[AudioSync] sound device: installing revision \(revision)")
            SoundDevice.install(from: source) { [weak self] failure in
                if let failure {
                    DebugTrace.log("[AudioSync] sound device: install failed: \(failure)")
                    // Cancelling macOS's password dialog is no error worth a message.
                    guard !failure.contains("-128") else { return }
                    let alert = NSAlert()
                    alert.messageText = "The sound device wasn't installed"
                    alert.informativeText = failure
                    alert.runModal()
                    return
                }
                DebugTrace.log("[AudioSync] sound device: installed")
                // Once Core Audio is back, let Priority pick the output again.
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    self?.priorityLastAvailable = nil
                    self?.applyPriority()
                }
            }
        case .alertThirdButtonReturn:
            UserDefaults.standard.set(revision, forKey: SoundDevice.declinedKey)
        default:
            break
        }
    }
}
