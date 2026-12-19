# fzf — native home-manager module. Provides the binary + zsh integration
# (Ctrl-T file widget, Alt-C cd widget, and the default Ctrl-R binding, which
# zsh.nix re-points to atuin).
{ ... }:
{
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };
}
