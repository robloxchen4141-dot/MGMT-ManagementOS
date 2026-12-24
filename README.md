# MGMT — ManagementOS

MGMT is a standalone modular management OS for OpenComputers Rebooted.

**Version:** 2.0 clean rebuild (experimental; requires in-game testing).

## Requirements
- Minecraft 1.21.1 / NeoForge with OpenComputers Rebooted
- OpenOS bootstrap
- Internet Card for installation
- GPU, screen and keyboard recommended; touch input is supported where the screen emits touch events

## Install
Download `installer.lua` to OpenOS and run it:

```sh
wget -f https://raw.githubusercontent.com/robloxchen4141-dot/MGMT-ManagementOS/main/installer.lua /tmp/mgmt-installer.lua
lua /tmp/mgmt-installer.lua
```

The installer:
1. Excludes the current OpenOS boot filesystem.
2. Lets you choose a writable target filesystem.
3. Downloads all new files before modifying the target.
4. Deletes **only** the selected filesystem's old `/mgmt` directory.
5. Waits five seconds after deletion.
6. Installs the new MGMT files and reports errors.

It does not format or partition a disk and does not intentionally delete files outside the selected `/mgmt` directory. Back up important data before testing.

## Start
If the selected filesystem is mounted at `/mnt/7c7`, run:

```sh
lua /mnt/7c7/mgmt/mgmt.lua
```

This currently runs as an OpenOS application/chainloader, not as a standalone EEPROM BIOS.

## Included apps
- ServertineOS: OpenSecurity card-writer and alarm interface
- Hardware Monitor: component inventory
- Compatibility Center: integration status

## Compatibility
OpenComputers components are discovered dynamically. OpenSecurity discovery is included. Other mod adapters are not implemented yet; integration depends on APIs exposed by each mod. Universal mod compatibility is not promised.

## License
MIT. See `LICENSE`.
