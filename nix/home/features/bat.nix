# bat — native home-manager module. Ships the custom Catppuccin Mocha tmTheme
# and rebuilds the bat cache at activation so the configured theme resolves.
{ ... }:
{
  programs.bat = {
    enable = true;
    config.theme = "Catppuccin Mocha";
    themes = {
      "Catppuccin Mocha" = {
        src = ../../../packages/bat/.config/bat/themes;
        file = "Catppuccin Mocha.tmTheme";
      };
    };
  };
}
