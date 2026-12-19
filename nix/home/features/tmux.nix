# tmux — native home-manager module. Replaces the TPM-cloned plugins with
# nixpkgs tmuxPlugins (resurrect + continuum) and generates the config from the
# hand-tuned .tmux.conf. home-manager writes ~/.config/tmux/tmux.conf.
#
# Runtime state is NOT managed by Nix: resurrect/continuum save trees under
# ~/.tmux/resurrect/ are left untouched, and the tmux-status Go binary is still
# built by the mise `setup:tmux-status` task into ~/.local/bin/tmux-status.
{ pkgs, ... }:
{
  programs.tmux = {
    enable = true;
    prefix = "C-a";
    keyMode = "vi";
    mouse = true;
    baseIndex = 1;
    escapeTime = 10;
    # 1M lines per pane is deliberate — deep scrollback is worth the memory
    # here. Revisit only if memory pressure returns.
    historyLimit = 1000000;
    terminal = "tmux-256color";
    # The config is hand-tuned; don't layer tmux-sensible on top.
    sensibleOnTop = false;
    # Keep the socket at the default /tmp/tmux-$UID. home-manager's default
    # (secureSocket = true) sets TMUX_TMPDIR to $XDG_RUNTIME_DIR (/run/user/$UID),
    # which is cleaned on last-session logout — that would orphan the always-on
    # server on an always-on host and break "close the laptop, resume the session".
    secureSocket = false;

    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-capture-pane-contents 'on'
          set -g @resurrect-processes '"~claude->claude" "~npm run dev->npm run dev"'
        '';
      }
    ];

    extraConfig = ''
      # Settings the module options don't cover. (baseIndex already sets both
      # base-index and pane-base-index; keyMode already sets mode-keys +
      # status-keys, so those are intentionally not repeated here.)
      set -g renumber-windows on
      set -g repeat-time 400
      # focus-events: the module defaults this off; the old config wants it on.
      set -g focus-events on
      # Pass modified keys (ctrl+shift combos etc.) through to programs that
      # ask for them — ghostty and vim both speak the extended-keys protocol.
      set -g extended-keys on

      # True color + ghostty passthrough
      set -as terminal-overrides ",xterm-ghostty:RGB"
      set -as terminal-features ",xterm-ghostty:hyperlinks"
      set -g allow-passthrough on

      # OSC 52 clipboard (copy to local clipboard over SSH). Works everywhere,
      # including headless hosts, no copy binary needed. The macOS-only
      # `copy-command 'pbcopy'` and prefix `y` save-buffer binding live in
      # nix/home/hosts/lima.nix (pbcopy does not exist on Linux).
      set -g set-clipboard on

      unbind -Tcopy-mode-vi MouseDragEnd1Pane

      # Vi copy bindings
      bind -Tcopy-mode-vi v send -X begin-selection
      bind -Tcopy-mode-vi y send -X copy-selection-and-cancel
      bind Enter copy-mode
      bind p paste-buffer -p
      bind P choose-buffer

      # Pane navigation
      bind h select-pane -L
      bind j select-pane -D
      bind k select-pane -U
      bind l select-pane -R

      # Window navigation
      bind -r C-h previous-window
      bind -r C-l next-window
      bind -n M-h previous-window
      bind -n M-l next-window

      # Pane resize
      bind -r H resize-pane -L 5
      bind -r J resize-pane -D 5
      bind -r K resize-pane -U 5
      bind -r L resize-pane -R 5

      # Reload config
      bind r source-file ~/.config/tmux/tmux.conf \; display-message "Config reloaded"

      # New panes inherit working directory
      bind '"' split-window -v -c "#{pane_current_path}"
      bind % split-window -h -c "#{pane_current_path}"
      bind - split-window -v -c "#{pane_current_path}"
      bind _ split-window -h -c "#{pane_current_path}"

      # Status line
      set -g status-interval 1
      set -g status-left-length 30
      set -g status-right-length 160
      set -g monitor-activity on
      set -g visual-activity off

      # Theme: Catppuccin Mocha
      set -g mode-style 'fg=#89b4fa,bg=#45475a'
      set -g message-style 'fg=#89b4fa,bg=#45475a'
      set -g message-command-style 'fg=#89b4fa,bg=#45475a'
      set -g pane-border-style 'fg=#45475a'
      set -g pane-active-border-style 'fg=#89b4fa'
      set -g status-style 'bg=default,fg=#cdd6f4'
      # Left: prefix indicator + session name + zoom flag
      set -g status-left '#{?client_prefix,#[fg=#f9e2af][C-a] ,#[fg=#89b4fa][#S] }#{?window_zoomed_flag,#[fg=#f9e2af][Z] ,}'
      set -g window-status-format '#[fg=#6c7086] #I:#W '
      set -g window-status-current-format '#[fg=#cdd6f4,bold] #I:#W '
      set -g window-status-separator ""
      set -g window-status-activity-style 'italics'

      # continuum autosaves by prepending its save script to status-right, so
      # it loads last.
      set -g status-right '#(~/.local/bin/tmux-status)'
      set -g @continuum-restore 'on'
      set -g @continuum-save-interval '5'
      run-shell ${pkgs.tmuxPlugins.continuum}/share/tmux-plugins/continuum/continuum.tmux

      # Machine-local overrides (optional)
      source -q ~/.tmux.conf.local
    '';
  };
}
