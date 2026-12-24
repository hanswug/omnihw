# OmniHW

**OmniHW** is a very opinionated fork of [OmniWM](https://github.com/OmniNull/OmniWM). It breaks so many of Niri's rules that it should have been called OmniPages, but my initials happened to fit, and OmniHW made me laugh.

I made it for my own use. I struggled with, and almost regretted, buying an overpowered 55-inch 4K monitor (no, it's not a TV). This makes my life easier, and it will probably help others too: finance bros and sis, design engineers, architects, and everyone who bought all that screen real estate and forgot they still have a laptop.

BSP is for the coders, Niri is for the artists, and Pages is for the overwhelmed.

## What's different from OmniWM

- **Pages instead of an endless strip.** Columns are grouped into pages of up to Visible Containers. Moving focus past the last column shows the next page, whole. Nothing is ever half visible.
- **The outer gaps are a hard edge.** Pages always fill the area inside them: opening, closing, moving or resizing a window refits the page, and changing pages never resizes anything.
- **One resize rule.** A resized column keeps its size; the others on the page share what's left.
- **Visible Containers per workspace**, remembered for each display: each workspace says how many columns fit on screen, and the layout fills them, so the ultrawide can show more than the laptop.
- **Padding presets.** Named per-display edge padding that a workspace picks in its settings, plus a hotkey to cycle through them.
- **Where and how new windows open**, per workspace and display. Where: first, last, left or right of the focused column, or on it. How: in their own column, tabbed or stacked. Out of the box they open last in their own column, so the pages before them stay put. With Join When VC Full they get their own column until the page is full, then join one.
- **Floating windows inside the area.** A new floating window that would open over the margins opens centered in the area instead; turn on Center New Floating Windows and every new floating window opens centered. Three commands for the focused floating window, all measured inside its workspace's area: Size and Center (a share of the area, 60 % by default), Center, and Center at Bottom. A window you toggle to floating shrinks to 90 % and drops one title bar, so you can tell it's floating, and comes to the front.
- **Scratchpads that place themselves.** With Auto Move on, each slot says where its windows go every time it's shown: left, middle or right, top, middle or bottom (or left where they are), with or without the outer gaps, so a scratchpad can live in a band a padding preset keeps free. Several windows cascade one title bar apart, the one you used last on top. Auto-fit gives each window the share of the area it had when you last hid it, so it scales between displays and presets. Your YouTube PWA parked in a corner, Obsidian sliding in on the right, five Finder windows cascaded on the left for Cmd+`: one row each.
- **Scratchpad auto-hide is about your workspace.** With auto-hide on, a shown scratchpad hides when a tiled window gets focus, and only then: tiles are the workspace you're going back to. A floating window that appears (Settings, Calculator, a password popup) or that you click leaves it open, and so does the focus OmniHW restores after a workspace switch. OmniWM 0.9.6 has its own opt-in scratchpad auto-hide that hides for any newly focused window and then lists exceptions. OmniHW's came earlier and uses one rule instead.
- **A HUD for state you can't see.** A short message in the middle of the display you're working on when a key or command changes something: fullscreen, full span, Visible Containers, padding preset, layout, the workspace ("Workspace 2 · 2 of 6"), the page ("Page 2 of 3"), floating or tiled, a new window landing as a tab or on another page, an app refusing a width ("Safari: minimum 640"). It only fires for keys and commands, never for swipes, and it replaces OmniWM's column toast.
- **Dimming that dims.** Dim mode darkens everything behind the focused window with one dark layer per display, a real brightness change instead of macOS's per-window brightness offset, with one strength for Dark mode and one for Light mode.
- **Smaller extras:** a hotkey to cycle the focus feedback (border, dim or off); scratchpad auto-hide; status-menu tiles for Center Floats, Hide Scratchpads and Move Scratchpads; a width floor for apps that refuse to shrink; bar widgets in [`config/`](config/) for the workspace on that display: its padding preset, its Visible Containers count, and where and how new windows open. Click one for the next value, or right-click for the list.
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
