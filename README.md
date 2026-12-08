# libinput-macos-trackpad

Patched Arch Linux `libinput` (`1.32.0-2.2`) package for Apple Silicon MacBook trackpads (SPI & MTP Force Touch), fixing four common pain points under Linux/Wayland (Hyprland / Omarchy):

1. **`01-custom-accel-restart.patch`** — Resets `last_time` on `custom_accelerator_restart()` in `src/filter-custom.c` so the first touch after >1 s of idle isn't accelerated as a 7 ms flick when using a custom macOS pointer acceleration curve. *(Based on [iam4x/omarchy-macbookpro-m1-trackpad](https://github.com/iam4x/omarchy-macbookpro-m1-trackpad).)*
2. **`02-wide-apple-edge-palm.patch`** — Re-enables `10 mm` left/right edge palm exclusion zones on wide Apple Force Touch trackpads (`width >= 110 mm`) and makes `tp_palm_detect_multifinger()` distance-aware (`dx <= 40 mm`, `dy <= 35 mm`) so a palm heel grazing the right edge while pointing in the center is rejected instead of triggering stray 2-finger scroll/pinch gestures.
3. **`03-horizontal-thumb-suppression.patch`** — Keeps horizontal resting/clicking thumbs in the bottom 15% (`major > minor && major >= 350`) jailed/suppressed across single-finger and multi-finger states so pre-click thumb rolling cannot escape jail, drag the cursor off target, or trigger accidental pinch gestures.
4. **`04-apple-palm-size-quirk.patch`** — Lowers `AttrPalmSizeThreshold` from `1600` to `900` directly in `quirks/50-system-apple.quirks` for `[Apple Laptop Touchpad (SPI)]` and `[Apple Laptop Touchpad (MTP)]` (matching upstream Apple Magic Trackpad v2), suppressing horizontal thumb centroid roll while preserving normal `BTN_LEFT` clickfinger clicks and index/middle fingers.

## Build & Install (Arch / Omarchy)

```bash
git clone https://github.com/mdlockyer/libinput-macos-trackpad
cd libinput-macos-trackpad
makepkg -si
```

Log out and back in for your Wayland compositor (Hyprland / Sway / etc.) to load the updated `libinput.so`.

## Pinning Against System Updates (Optional)

If you want `pacman -Syu` / `omarchy update` to skip overwriting your patched build until you rebuild it for a newer upstream `libinput`, add `libinput` to `IgnorePkg` in `/etc/pacman.conf`:

```ini
IgnorePkg = libinput
```

## Restore Stock `libinput`

```bash
./uninstall.sh
```

Then log out and back in.
