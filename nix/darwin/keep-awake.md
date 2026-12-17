# Keep Awake on lima

Keep Awake is a Control Center switch that turns system sleep off and back on,
including sleep when the lid closes. On runs `pmset -a disablesleep 1`; Off runs
`pmset -a disablesleep 0`. There is no timer: sleep stays off, across restarts,
until the switch is turned off.

The switch shows the `SleepDisabled` setting itself, so it and `sleepctl` share
one state. `SleepDisabled` is separate from the sleep timers in System Settings,
and System Settings does not show it. Turning Keep Awake on or off leaves those
timers as they are, including changes made while it is on.

## Install

Apply the lima configuration from this repository:

```bash
sudo darwin-rebuild switch --flake path:$HOME/.dotfiles#lima
```

The switch builds `nix/darwin/keep-awake/` with Xcode and installs
**Keep Awake.app** in `~/Applications`. The build signs with the Apple
Development certificate in the login keychain and reads the team ID from that
certificate, so the repository holds no team ID. It needs Xcode and the
certificate. A switch rebuilds only when the app's source changes. A failed
build prints a warning that names the build log, and the next switch tries
again.

Open **Control Center → Edit Controls**, find **Keep Awake**, and add the
switch.

## How it works

- `KeepAwake` is an app with no window or Dock icon. It contains the switch's
  action, which runs `sudo -n /usr/bin/pmset` through lima's passwordless
  `pmset` rule. macOS launches the app in the background to perform the action,
  because the sandboxed control extension cannot run sudo. The app quits 10
  seconds after launch.
- `KeepAwakeControl` is the WidgetKit extension that draws the switch. It reads
  `SleepDisabled` from the IOKit power management root domain.
- Control Center redraws the switch after each click. A change made with
  `sleepctl` can show the old state until the switch is next redrawn.

## Diagnostics

```bash
pmset -g | grep SleepDisabled
pluginkit -m -v -i com.vicyap.KeepAwake.Control
cat ~/Library/Caches/keep-awake/build.log
```

Delete `~/Library/Caches/keep-awake/source` to force a rebuild on the next
switch.

## Verification

Static checks run in `scripts/test-sync.sh`. The app has no automated tests;
check it by hand after changing it:

- Turn the switch on. Check that `pmset -g` shows `SleepDisabled 1`.
- Turn it off. Check for `SleepDisabled 0` and that `pmset -g custom` matches
  its output from before the switch was turned on.
- Run `sleepctl off`, then open Control Center and see what the switch shows.
  Run `sleepctl on` afterward.
