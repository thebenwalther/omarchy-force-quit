# Force Quit for Omarchy

A macOS-style Force Quit panel for the Omarchy bar. One row per open app, with live CPU and memory, so a spinning or frozen app stands out. **Quit** asks the app's windows to close; **Force Quit** kills its process tree after a confirmation.

An independent community plugin, licensed under [MIT](LICENSE). Not affiliated with Omarchy.

## Dependencies

- Omarchy 4.5 / 4.6+ running `omarchy-shell`
- Hyprland with `hyprctl` and the Lua dispatcher API (`hl.dsp.window.close`)
- Linux `/proc` filesystem and standard POSIX utilities (`sh`, `getconf`, `cat`, `kill`)
- Optional: `~/.config/hypr/bindings.lua` if installing the `Super+Alt+Esc` keybinding via `install-keybinding.sh`

## Install

```sh
omarchy plugin add https://github.com/thebenwalther/omarchy-force-quit --enable
```

`omarchy plugin add` installs into `~/.config/omarchy/plugins/thebenwalther.force-quit/`, validates the manifest, rescans plugins inside `omarchy-shell`, and enables the bar widget (default section: `right`).

If you install manually into `~/.config/omarchy/plugins/thebenwalther.force-quit/`, trigger a rescan and enable it:

```sh
omarchy-shell shell rescanPlugins
omarchy plugin enable thebenwalther.force-quit
```

Optional: bind **Super+Alt+Esc** to toggle the panel (backs up `~/.config/hypr/bindings.lua` and adds a marked block idempotently):

```sh
~/.config/omarchy/plugins/thebenwalther.force-quit/install-keybinding.sh
```

## Usage

- Click the Force Quit icon in the bar (works in horizontal and vertical bars, including transparent bars) or press **Super+Alt+Esc** (if bound) to open or close the panel.
- Use **Up/Down** arrows (or **j**/**k**) to select an app.
- Press **q** or click **Quit** to politely close the app's windows.
- Press **Enter**, **Delete**, or click **Force Quit** to send `SIGKILL` to the app's process tree after confirmation.
- Press **Escape** to cancel the confirmation dialog or close the panel.
- Chromium web apps and Steam games are named from their desktop entries, not their window classes.
- Apps that share a process (Chromium and its web apps) get their own rows, and the confirmation names the others that will close too.
- CPU figures turn urgent above 80%; stopped/traced processes (`T`/`t`) are flagged as frozen.

## Update

```sh
omarchy plugin update thebenwalther.force-quit
omarchy-shell shell rescanPlugins
```

## Remove

**Remove in this order** so the keybinding is removed before the plugin directory is deleted:

```sh
~/.config/omarchy/plugins/thebenwalther.force-quit/install-keybinding.sh --remove
omarchy plugin remove thebenwalther.force-quit
```

## Implementation

- `Panel.qml`: the panel and bar widget inside `omarchy-shell` (`Panel` + `BarIconButton` + lazy `KeyboardPanel`). Reads `hyprctl clients -j` and samples `/proc/*/stat` to compute CPU like `top`.
- `Model.js`: pure helpers (parsing, CPU, process trees, app naming), with no QML, so they can be exercised with `node` against live output.
