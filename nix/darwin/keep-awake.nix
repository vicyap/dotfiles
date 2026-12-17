# Keep Awake, a Control Center switch for SleepDisabled; lima only.
{ pkgs, ... }:
let
  install = pkgs.writeScript "keep-awake" (builtins.readFile ./keep-awake.sh);
in
{
  home-manager.users.victoryap =
    { lib, ... }:
    {
      # The app's executable is the CLI when argv[0] is keep-awake.
      home.packages = [
        (pkgs.writeShellScriptBin "keep-awake" ''
          exec -a keep-awake "$HOME/Applications/Keep Awake.app/Contents/MacOS/Keep Awake" "$@"
        '')
      ];

      home.activation.keepAwake = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${install} ${./keep-awake} ${pkgs.xcodegen}/bin/xcodegen
      '';
    };
}
