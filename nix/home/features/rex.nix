# rex — Superlogical's terminal multiplexer, from its own flake's home-manager
# module. Linux only: installs the rex CLI and terminfo and runs the personal
# Rex server as the systemd user service `rex`. On macOS the rex-app cask
# (nix/darwin/lima.nix) provides Rex.app, its server and the CLI. The keymap
# is the symlinked packages/rex on every host.
#
# The ssh guard stays off because it needs home-manager to own ~/.ssh/config,
# which stays hand-managed; `rex terminfo setup` adds the guard to it by hand.
#
# Per host, once: `loginctl enable-linger` (keeps the server up while logged
# out), then approve the Tailscale sign-in link in `rex server status`.
{
  lib,
  pkgs,
  rex,
  ...
}:
let
  enable = pkgs.stdenv.hostPlatform.isLinux && rex.packages ? ${pkgs.stdenv.hostPlatform.system};
  # Generic Linux configs are activated with --impure (see install.sh), which
  # allows reading /etc/hostname; pure evaluation falls back to "rex".
  host =
    if lib.inPureEvalMode then
      "rex"
    else
      builtins.head (lib.splitString "." (lib.removeSuffix "\n" (builtins.readFile /etc/hostname)));
in
{
  imports = [ rex.homeManagerModules.default ];

  programs.rex = lib.mkIf enable {
    enable = true;
    sshGuard = false;
  };

  # The server keeps no runtime Tailscale setting across restarts, so the
  # tailnet node is declared here, named <host>-rex like the Rex app's nodes.
  services.rex = lib.mkIf enable {
    enable = true;
    tailscale = {
      enable = true;
      hostname = "${host}-rex";
    };
  };
}
