# macOS Dock Plasmoid for KDE Plasma 6

**English** | [Deutsch](README.de.md) | [Français](README.fr.md)

A standalone macOS-style dock for Plasma 6 with magnification, task
management, window controls, and a blurred background that follows the Qt
color scheme.

## Features

- Smooth macOS-style icon magnification on hover
- Fine-grained animation settings for magnification response and damping,
  click and launch bounce height, Dock reveal/hide timing, group popup bounce,
  and folder hover zoom
- Drag-and-drop reordering of launchers and starters with mouse interaction
- Android-style app groups: drop one app onto the center of another, then open
  the animated grid or list to launch, rename, remove, or ungroup its apps;
  pinned launchers work whether their applications are open or closed,
  including matching Wine/Proton `.exe` windows to their desktop launchers
- Optional Downloads/folder stacks with a macOS-style file popover; drag
  folders from the file manager onto the Dock to add more, and select list,
  grid, or fan layout in the widget settings
- Optional progress rings for Plasma jobs and Unity-compatible downloads on
  application icons and matching folder stacks
- Optional KDE Connect badges for recently received links and files; links
  are associated with the system's default browser
- Optional theme-aware Trash with empty/full state and file drop support
- Optional power/session menu with capability-aware sleep, restart, shutdown,
  screen-lock, and logout actions
- Optional virtual desktop switcher on the left or right, with numbers or
  Plasma's desktop names and a persistent button for creating more desktops
- Interactive live window previews on hover with per-window activation and close controls
- Launchers and running applications in a unified task manager
- Context-menu actions to open new windows and minimize, maximize, restore, or
  close individual and grouped windows
- Safe KWin window picker for force-quitting unresponsive windows
- Automatic hiding when a window is maximized
- Windows that are neither maximized nor fullscreen cannot go under the Dock, like on
  macOS (KWin script installed by `install.sh`, can be turned off in the settings;
  maximized and fullscreen windows are never moved or resized)
- Fullscreen-safe stacking and forced hiding for media players such as mpv and
  Dragon Player
- Configurable bottom, left, or right placement, always centered on the edge
- Animated slide-in and slide-out at every supported screen edge
- Background, border, and activity indicators based on the Qt system palette
- Theme or custom background color with configurable rounding, border, shadow,
  highlight, and blur
- Precise rounded blur region without a rectangular hover background
- Complete German, US English, and French interface selected from the system language

## Spotlight and Siri AI

- **Spotlight**: a "Search or Ask" bar and results panel modelled on macOS 27, opened with the Windows key, Alt+Space, by typing on the desktop, or from the dock icon. The glass background follows the Liquid Glass settings. The button on the left of the bar cycles through *default* (apps, then AI) → *apps* → *files* → *clipboard*; a double click returns to default. A Favorites category (star) is available.
- **Siri AI**: a chat app with a conversation history (Gemini, GLM via OpenCode, or any OpenAI-compatible service).
- **Credentials**: stored only in the local Plasma configuration (`~/.config`), never in the repository, and excluded from "Copy style". Enter them in the settings, tab *Credentials*.
- `install.sh` copies `spotlight-integration.sh` to `~/.local/share/macosdock/` and runs it: the Windows key opens Spotlight and KRunner is masked. Undo with `~/.local/share/macosdock/spotlight-integration.sh disable`, or skip the step with `MACOSDOCK_SKIP_SPOTLIGHT=1 ./install.sh`. Log out and back in once.
- The free GLM model is reachable only through the `opencode` command (opencode.ai); Gemini needs a free key from aistudio.google.com/apikey.

### Attachments and screenshots

- **Attachments**: in the Siri AI app and in the Spotlight conversation window, press `Ctrl+V` to attach an image or files (copied from a screenshot, a browser, or the file manager), or use the `+` button. An image shows a preview, any other file a type icon (PDF, Word, spreadsheet…). An image can be sent without any text, and a click on an image, in the conversation or on its preview above the writing bar before sending, opens it full size (click outside, the cross, or `Esc` to close). Images are sent to Gemini and OpenAI-compatible services; the `opencode` command only receives text.
- **Screenshot → Ask Siri**: the plugin has its own capture interface, with a single **Ask Siri** button instead of the annotation toolbar of Spectacle (that toolbar belongs to Spectacle and cannot be changed or hidden by the plasmoid). Drag to choose an area (`Enter` takes the whole screen, `Esc` cancels), then click **Ask Siri**: the Spotlight conversation window opens with the image above the writing bar, ready to be sent with or without text.
- **Starting a capture**: right-click the `+` button of the Spotlight conversation window and choose *Screenshot to Ask Siri…*, or bind a keyboard shortcut to this command (System Settings → Keyboard → Shortcuts → Add New → Command or Script):

  ```bash
  dbus-send --session --type=method_call --dest=org.macosdock.Spotlight /Spotlight org.macosdock.Spotlight.screenshot
  ```

  To use your usual screenshot key (for example `Print`) for it, first remove that key from the *Spectacle* entry in the same shortcut settings, then assign it to the command above.
- **Requirement**: [Spectacle](https://apps.kde.org/spectacle/) must stay installed: it takes the picture in the background, without showing its own interface, because a plasmoid cannot read the screen by itself on Wayland.

## Requirements

- KDE Plasma 6
- Qt 6 with Qt Quick/QML
- KDE Frameworks 6 WindowSystem, Service, Solid, I18n, and KIO
- CMake and a C++17 compiler
- Gettext (`msgfmt`) for the translation catalogs

KDE Connect is optional. When it is not installed or running, the recent-share
integration remains inactive without affecting the Dock.

On Arch Linux, the build dependencies can be installed with:

```bash
sudo pacman -S --needed base-devel cmake gettext qt6-declarative qt6-shadertools kservice kwindowsystem solid ki18n kio
```

## Installation

```bash
git clone https://github.com/DomiLuebben/macOS-Dock-Plasmoid-Plasma-6.git
cd macOS-Dock-Plasmoid-Plasma-6
./install.sh
systemctl --user restart plasma-plasmashell.service
```

The installation script first builds the small native QML module used for the
blur region, KWin window actions, and optional integrations, then installs or
updates the plasmoid.

After choosing “Force Quit Application…”, the pointer becomes a window picker.
Select the unresponsive window or press `Esc` to cancel.

After installation, add **macOS Dock Task Manager** directly to the desktop
through the widget picker. Do not put it in a Plasma panel: the minimal,
invisible desktop widget only stores settings, while the Dock runs in its own
transparent window. Choose bottom, left, or right in the widget settings; the
Dock stays centered along the selected screen edge.

To create an app group, drag an app onto the center of another app. The target
expands immediately; release to group them. Dropping between icons still
reorders the Dock. Grouped apps keep Plasma's native running-task and minimize
behavior. If a grouped application owns several windows, selecting it opens a
nested window list instead of minimizing an arbitrary window. Choose the
Android-style grid or the compact list in the widget settings.

When upgrading from an older version, first remove the Dock from its previous
Plasma panel. If that panel was created only for the Dock, remove the entire
panel. Then add the widget directly to the desktop.

## macOS-style minimize animation

For the same window minimize animation as on macOS, open **System Settings → Animations**, set the effect for **minimizing windows** to **Magic Lamp**, and set the **animation duration** to **150 ms**.

## License

GPL-2.0-or-later
