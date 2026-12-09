# libinput-macos-trackpad

Patched Arch Linux `libinput` (`1.32.0-2.7`) package for Apple Silicon MacBook trackpads (SPI & MTP Force Touch), bringing macOS-grade pointer precision, scroll physics, and palm/thumb rejection to Linux/Wayland (GNOME / Omarchy):

1. **`01-custom-accel-restart.patch`** — Resets `last_time` on `custom_accelerator_restart()` in `src/filter-custom.c` so the first touch after >1 s of idle isn't accelerated as a 7 ms flick when using a custom macOS pointer acceleration curve. *(Based on [iam4x/omarchy-macbookpro-m1-trackpad](https://github.com/iam4x/omarchy-macbookpro-m1-trackpad).)*
2. **`02-wide-apple-edge-palm.patch`** — Re-enables `10 mm` left/right edge palm exclusion zones on wide Apple Force Touch trackpads (`width >= 110 mm`) and makes `tp_palm_detect_multifinger()` distance-aware (`dx <= 40 mm`, `dy <= 35 mm`) so a palm heel grazing the right edge while pointing in the center is rejected instead of triggering stray 2-finger scroll/pinch gestures.
3. **`03-horizontal-thumb-suppression.patch`** — Keeps horizontal resting/clicking thumbs in the bottom 15% (`major > minor`, threshold scaled to `AttrPalmSizeThreshold`, guarded to `QUIRK_MODEL_APPLE_TOUCHPAD`) jailed/suppressed across single-finger and multi-finger states so pre-click thumb rolling cannot escape jail, drag the cursor off target, or trigger accidental pinch gestures.
4. **`04-apple-palm-size-quirk.patch`** — Lowers `AttrPalmSizeThreshold` from `1600` to `900` directly in `quirks/50-system-apple.quirks` for `[Apple Laptop Touchpad (SPI)]` and `[Apple Laptop Touchpad (MTP)]` (matching upstream Apple Magic Trackpad v2), suppressing horizontal thumb centroid roll while preserving normal `BTN_LEFT` clickfinger clicks and index/middle fingers.
5. **`05-macos-scroll-momentum.patch`** — Two-stage macOS scroll momentum (`τ = 375 ms` exponential raw velocity decay, `120 Hz` / `8333 µs` display-synced tick pacing, `mm/s`-normalized physical thresholds) with direct `custom_accel_profile_scroll()` evaluation (zero tick #1 attenuation or finger-history lag), peel-off-resistant + active-brake launch estimation, same-direction flick chaining, and immediate touch-to-stop.
6. **`06-custom-accel-low-speed-precision.patch`** — Bumps `LIBINPUT_ACCEL_NPOINTS_MAX` from 64 to 256 for fine low-speed macOS curve grids (`step = 0.15`) and adds per-type velocity history smoothing with a relative + step-scaled floor cutoff (`max(0.35 * speed, min(2.5 * step, 0.5))`) so low-speed quantization jitter is smoothed without lagging fast flicks.
7. **`07-apple-default-scroll-curve.patch`** — Automatically supplies Apple's 256-point parametric `HIDScrollAccelCurves` (`scroll_speed = 0.3125`, DPI-normalized) on `QUIRK_MODEL_APPLE_TOUCHPAD` when a compositor (such as GNOME/Mutter) applies a `CUSTOM` acceleration profile with only `MOTION` points configured, so GNOME gets native macOS scroll acceleration + two-stage momentum instead of falling back to raw 1:1 unit scroll.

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
