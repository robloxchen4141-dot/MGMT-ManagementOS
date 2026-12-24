# MGMT – ManagementOS

MGMT is an independent, modular management operating system project for **OpenComputers**.

> Status: early development (0.1-dev). This is a working scaffold, not yet a complete OS.

## Goals
- Graphical installer inspired by the MineOS installation flow
- Hardware discovery for OpenComputers components
- Modular drivers and compatibility adapters
- Desktop shell and system management tools
- Recovery and diagnostics
- Safe installation: existing disks are never formatted automatically

## Requirements
- Minecraft 1.21.1 modpack with OpenComputers Rebooted / compatible OpenComputers API
- OpenOS environment to launch the current installer prototype
- GPU and screen recommended; text fallback is included

MGMT is independent from AETHER OS and LIGHTNING. It does not promise universal compatibility with every mod: integrations require an exposed component/API or a dedicated bridge.

## Current prototype
Place the repository at `/mgmt`, then run:

```sh
lua /mgmt/installer.lua
```

The installer currently provides:
- Welcome screen and hardware check
- GPU/screen and memory detection
- Scrollable filesystem list using Up/Down
- Read-only drive details using Enter
- Esc to leave the drive list

The system diagnostic screen can be launched with:

```sh
lua /mgmt/mgmt.lua
```

## Safety
This prototype only detects hardware and displays available filesystems. It does **not** partition, format, erase, mount, or copy files to a disk.

## Project layout
- `installer.lua` – graphical installer prototype
- `mgmt.lua` – system entry point
- `core/` – hardware and UI helpers
- `drivers/` – future device drivers
- `adapters/` – optional mod integrations
- `desktop/` – future desktop shell
- `assets/` – project artwork

## License
MIT. See [LICENSE](LICENSE).
