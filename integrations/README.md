# Apriell desktop integrations

This folder collects the personalized configs that should travel with Apriell.
The live configs remain in their normal locations; this copy is the source for a
future Apriell setup or install command.

## Contents

- `nvimrl/` is the complete `NVIM_APPNAME=nvimrl` Neovim profile, including the
  standalone monochrome colorscheme and plugin lockfile. Runtime logs are
  omitted.
- `spicetify/Themes/apriell/` contains the Apriell Spotify colors and the
  existing Spotify CSS customizations. The Spotify account profile, prefs, and
  install path are deliberately machine local.
- `gtk-3.0/` contains the global monochrome GTK palette and the Thunar override.
- `gtk-4.0/thunar.css` preserves the matching GTK 4 override. It must be imported
  by the active GTK 4 theme stylesheet during installation.
- `hyprland/window-rules.lua` contains only the Thunar and Spotify opacity rules.
  A future installer must merge these into the user's Hyprland rules; replacing
  the full rules file would discard unrelated window behavior. Use this snippet
  on its own only when not restoring the complete Hyprland snapshot.
- `hyprland/config/` stores the active local modular Hyprland Lua config,
  including `hyprland.lua`, the feature modules, `variables.lua`, the current
  color schemes, and `macro-keybinds.lua`. Restore it by reviewing and merging
  its files into `~/.config/hypr/`; back up the destination first and do not
  blindly replace an existing config.
- `tmux/tmux.conf` contains the main tmux setup and TPM plugin list. The
  separate `tmux/home-tmux.conf` preserves the existing extended-key settings
  from `~/.tmux.conf` for safe merging at install time.
- `foot/foot.ini` contains the active Foot palette, transparency, and blur
  settings and is stored for installation at the normal Foot config path.
- `btop/` contains the btop config and custom theme matching Apriell's
  monochrome palette, installed under `~/.config/btop/`.

`manifest.toml` records source and destination paths plus the activation steps.
Spicetify needs to detect the local Spotify install and create its own backup on
the target machine. GTK 4 theme imports and Hyprland Lua integration should be
preserved by the eventual installer rather than overwritten blindly. The tmux
plugins are installed separately through TPM, and Foot's blur depends on the
target compositor supporting its background blur protocol.

The Hyprland snapshot reflects this machine's active settings. It expects the
Caelestia Lua modules and commands, Apriell Quickshell IPC, and several host
tools and helper paths. In particular, the browser, Kanata config, and macro
scripts use machine-specific paths. Install or adjust those dependencies on a
new machine before starting Hyprland; saving this snapshot alone does not make
those external dependencies available.
