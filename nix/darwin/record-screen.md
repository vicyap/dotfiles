# Record Screen on lima

Record Screen records the whole main display, system audio, and the microphone
with OBS. Each click starts a new recording. To stop without starting another,
use OBS: click Stop Recording or quit it. A dialog appears only on errors.

## Install

Apply it with `dotfiles pull`, with OBS closed. The pull installs OBS with
Homebrew and copies the **Record Screen** scene collection and profile from
`nix/darwin/record-screen/` into OBS. It also turns off OBS's exit
confirmation, since a click quits an open OBS. Each pull replaces the collection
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

- A click quits any open OBS, which saves its recording. It then points the
  capture at the current main display and opens OBS recording with the Record
  Screen collection and profile. OBS stays open and visible while it records,
  and recording starts a few seconds after the click. The capture leaves out
  OBS's own windows.
- A click removes OBS's crash marker, so OBS skips its safe mode question after
  a crash and records at once.
- Each recording gets its own folder in `~/Downloads`, named by start time:
  `obs_YYYY-MM-DD_hh-mm-ss/obs_YYYY-MM-DD_hh-mm-ss.mp4`. The video is HEVC at
  the full 3600×2338, 30 fps, with constant quality. Track 1 is the mix, track 2 the microphone, and
  track 3 system audio.
- When a recording ends, however it ends, its audio tracks are also saved beside
  it as `…_mix.m4a`, `…_mic.m4a`, and `…_system-audio.m4a`, copied without
  re-encoding. The collection loads `/etc/record-screen/split-audio.lua`, which
  starts `helper save-audio` in the background when a recording starts. A
  failure leaves `…_audio-error.txt` there instead.
- The microphone follows the system default input, so it switches to AirPods
  when they are the input. System audio is captured whichever output plays it.
- Record Screen stays OBS's current collection and profile, including when OBS
  is opened by hand, so recordings started in OBS also get their audio files.

OBS is not started with `--minimize-to-tray`: OBS 33.0.3 started that way crashes
each time it quits.

## Diagnostics

`/etc/record-screen/helper start` does what a click does. `pgrep -x OBS` shows
whether OBS is open. OBS's logs are in
`~/Library/Application Support/obs-studio/logs/`; the audio step logs a "Saving
the audio tracks" line there. OBS crash reports are in
`~/Library/Logs/DiagnosticReports/OBS-*.ips`.

## Verification

Run `scripts/test-sync.sh` for static shell checks, the tracked config's audio
routing and script, the audio split on a generated recording, and the install
step in a temporary home.

After a `dotfiles pull`:

- Click the control. Check that OBS opens recording. Play a sound and speak,
  then click again. Check that a second recording starts, and that the first
  folder has the video and its three audio files.
- Stop the second recording with OBS's Stop Recording, and check its audio
  files. Then quit OBS, and check the newest log for `==== Shutting down` and
  that there is no new crash report.
- Run `ffprobe` on a video. Check for one HEVC video stream and three AAC audio
  streams, and that track 3 carries the sound.
- Connect AirPods as the input during a recording. Check that track 2 follows
  them.
- Delete the Record Screen shortcut and pull. Check that the Add Shortcut
  dialog opens, and that a second pull opens nothing once it is added.
