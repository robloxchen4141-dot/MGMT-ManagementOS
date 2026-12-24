# MGMT — ManagementOS

MGMT is a standalone, modular management OS project for OpenComputers Rebooted.

**Development status:** 1.0 rebuild / experimental. This is not yet a standalone EEPROM BIOS and has not been runtime-tested on every OpenComputers Rebooted build.

## Goals
- Separate operating system, independent from AETHER OS and LIGHTNING
- MineOS-inspired graphical desktop and installer
- OpenComputers hardware inventory
- Modular compatibility adapters
- OpenSecurity management application (ServertineOS)
- Safe installation without formatting or partitioning disks

## Requirements
- Minecraft 1.21.1 with NeoForge and OpenComputers Rebooted
- OpenOS for the current bootstrap and installer
- GPU + screen recommended; keyboard fallback is available
- Internet Card for downloading/installing

## Bootstrap
Download get-mgmt.lua to OpenOS and run it. It downloads the installer and required modules into /mgmt.

Then run:
    lua /mgmt/installer.lua

Choose a separate writable filesystem. The OpenOS boot filesystem is excluded. Existing mgmt folders are skipped. The installer does not format or partition drives.

## Start MGMT from its installed disk
Example if the target disk is mounted as /mnt/7c7:
    lua /mnt/7c7/mgmt/mgmt.lua

You can also run boot.lua from the installed folder. This is an OpenOS chainloader, not an EEPROM BIOS.

## Applications
- ServertineOS: OpenSecurity card writer and alarm panel. Component methods are checked before use. Alarm activation asks for confirmation.
- Hardware Monitor: lists detected OpenComputers components.
- Compatibility Center: shows the current adapter status.

## Compatibility
OpenComputers components are discovered dynamically. OpenSecurity has a discovery adapter. Other mod integrations (AE2, Mekanism, Create, Draconic Evolution) are planned and depend on APIs exposed by those mods. MGMT does not claim universal mod compatibility.

## Safety
MGMT never formats or partitions a disk. The installer refuses the current OpenOS boot filesystem and does not overwrite a target containing an existing mgmt directory. Back up important files before testing.

## License
MIT. See LICENSE.
