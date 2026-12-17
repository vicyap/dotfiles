# Keep Awake on lima

Keep Awake turns system sleep off and back on, including sleep when the lid
closes, from a Control Center switch or the `keep-awake` command. On runs
`pmset -a disablesleep 1`; Off runs `pmset -a disablesleep 0`. There is no
timer: sleep stays off, across restarts, until Keep Awake is turned off.

The switch and the command show the `SleepDisabled` setting itself.
`SleepDisabled` is separate from the sleep timers in System Settings, and System
Settings does not show it. Turning Keep Awake on or off leaves those timers as
they are, including changes made while it is on.

## Install

Run `dotfiles pull`. Its darwin-rebuild switch builds `nix/darwin/keep-awake/`
with Xcode and installs **Keep Awake.app** in `~/Applications`, and puts
`keep-awake` on PATH. The build signs with the Apple Development certificate in
the login keychain and reads the team ID from that certificate, so the
repository holds no team ID. It needs Xcode and the certificate. The app is
rebuilt only when its source changes. A failed build prints a warning that names
the build log, and the next `dotfiles pull` tries again.

Open **Control Center → Edit Controls**, find **Keep Awake**, and add the
switch.

## Command

```bash
keep-awake enable    # turn sleep off
keep-awake disable   # turn sleep back on
keep-awake status
```

Each prints `enabled` or `disabled`, the resulting state. A usage error exits
with status 2; a failed read or change exits with status 1.

## How it works

- `KeepAwake` is an app with no window or Dock icon. It contains the switch's
  action, which runs `sudo -n /usr/bin/pmset` through lima's passwordless
  `pmset` rule. macOS launches the app in the background to perform the action,
  because the sandboxed control extension cannot run sudo. The app quits 10
  seconds after launch.
- The app's executable is also the command. The `keep-awake` script on PATH
  runs it with `argv[0]` set to `keep-awake`. After a change, the command asks
  Control Center to redraw the switch.
- `KeepAwakeControl` is the WidgetKit extension that draws the switch. It reads
  `SleepDisabled` from the IOKit power management root domain.
- Control Center redraws the switch after each click and each `keep-awake`
  change. A change made by running `pmset` directly can show the old state
  until the switch is next redrawn.

## Diagnostics

```bash
keep-awake status
pluginkit -m -v -i com.vicyap.KeepAwake.Control
cat ~/Library/Caches/keep-awake/build.log
```

Delete `~/Library/Caches/keep-awake/source` to force a rebuild on the next
`dotfiles pull`.

## Verification

Static checks run in `scripts/test-sync.sh`. The app has no automated tests;
check it by hand after changing it:

- Turn the switch on. Check that `keep-awake status` prints `enabled` and
  `pmset -g` shows `SleepDisabled 1`.
- Turn it off. Check for `disabled`, `SleepDisabled 0`, and that
  `pmset -g custom` matches its output from before the switch was turned on.
- Run `keep-awake enable`, then open Control Center and check that the switch
  is on. Run `keep-awake disable` and check that it is off.
- Run `keep-awake` with no arguments and check for the usage message and
  status 2.
