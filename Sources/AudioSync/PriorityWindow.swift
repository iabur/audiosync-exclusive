// SoloSync: the Speaker Priority window. Drag speakers to put them in order;
// while Play by Priority is on, only the highest available one plays.

import AppKit
import SwiftUI

@MainActor
enum PriorityWindow {
    static let frameName = "SoloSyncPriorityWindow"

    static func make(model: AppModel) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 420),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "Speaker Priority"
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 380, height: 320)
        window.contentViewController = NSHostingController(rootView: PriorityView(model: model))
        if !window.setFrameUsingName(frameName) { window.center() }
        window.setFrameAutosaveName(frameName)
        return window
    }
}

struct PriorityView: View {
    @ObservedObject var model: AppModel

    /// The speakers that can take part: local outputs and AirPlay speakers.
    private var speakers: [AppModel.Speaker] { model.local + model.airplay }

    private var candidates: [AppModel.Speaker] {
        speakers.filter { !model.priorityKeys.contains($0.key) }
    }

    private func speaker(_ key: String) -> AppModel.Speaker? {
        speakers.first { $0.key == key }
    }

    private func icon(_ s: AppModel.Speaker?) -> String {
        guard let s else { return "speaker.slash" }
        switch s.tag {
        case .airplay, .systemAirPlay: return "airplayaudio"
        case .bluetooth: return "headphones"
        case .builtIn: return "laptopcomputer"
        case .hdmi, .displayPort, .thunderbolt: return "display"
        default: return "hifispeaker"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: Binding(get: { model.priorityOn }, set: { model.actions.setPriorityOn($0) })) {
                Text("Play by Priority").font(.headline)
            }
            .toggleStyle(.switch)

            Text("SoloSync plays only on the highest speaker in this list that is available right now. When it leaves, the next one takes over. Drag the speakers to change the order.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if model.priorityKeys.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "list.number").font(.largeTitle).foregroundStyle(.secondary)
                    Text("No speakers yet. Add one below.").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(model.priorityKeys, id: \.self) { key in
                        row(key)
                    }
                    .onMove { from, to in
                        var keys = model.priorityKeys
                        keys.move(fromOffsets: from, toOffset: to)
                        model.actions.setPriority(keys)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }

            HStack {
                Menu("Add Speaker") {
                    ForEach(candidates) { s in
                        Button(s.name) { model.actions.setPriority(model.priorityKeys + [s.key]) }
                    }
                }
                .disabled(candidates.isEmpty)
                .fixedSize()
                Spacer()
            }
        }
        .padding(16)
        .frame(minWidth: 380, minHeight: 320)
    }

    @ViewBuilder private func row(_ key: String) -> some View {
        let s = speaker(key)
        let index = (model.priorityKeys.firstIndex(of: key) ?? 0) + 1
        let available = model.priorityAvailable.contains(key)
        HStack(spacing: 10) {
            Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
            Text("\(index)")
                .font(.body.monospacedDigit().weight(.semibold))
                .frame(width: 20)
            Image(systemName: icon(s)).frame(width: 22)
            Text(s?.name ?? "Speaker not found").lineLimit(1)
            Spacer()
            Text(available ? "Available" : "Not available")
                .font(.caption)
                .foregroundStyle(available ? Color.green : Color.secondary)
            Button {
                model.actions.setPriority(model.priorityKeys.filter { $0 != key })
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help("Remove from the list")
        }
        .padding(.vertical, 4)
    }
}
