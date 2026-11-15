# AGENTS.md

Guidance for coding agents working on MinimalPlus, a Connect IQ watch face for the Garmin Forerunner 735XT, written in Monkey C.

## Target device

- **Forerunner 735XT** (`fr735xt`): 215×180 semi-round MIP screen, 14-color palette, 64 KB memory limit for watch faces.
- **API ceiling is 2.4.1.** The device ships as three part numbers, one of which stops at Connect IQ 2.4.1 (see `~/.Garmin/ConnectIQ/Devices/fr735xt/compiler.json`). Check the "API Level" of every Toybox call in the SDK docs (`<sdk>/doc/Toybox/`) before using it. `manifest.xml` sets `minApiLevel="2.4.0"`.
- No vector fonts and no text rotation: all text uses bitmap fonts with one fixed size each.
- The watch shows private-use code points as boxes (the simulator doesn't), so icon glyphs are renumbered to `A` by `make fonts`.

## Commands

| Command | What it does |
|---|---|
| `make build` | Debug build to `bin/garmin-watchface-fr735xt.prg` |
| `make run [THEME=n] [LEFT_EDGE=n]` | Builds, starts the simulator if needed, and pushes the app with its settings definition. The overrides set those settings' defaults for one run and clear the simulator's stored settings. |
| `make install [THEME=n] [LEFT_EDGE=n]` | Sideloads "MinimalPlus Dev" (release build, real app ID) to a watch connected over USB, and resets its stored settings so the defaults apply |
| `make package [BETA=1]` | Builds the store `.iq`. `BETA=1` builds it under the beta app ID (`BETA_APP_ID` in the `Makefile`). |
| `make fonts [FONT_SPECS="name:size:variant"]` | Regenerates bitmap fonts in `resources/fonts` with `fontbm` and ImageMagick. The output is committed. |

Setting values match the `listEntry` values in `resources/settings/settings.xml`. Theme: 0 Classic, 1 Blue, 2 Casio LCD. Left edge: 0 None, 1 Steps, 2 Heart rate.

- The simulator runs in a container (`~/git_tree/connectiq-sdk-manager-container/ciq`), which needs Docker running. It shares only `~/.Garmin` with the host, so files exchanged with it go there.
- Agents can't see the simulator screen. A run that ends at `timeout` (exit 124) means the app loaded; a quick clean exit means the simulator went away. Ask the user to check anything visual.
- The simulator files every build of this app under one name, `GARMIN-WATCHFACE-FR735XT`, so a stored `.SET` overrides changed defaults until it's deleted. `make run` handles this for overrides.
- There are no automated tests. Verify with `make build` and `make run`, then ask the user to check visually.

## Code layout

- `source/App.mc`: the app. Forwards `onSettingsChanged` to the view.
- `source/View.mc`: `WatchFaceView`. Clears the screen in the theme's colors and draws the parts below. Creates the left edge bar only when the setting asks for one.
- `source/DateTimeView.mc`: time, date and AM/PM, positioned from the time label.
- `source/StatusBarView.mc`: battery, Bluetooth alert and notification icon.
- `source/EdgeBarView.mc`: base class for left edge bars: segmented bar, icon at its foot, value beside it. Subclasses (`StepsBarView`, `HeartRateBarView`) only supply an icon font and a `read()` that sets `_value` and `_fill` (0–1).
- `source/Theme.mc`: theme colors (`background`, `time`, `secondary`, `muted`, `alert`), chosen by the `Theme` setting.
- `source/Screen.mc`: geometry of the round edge (`leftEdge`, `rightEdge`, `edgeRadius`).
- `resources/settings/`: `properties.xml` (defaults) and `settings.xml` (the settings screen).
- `resources/fonts/fonts.xml`: font registrations. Each `filter` lists the only characters kept in the build.

## Conventions

- Constants not used elsewhere are `private const` in their class. Modules can't have `private` members, so a module-only value becomes a local variable.
- Align text to text or icons by **font baseline** (`Graphics.getFontAscent`), never by label boxes or line heights.
- Colors come from `Theme` roles, never hard-coded in views.
- Keep comments short and about why, not what.
- Pen width persists on `dc`: reset it to 1 after drawing with another width.

## Fonts

A character must be in **both** places to show up, or it draws as a box:
1. The font's character list in the `Makefile` (`CHARS_*`), followed by `make fonts`.
2. The font's `filter` in `resources/fonts/fonts.xml`.

Font licenses are in `fonts/` (DSEG: OFL; DejaVu; Font Awesome). Values copied from `.fnt` files into code, like `DATE_FONT_ASCENT`, need updating when a font's size changes.

## Git

- Work on a branch, never directly on `main`. Commit only when asked.
- Conventional commit messages (`feat:`, `fix:`, `build:`, `docs:`, `refactor:`). **No `Co-Authored-By` or other attribution trailers.**
- Merge to `main` with `git merge --ff-only`.
- Never push: pushes need the maintainer's hardware key.
- Never commit temporary changes to `properties.xml` defaults; use the `THEME`/`LEFT_EDGE` overrides instead.

## Distribution

- **Store beta** (app ID `BETA_APP_ID`): installed from the Connect IQ store, with the settings screen in the phone app. Updated by uploading `make package BETA=1` output with a higher version number, which the maintainer does.
- **Sideloaded dev face** (real app ID, named "MinimalPlus Dev"): `make install`. No settings screen, so use the overrides.
- The signing key is `~/.garmin/developer_key.der`, outside the repo. Never print or copy it.
