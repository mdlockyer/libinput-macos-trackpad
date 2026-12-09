# Patched libinput 1.32.0 for Apple Silicon MacBook trackpads on Omarchy:
#   01-custom-accel-restart.patch        - restart custom accel timer on new touch
#   02-wide-apple-edge-palm.patch        - enable 10mm side palm zones on wide Apple pads
#                                          + distance-aware multifinger edge palm check
#   03-horizontal-thumb-suppression.patch - keep horizontal resting/clicking thumbs jailed/suppressed
#   04-apple-palm-size-quirk.patch       - lower SPI/MTP AttrPalmSizeThreshold from 1600 to 900
#   05-macos-scroll-momentum.patch       - two-stage macOS scroll momentum + flick chaining + touch-to-stop
#   06-custom-accel-low-speed-precision.patch - 256-point custom curves + relative velocity smoothing
#   07-apple-default-scroll-curve.patch  - automatic macOS scroll curve for Apple pads when compositor sets CUSTOM motion only (GNOME/Mutter)
#   08-macos-scroll-gesture-responsiveness.patch - 0.5mm 2fg scroll start + frame-1 emit, tighter axis lock, 40ms scroll->point handoff, distance-delta pinch
#   09-apple-two-phase-dwt.patch         - two-phase zone DWT (450-500ms outer palm/thumb edges, 100ms center fingertip recovery)
#   10-apple-force-click-pinning.patch   - calibrated ABS_MT_PRESSURE pre-click & post-release micro-pinning + click-drag thumb isolation
#   11-apple-geometry-palm-thumb.patch   - ABS_MT_WIDTH_MAJOR + ABS_MT_ORIENTATION frame-1 palm halo & light resting-thumb classification
#   12-apple-live-scroll-config.patch    - cached live reload of ~/.config/omarchy-gnome/trackpad.conf (scroll_speed, momentum, momentum_tau_ms) on 2fg scroll start

pkgname=libinput
pkgver=1.32.0
pkgrel=2.10
pkgdesc="Input device management and event handling library (Apple Silicon trackpad patches)"
url="https://wayland.freedesktop.org/libinput/doc/latest/"
arch=(x86_64 aarch64)
license=(MIT)
depends=(
  glibc
  libevdev
  libgcc
  libwacom
  lua
  mtdev
  systemd-libs
)
makedepends=(
  git
  meson
)
optdepends=('libinput-tools: debug utilities')
provides=(libinput.so)
source=(
  "git+https://gitlab.freedesktop.org/libinput/libinput.git#tag=$pkgver"
  01-custom-accel-restart.patch
  02-wide-apple-edge-palm.patch
  03-horizontal-thumb-suppression.patch
  04-apple-palm-size-quirk.patch
  05-macos-scroll-momentum.patch
  06-custom-accel-low-speed-precision.patch
  07-apple-default-scroll-curve.patch
  08-macos-scroll-gesture-responsiveness.patch
  09-apple-two-phase-dwt.patch
  10-apple-force-click-pinning.patch
  11-apple-geometry-palm-thumb.patch
  12-apple-live-scroll-config.patch
)
b2sums=('SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP')

prepare() {
  cd libinput
  patch -Np1 -i ../01-custom-accel-restart.patch
  patch -Np1 -i ../02-wide-apple-edge-palm.patch
  patch -Np1 -i ../03-horizontal-thumb-suppression.patch
  patch -Np1 -i ../04-apple-palm-size-quirk.patch
  patch -Np1 -i ../05-macos-scroll-momentum.patch
  patch -Np1 -i ../06-custom-accel-low-speed-precision.patch
  patch -Np1 -i ../07-apple-default-scroll-curve.patch
  patch -Np1 -i ../08-macos-scroll-gesture-responsiveness.patch
  patch -Np1 -i ../09-apple-two-phase-dwt.patch
  patch -Np1 -i ../10-apple-force-click-pinning.patch
  patch -Np1 -i ../11-apple-geometry-palm-thumb.patch
  patch -Np1 -i ../12-apple-live-scroll-config.patch
}

build() {
  local meson_options=(
    -D documentation=false
    -D debug-gui=false
    -D tests=false
  )

  arch-meson libinput build "${meson_options[@]}"
  meson compile -C build
}

package() {
  meson install -C build --destdir "$pkgdir"

  # Command-line tools belong to libinput-tools.
  rm -rf "$pkgdir"/usr/bin "$pkgdir"/usr/lib/libinput "$pkgdir"/usr/share/man "$pkgdir"/usr/share/zsh

  install -Dm644 libinput/COPYING -t "$pkgdir/usr/share/licenses/$pkgname"
}
