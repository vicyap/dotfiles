# lazygit — package plus config as writable out-of-store symlinks into the
# repo. programs.lazygit is deliberately NOT used: the
# module hard-wires ~/.config/lazygit/config.yml to its `settings` attrset
# (defining enable = false and a store-generated source even when settings is
# empty), which conflicts with external management of that path.
{ config, pkgs, ... }:
let
  lazygitDir = "${config.home.homeDirectory}/.dotfiles/packages/lazygit/.config/lazygit";
in
{
  home.packages = [ pkgs.lazygit ];

  # On macOS lazygit would otherwise read ~/Library/Application Support/lazygit.
  home.sessionVariables.LG_CONFIG_FILE = "${config.xdg.configHome}/lazygit/config.yml";
  xdg.configFile."lazygit/config.yml".source =
    config.lib.file.mkOutOfStoreSymlink "${lazygitDir}/config.yml";
}
