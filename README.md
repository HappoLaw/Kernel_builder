<div align="center">

<img src="https://raw.githubusercontent.com/Codename-riho/Kernel_builder/Builders/assets/cryo-kernel.jpg" alt="Cryo Kernel - Reborn from a Dark Destiny" width="100%">

# ❄️ Topaz Kernel Builder Fork

**Reborn from a Dark Destiny**

GitHub Actions pipelines that build, patch and package **Topaz Kernel**.

[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENCE)
[![Built with GitHub Actions](https://img.shields.io/badge/built%20with-GitHub%20Actions-2088FF.svg)](https://github.com/Codename-riho/Kernel_builder/actions)

🇬🇧 English · [🇮🇩 Bahasa Indonesia](README.id.md)

</div>

---

## 📖 About

Kernel_builder is the build system behind **Topaz Kernel**. Everything runs on GitHub Actions: no local toolchain is needed. Pick a workflow, run it, and download a flashable **AnyKernel3** zip from the run artifacts.

## ✨ Features

- **GKI / CLO build matrix**, each with **KernelSU (KSU)** or **No-KSU** variants
- **KernelSU-Next** with a custom **multi-manager patch** (see below)
- **SUSFS** integration through susfs4ksu
- **AnyKernel3** packaging with a Topaz installer banner
- Toolchain based on `android-tools` (`build/build.sh`)

## ⚙️ Workflows

Workflows live in [`.github/workflows`](.github/workflows):

| Workflow | Purpose |
| --- | --- |
| `Build Cryo.yml` | Main GKI / CLO build matrix with KSU / No-KSU variants |
| `Build Cryo GKICA.yml` | GKICA build with KSU / No-KSU variants |
| `Build Cryo Gemink.yml` | Gemink GKICA build, including optional Reflex + Vorpal governors |
| `Mirror-SUSFS.yml` | Scheduled and manual SUSFS mirror sync (force-updates the mirror branch) |
| `Upstream_kernel_source.yml` | Manually sync kernel source using merge, mirror, or fresh mode |
| `backup source.yml` | Manually mirror the GKICA branch to GitLab |

> Workflow file names can change over time. The **Actions** tab always shows the current list.

The **mirror** and **fresh** modes in `Upstream_kernel_source.yml` replace the target branch history. They require the explicit `confirm_destructive_sync` input. The SUSFS mirror updates its dedicated `gki-android13-5.15` branch with a lease, so it stops if that branch changes during a run.

## 🩹 Patch index

The patch inventory, upstream references, build usage, and maintenance notes are in [`.github/Patches/README.md`](.github/Patches/README.md).

## 🧩 Multi-manager support (KernelSU-Next)

Cryo Kernel ships a patch that lets the kernel trust more than one KernelSU manager signature, including **spoofed** manager builds that use a random package name.

- Several signatures are trusted, but **at most 1 managers are active at the same time**.
- Only real app UIDs (10000-19999) can become managers.
- By default only the **owner (user 0)** can use a manager. Copies in secondary users or dual apps are rejected. Build with `KSU_MANAGER_ALL_USERS=1` to allow every user.
- Driver calls that are reserved for managers also reject kernel threads and processes whose euid differs from their uid.
- Override the trusted list with `KSU_NEXT_MANAGER_LIST` (format: `<cert size>:<sha256 of cert>`, comma-separated).
- Add signatures **on top of** the default list with `KSU_NEXT_MANAGER_EXTRA` (same format). The per-APK candidate log (package names and certificate hashes of all installed apps) is silent by default. For a debug build set `KSU_MANAGER_TRACE=1` (or enable `CONFIG_KSU_DEBUG`), then run `dmesg | grep "manager candidate"`: the `sha256` of the untrusted manager is what goes into `KSU_NEXT_MANAGER_EXTRA`. Do not leave `KSU_MANAGER_TRACE` on in release builds.

**Important:** use only **one manager app at a time** in practice. All managers share a single `/data/adb/ksud`, and a manager that uses a different ioctl protocol than the KernelSU-Next driver will not work. Every active manager has full root control, so only install managers you trust.

## 🚀 Usage

1. Open the **Actions** tab of this repository.
2. Choose a workflow and press **Run workflow**.
3. Set the inputs (variant, KSU / No-KSU, SUSFS, and so on).
4. When the run finishes, download the **AnyKernel3 zip** from the artifacts.
5. Flash it with a custom recovery or a kernel flasher of your choice.

## ⚠️ Disclaimer

Flashing a custom kernel can cause boot loops or data loss. Back up your data and your original `boot.img` first. You do this at your own risk; the project is provided without warranty.

## 📜 License

Released under the [GNU General Public License v3.0](LICENCE).

Third-party code and patches keep their original licenses (for example the Linux kernel is GPL-2.0, and TCP BBRv3 is dual BSD/GPL). See the credits below for their sources.

## 🙏 Credits

This project stands on the work of many others. Thank you to everyone below.

**Kernel sources**
- [Google AOSP `common` (android13-5.15)](https://android.googlesource.com/kernel/common/) GKI base source
- CodeLinaro (CLO) msm-5.15 Qualcomm vendor base source
- [MiCode/Xiaomi_Kernel_OpenSource](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) Xiaomi kernel source
- [yougotme101](https://github.com/yougotme101/kernel_msm-5.15) For the incredibly solid MSM-5.15 base tree and the workflow framework
- [topnotchfreaks](https://github.com/topnotchfreaks/kernel_msm-5.15) For the brilliant Codelinaro (CLO) branch synchronization, and [kernel_patches](https://github.com/topnotchfreaks/kernel_patches) (gki-fixup and localversion patches) that push this kernel's performance to its absolute peak

**Root and manager**
- [KernelSU](https://github.com/tiann/KernelSU) (tiann) and [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next), the base of this project, which also has a great many variants
- [pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next) KernelSU-Next fork used as a manager variant
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) manager variant (default)
- [SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra) manager variant, including KPM
- [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) (simonpunk) SUSFS feature

**Kernel features and patches**
- **TCP BBRv3 + PLB:** the Google BBR team (Neal Cardwell, Yuchung Cheng, Soheil Hassas Yeganeh, Van Jacobson and others) [google/bbr](https://github.com/google/bbr); backported via [WildKernels/kernel_patches](https://github.com/WildKernels/kernel_patches), with ports by yougotme101 and topnotchfreaks
- [dakkshesh07/Kprofiles](https://github.com/dakkshesh07/Kprofiles) Kprofiles
- [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) Baseband-guard
- [maxsteeel/nomount](https://github.com/maxsteeel/nomount) nomount
- [ravindu644/Droidspaces-OSS](https://github.com/ravindu644/Droidspaces-OSS) Droidspaces GKI kernel patches
- [RapliVx](https://github.com/RapliVx) For the base KSUN Multi Manager patch
- [NotPichayut](https://github.com/NotPichayut) For the base Kernel Version Spoof script
- [kusonekoworld-max](https://github.com/kusonekoworld-max) – Base SUSFS Script, and Reflex + Vorpal implementation (for gemink build)

**Toolchain and build tools**
- Google AOSP Clang (`android-tools`, `build/build.sh`)
- [Neutron-Toolchains/antman](https://github.com/Neutron-Toolchains/antman), [XSans0/WeebX-Clang](https://github.com/XSans0/WeebX-Clang), [greenforce-project/greenforce_clang](https://github.com/greenforce-project/greenforce_clang), [ZyCromerZ/Clang](https://github.com/ZyCromerZ/Clang) custom Clang toolchains
- [AnyKernel3](https://github.com/osm0sis/AnyKernel3) (osm0sis) the framework that lets this kernel be flashed optimally
- [pierotofy/set-swap-space](https://github.com/pierotofy/set-swap-space) GitHub Action for swap space

**Other**
- Banner artwork belongs to its original artist.
