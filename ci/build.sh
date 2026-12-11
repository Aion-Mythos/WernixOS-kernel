#!/usr/bin/env bash
# Build one Wernix kernel flavour inside an archlinux:base-devel container.
# Usage: ci/build.sh <v4|v3|v2|generic>   (run from the repo root, as root)
set -euo pipefail

level=${1:?usage: ci/build.sh <v4|v3|v2|generic>}
repo=$(pwd)
out="$repo/out"

echo "::group::Install build dependencies"
pacman -Syu --noconfirm --needed base-devel git sudo
mapfile -t deps < <(WERNIX_LEVEL=$level bash -c 'source ./PKGBUILD >/dev/null; printf "%s\n" "${makedepends[@]}"')
pacman -S --noconfirm --needed "${deps[@]}"
echo "::endgroup::"

echo "::group::Fetch Arch config"
SHOW_ARCH_PKGBUILD=1 ci/fetch-arch-config.sh
echo "::endgroup::"

useradd -m builder 2>/dev/null || true
mkdir -p "$out"
chown -R builder: "$repo"

echo "::group::Import signing keys"
sudo -u builder gpg --batch --auto-key-locate clear,wkd,nodefault \
  --locate-keys torvalds@kernel.org gregkh@kernel.org heftig@archlinux.org || true
for key in $(WERNIX_LEVEL=$level bash -c 'source ./PKGBUILD >/dev/null; printf "%s\n" "${validpgpkeys[@]}"'); do
  sudo -u builder gpg --batch --list-keys "$key" >/dev/null 2>&1 ||
    sudo -u builder gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "$key" || true
done
echo "::endgroup::"

start=$(date +%s)
sudo -u builder env \
  WERNIX_LEVEL="$level" \
  MAKEFLAGS="-j$(nproc)" \
  PKGDEST="$out" \
  makepkg --noconfirm --cleanbuild

echo "Built in $(( ($(date +%s) - start) / 60 )) minutes on $(nproc) cores"
ls -lh "$out"
