# OmniHW

**OmniHW** is a very opinionated fork of [OmniWM](https://github.com/OmniNull/OmniWM). It breaks so many of Niri's rules that it should have been called OmniPages, but my initials happened to fit, and OmniHW made me laugh.

I made it for my own use. I struggled with, and almost regretted, buying an overpowered 55-inch 4K monitor (no, it's not a TV). This makes my life easier, and it will probably help others too: finance bros and sis, design engineers, architects, and everyone who bought all that screen real estate and forgot they still have a laptop.

BSP is for the coders, Niri is for the artists, and Pages is for the overwhelmed.

## What's different from OmniWM

- **Pages instead of an endless strip.** Columns are grouped into pages of up to Visible Containers. Moving focus past the last column shows the next page, whole. Nothing is ever half visible.
- **The outer gaps are a hard edge.** Pages always fill the area inside them: opening, closing, moving or resizing a window refits the page, and changing pages never resizes anything.
- **One resize rule.** A resized column keeps its size; the others on the page share what's left.
- **Visible Containers per workspace**, remembered for each display.
- **Padding presets.** Named per-display edge padding that a workspace picks in its settings, plus a hotkey to cycle through them.
- **New windows open last**, so the pages before them stay put. Optionally, once a page is full, new windows open as a tab instead (Tab When VC Full).
- **Floating windows inside the area.** A new floating window that would open over the margins opens centered in the area instead; turn on Center New Floating Windows and every new floating window opens centered. Three commands for the focused floating window, all measured inside its workspace's area: Size and Center (a share of the area, 60 % by default), Center, and Center at Bottom.
- **Dimming that dims.** Dim mode darkens everything behind the focused window with one dark layer per display, a real brightness change instead of macOS's per-window brightness offset, with one strength for Dark mode and one for Light mode.
- **Smaller extras:** a hotkey to cycle the focus feedback (border, dim or off); scratchpad auto-hide; a width floor for apps that refuse to shrink; bar widgets in [`config/`](config/) that show the workspace's padding preset (click to cycle) and its Visible Containers count on the display it's on.
- **Less app.** Settings that only make sense in a scrolling strip are greyed out. The updater, Window Switcher, Community, Welcome and Sponsors windows and the translations are gone; the UI is English only.

Dwindle (BSP), the bar, scripting and the CLI work as in OmniWM. For those, [OmniWM's documentation](https://omniwm.app/guides/quick-start/) still applies.

## Install

You need an Apple Silicon Mac on macOS 26 or later.

**From a release.** Download `OmniHW.zip` from [Releases](https://github.com/hanswug/omnihw/releases), unzip it and move `OmniHW.app` to `~/Applications`. The app is self-signed, not notarized, so macOS blocks the first launch: clear the download flag with `xattr -dr com.apple.quarantine ~/Applications/OmniHW.app`, then open it. Grant Accessibility access when macOS asks.

**From source.** You also need [Nix](https://nixos.org) or [Lix](https://lix.systems).

```bash
make setup    # builds GhosttyKit and the pinned formatter and linter
make run      # builds, signs and installs ~/Applications/OmniHW.app, then launches it
```

Without a code-signing identity the build is signed ad hoc, and macOS may ask for Accessibility again after each rebuild. To sign with a certificate of your own, set `OMNIWM_SIGNING_IDENTITY` to its name before `make run`.

OmniHW and OmniWM can't run at the same time; quit OmniWM first (`make run` does it for you).

## Configure

Use the Settings window, or edit `~/.config/omnihw/settings.luau` directly. Scripts go in `~/.config/omnihw/init.luau`. The CLI ships inside the app at `OmniHW.app/Contents/MacOS/omnihwctl`.

[`config/`](config/) holds my own config, mostly for the hotkeys and the bar.

## Feedback

Issues are open if you run into something. OmniHW is a one-person project for my own use, so I don't take pull requests.

## License

GPL-2.0, like OmniWM. See [LICENSE](LICENSE). OmniHW is a fork of [OmniWM](https://github.com/OmniNull/OmniWM) by OmniNull, based on its v0.9.0 release; the license headers are kept. Built with my friend Claudio.
