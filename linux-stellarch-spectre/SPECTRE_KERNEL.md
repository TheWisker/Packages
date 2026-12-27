# `linux-stellarch-spectre` — Hardware Context & Kernel Adaptation Guide

> **Status:** Cloned directly from `linux-stellarch-vortex` (`kconfig` is still the AMD 9900X / RX 9070 desktop config and **MUST** be adapted before building for `spectre`).
> **Priority:** **Battery > Performance > Looks** (balanced for daily Wayland/Hyprland use on 8 GiB RAM).

---

## 1. Target Hardware Profile (`HP Spectre x360 Convertible`)

- **Model / Board / BIOS:** HP Spectre x360 (`P1D26EA#ABE`), Board `81A1`, BIOS `F.53` (`2019-07-01`), **UEFI 2.40 x64**, Secure Boot disabled, **no TPM2**.
- **CPU:** Intel Core **i7-6500U** (Skylake-U, Family 6 Model 78 Stepping 3)
  - 2 cores / 4 threads, 400 MHz min / 2.50 GHz base / 3.10 GHz turbo, 4 MiB L3, microcode `0xf0`.
  - ISA: **`x86_64_v3`** (`avx2`, `bmi1`, `bmi2`, `fma`, `f16c`, `movbe`, `aes`, `xsave`, **NO AVX-512**).
  - Power: `intel_pstate` **active** with **HWP + EPP** (`performance`, `balance_performance`, `balance_power`, `power`), C-states up to **C10** (`POLL`, `C1`, `C1E`, `C3`, `C6`, `C7s`, `C8`, `C9`, `C10`). No ACPI `platform_profile`.
- **RAM:** **8 GiB LPDDR3-1600** (2 × 4 GiB Samsung soldered, dual-channel, non-upgradeable).
  - Hibernation uses a **10 GiB Btrfs swapfile** (`@swap/swapfile`) + `zswap` (`lz4`/`zstd`).
- **Storage:**
  - Internal SSD (`/dev/sda`, 238.5 GiB): **M.2 SATA 3.1** (`AXNS381E-256GM-B`, `ahci`, 512 B logical/physical, TRIM). **No NVMe controller.**
  - SD Card Reader (`/dev/mmcblk0`, 232.4 GiB `Sadisk` Btrfs): **Realtek RTS5227** PCIe (`10ec:5227`, drivers `rtsx_pci`, `rtsx_pci_sdmmc`, `mmc_core`, `mmc_block`).
- **GPU & Display:**
  - **Intel HD Graphics 520** (Skylake-U GT2, `8086:1916`), driver **`i915`** (needs `intel_gtt`, `drm_buddy`, `drm_display_helper`, `ttm`, `cec`, `video`).
  - Panel (`eDP-1`): 13.3" 1920×1080 (`CMN 4965`), native **60 Hz** and **40 Hz** modes, `intel_backlight`. External outputs: `DP-1`, `HDMI-A-1`, `HDMI-A-2`.
- **Wireless & Bluetooth:**
  - Wi-Fi: **Intel Dual Band Wireless-AC 7265** (`8086:095a`, drivers `iwlwifi`, `iwlmvm`, `mac80211`, `cfg80211`). **No Ethernet.**
  - Bluetooth: **Intel `8087:0a2a`** (USB, drivers `btusb`, `btintel`, `bluetooth`, `rfcomm`, `bnep`).
- **Audio:**
  - **Intel Sunrise Point-LP HD Audio** (`8086:9d70`, driver **`snd_hda_intel`**) with **Conexant CX20724** (`snd_hda_codec_conexant`, `snd_hda_codec_generic`, `snd_hda_codec_hdmi`, `snd_hda_codec_intelhdmi`). Does **not** require SOF.
- **Convertible / Input / Sensors / Peripherals:**
  - Touchpad: `SynPS/2 Synaptics TouchPad` (`psmouse`, `serio_raw`).
  - Touchscreen + Stylus: **ELAN `04f3:2072`** (USB, `usbhid`, `hid_multitouch`).
  - Webcam: **HP Truevision Full HD** (`1bcf:2c7d`, `uvcvideo`, `videodev`).
  - Sensor Hub: **Intel Sunrise Point-LP ISH** (`8086:9d35`, `intel_ish_ipc`, `intel_ishtp`, `intel_ishtp_hid`, `hid_sensor_*`, `industrialio`).
  - Platform / Hotkeys / Thermals: `hp_wmi`, `hp_bioscfg`, `wmi`, `wmi_bmof`, `intel_vbtn`, `wireless_hotkey`, `soc_button_array`, `coretemp`, `intel_pch_thermal`, `intel_pmc_core`, `intel_rapl_msr`, `intel_powerclamp`, `intel_tcc_cooling`, `x86_pkg_temp_thermal`, `i2c_i801`, `mei_me`, `mei_hdcp`, `mei_pxp`, `pcspkr`.
- **Sleep & Power:**
  - Supports **S3 `deep` sleep** (`mem_sleep=s2idle [deep]`) and **S4 hibernation** (`disk=[platform]`).
  - Battery `BAT0` (56.54 Wh, ACPI) + AC `ADP1`.

---

## 2. Key `kconfig` Changes Required (from `vortex` → `spectre`)

1. **CPU & Microarchitecture:**
   - Replace AMD Zen 4 / Ryzen options (`CONFIG_CPU_SUP_AMD`, `CONFIG_MZEN4`, `CONFIG_AMD_PSTATE`, `CONFIG_X86_AMD_*`) with **Intel Skylake** (`CONFIG_CPU_SUP_INTEL=y`, `CONFIG_MSKYLAKE=y` or `CONFIG_X86_64_VERSION=3`, `CONFIG_X86_INTEL_PSTATE=y`, `CONFIG_INTEL_IDLE=y`, `CONFIG_MICROCODE_INTEL=y`).
   - Disable `CONFIG_CPU_SUP_AMD` / `CONFIG_X86_AMD_PSTATE` / `CONFIG_KVM_AMD` (enable `CONFIG_KVM_INTEL` if virtualization is desired).
2. **Power & Scheduler Tuning (Battery > Performance):**
   - Prefer `CONFIG_HZ_300=y` (or `CONFIG_HZ_250=y` / `CONFIG_HZ_100=y`) + `CONFIG_NO_HZ_FULL` or `CONFIG_NO_HZ_IDLE=y` for fewer idle wakeups than 1000 Hz.
   - Ensure full ACPI/PM/Suspend/Hibernate support: `CONFIG_SUSPEND=y`, `CONFIG_HIBERNATION=y`, `CONFIG_PM_SLEEP=y`, `CONFIG_ACPI_BATTERY=y`, `CONFIG_ACPI_AC=y`, `CONFIG_ACPI_BUTTON=y`, `CONFIG_ACPI_VIDEO=y`, `CONFIG_BACKLIGHT_CLASS_DEVICE=y`, `CONFIG_PCIEASPM_POWERSAVE=y` / `CONFIG_PCIEASPM_POWER_SUPERSAVE=y`, `CONFIG_USB_SUSPEND`/`CONFIG_PM=y`.
   - Ensure `CONFIG_ZSWAP=y`, `CONFIG_ZSWAP_COMPRESSOR_DEFAULT_LZ4=y` (or `ZSTD`), `CONFIG_ZSMALLOC=y`.
3. **GPU:**
   - Disable `CONFIG_DRM_AMDGPU` / `CONFIG_DRM_RADEON`.
   - Enable **`CONFIG_DRM_I915=m`** (loaded early in `mkinitcpio` `MODULES=(i915)`), `CONFIG_DRM_I915_GVT=n`, `CONFIG_DRM_FBDEV_EMULATION=y`.
4. **Storage & Filesystems:**
   - Enable **SATA AHCI** (`CONFIG_ATA=y`, `CONFIG_SATA_AHCI=y`) and **Realtek PCIe SD card reader** (`CONFIG_MISC_RTSX_PCI=m`, `CONFIG_MMC=y`, `CONFIG_MMC_BLOCK=m`, `CONFIG_MMC_REALTEK_PCI=m`).
   - Can disable NVMe (`CONFIG_BLK_DEV_NVME`) or keep as `=m` for external USB/TB enclosures.
   - Keep **Btrfs** (`CONFIG_BTRFS_FS=y`, `CONFIG_BLK_DEV_WRITE_MOUNTED=y`), `VFAT`/`FAT`, `F2FS`, `EXFAT`, `EXT4`, `NTFS3`, `FUSE` (`gocryptfs`), `FS_ENCRYPTION` (`fscrypt`), `OVERLAY_FS` (Docker).
5. **Networking, Wireless & Bluetooth:**
   - Disable MediaTek Wi-Fi (`mt7925` / `mt76`) and Realtek Ethernet (`r8169`).
   - Enable **`CONFIG_IWLWIFI=m`**, **`CONFIG_IWLMVM=m`**, `CONFIG_CFG80211=m`, `CONFIG_MAC80211=m`.
   - Enable **`CONFIG_BT=m`**, **`CONFIG_BT_HCIBTUSB=m`**, `CONFIG_BT_INTEL=m`, `CONFIG_BT_RFCOMM=m`, `CONFIG_BT_BNEP=m`, `CONFIG_BT_HIDP=m`.
   - Keep `nftables` + `netfilter` + `docker` networking modules (`CONFIG_NF_TABLES`, `CONFIG_NFT_*`, `CONFIG_VETH`, `CONFIG_BRIDGE`, `CONFIG_NETFILTER_XT_*`).
6. **Audio, Input, Sensors & HP Platform:**
   - Enable **`CONFIG_SND_HDA_INTEL=m`**, **`CONFIG_SND_HDA_CODEC_CONEXANT=m`**, `CONFIG_SND_HDA_CODEC_HDMI=m`, `CONFIG_SND_HDA_POWER_SAVE_DEFAULT=1`.
   - Enable `CONFIG_MOUSE_PS2_SYNAPTICS=y`, `CONFIG_HID_MULTITOUCH=m`, `CONFIG_USB_VIDEO_CLASS=m`.
   - Enable `CONFIG_INTEL_ISH_HID=m`, `CONFIG_HID_SENSOR_HUB=m` + `HID_SENSOR_*` (if auto-rotate/sensors are desired), `CONFIG_HP_WMI=m`, `CONFIG_HP_BIOSCFG=m`, `CONFIG_INTEL_VBTN=m`, `CONFIG_WIRELESS_HOTKEY=m`.
   - Keep `CONFIG_NTSYNC=m` (for Wine/Proton gaming).
7. **Post-Config Steps:**
   - After editing `kconfig`, run `updpkgsums` and `makepkg --printsrcinfo > .SRCINFO` (and note `mkinitcpio` preset `stellarch-uki.preset` expects `/boot/vmlinuz-linux-stellarch-spectre`).
   - Tip: Build on `vortex` (9900X) instead of the 2C/4T i7-6500U for fast compilation.
