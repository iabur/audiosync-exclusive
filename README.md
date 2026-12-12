<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/audiosync-icon-dark.svg">
    <img src="brand/audiosync-icon.svg" width="200" align="top" alt="SoloSync app icon">
  </picture>
  <br>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/audiosync-wordmark-dark.svg">
    <img src="brand/audiosync-wordmark.svg" width="174" alt="SoloSync">
  </picture>
</p>

<p align="center">
  <b>SoloSync</b>, based on AudioSync 0.9.4. Play your computer's sound on AirPlay, Google Cast, Bluetooth and every other speaker it knows, all at once and in sync.<br>
  This build adds <b>Turn Others Off When Connected</b>: put your AirPods in and everything else goes quiet; put them back and your speakers come back.
</p>

<p align="center">
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%2B-black?logo=apple">
  <img alt="Based on AudioSync 0.9.4" src="https://img.shields.io/badge/based%20on-AudioSync%200.9.4-555">
  <img alt="GPL-3.0-or-later license" src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue">
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/solosync-main-dark.png">
    <img src="docs/images/solosync-main-light.png" width="420" alt="SoloSync main window on a Mac: the song playing with its art, the audio source, master volume, and the speakers, each with an on/off icon and a volume slider">
  </picture>
  <picture>
    <img src="docs/images/solosync-menu-panel.png" width="170" alt="The SoloSync menu bar panel on a Mac: the song playing, master volume, and the speakers, each shown as on or off">
  </picture>
</p>

## Contents

- [What's new in SoloSync](#whats-new-in-solosync)
- [How SoloSync works](#how-audiosync-works)
- [All features](#all-features)
- [Install this build](#install-this-build)
- [Getting started](#getting-started)
- [Good to know](#good-to-know)
- [Troubleshooting](#troubleshooting)
- [License and credits](#license-and-credits)

## What's new in SoloSync

### Turn Others Off When Connected

A per-speaker option for **local speakers**: AirPods, Bluetooth headphones and speakers, USB and HDMI outputs. It is for the "my headphones should win" case. For example, music plays on a HomePod, you put your AirPods in, and you want the HomePod to stop instead of both playing.

**Turn it on**

1. Open the SoloSync window.
2. Right-click the speaker (or click its ⋯ button).
3. Turn on **Turn Others Off When Connected**. This also turns on **Auto-Connect When Available** for that speaker.

**What happens**

| Event | What SoloSync does |
|---|---|
| The speaker appears (AirPods come out of the case and connect) | Remembers which speakers were on, turns all of them off (AirPlay, Google Cast and other local outputs), and plays only on this speaker. If streaming was off, it starts. |
| The speaker goes away (AirPods back in the case) | Turns this speaker off and turns the remembered speakers back on, with the same choice of speakers you had before. |
| You change speakers by hand while the exclusive speaker is connected | Your changes are kept. The restore only brings back the speakers that were on when the exclusive speaker arrived. |

**Details**

- The setting is saved per speaker, so it survives a restart.
- Only one exclusive speaker takes over at a time. If two arrive at the same moment, only one of them takes over.
- The option isn't shown for AirPlay speakers, since they don't connect and disconnect the way a headset does.
- The original AudioSync's **Auto-Connect When Available** only *adds* a speaker and never turns others off. This option is what fills that gap.

### Speaker Priority

Put your speakers in order, and SoloSync plays only on the highest one that's available. For example:

1. AirPods
2. External speaker
3. HomePod

Put the AirPods in and only they play. Put them back in the case and the external speaker takes over; unplug that too and the HomePod plays.

**Set it up**

1. Click the gear button and choose **Speaker Priority…**, or right-click a speaker and choose **Add to Speaker Priority**.
2. Add the speakers you want with **Add Speaker**.
3. **Drag** them up or down to set the order. The top one is first.
4. Turn on **Play by Priority**.

Each row shows whether the speaker is **Available** now. Click × to take a speaker out of the list.

Once the list has speakers, they also show in a **Priority** section at the top of the main window, numbered. Drag a speaker by the handle on its left to change the order right there. The small switch next to the section's title turns Play by Priority on or off, and **Edit…** opens the full list.

**Good to know**

- SoloSync picks again only when a speaker in the list connects, leaves, or shows up on the network. In between, you can still turn speakers on and off by hand.
- Speakers that aren't in the list are left alone.
- While Play by Priority is on, it takes the place of **Turn Others Off When Connected**.
- Google Cast speakers can't be added to the list.

### Pause SoloSync When Connected

AirPods move between your iPhone and Mac by themselves, but only when nothing else holds on to them. While SoloSync streams, it keeps the AirPods busy, so that automatic switching stops working.

Turn this on for your AirPods, and SoloSync steps aside while they're connected:

- **AirPods in your ears:** SoloSync stops streaming and your Mac plays straight to the AirPods, as it does without SoloSync. The AirPods can move to your iPhone for a call and come back to the Mac, the usual way.
- **AirPods back in the case:** your Mac's sound output goes back to what it was, and SoloSync streams to your speakers again.

**Turn it on:** right-click the AirPods (or click their ⋯ button) and choose **Pause SoloSync When Connected**.

While the AirPods are connected, your other speakers (a HomePod, for example) stay off. If you had switched streaming off yourself before, it stays off after the AirPods leave.

### New name and logo

SoloSync is AudioSync 0.9.4 under a new name, starting again at version **0.1.1**. If you used AudioSync before, your settings and permissions carry over.

The app icon, menu bar icon and in-app mark are a new design: a pair of headphones with three sound bars between the ear cups.

## How SoloSync works

AirPlay speakers play a little late and local speakers don't, so the same song on both turns into an echo. SoloSync captures your Mac's audio once, sends it to the network speakers itself and holds each local speaker back by its own delay, so everything plays together.

On the Mac, the app or system sound that SoloSync captures is muted where it used to play, so you only hear SoloSync's copies. That's why you should leave macOS's own sound output on a local device and let SoloSync do the AirPlay part.

## All features

### Speakers

- **AirPlay and AirPlay 2**: HomePods, Apple TVs and other AirPlay speakers, up to 16 AirPlay 2 speakers at once. A stereo pair, or an Apple TV with its HomePods, shows as one row. Speakers that support both use AirPlay 2, or AirPlay 1 when needed. AirPlay speakers with a screen show the track title and artwork.
- **Google Cast**: Cast speakers and Google Home speaker groups (a group plays as one speaker with one volume). One Cast speaker or group plays at a time. If a Cast speaker doesn't show up, add it by IP address or host name.
- **Local outputs**: the Mac's built-in speakers, headphone jack, HDMI, USB, USB-C and Bluetooth, each with a small icon for its kind (in color while it plays).
- **Virtual devices** (loopback drivers, meeting apps, aggregate devices) are hidden unless used; **Show Virtual Devices** in Settings lists them all.
- **Speakers that ask for a code or password** ask only when you turn them on yourself. If one was turned on automatically, it is switched off with a notice instead.
- **Refresh Devices** (⌘R) reads the sources and outputs again.

### Sources

- **All System Audio**: everything the Mac plays.
- **One app**, or **Several Apps** with **Only the Checked Ones** or **All Except the Checked Ones**. SoloSync remembers your last mix of apps.
- **An input device**, such as a microphone or an audio interface. A Bluetooth headset's hands-free mic isn't offered, since it carries call audio.
- When the source app quits, SoloSync switches to All System Audio and keeps playing.
- **Calls are left out**: while the whole system streams, an app using the microphone (a call) is left out of the stream, so you hear it right away on your own output instead of late on the network speakers. It joins again a few seconds after the call. This doesn't apply when the source is a list of checked apps.

### Sync and delays

- The built-in speakers are the reference, with no delay. Every other local speaker has its own delay from **−2 s to +20 s**: positive holds it back, negative is for a speaker that sounds late, such as Bluetooth (usually around −150 to −300 ms).
- While an AirPlay speaker is on, local speakers also wait for it automatically. The **AirPlay Delay** is only extra time you add on top.
- AirPlay speakers are kept in step with each other by the AirPlay sender and need no delay.
- **Google Cast** has no shared clock, so each Cast speaker has an **offset you set by ear** once; it's remembered. **Resync** restarts the Cast stream so it lines up again.

### Calibration with a microphone

- **Calibrate with Microphone** (on one speaker): fades the music out, plays a short, quiet sweep on the built-in speakers and then on that speaker, sets the delay from the difference and fades the music back in.
- **Calibrate All**: measures every speaker that's on, AirPlay and Google Cast too, twice each. Shows each speaker's current and new delay with its margin (e.g. +50 ms ± 3 ms). Nothing changes until you click **Apply**; **Undo** puts the old delays back, **Measure Again** repeats one speaker.
- **Calibrate a zone** from the zone's menu.
- Headphones, earbuds and virtual outputs are left out (the mic can't hear them) unless you choose **Include Anyway**.

### Volume

- Per-speaker volume and **Master Volume**. Local sliders follow how loudness is heard (halfway ≈ −18 dB); AirPlay uses the AirPlay scale; a Cast slider sets the speaker's own volume, with Mute.
- If a local speaker is turned down or muted in macOS, a line under its slider says so, with a button that fixes it. SoloSync changes the macOS volume only when you ask.
- **Volume Keys Control SoloSync** (Settings): while streaming, the keyboard volume keys change SoloSync's master volume. Needs Accessibility access.

### Zones and presets

- **Zones**: group speakers (**New Zone from Active Speakers**, ⌘N). Each zone has one switch and its own volume. **Only This Speaker** plays one speaker of a zone alone. Rename, move speakers between zones, or delete a zone.
- **Presets**: save the speakers that are on, their volumes, zone volumes, Master Volume and the EQ curve. Recall from the window, the menu bar panel, Window > Presets, or **⌃⌘1–9** for the first nine. Delays and the preamp aren't saved.

### Sound

- **10-band Equalizer** (⌥⌘E) with a preamp, built-in curves and curves you save yourself. It shapes the sound on every speaker at once.

### Now Playing

- While Spotify or Music plays, the window shows the track with artwork and **Previous / Play-Pause / Next**, plus Shuffle and Repeat when offered. macOS asks once for Automation access. (macOS doesn't let apps read the system-wide Now Playing info, so other players aren't shown.)

### Automation

- **Auto-Connect When Available**: turns a speaker on whenever it appears. At launch, SoloSync starts streaming only when such a speaker is there.
- **Turn Others Off When Connected**, **Speaker Priority** and **Pause SoloSync When Connected** (see above).
- **Auto-disconnect AirPlay and Cast** (Settings, off by default): lets those speakers go after a stretch of silence, 15 minutes unless you pick 1 to 240. They come back once sound plays for about 5 seconds. Local outputs never disconnect.
- **In use by another device**: if a phone or another computer starts playing on one of your AirPlay or Cast speakers, SoloSync lets it have it. The speaker comes back when you start something new, or when you switch it off and on.

### Web Remote

- Control SoloSync from a phone on the same network: each speaker's switch, volume and delay, Master Volume, the source (or a mix of apps), zones and presets, plus what's playing.
- Pair with a one-time code (valid 10 minutes) or QR code. **Forget All Remote Devices** unpairs every phone. You can change the port.
- It's plain HTTP, so use it only on your home network.

### Speaker management

- **Rename** (double-click the name). Leave it empty to go back to the device's own name.
- **Hide Speaker** keeps a speaker you never use out of the lists; **Unhide** in Settings brings it back.

### App

- Lives in the **menu bar** (quick switch, source, volume, speakers, presets) plus a **main window**. Closing the window keeps SoloSync and the stream running.
- **Notices** at the top of the window and the menu bar panel for things that need attention (a speaker switched off, a source that quit), with a dot on the menu bar icon.
- **Settings**: Launch at Login, Hide Dock Icon When Window Closes, Appearance (Match System, Light, Dark), Show Virtual Devices, Volume Keys, Auto-disconnect, Hidden Speakers.
- Everything is remembered across restarts: source, each speaker's switch, delay, volume and name, hidden speakers, zones and the equalizer.
- The full **SoloSync Guide** is under **Help** in the menu bar.

## Install this build

This build is for **macOS 15 or later on Apple silicon**.

1. Download `SoloSync-0.1.3.zip` from this repository's **Releases** page.
2. Unzip it and move `SoloSync.app` to **Applications**. Quit any other copy of SoloSync first.
3. It's signed with a local self-signed certificate, not notarized by Apple. On first launch, open it from Finder with right-click → **Open**, or remove the download quarantine:

   ```bash
   xattr -dr com.apple.quarantine /Applications/SoloSync.app
   ```

4. Allow **Local Network** and **System Audio Recording** when macOS asks. If you replaced another SoloSync copy and the sound stays silent, reset the recording permission and allow it again:

   ```bash
   tccutil reset AudioCapture io.github.yassersutojoyo.audiosync
   ```

## Getting started

1. Pick a source under **Audio Source**.
2. Click a speaker's round icon to turn it on. Click again to turn it off.
3. Speaker too early? Raise its delay. Too late? Lower it, below zero if needed. Or use **Calibrate with Microphone**.
4. For AirPods (or any headset) that should take over: turn on **Turn Others Off When Connected** in its menu.

Tips:

- Keep macOS's sound output on a local device, not a HomePod. SoloSync streams to AirPlay itself.
- HomePods: Home app → Home Settings → Speakers & TV → Allow Speaker & TV Access → "Anyone on the Same Network", on a network you trust.
- Tune with two speakers first (one AirPlay, one local) and a track with sharp sounds like drums or speech.
- For video, a player with an audio-delay setting (mpv, VLC, IINA) can hold the picture back to match.

## Good to know

- AirPlay to a HomePod is about 2 seconds late by design. That's fine for music, but not for calls: the other person's voice would arrive late, and a call app's echo cancelling can't handle it. Calls are left out of a whole-system stream for that reason.
- Several Bluetooth outputs share one radio, which shares 2.4 GHz with Wi-Fi, so they may stutter. Fewer of them, or 5 GHz Wi-Fi, helps.
- AirPlay adds at most 0.4 s on top of what the speaker needs, and only when packets are lost.

## Troubleshooting

Start SoloSync with a debug log, do the thing again, then read the log:

```bash
AUDIOSYNC_DEBUG=1 /Applications/SoloSync.app/Contents/MacOS/AudioSync
```

The log is written to `/tmp/audiosync-debug.log`.

- **Silence on every speaker**: check the source (it may be set to an app that isn't playing), then the System Audio Recording permission (see [Install](#install-this-build)).
- **Two copies of the sound**: macOS's output is probably set to a HomePod. Set it back to a local device.
- **AirPods didn't take over**: check that **Turn Others Off When Connected** is on for that exact speaker. AirPods show up as a local output only after they connect to the Mac.

## License and credits

Based on [AudioSync](https://github.com/yassersutojoyo/audiosync) 0.9.4 by Yasser Sutojoyo Kusumo. Copyright (c) 2026 Yasser Sutojoyo Kusumo. GPL-3.0-or-later, no warranty. See [`LICENSE`](LICENSE). The "Turn Others Off When Connected" changes are released under the same license. Bundled third-party components are listed in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

Not made by Rogue Amoeba, and no shared code with Airfoil. Apple, AirPlay, AirPods and HomePod are trademarks of Apple Inc., Airfoil of Rogue Amoeba Software, LLC, and the Bluetooth® word mark of Bluetooth SIG, Inc. SoloSync and AudioSync aren't affiliated with or endorsed by any of them.

More: [`PRIVACY.md`](PRIVACY.md), [`SECURITY.md`](SECURITY.md).
