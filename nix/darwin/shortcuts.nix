# Shortcuts kept as Cherri source in ./shortcuts, one NAME.cherri per shortcut
# NAME; lima only. dotfiles pull offers each missing one for import. To change
# a shortcut that is already imported, delete it in Shortcuts and pull again.
{ pkgs, cherri, ... }:
let
  install = pkgs.writeScript "shortcuts" (builtins.readFile ./shortcuts.sh);
in
{
  home-manager.users.victoryap =
    { lib, ... }:
    {
      home.packages = [ cherri ];
      home.activation.shortcuts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${install} ${./shortcuts} ${cherri}/bin/cherri
      '';
    };
}
