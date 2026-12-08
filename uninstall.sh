#!/usr/bin/env bash
# Restore stock Arch libinput package and remove IgnorePkg pin if present.
set -euo pipefail

if [[ -f /etc/pacman.conf ]] && grep -q '^IgnorePkg.*libinput' /etc/pacman.conf; then
  echo "Remember to remove 'libinput' from IgnorePkg in /etc/pacman.conf if pinned."
fi

sudo pacman -S --noconfirm libinput
echo "Stock libinput restored. Log out and back in for Hyprland to pick it up."
