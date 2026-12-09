# `libinput-macos-trackpad` Architecture, Calibration & Maintenance Guide

Technical documentation for the 12-patch `libinput` (`1.32.0-2.10`) series engineered for Apple Silicon MacBook Pro Force Touch trackpads (`SPI` and `MTP`, calibrated on `Mac14,7` `05AC:0354`) on Arch Linux / Wayland (GNOME 51 + stock `mutter`, Hyprland, Sway).

---

## 1. Patch Series Overview & Dependency Order

All patches apply cleanly with `patch -Np1 --fuzz=0` against upstream `libinput` tag `1.32.0`. Every Apple-specific heuristic is guarded by `QUIRK_MODEL_APPLE_TOUCHPAD` so non-Apple touchpads remain 100% stock.

| # | Patch File | Files Modified | Role |
|---|---|---|---|
| `01` | `01-custom-accel-restart.patch` | `src/filter-custom.c` | Reset `cf->last_time = time` on `custom_accelerator_restart()` to prevent post-idle velocity spikes |
| `02` | `02-wide-apple-edge-palm.patch` | `src/evdev-mt-touchpad.c` | 10 mm left/right palm zones on wide Apple pads (`width >= 110 mm`) + distance-aware `tp_palm_detect_multifinger()` (`dx <= 40 mm && dy <= 35 mm`) |
| `03` | `03-horizontal-thumb-suppression.patch` | `src/evdev-mt-touchpad-thumb.c` | Bottom-15% horizontal thumb jail (`major > minor`, threshold scaled to `AttrPalmSizeThreshold`), `tp_thumb_has_finger_above()` (`>15 mm`), `!tp_gesture_is_active()` guard, no same-frame `SUPPRESSED -> DEAD` double-escalation |
| `04` | `04-apple-palm-size-quirk.patch` | `quirks/50-system-apple.quirks` | Lower `AttrPalmSizeThreshold` from `1600` to `900` on `[Apple Laptop Touchpad (SPI)]` and `[Apple Laptop Touchpad (MTP)]` (preserving `AttrTouchSizeRange=150:130`) |
| `05` | `05-macos-scroll-momentum.patch` | `src/evdev-mt-touchpad{-gestures,}.{c,h}` | Two-stage macOS scroll momentum (`τ = 375 ms` raw decay evaluated directly via `custom_accel_profile_scroll()` at `120 Hz` / `8333 µs`), physical `mm/s` thresholds (`15.0 / 1.5 / 360.0`), peel-off + active-brake launch estimation, `350 ms` flick chaining (`0.75×`), locked-axis launch masking, touch-to-stop, suspend/arbitration cleanup |
| `06` | `06-custom-accel-low-speed-precision.patch` | `src/filter-custom.c`, `src/libinput-private.h` | Raise `LIBINPUT_ACCEL_NPOINTS_MAX` `64 -> 256` (`step = 0.15`) + per-type velocity history smoothing with relative & step-scaled floor (`max(0.35 * speed, min(2.5 * step, 0.5))`) |
| `07` | `07-apple-default-scroll-curve.patch` | `src/evdev-mt-touchpad.c` | Intercept `set_accel_config` so when a compositor (GNOME/Mutter) supplies `CUSTOM` `MOTION` points with `custom.scroll == NULL`, Apple pads receive Apple's 256-point `HIDScrollAccelCurves` (`scroll_speed=0.3125`, DPI-scaled, `baseline_gain=0.65` for Wayland pacing) |
| `08` | `08-macos-scroll-gesture-responsiveness.patch` | `src/evdev-mt-touchpad-gestures.c` | 0.5 mm 2fg parallel scroll start + frame-1 delta emit, tighter axis lock (`50 ms / 25 ms`, `22°–68°` cone, `8.0 mm` diagonal breakout), `40 ms` 2→1 scroll→point handoff, distance-delta pinch disambiguation (`|Δd| >= 2.0 mm && |Δd| > 0.6 * |Δcenter|`, `180 ms` window) |
| `09` | `09-apple-two-phase-dwt.patch` | `src/evdev-mt-touchpad.c` | Two-phase zone DWT: full `500 ms` lockout in outer `18 mm` edges, bottom `15%`, large contacts (`>= 450`), held keys, or in-progress touches; fast `100 ms` recovery for new upright center fingertips once keys release |
| `10` | `10-apple-force-click-pinning.patch` | `src/evdev-mt-touchpad{-gestures,}.{c,h}` | Keep `ABS_MT_PRESSURE` enabled exclusively as `t->force` (explicitly guarding legacy `tp_init_pressure()` & `tp_init_palmdetect_pressure()`), pre-click force-ramp micro-pin (`(force >= 55 && dP/dt >= 1.0) || force >= 75` while `speed < 25 mm/s`, `120 ms` / `1.5 mm`, auto-unpin `< 45`), `45 ms` / `1.2 mm` post-release micro-pin, and click-and-drag lower-thumb isolation |
| `11` | `11-apple-geometry-palm-thumb.patch` | `src/evdev-frame.h`, `src/evdev-mt-touchpad{-thumb,}.{c,h}` | Add `EVDEV_ABS_MT_WIDTH_MAJOR/MINOR`, read `WIDTH_MAJOR/MINOR` + `ORIENTATION`: reject `width_major >= 2500` palm halos in outer `18 mm` side / `8 mm` top edges on frame 1 (excluding bottom 15%) and classify light bottom-15% thumbs (`tmaj < 350`) via `width_major >= 2500 || (width_major >= 2200 && |ori| >= 8000)` |
| `12` | `12-apple-live-scroll-config.patch` | `src/evdev-mt-touchpad{-gestures,}.{c,h}` | Cached `stat()` mtime reload of `~/.config/omarchy-gnome/trackpad.conf` (`scroll_speed`, `momentum`, `momentum_tau_ms`) once per `tp_gesture_init_scroll()` (plus init & `set_accel_config`) for instant zero-logout tuning with stock Mutter |

---

## 2. Runtime Config Contract (Patch `12`)

Path resolution order (skipped if `geteuid() != getuid()` or path is not absolute):
1. `$OMARCHY_TRACKPAD_CONF` (testing / custom override)
2. `$XDG_CONFIG_HOME/omarchy-gnome/trackpad.conf`
3. `$HOME/.config/omarchy-gnome/trackpad.conf`

Format (flat `key=value`, `#` comments, `<= 4 KiB`, atomic write via temp file + `rename` recommended):

```ini
scroll_speed=1.00
momentum=1
momentum_tau_ms=375
```

| Key | Accepted Values | Clamped Bounds | Default | Effect |
|---|---|---|---|---|
| `scroll_speed` | float | `[0.20, 3.00]` | `1.00` | Multiplies both live `tp_filter_scroll()` and momentum `tp_filter_scroll_momentum()` deltas equally (works across `custom`, `adaptive`, and `flat` profiles) |
| `momentum` | `0/1`, `false/true`, `off/on`, `no/yes` | bool | `1` (on) | When `0`, `tp_scroll_momentum_start()` immediately sends `evdev_stop_scroll()` with zero coast |
| `momentum_tau_ms` | float (ms) | `[150.0, 650.0]` | `375.0` | Exponential raw-velocity decay time constant (`Short=250`, `macOS=375`, `Long=500`) |

When the file is absent (e.g. GDM greeter or standalone `libinput-macos-trackpad` installs), defaults apply silently with zero error logging.

---

## 3. Hardware Calibration Reference (`Mac14,7`, `05AC:0354`)

Calibrated from a 93.4-second / 11,241-frame `libinput record` capture of `/dev/input/event2`:
- **Active surface:** `128.4 × 78.4 mm`, resolution `98 units/mm` (`2489 DPI`), `120 Hz` report rate.
- **Force (`ABS_MT_PRESSURE`):** Normal pointing `p50=15`, `p95=47`, `max=67`, `dP/dt p95=0.76 u/ms`; `BTN_LEFT` clicks `126–146` (`50–109` at `-30 ms`, peak `dP/dt 1.28–5.41 u/ms`). Pre-click drift up to `1.49 mm`; post-release rebound drift up to `3.09 mm`.
- **Contact Halo (`ABS_MT_WIDTH_MAJOR`):** Upright center fingertip `p10–p95 = 1604–1868` (`0.046%` ≥ 2600, all within `1.2 mm` of top edge); bottom-15% thumb `p10–p95 = 3194–4300` (`|ori| = 10,372–15,207`, catches `96.3%` of light `tmaj < 350` thumbs); outer-18 mm palm graze `p10–p95 = 2356–4624` (catches `62%` of light `tmaj < 900` grazes on frame 1).

### Known Anti-Patterns (Do Not Reintroduce)
- **Do not lower `AttrTouchSizeRange` to `20:10` or bypass `tp_detect_wobbling()`:** Tested and reverted after causing severe `Touch jump detected and discarded` drops and hover-graze cursor twitching on internal laptop pads.
- **Do not let `speed.exceeded_count` escape `tp_thumb_needs_jail()` ahead of `tp_thumb_is_horizontal_thumb()`:** Weakens bottom-15% thumb-roll suppression while typing.
- **Do not omit `AttrKeyboardIntegration=internal` for `keyd virtual keyboard`:** When using `keyd`, `/etc/libinput/local-overrides.quirks` (or `/usr/share/libinput/90-omarchy-keyd-dwt.quirks`) is required so `tp_want_dwt()` pairs the virtual keyboard.

---

## 4. Rebasing onto Future Upstream `libinput` Releases

When upstream Arch updates `extra/libinput`:
1. Update `pkgver=` in `PKGBUILD` and reset `pkgrel=1.1` (maintaining the `.N` suffix that `omarchy-gnome`'s `is_patched_libinput()` detects).
2. Test applying patches `01`–`12` sequentially with `patch -Np1 --fuzz=0` in a clean `libinput` checkout; refresh any hunk offsets via `git diff` so all patches remain `--fuzz=0`.
3. Run:
   ```bash
   makepkg -C -f --noconfirm
   src/build/libinput-quirks validate --data-dir pkg/libinput/usr/share/libinput
   ldd -r pkg/libinput/usr/lib/libinput.so.10.13.0
   ```
4. Verify zero compiler warnings in modified files and zero undefined symbols before installing (`sudo pacman -U libinput-*.pkg.tar.xz`).
