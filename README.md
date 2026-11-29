# Clevo-NL4x_5xCU-Hackintosh
OpenCore bootloader for Clevo NL4xCU / NL5xCU series laptops (NL40CU/NL41CU/NL50CU/NL51CU)

**Current version: macOS 26 Tahoe (26.7.x), OpenCore 1.0.8, SMBIOS MacBookPro16,2, SIP fully enabled, no root patch.**

## Configuration

This repository has been made on a Machenike Machcreator-A laptop, which is a Clevo NL4x/5xCU rebrand.

### NL40CU

| Specifications | Detail |
| --- | --- |
| Computer model | Machenike Machcreator-A |
| Processor | Intel Core i3-10110U (Comet Lake) |
| Memory | 8GB DDR4 2667 MHz |
| Hard Disk | WD SN520 NVMe 256 GB |
| Integrated Graphics | Intel UHD Graphics 620 |
| Monitor | FHD 1920x1080 (15.6 inch) |
| Sound Card | Realtek ALC293 (layout-id: 28) |
| Wireless Card | Intel Wireless-AC 9462 (CNVi) |
| Ethernet Card | Realtek RTL8111/8168 series (RTL8411B) |
| Trackpad | FTCS1000 (I2C) |
| SD Card Reader | Realtek RTS5287 |

## Current Status (macOS 26 Tahoe)

| Feature | Status | Solution |
| --- | --- | --- |
| Graphics acceleration (Metal 3, QE/CI) | ✅ | WhateverGreen, `0x3EA50009` |
| CPU power management (XCPM) | ✅ | SSDT-PLUG, native XCPM |
| Audio (speakers, internal mic) | ✅ | AppleALC (layout 28) + SimpleHDA re-injecting AppleHDA (removed from Tahoe) |
| Wi-Fi + AirDrop | ✅ | ForbiddenItlwm 0.7.0-alpha.4 (Tahoe), no IOSkywalk patch |
| Bluetooth | ✅ | IntelBluetoothFirmware + BlueToolFixup + BTLEAdvFixup (`-btleadv`), NVRAM keys for macOS 14+ |
| Battery (VirtualSMC) | ✅ | SMCBatteryManager + **SSDT-BATT** (see below) |
| AC adapter detection | ✅ | SSDT-BATT (`ADJP` fix) |
| Trackpad (gestures) | ✅ | VoodooI2C + VoodooI2CHID (GPIO interrupts) |
| Keyboard, brightness keys | ✅ | VoodooPS2, BrightnessKeys |
| Ethernet | ✅ | RealtekRTL8111 (ASPM enabled for deeper package C-states) |
| SD card reader | ✅ | [Sinetek-rtsx](https://github.com/cholonam/Sinetek-rtsx) |
| Graphical boot picker | ✅ | OpenCanopy (GoldenGate) + `DirectGopRendering` (the GOP of this firmware draws nothing without it) |
| Apple Secure Boot | ✅ | `SecureBootModel = Default` |
| HiDPI | ✅ | Display override (not in the EFI) |

### Battery: what changed

`SMCBatteryManager` used to show a frozen percentage on this laptop, so previous releases used ACPIBatteryManager. The real causes were in the DSDT, and they are now fixed by `SSDT-BATT` with ACPI renames (source in `ACPI-sources/SSDT-BATT.dsl`):

1. The battery registers live in a **SystemMemory** region of the EC (`0xFE700100`), so ECEnabler is not needed. But `_STA`/`_BIF`/`_BST`/`_PSR` are gated by `EC.ECOK`, which is only set by the EC `_REG`. SMCBatteryManager read invalid values at boot and never re-read them. Under Darwin the fields are now read directly.
2. The AC event `_Q16` aborted in `\_SB.AC.ADJP` (`PR00._PSS` does not exist under XCPM), so plugging/unplugging was never seen. `ADJP` is renamed to `XDJP` and is a no-op under Darwin.
3. The DSDT `UPBS` sends `Notify (BAT0, 0x81)` on every `_BST` call because the BIOS-corrected full capacity (`BTLN`) never equals the raw one. With SMCBatteryManager this created an endless notification loop that froze the system. Fixed.
4. The EC gauge can make the remaining capacity go up while discharging. A small filter prevents the reported capacity from rising on battery or falling while charging.

## Installation

### Identify Your Model

Go to your BIOS and check that the device name is NL4x_5xCU. If so, your device may be similar enough to use these files.

### First-time installation

- Follow the [Dortania OpenCore Install Guide](https://dortania.github.io/OpenCore-Install-Guide/).
- **Generate your own SMBIOS** (MacBookPro16,2) with [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) and fill `PlatformInfo > Generic` (`SystemSerialNumber`, `MLB`, `SystemUUID`, and `ROM` = the MAC address of your Ethernet card). They are left empty here on purpose. Check that your serial is reported as **invalid** on [checkcoverage.apple.com](https://checkcoverage.apple.com).
- To install Tahoe, set `SecureBootModel = Disabled` during the installation, then switch back to `Default`.
- Before each incremental macOS update, boot once without `-btleadv`.

### CFG Unlock

Boot OpenCore, press **Space** to show auxiliary entries and launch the included GRUB shell (`modGRUBShell.efi`), then type:

```
setup_var_cv CpuSetup 0x3E 0x01 0x00
```

The current value at this offset must be `0x01` before writing. Check the result with `ControlMsrE2.efi`. Once unlocked, you can set `Kernel > Quirks > AppleXcpmCfgLock` to `false` (it is `true` in this release so the EFI also boots on a locked BIOS).
- More details: https://dortania.github.io/OpenCore-Post-Install/misc/msr-lock.html

### HiDPI (optional)

Create `/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-<vid>/DisplayProductID-<pid>` with the [one-key-hidpi](https://github.com/xzhih/one-key-hidpi) format (all four `scale-resolutions` entry types). 1680×945 or 1600×900 HiDPI work well on the 1080p panel.

### BONUS: BIOS Unlock

In this repo you will find an unlocked BIOS attempt I made for my own laptop. It may be helpful for a couple of things but not so much for Hackintosh (except the CFG unlock part maybe). I won't post instructions here as it is not the purpose of this repo. Be careful, BIOS mods could brick your device and if you decide to try it, it is provided without any guarantee. **USE AT YOUR OWN RISK**

### Post-Installation

- https://dortania.github.io/OpenCore-Post-Install/

## Credits

- [Acidanthera](https://github.com/acidanthera) for [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg), [Lilu](https://github.com/acidanthera/Lilu), [VirtualSMC](https://github.com/acidanthera/VirtualSMC), [WhateverGreen](https://github.com/acidanthera/WhateverGreen), [AppleALC](https://github.com/acidanthera/AppleALC), [RestrictEvents](https://github.com/acidanthera/RestrictEvents), [NVMeFix](https://github.com/acidanthera/NVMeFix), [HibernationFixup](https://github.com/acidanthera/HibernationFixup), [BrightnessKeys](https://github.com/acidanthera/BrightnessKeys), [VoodooPS2](https://github.com/acidanthera/VoodooPS2), [VoodooInput](https://github.com/acidanthera/VoodooInput), [BrcmPatchRAM](https://github.com/acidanthera/BrcmPatchRAM) (BlueToolFixup) and [OcBinaryData](https://github.com/acidanthera/OcBinaryData).
- [OpenIntelWireless](https://github.com/OpenIntelWireless) for [itlwm](https://github.com/OpenIntelWireless/itlwm) and [IntelBluetoothFirmware](https://github.com/OpenIntelWireless/IntelBluetoothFirmware), and the ForbiddenItlwm authors for the Tahoe Wi-Fi/AirDrop fork and BTLEAdvFixup.
- laobamac for SimpleHDA.
- [VoodooI2C](https://github.com/VoodooI2C) for [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C).
- [Mieze](https://github.com/Mieze) for [RTL8111_driver_for_OS_X](https://github.com/Mieze/RTL8111_driver_for_OS_X).
- [cholonam](https://github.com/cholonam) for [Sinetek-rtsx](https://github.com/cholonam/Sinetek-rtsx).
- [RehabMan](https://github.com/RehabMan) for [OS-X-ACPI-Battery-Driver](https://github.com/RehabMan/OS-X-ACPI-Battery-Driver), used by previous releases.
- [xzhih](https://github.com/xzhih) for [one-key-hidpi](https://github.com/xzhih/one-key-hidpi).
