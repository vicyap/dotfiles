# lima — Victor's MacBook Pro (aarch64-darwin). The system layer: macOS
# defaults, Homebrew-managed GUI casks, and the primary user. home-manager
# (wired in flake.nix) layers the dotfiles home config on top, so a single
# `darwin-rebuild switch --flake .#lima` activates everything.
{ pkgs, ... }:
{
  imports = [
    ./common.nix
    ./keep-awake.nix
    ./record-screen.nix
    ./shortcuts.nix
  ];

  networking.hostName = "lima";
  networking.computerName = "lima";

  # Required for user-scoped defaults and the home-manager integration.
  system.primaryUser = "victoryap";

  # nix-darwin's home-manager integration derives home.homeDirectory from here
  # (home.username comes from the home-manager.users.<name> attribute).
  users.users.victoryap.home = "/Users/victoryap";

  # Lets agents (sleepctl) and the Keep Awake switch toggle sleep without a
  # password.
  security.sudo.extraConfig = ''
    victoryap ALL=(root) NOPASSWD: /usr/bin/pmset
  '';

  # `sleepctl off` keeps lima awake with the lid closed; `sleepctl on` restores
  # normal sleep.
  environment.systemPackages = [
    (pkgs.writeScriptBin "sleepctl" (builtins.readFile ./sleepctl.sh))
  ];

  # GUI apps and fonts with no good nixpkgs equivalent on macOS. This is the
  # only cask list: CLI tools come from home-manager, and the Brewfile holds
  # formulae only.
  homebrew = {
    enable = true;
    onActivation = {
      cleanup = "none"; # never uninstall anything not listed here
      autoUpdate = false;
      upgrade = false;
    };
    casks = [
      "obs"
      "secretive"
      "font-jetbrains-mono-nerd-font"
      "xcodes-app"
    ];
  };

  # macOS defaults: a conservative, developer-friendly starting set — tune
  # freely. Appearance is intentionally left unmanaged (the light/dark switcher
  # owns it).
  system.defaults = {
    dock = {
      autohide = true;
      show-recents = false;
      mru-spaces = false;
    };
    finder = {
      AppleShowAllExtensions = false;
      FXPreferredViewStyle = "Nlsv"; # list view
      ShowPathbar = true;
    };
    NSGlobalDomain = {
      AppleShowAllExtensions = false;
      ApplePressAndHoldEnabled = false; # key repeat instead of the accent menu
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
    };
    trackpad.Clicking = false;
  };
}
