# Fenster-Bahn / Window Rail

> Ein Fenster-Übersichts-Overlay für Omarchy – eine vertikale „Bahn“ in der Mitte des Bildschirms, die **alle** Fenster als Live-Vorschau zeigt.
>
> A window-overview overlay for Omarchy – a vertical “rail” in the middle of the screen that shows **all** your windows as live previews.

![Fenster-Bahn – offene Bahn mit Live-Fenstervorschau](screenshots/windowrail.png)

<details>
<summary>Umgebung / context (Omarchy-Desktop, Menü, OmaWrite)</summary>

![Omarchy-Menü](screenshots/omarchy-menu.png)

![OmaWrite](screenshots/omawrite.png)

![Desktop](screenshots/desktop.png)

</details>

---

## Deutsch

Mit **`SUPER + R`** öffnet sich mittig eine Bahn über die volle Bildschirmhöhe (Breite = 50 % des Monitors), über allem. Sie zeigt **alle offenen Fenster** – über alle Workspaces, inklusive minimierter aus dem Dock – als Live-Vorschau, in Kartengröße passend zum Seitenverhältnis des Displays.

**Bedienung**
- **Mausrad** oder **↑ / ↓** = durch die Fenster blättern; die mittlere Karte ist ausgewählt (oranger Rahmen).
- **Klick** auf eine Karte oder **Enter** = Fenster auf den aktuellen Workspace holen, **schwebend + maximiert unter der Bar** öffnen und fokussieren; die Bahn schließt.
- **Esc** oder Klick neben die Bahn = schließen.

**Eigenschaften**
- Alle Farben folgen automatisch dem **aktiven Theme** (Akzent, Hintergrund, Rahmen).
- Eigene Beschriftungen in **Deutsch/Englisch** (i18n), je nach Systemsprache.
- Kein eigenständiger Prozess – läuft als Overlay-Plugin in `omarchy-shell`.

---

## English

Press **`SUPER + R`** to open a vertical rail, centered, spanning the full screen height (50 % of the monitor width), above everything. It shows **all open windows** – across every workspace, including minimized ones from the dock – as live previews, sized to the display’s aspect ratio.

**Controls**
- **Mouse wheel** or **↑ / ↓** = browse the windows; the middle card is selected (accent-colored border).
- **Click** a card or press **Enter** = bring that window to the current workspace, open it **floating + maximized under the bar**, and focus it; the rail closes.
- **Esc** or click outside the rail = close.

**Highlights**
- All colors automatically follow the **active theme** (accent, background, borders).
- Built-in **German/English** strings (i18n), following your system language.
- No separate process – runs as an overlay plugin inside `omarchy-shell`.

---

## Installation / Install
```bash
omarchy plugin add https://github.com/3dk-project-fds/omarchy-windowrail.git --enable
```

## Removal / Entfernen
```bash
omarchy plugin remove 3dk.windowrail
```

> This only uninstalls the plugin. Your global keybinding in `~/.config/hypr/bindings.lua` is not touched by the plugin — remove that line yourself if you no longer need it.

## Dependencies
- Omarchy shell (`omarchy-shell`), Hyprland
- Quickshell Screencopy (`Quickshell.Wayland._Screencopy`) for the live previews
- No external binaries, no network calls

## Keybinding
The plugin does **not** register a global shortcut on its own. Add it once to `~/.config/hypr/bindings.lua`, then `hyprctl reload`:
```lua
o.bind("SUPER + R", "Fenster-Bahn", "omarchy-shell shell toggle 3dk.windowrail")
```

## Anpassung / Tweaking
In `Overlay.qml` oben konfigurierbar:
- `railWidth`-Anteil (Standard: 50 %), `stripWidth` (Seitenlinien)
- Farben kommen aus `Commons.Color` (Theme)
- Rail width ratio, strip width and colors are all set via theme roles in `Overlay.qml`

## Requirements
- Omarchy (`omarchy-shell` running)
- Hyprland
- Live window previews use Quickshell Screencopy (`Quickshell.Wayland._Screencopy`)


## Lizenz / License
MIT
