#!/usr/bin/env bash
# Fetch Arch's kernel config matching the PKGBUILD's pkgver/_archrel into
# config.arch. Run from the repo root before makepkg.
set -euo pipefail

pkgver=$(sed -n 's/^pkgver=//p' PKGBUILD)
archrel=$(sed -n 's/^_archrel=//p' PKGBUILD)
tag="$pkgver-$archrel"
url=https://gitlab.archlinux.org/archlinux/packaging/packages/linux.git
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if ! git clone -q --depth 1 --branch "$tag" "$url" "$tmp/linux"; then
  echo "Arch tag $tag not found. Tags close to it:" >&2
  git ls-remote --tags "$url" | grep -F "${pkgver%.*}" | tail -5 >&2 || true
  exit 1
fi
echo "Arch packaging files at $tag:"; ls "$tmp/linux"
cp "$tmp/linux/config" config.arch
echo "Saved Arch config $tag to config.arch"
