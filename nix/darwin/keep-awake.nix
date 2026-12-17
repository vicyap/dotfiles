# Keep Awake, a Control Center switch for SleepDisabled; lima only.
{ pkgs, ... }:
let
  install = pkgs.writeScript "keep-awake" (builtins.readFile ./keep-awake.sh);
in
{
  home-manager.users.victoryap =
    { lib, ... }:
    {
      home.activation.keepAwake = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${install} ${./keep-awake} ${pkgs.xcodegen}/bin/xcodegen
      '';
    };
}
