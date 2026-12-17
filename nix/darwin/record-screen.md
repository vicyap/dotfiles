# Record Screen on lima

Record Screen records the whole main display, system audio, and the microphone
with OBS. Click it to start recording; click it again to stop and save. The
Control Center label stays **Record Screen**; a dialog appears only on errors.

## Install

Apply it with `dotfiles pull`, with OBS closed. The pull installs OBS with
Homebrew and copies the **Record Screen** scene collection and profile from
`nix/darwin/record-screen/` into OBS. It also turns off OBS's exit
confirmation, since the stop click quits OBS. Each pull replaces the collection
and profile, so changes made to them in OBS last only until the next pull. When
OBS is running, the pull skips the copy and prints a warning, because OBS writes
its settings back when it quits.

The **Record Screen** shortcut is Cherri source in
`nix/darwin/shortcuts/Record Screen.cherri`. Its one Run AppleScript action runs
`/etc/record-screen/toggle.applescript`, so a pull updates the behavior without
a re-import. When Shortcuts has no shortcut by that name, the pull opens
Shortcuts' import dialog; click **Add Shortcut**. Shortcuts syncs it over iCloud.

Shortcuts must have **Settings → Advanced → Allow Running Scripts** enabled.
Open **Control Center → Edit Controls → Shortcuts → Run Shortcut**, add the
control, and choose **Record Screen**. macOS has no command to add it.

OBS needs Screen & System Audio Recording, Microphone, and Downloads folder
access. macOS asks the first time each is used.

## Behavior

- If OBS is open, a click quits it, which stops and saves any recording. If you
  opened OBS yourself, that click only quits it; click again to record.
- If OBS is closed, a click points the capture at the current main display and
  opens OBS recording with the Record Screen collection and profile. OBS stays
  open and visible while it records. The capture leaves out OBS's own windows.
- A start click removes OBS's crash marker, so OBS skips its safe mode question
  after a crash and records at once.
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

`status` prints `open` or `closed`. OBS's logs are in
`~/Library/Application Support/obs-studio/logs/`, and its crash reports in
`~/Library/Logs/DiagnosticReports/OBS-*.ips`.

## Verification

Run `scripts/test-sync.sh` for static shell checks, usage errors, the tracked
config's audio routing, and the install step in a temporary home.

After a `dotfiles pull`:

- Click the control with OBS closed. Check that OBS opens and shows it is
  recording. Play a sound, speak, then click again. Check that `status` shows
  `closed`, that the newest OBS log has a `==== Shutting down` line, and that
  there is no new crash report.
- Run `ffprobe` on the new file. Check for one HEVC video stream and three AAC
  audio streams, and that track 3 carries the sound.
- Open OBS by hand, then click the control. Check that OBS quits, and that the
  next click starts a recording.
- Connect AirPods as the input during a recording. Check that track 2 follows
  them.
- Delete the Record Screen shortcut and pull. Check that the Add Shortcut
  dialog opens, and that a second pull opens nothing once it is added.
