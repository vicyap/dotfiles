# One-click OBS recording of the main display, system audio, and mic; lima only.
{ lib, pkgs, ... }:
let
  # OBS and Shortcuts run the helper with only the system PATH.
  helper = lib.getExe (
    pkgs.writeShellApplication {
      name = "record-screen";
      runtimeInputs = [
        pkgs.ffmpeg
        pkgs.jq
      ];
      text = lib.removePrefix "#!/usr/bin/env bash\n" (builtins.readFile ./record-screen.sh);
    }
  );
in
{
  environment.etc."record-screen/helper".source = helper;
  # Imported shortcuts run this path, so it keeps its old name.
  environment.etc."record-screen/toggle.applescript".source = ./record-screen.applescript;
  # The Record Screen scene collection loads this script from here.
  environment.etc."record-screen/split-audio.lua".source = ./record-screen.lua;

  # Every dotfiles pull replaces the Record Screen collection and profile in
  # OBS, so changes made to them in OBS last only until the next pull.
  home-manager.users.victoryap =
    { lib, ... }:
    {
      home.activation.recordScreen = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${helper} install ${./record-screen}
      '';
    };
}
