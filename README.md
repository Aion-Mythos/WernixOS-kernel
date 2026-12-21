# Wernix OS kernels

Four builds of one kernel for [Wernix OS](https://github.com/Aion-Mythos), each tuned for a level of x86-64 CPU:

| Package | Built with | For CPUs |
|---|---|---|
| `linux-wernix-v4` | `-march=x86-64-v4` | AVX-512 chips (Intel Tiger Lake / Ice Lake, AMD Zen 4+) |
| `linux-wernix-v3` | `-march=x86-64-v3` | AVX2 chips (Intel Haswell+, AMD Zen 1+) |
| `linux-wernix-v2` | `-march=x86-64-v2` | SSE4.2 chips (Intel Nehalem+, Goldmont Plus Celerons) |
| `linux-wernix-generic` | `-march=x86-64` | any 64-bit x86 CPU |

Each comes with a matching `-headers` package for DKMS modules.

## What's different from Arch's `linux`

All four start from Arch Linux's own `linux` package (same patches, same config) and add the same tweaks, kept in [`wernix.config`](wernix.config) plus the BORE patch:

- **Clang ThinLTO**: the whole kernel is built with Clang/LLVM and link-time optimised.
- **1000 Hz timer** instead of Arch's 300 Hz, for snappier desktop response.
- **Full preemption** by default (`preempt=` on the kernel command line can still change it).
- **sched_ext** turned on, so schedulers from `scx-scheds` can be loaded at runtime.
- **BORE scheduler** ([firelzrd/bore-scheduler](https://github.com/firelzrd/bore-scheduler)) on top of the kernel's EEVDF scheduler. It favours tasks that run in short bursts (compositor, terminal, games) over long CPU-heavy background jobs. The patch is kept in the repo as `bore-linuxX.Y.patch`; when Arch moves to a new kernel series, a matching BORE patch has to be added before the build will pass.

The only difference between the four is the `-march` level in the [`PKGBUILD`](PKGBUILD). For the kernel itself v4 gains little over v3 (the kernel avoids SIMD in most code), but it's built anyway so every CPU gets the closest match.

## Building

GitHub Actions builds all four at the same time on every change, and every Monday it checks whether Arch has moved to a new kernel and rebuilds if so. Finished packages go to [Releases](../../releases), along with a pacman repo database.

To build one yourself on Arch:

```sh
ci/fetch-arch-config.sh      # gets Arch's matching config
WERNIX_LEVEL=v3 makepkg -s   # v4, v3, v2 or generic
```

Or the way CI does, in a clean container:

```sh
docker run --rm -v "$PWD:/work" -w /work archlinux:base-devel ci/build.sh v3
```

## Using the packages

Add the latest release as a pacman repo (replace `TAG` with the release tag):

```ini
[wernix-kernel]
SigLevel = Optional TrustAll
Server = https://github.com/Aion-Mythos/WernixOS-kernel/releases/download/TAG
```

BORE builds have tags ending in `-bore`, for example `7.3.9.arch1-2-bore`.

Then install the flavour for your CPU, for example `pacman -S linux-wernix-v3 linux-wernix-v3-headers`. To see which levels your CPU supports, run `/usr/lib/ld-linux-x86-64.so.2 --help` and look for "supported" next to each x86-64 level. Keep Arch's `linux-lts` installed as a fallback.

## Credits and licence

- The Linux kernel: Linus Torvalds and the kernel developers, from [kernel.org](https://www.kernel.org/), GPL-2.0-only.
- The `PKGBUILD` follows the structure of Arch Linux's [`linux` package](https://gitlab.archlinux.org/archlinux/packaging/packages/linux) by Jan Alexander Steffens (heftig) and the Arch packagers, and uses Arch's config and [patches](https://github.com/archlinux/linux).
- The BORE scheduler patch is by Masahito Suzuki (firelzrd), GPL-2.0, from [bore-scheduler](https://github.com/firelzrd/bore-scheduler).
- The Wernix tweaks follow ideas from the [XanMod](https://xanmod.org/), [CachyOS](https://cachyos.org/) and [linux-zen](https://github.com/zen-kernel/zen-kernel) projects and graysky's [kernel compiler patch](https://github.com/graysky2/kernel_compiler_patch).

The kernel is licensed under the GNU General Public License version 2 only. The packaging files in this repository are released under the same licence; see [`LICENSE`](LICENSE).
