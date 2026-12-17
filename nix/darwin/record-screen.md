# Record Screen on lima

Record Screen records the whole main display, system audio, and the microphone
with OBS. Click it to start recording; click it again to stop and save. The
Control Center label stays **Record Screen**; a dialog appears only on errors.

## Install

Apply the lima configuration from this repository:

```bash
sudo darwin-rebuild switch --flake path:$HOME/.dotfiles#lima
```

The switch installs OBS with Homebrew and copies the **Record Screen** scene
collection and profile from `nix/darwin/record-screen/` into OBS. It also turns
off OBS's exit confirmation and turns on its menu bar icon. Each switch replaces
the collection and profile, so changes made to them in OBS last only until the
next rebuild. When OBS is running, the switch skips the copy and prints a
warning, because OBS writes its settings back when it quits.

The **Record Screen** shortcut is Cherri source in
`nix/darwin/shortcuts/Record Screen.cherri`. Its one Run AppleScript action runs
`/etc/record-screen/toggle.applescript`, so rebuilds update the behavior without
a re-import. When Shortcuts has no shortcut by that name, the switch opens
Shortcuts' import dialog; click **Add Shortcut**. Shortcuts syncs it over iCloud.

Shortcuts must have **Settings → Advanced → Allow Running Scripts** enabled.
Open **Control Center → Edit Controls → Shortcuts → Run Shortcut**, add the
control, and choose **Record Screen**. macOS has no command to add it.

OBS needs Screen & System Audio Recording, Microphone, and Downloads folder
access. macOS asks the first time each is used.

## Behavior

- If OBS is recording, a click quits OBS, which stops and saves the recording.
- Otherwise a click quits any open OBS, points the capture at the current main
  display, and starts OBS recording with the Record Screen collection and
  profile. When the recording has started, OBS is hidden as with Cmd-H: its Dock
  and menu bar icons stay, and its window can flash briefly at launch. The
  capture leaves out OBS's own windows.
- A start click with OBS closed removes OBS's crash marker, so OBS skips its
  safe mode question after a crash and records at once.
- Each recording gets its own folder in `~/Downloads`, named by start time:
  `obs_YYYY-MM-DD_hh-mm-ss/obs_YYYY-MM-DD_hh-mm-ss.mp4`. The video is HEVC at
  30 fps.
  Track 1 is the mix, track 2 the microphone, and track 3 system audio.
- The microphone follows the system default input, so it switches to AirPods
  when they are the input. System audio is captured whichever output plays it.
- After a click, Record Screen is OBS's current collection and profile, including
  when OBS is opened by hand.

OBS is not started with `--minimize-to-tray`: OBS 33.0.3 started that way crashes
each time it quits.

## Commands and diagnostics

```bash
/etc/record-screen/helper toggle
/etc/record-screen/helper status
```

`status` prints `recording`, `open`, or `closed`. Recording state comes from the
`==== Recording Start` and `==== Recording Stop` markers in OBS's newest log in
`~/Library/Application Support/obs-studio/logs/`. OBS crash reports are in
`~/Library/Logs/DiagnosticReports/OBS-*.ips`.

## Verification

Run `scripts/test-sync.sh` for static shell checks, usage errors, the tracked
config's audio routing, and the install step in a temporary home.

After activation:

- Click the control with OBS closed. Check that `status` shows `recording` and
  that OBS is hidden. Play a sound, speak, then click again. Check for `closed`,
  a `==== Shutting down` line in the newest OBS log, and no new crash report.
- Run `ffprobe` on the new file. Check for one HEVC video stream and three AAC
  audio streams, and that track 3 carries the sound.
- Open OBS by hand, then click the control. Check that a new recording starts.
- Connect AirPods as the input during a recording. Check that track 2 follows
  them.
- Delete the Record Screen shortcut and switch. Check that the Add Shortcut
  dialog opens, and that a second switch opens nothing once it is added.
