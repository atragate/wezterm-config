<p align="center">
  <img src="docs/assets/banner.svg" alt="wezterm-config: coloured tabs, session restore and GNOME integration for WezTerm" width="900">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/WezTerm-20240203-b78cff?style=flat-square&labelColor=1c1130" alt="WezTerm 20240203">
  <img src="https://img.shields.io/badge/GNOME-51-e58bff?style=flat-square&labelColor=1c1130" alt="GNOME 51">
  <img src="https://img.shields.io/badge/Wayland-ready-8fa2ff?style=flat-square&labelColor=1c1130" alt="Wayland">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-c9a7ff?style=flat-square&labelColor=1c1130" alt="MIT license"></a>
</p>

<p align="center">
  <a href="#-features"><code>features</code></a> ·
  <a href="#-requirements"><code>requirements</code></a> ·
  <a href="#-install"><code>install</code></a> ·
  <a href="#-how-the-tricky-parts-work"><code>how it works</code></a> ·
  <a href="config/SHORTCUTS.md"><code>keys</code></a> ·
  <a href="https://atragate.github.io/wezterm-config/"><code>live demo</code></a>
</p>

```console
$ git clone https://github.com/atragate/wezterm-config.git
$ cd wezterm-config && ./install.sh
```

## `$` features

**Tabs**
- Each tab has a colour and a random hardware icon. The active tab is solid, the others dimmed.
- Named after the current folder, plus the running program when it isn't just a shell.
- Tabs share the bar equally, with centred names.
- After closing a tab, the rest keep their width for 5 seconds, so you can close several
  without moving the mouse. Then they widen.
- Nothing beside the tabs except a workspace name when you leave the default workspace.

**Session restore**
- Windows, tabs, tab names, pane splits, folders and the active tab come back after a
  reboot, logout or crash.
- If you close WezTerm yourself (`exit`, the close button, `Alt+F4`), the next start is fresh.
  The forgotten session is kept as `~/.local/state/wezterm/session.json.closed`.
- Running programs and scrollback are not restored.
- Several windows in the same workspace are restored as tabs of one window.

**Desktop integration (GNOME)**
- Launching WezTerm again opens a tab in the running window and brings it to the front.
- "Open in Terminal (WezTerm)" in Files does the same, in the chosen folder.

**Keyboard**
- `Ctrl+Space` leader key, pane and workspace controls, a three-pane development layout,
  scrollback export and more. See [the shortcut list](config/SHORTCUTS.md), or press `F1`.

## `$` requirements

| Needed | For |
|---|---|
| WezTerm `20240203-110809-5046fc22` AppImage at `~/AppImages/wezterm.appimage` | everything |
| `~/.local/bin` on your `PATH` | the launcher |
| JetBrains Mono (WezTerm ships it, plus the Nerd Font symbols) | text and icons |
| GNOME Shell 51 on Wayland | raising the window |
| `nautilus-python` | the Files menu entry |
| `fish`, `btop`, `vim` (optional) | launcher menu entries |

## `$` install

```sh
git clone https://github.com/atragate/wezterm-config.git
cd wezterm-config
./install.sh
```

Then follow the three steps it prints. Existing files are backed up next to the new ones.

To open it with `Ctrl+Alt+T`, add a custom shortcut in GNOME Settings with the command
`/home/YOUR_NAME/.local/bin/wezterm start --new-tab`. To make it the default terminal for apps
that use `xdg-terminal-exec`, put `wezterm.desktop` in `~/.config/xdg-terminals.list`.

## `$` layout

| File | Installed to |
|---|---|
| `wezterm.lua` | `~/.wezterm.lua` |
| `config/session.lua` | `~/.config/wezterm/` |
| `config/SHORTCUTS.md` | `~/.config/wezterm/` |
| `bin/wezterm` | `~/.local/bin/` |
| `desktop/wezterm.desktop` | `~/.local/share/applications/` |
| `nautilus/open_in_wezterm.py` | `~/.local/share/nautilus-python/extensions/` |
| `gnome-extension/raise-wezterm@local/` | `~/.local/share/gnome-shell/extensions/` |

## `$` how the tricky parts work

**Opening a tab instead of a window.** WezTerm only passes a launch to a running instance if
both use the same executable path, and an AppImage mounts at a new path every time. The launcher
finds the running instance's executable and starts through that.

**Raising the window.** A Wayland app cannot reliably raise itself. The small GNOME extension
exposes one D-Bus method that activates the latest WezTerm window, and nothing else. The launcher
calls it after adding a tab.

**Forgetting closed sessions.** WezTerm gives the config no "window closed" event. The launcher
waits for WezTerm to exit, and sets the saved session aside only if it exited cleanly while the
desktop is still running. Start WezTerm through the launcher for this to work.

**Restoring splits.** Pane rectangles are converted back into the tree of splits that made them.

## `$` customising

All in `wezterm.lua`:

- `TAB_COLORS`: tab colours
- `ICONS`: tab icons ([names](https://www.nerdfonts.com/cheat-sheet))
- `RESIZE_DELAY`: seconds before tabs widen after a close

## `$` limitations

- Tab widths are estimated from font sizes and window button widths, tuned on a 1920 px wide
  window. Other scales may need the numbers in `update-status` adjusted.
- With only a few tabs they don't fill the bar: WezTerm caps each at window / (tabs + 1).
  This also moves the `+` button.
- The rounded tab corners are built into WezTerm's tab bar style and can't be changed.
- Text size applies to a whole window; a single pane can't be zoomed.
- The launcher's "reuse the running instance" step is Wayland only.
- The window-raising extension targets GNOME Shell 51 and has not yet been verified in use.

## `$` uninstall

```sh
gnome-extensions disable raise-wezterm@local
rm -r ~/.local/share/gnome-shell/extensions/raise-wezterm@local
rm ~/.local/share/nautilus-python/extensions/open_in_wezterm.py
rm ~/.local/share/applications/wezterm.desktop ~/.local/bin/wezterm
rm ~/.wezterm.lua ~/.config/wezterm/session.lua ~/.config/wezterm/SHORTCUTS.md
```

## `$` license

[MIT](LICENSE)
