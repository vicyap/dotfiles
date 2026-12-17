# One-click OBS recording of the main display, system audio, and mic; lima only.
{ pkgs, ... }:
let
  helper = pkgs.writeScript "record-screen" (builtins.readFile ./record-screen.sh);
in
{
  environment.etc."record-screen/helper".source = helper;
  environment.etc."record-screen/toggle.applescript".source = ./record-screen.applescript;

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
