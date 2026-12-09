# libinput-macos-trackpad

Patched Arch Linux `libinput` (`1.32.0-2.10`) package for Apple Silicon MacBook trackpads (SPI & MTP Force Touch), bringing macOS-grade pointer precision, calibrated scroll physics, live GNOME/Wayland tuning, and palm/thumb rejection to Linux (GNOME 51 / Omarchy, Hyprland, Sway).

For full technical architecture, `Mac14,7` telemetry calibration data, runtime config contract, and upstream rebasing instructions, see [`ARCHITECTURE.md`](ARCHITECTURE.md).

## Patches (`01`–`12`)

1. **`01-custom-accel-restart.patch`** — Resets `last_time` on `custom_accelerator_restart()` in `src/filter-custom.c` so the first touch after >1 s of idle isn't accelerated as a 7 ms flick when using a custom macOS pointer acceleration curve. *(Based on [iam4x/omarchy-macbookpro-m1-trackpad](https://github.com/iam4x/omarchy-macbookpro-m1-trackpad).)*
2. **`02-wide-apple-edge-palm.patch`** — Re-enables `10 mm` left/right edge palm exclusion zones on wide Apple Force Touch trackpads (`width >= 110 mm`) and makes `tp_palm_detect_multifinger()` distance-aware (`dx <= 40 mm`, `dy <= 35 mm`) so a palm heel grazing the right edge while pointing in the center is rejected instead of triggering stray 2-finger scroll/pinch gestures.
3. **`03-horizontal-thumb-suppression.patch`** — Keeps horizontal resting/clicking thumbs in the bottom 15% (`major > minor`, threshold scaled to `AttrPalmSizeThreshold`, guarded to `QUIRK_MODEL_APPLE_TOUCHPAD`) jailed/suppressed across single-finger and multi-finger states so pre-click thumb rolling cannot escape jail, drag the cursor off target, or trigger accidental pinch gestures.
4. **`04-apple-palm-size-quirk.patch`** — Lowers `AttrPalmSizeThreshold` from `1600` to `900` directly in `quirks/50-system-apple.quirks` for `[Apple Laptop Touchpad (SPI)]` and `[Apple Laptop Touchpad (MTP)]` (matching upstream Apple Magic Trackpad v2), suppressing horizontal thumb centroid roll while preserving normal `BTN_LEFT` clickfinger clicks and index/middle fingers.
5. **`05-macos-scroll-momentum.patch`** — Two-stage macOS scroll momentum (`τ = 375 ms` exponential raw velocity decay, `120 Hz` / `8333 µs` display-synced tick pacing, `mm/s`-normalized physical thresholds) with direct `custom_accel_profile_scroll()` evaluation (zero tick #1 attenuation or finger-history lag), peel-off-resistant + active-brake launch estimation, same-direction flick chaining, and immediate touch-to-stop.
6. **`06-custom-accel-low-speed-precision.patch`** — Bumps `LIBINPUT_ACCEL_NPOINTS_MAX` from 64 to 256 for fine low-speed macOS curve grids (`step = 0.15`) and adds per-type velocity history smoothing with a relative + step-scaled floor cutoff (`max(0.35 * speed, min(2.5 * step, 0.5))`) so low-speed quantization jitter is smoothed without lagging fast flicks.
7. **`07-apple-default-scroll-curve.patch`** — Automatically supplies Apple's 256-point parametric `HIDScrollAccelCurves` (`scroll_speed = 0.3125`, DPI-normalized, scaled by `baseline_gain = 0.65` for Wayland pacing) on `QUIRK_MODEL_APPLE_TOUCHPAD` when a compositor (such as stock GNOME/Mutter) applies a `CUSTOM` acceleration profile with only `MOTION` points configured.
8. **`08-macos-scroll-gesture-responsiveness.patch`** — Lowers Apple 2-finger parallel scroll start deadzone from `1.5 mm` to `0.5 mm`, emits frame-1 scroll delta instead of dropping `SCROLL_START`, tightens scroll axis lock (`50 ms`, `22°`/`68°` pre-lock cone, `8 mm` diagonal breakout), cuts scroll→pointer 2→1 finger switch timeout from `100 ms` to `40 ms`, and adds inter-finger distance-delta pinch disambiguation (`|Δd| >= 2.0 mm` and `> 0.6 * |Δcenter|`, `180 ms` window).
9. **`09-apple-two-phase-dwt.patch`** — Splits disable-while-typing on Apple pads into two zones: full `500 ms` typing lockout in the outer palm/thumb zones (left/right `18 mm` edges, bottom `15%`, or contact size `>= 450`) and fast `100 ms` recovery for brand-new upright fingertips in the center active area once keys are released.
10. **`10-apple-force-click-pinning.patch`** — Keeps `ABS_MT_PRESSURE` enabled on Apple Force Touch pads exclusively as a dedicated force channel (leaving legacy pressure-as-size touch/palm disabled), adds calibrated pre-click force-ramp micro-pinning (`force >= 55 && dP/dt >= 1.0 u/ms` or `>= 75`, `120 ms` / `1.5 mm`), adds `45 ms` / `1.2 mm` post-release micro-pinning to eliminate button-release rebound drift, and isolates the lower clicking thumb out of pointer deltas during thumb-click + index-finger drags.
11. **`11-apple-geometry-palm-thumb.patch`** — Consumes `ABS_MT_WIDTH_MAJOR/MINOR` and `ABS_MT_ORIENTATION` on Apple Force Touch pads to reject wide palm halos (`width_major >= 2500`, vs upright fingertip p95 `1868`) in the outer `18 mm` side / `8 mm` top edges on frame 1 and catch light resting/clicking bottom-15% thumbs (`tmaj < 350`) immediately via width-halo + orientation.
12. **`12-apple-live-scroll-config.patch`** — Performs a single cached `stat()` mtime check on `~/.config/omarchy-gnome/trackpad.conf` at each 2-finger scroll start (`scroll_speed`, `momentum`, `momentum_tau_ms`), enabling instant zero-logout scroll speed & momentum tuning from GNOME / Omarchy Control Center or CLI without patching Mutter.

## Live Runtime Scroll Configuration (Optional)

Write `~/.config/omarchy-gnome/trackpad.conf` (managed automatically by `omarchy-gnome` / `omarchy-panel` Control Center):

```ini
scroll_speed=1.00
momentum=1
momentum_tau_ms=375
```

Changes take effect on the very next 2-finger scroll without logging out. If the file is absent, calibrated defaults (`1.00`, `1`, `375`) are used automatically.

## Build & Install (Arch / Omarchy)

```bash
git clone https://github.com/mdlockyer/libinput-macos-trackpad
cd libinput-macos-trackpad
makepkg -si
```

Log out and back in for your Wayland compositor (GNOME / Mutter, Hyprland, Sway) to load the updated `libinput.so`.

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
