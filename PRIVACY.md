# Privacy

SoloSync has no accounts, no analytics, no telemetry and no crash reporter. There is no SoloSync server, so nobody sees what you play or which speakers you have.

## What goes over the network

- Your speakers: audio goes only to the AirPlay, Google Cast and local speakers you turn on. SoloSync finds network speakers by listening for their Bonjour (mDNS) announcements on your local network.
- Web Remote: it's off until you turn it on. Then SoloSync serves a small page on your local network. It answers only devices with local or private addresses, and a phone has to enter a 6-digit pairing code before it can control anything. For each paired phone SoloSync keeps a hash of its token, not the token.
- Spotify cover art: when Spotify is the app playing, SoloSync downloads the cover image from the address Spotify gives it, to show it next to the song. That request goes to whatever server Spotify's address names. This is the only thing that reaches past your local network on its own.
- Update checks: there are none. SoloSync never checks for updates. New versions are on this repository's [Releases](https://github.com/iabur/solosync/releases) page.

## What stays on your Mac

- Settings and pairings: your choices, speaker pairings, Cast speakers and paired phones are saved only on your Mac, in the app's preferences and `~/Library/Application Support/AudioSync`.
- Audio capture: SoloSync asks for System Audio Recording to capture the audio you choose. What it captures goes only to the speakers you picked.
- Microphone: SoloSync uses an input device only when you choose one as the source, or the microphone when you calibrate a speaker's delay. Calibration recordings stay in memory and are never saved or sent.
- Debug log: it's off unless you start SoloSync with `AUDIOSYNC_DEBUG=1`. Then it writes to `/tmp/audiosync-debug.log`. It goes nowhere unless you send it to someone yourself.

Questions about this? [Open an issue](https://github.com/iabur/solosync/issues/new).
