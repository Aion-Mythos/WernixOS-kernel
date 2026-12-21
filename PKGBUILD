# Wernix OS kernels: one PKGBUILD, four builds.
#
# Pick the flavour with WERNIX_LEVEL (v4, v3, v2 or generic) before running
# makepkg, for example:  WERNIX_LEVEL=v3 makepkg -s
#
# Based on Arch Linux's own linux PKGBUILD and kernel config
# (https://gitlab.archlinux.org/archlinux/packaging/packages/linux),
# plus the Wernix tweaks in wernix.config and the BORE scheduler patch
# (https://github.com/firelzrd/bore-scheduler).

_level=${WERNIX_LEVEL:-v3}
case $_level in
  v4) _march=x86-64-v4 ;;
  v3) _march=x86-64-v3 ;;
  v2) _march=x86-64-v2 ;;
  generic) _march=x86-64 ;;
  *) echo "WERNIX_LEVEL must be v4, v3, v2 or generic (got '$_level')" >&2; exit 1 ;;
esac

pkgbase=linux-wernix-$_level
# pkgver follows Arch's current `linux` package; ci/track-arch.sh bumps it.
pkgver=7.3.9.arch1
# Arch's pkgrel for that pkgver, used to pick the matching Arch config.
_archrel=1
# Wernix's own release number; reset to 1 when pkgver changes.
pkgrel=2
pkgdesc="Linux for Wernix OS, built for $_march"
url='https://github.com/Aion-Mythos/WernixOS-kernel'
arch=(x86_64)
license=(GPL-2.0-only)
makedepends=(
  bc
  clang
  cpio
  gettext
  libelf
  lld
  llvm
  pahole
  perl
  python
  rust
  rust-bindgen
  rust-src
  tar
  xz
  zstd
)
options=(
  !debug
  !lto
  !strip
)
_srcname=linux-${pkgver%.*}
_kmajmin=$(cut -d. -f1,2 <<< "$pkgver")
# Shown in the GitHub release tag so BORE builds are easy to tell apart.
_tagsuffix=-bore
_srctag=v${pkgver%.*}-${pkgver##*.}
_archurl=https://github.com/archlinux/linux
source=(
  "https://cdn.kernel.org/pub/linux/kernel/v${pkgver%%.*}.x/${_srcname}.tar."{xz,sign}
  "$_archurl/releases/download/$_srctag/linux-$_srctag.patch.zst"{,.sig}
  config.arch  # Arch's config for $pkgver-$_archrel, from ci/fetch-arch-config.sh
  wernix.config
  "bore-linux$_kmajmin.patch"  # BORE 7.0.4 for linux $_kmajmin, from firelzrd/bore-scheduler
)
validpgpkeys=(
  ABAF11C65A2970B130ABE3C479BE3E4300411886  # Linus Torvalds
  647F28654894E3BD457199BE38DBBDC86092693E  # Greg Kroah-Hartman
  83BC8889351B5DEBBB68416EB8AC08600F108CDF  # Jan Alexander Steffens (heftig)
)
# The tarball and Arch patch are checked by signature; config.arch comes
# from Arch's packaging repo at the matching tag (ci/fetch-arch-config.sh).
b2sums=(
  SKIP
  SKIP
  SKIP
  SKIP
  SKIP
  SKIP
  'd66023185f5db109c8e5fa8540917fd27f66de95c6d78f873f22e1abbb19499ec83ec33b772441173ca54dc780114f992fff9032357f613d8693cce1143298c0'
)

# Build the whole kernel with Clang/LLVM (needed for ThinLTO).
export LLVM=1
export KCFLAGS="-march=$_march"
export KBUILD_BUILD_HOST=wernix
export KBUILD_BUILD_USER=$pkgbase
export KBUILD_BUILD_TIMESTAMP="$(date -Ru${SOURCE_DATE_EPOCH:+d @$SOURCE_DATE_EPOCH})"

prepare() {
  cd $_srcname

  echo "Setting version..."
  echo "-$pkgrel" > localversion.10-pkgrel
  echo "${pkgbase#linux}" > localversion.20-pkgname

  echo "Applying Arch patch..."
  patch -Np1 < "../linux-$_srctag.patch"

  echo "Applying BORE scheduler patch..."
  patch -Np1 < "../bore-linux$_kmajmin.patch"

  echo "Setting config..."
  cp ../config.arch .config
  # Wernix tweaks on top of Arch's config, shared by all four flavours.
  local line
  while read -r line; do
    [[ -z $line || $line = \#* ]] && continue
    # shellcheck disable=SC2086
    scripts/config --file .config $line
  done < ../wernix.config
  make olddefconfig

  echo "Checking the Wernix options survived olddefconfig..."
  local opt missing=0
  for opt in CONFIG_CC_IS_CLANG=y CONFIG_LTO_CLANG_THIN=y CONFIG_HZ_1000=y \
             CONFIG_HZ=1000 CONFIG_PREEMPT=y CONFIG_SCHED_CLASS_EXT=y \
             CONFIG_SCHED_BORE=y; do
    if ! grep -qx "$opt" .config; then
      echo "  missing: $opt"
      missing=1
    fi
  done
  (( missing == 0 )) || return 1

  diff -u ../config.arch .config || :
  make -s kernelrelease > version
  echo "Prepared $pkgbase version $(<version), -march=$_march"
}

build() {
  cd $_srcname
  make all
  make -C tools/bpf/bpftool vmlinux.h feature-clang-bpf-co-re=1
}

_package() {
  pkgdesc="The $pkgdesc kernel and modules"
  depends=(
    coreutils
    initramfs
    kmod
  )
  optdepends=(
    'linux-firmware: firmware images needed for some devices'
    'scx-scheds: sched_ext schedulers'
    'wireless-regdb: to set the correct wireless channels of your country'
  )
  provides=(
    KSMBD-MODULE
    NTSYNC-MODULE
    VIRTUALBOX-GUEST-MODULES
    WIREGUARD-MODULE
  )

  cd $_srcname
  local modulesdir="$pkgdir/usr/lib/modules/$(<version)"

  echo "Installing boot image..."
  # systemd expects to find the kernel here to allow hibernation
  # https://github.com/systemd/systemd/commit/edda44605f06a41fb86b7ab8128dcf99161d2344
  install -Dm644 "$(make -s image_name)" "$modulesdir/vmlinuz"

  # Used by mkinitcpio to name the kernel
  echo "$pkgbase" | install -Dm644 /dev/stdin "$modulesdir/pkgbase"

  echo "Installing modules..."
  ZSTD_CLEVEL=19 make INSTALL_MOD_PATH="$pkgdir/usr" INSTALL_MOD_STRIP=1 \
    DEPMOD=/doesnt/exist modules_install  # Suppress depmod

  # remove build link
  rm "$modulesdir"/build
}

_package-headers() {
  pkgdesc="Headers and scripts for building modules for the $pkgdesc kernel"
  depends=(pahole)

  cd $_srcname
  local builddir="$pkgdir/usr/lib/modules/$(<version)/build"

  echo "Installing build files..."
  install -Dt "$builddir" -m644 .config Makefile Module.symvers System.map \
    localversion.* version vmlinux tools/bpf/bpftool/vmlinux.h
  install -Dt "$builddir/kernel" -m644 kernel/Makefile
  install -Dt "$builddir/arch/x86" -m644 arch/x86/Makefile
  cp -t "$builddir" -a scripts
  ln -srt "$builddir" "$builddir/scripts/gdb/vmlinux-gdb.py"

  # required when STACK_VALIDATION is enabled
  install -Dt "$builddir/tools/objtool" tools/objtool/objtool

  # required when DEBUG_INFO_BTF_MODULES is enabled
  if [[ -e tools/bpf/resolve_btfids/resolve_btfids ]]; then
    install -Dt "$builddir/tools/bpf/resolve_btfids" tools/bpf/resolve_btfids/resolve_btfids
  fi

  echo "Installing headers..."
  cp -t "$builddir" -a include
  cp -t "$builddir/arch/x86" -a arch/x86/include
  install -Dt "$builddir/arch/x86/kernel" -m644 arch/x86/kernel/asm-offsets.s

  install -Dt "$builddir/drivers/md" -m644 drivers/md/*.h
  install -Dt "$builddir/net/mac80211" -m644 net/mac80211/*.h

  # https://bugs.archlinux.org/task/13146
  install -Dt "$builddir/drivers/media/i2c" -m644 drivers/media/i2c/msp3400-driver.h

  # https://bugs.archlinux.org/task/20402
  install -Dt "$builddir/drivers/media/usb/dvb-usb" -m644 drivers/media/usb/dvb-usb/*.h
  install -Dt "$builddir/drivers/media/dvb-frontends" -m644 drivers/media/dvb-frontends/*.h
  install -Dt "$builddir/drivers/media/tuners" -m644 drivers/media/tuners/*.h

  # https://bugs.archlinux.org/task/71392
  install -Dt "$builddir/drivers/iio/common/hid-sensors" -m644 drivers/iio/common/hid-sensors/*.h

  echo "Installing KConfig files..."
  find . -name 'Kconfig*' -exec install -Dm644 {} "$builddir/{}" \;

  if compgen -G 'rust/*.rmeta' > /dev/null; then
    echo "Installing Rust files..."
    install -Dt "$builddir/rust" -m644 rust/*.rmeta
    install -Dt "$builddir/rust" rust/*.so
  fi

  echo "Installing unstripped VDSO..."
  make INSTALL_MOD_PATH="$pkgdir/usr" vdso_install \
    link=  # Suppress build-id symlinks

  echo "Removing unneeded architectures..."
  local arch
  for arch in "$builddir"/arch/*/; do
    [[ $arch = */x86/ ]] && continue
    echo "Removing $(basename "$arch")"
    rm -r "$arch"
  done

  echo "Removing documentation..."
  rm -rf "$builddir/Documentation"

  echo "Removing broken symlinks..."
  find -L "$builddir" -type l -printf 'Removing %P\n' -delete

  echo "Removing loose objects..."
  find "$builddir" -type f -name '*.o' -printf 'Removing %P\n' -delete

  echo "Stripping build tools..."
  local file
  while read -rd '' file; do
    case "$(file -Sib "$file")" in
      application/x-sharedlib\;*)      # Libraries (.so)
        strip -v $STRIP_SHARED "$file" ;;
      application/x-archive\;*)        # Libraries (.a)
        strip -v $STRIP_STATIC "$file" ;;
      application/x-executable\;*)     # Binaries
        strip -v $STRIP_BINARIES "$file" ;;
      application/x-pie-executable\;*) # Relocatable binaries
        strip -v $STRIP_SHARED "$file" ;;
    esac
  done < <(find "$builddir" -type f -perm -u+x ! -name vmlinux -print0)

  echo "Stripping vmlinux..."
  strip -v $STRIP_STATIC "$builddir/vmlinux"

  echo "Adding symlink..."
  mkdir -p "$pkgdir/usr/src"
  ln -sr "$builddir" "$pkgdir/usr/src/$pkgbase"
}

pkgname=(
  "$pkgbase"
  "$pkgbase-headers"
)
for _p in "${pkgname[@]}"; do
  eval "package_$_p() {
    $(declare -f "_package${_p#$pkgbase}")
    _package${_p#$pkgbase}
  }"
done

# vim:set ts=8 sts=2 sw=2 et:
