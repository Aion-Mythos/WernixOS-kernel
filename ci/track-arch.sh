#!/usr/bin/env bash
# Point the PKGBUILD at Arch's current `linux` package version.
# Prints "changed" or "unchanged". Needs docker (reads Arch's repo in a container).
set -euo pipefail

arch_ver=$(docker run --rm archlinux:base bash -c 'pacman -Sy >/dev/null && pacman -Si linux' |
  awk '/^Version/ {print $3; exit}')
[[ $arch_ver =~ ^([0-9][^-]*)-([0-9]+)$ ]] || { echo "could not read Arch linux version: '$arch_ver'" >&2; exit 1; }
new_pkgver=${BASH_REMATCH[1]}
new_archrel=${BASH_REMATCH[2]}

cur_pkgver=$(sed -n 's/^pkgver=//p' PKGBUILD)
cur_archrel=$(sed -n 's/^_archrel=//p' PKGBUILD)

if [[ $new_pkgver == "$cur_pkgver" && $new_archrel == "$cur_archrel" ]]; then
  echo unchanged
  exit 0
fi

sed -i -e "s/^pkgver=.*/pkgver=$new_pkgver/" -e "s/^_archrel=.*/_archrel=$new_archrel/" PKGBUILD
# A new kernel version starts Wernix's own release count again.
[[ $new_pkgver == "$cur_pkgver" ]] || sed -i "s/^pkgrel=.*/pkgrel=1/" PKGBUILD
echo changed
