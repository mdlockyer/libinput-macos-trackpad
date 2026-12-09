# Patched libinput 1.32.0 for Apple Silicon MacBook trackpads on Omarchy:
#   01-custom-accel-restart.patch        - restart custom accel timer on new touch
#   02-wide-apple-edge-palm.patch        - enable 10mm side palm zones on wide Apple pads
#                                          + distance-aware multifinger edge palm check
#   03-horizontal-thumb-suppression.patch - keep horizontal resting/clicking thumbs jailed/suppressed
#   04-apple-palm-size-quirk.patch       - lower SPI/MTP AttrPalmSizeThreshold from 1600 to 900
#   05-macos-scroll-momentum.patch       - two-stage macOS scroll momentum + flick chaining + touch-to-stop
#   06-custom-accel-low-speed-precision.patch - 256-point custom curves + relative velocity smoothing
#   07-apple-default-scroll-curve.patch  - automatic macOS scroll curve for Apple pads when compositor sets CUSTOM motion only (GNOME/Mutter)

pkgname=libinput
pkgver=1.32.0
pkgrel=2.7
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
)
b2sums=('SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP')

prepare() {
  cd libinput
  patch -Np1 -i ../01-custom-accel-restart.patch
  patch -Np1 -i ../02-wide-apple-edge-palm.patch
  patch -Np1 -i ../03-horizontal-thumb-suppression.patch
  patch -Np1 -i ../04-apple-palm-size-quirk.patch
  patch -Np1 -i ../05-macos-scroll-momentum.patch
  patch -Np1 -i ../06-custom-accel-low-speed-precision.patch
  patch -Np1 -i ../07-apple-default-scroll-curve.patch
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
