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

if ! git -c advice.detachedHead=false clone -q --depth 1 --branch "$tag" "$url" "$tmp/linux"; then
  echo "Arch tag $tag not found. Tags close to it:" >&2
  git ls-remote --tags "$url" | grep -F "${pkgver%.*}" | tail -5 >&2 || true
  exit 1
fi
echo "Arch packaging files at $tag:"; ls "$tmp/linux"
# Arch names it config.x86_64 now (plain "config" in older tags).
for f in config.x86_64 config; do
  if [[ -f $tmp/linux/$f ]]; then cp "$tmp/linux/$f" config.arch; break; fi
done
[[ -f config.arch ]] || { echo "no config file in Arch's repo at $tag" >&2; exit 1; }
if [[ -n ${SHOW_ARCH_PKGBUILD:-} ]]; then
  echo "----- Arch PKGBUILD at $tag -----"; cat "$tmp/linux/PKGBUILD"; echo "-----"
fi
echo "Saved Arch config $tag to config.arch"
