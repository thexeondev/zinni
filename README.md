# Zigie
A free and open-source server emulator for the game Zenless Zone Zero.
![Screenshot](assets/img/ingame.png)

## Installation
You can download a pre-built, ready-to-use executable from the [releases page](https://git.xeondev.com/RiduTimes/zigie/releases).

## Building from Source
Ensure you have Zig compiler of version `0.17.1`. You can download it from the official website: [Linux](https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz)/[Windows](https://ziglang.org/download/0.17.1/zig-x86_64-windows-0.17.1.zip), or by using a [version manager](https://git.xeondev.com/nyan/zvm/releases).

First, double-check the compiler version
```sh
$ zig version
0.17.1
```

If the output matches, simply run
```sh
zig build
```

If the compilation succeeds, the server executable should appear in the `zig-out/bin` directory.

## Configuration
To start the server, simply run the `zigie` executable.

To see the available commands and their options, run `zigie --help`.

Some options can be customized through a configuration file. Default settings are declared in [defaults/zigie.zon](defaults/zigie.zon).

Before trying to connect to server, make sure you have the compatible client version (`CNBetaWin3.5.1` at the time of writing) and [glider](https://git.xeondev.com/RiduTimes/glider) installed.

## Features
Zigie is in active development. At present, it has the following features available:
- Logging in
- Overworld with NPC spawn, including Roscaelifer
- Investigation Zones
- Shiyu Defense and Deadly Assault
- W-Engines, Disc Drives, Potential Vision, Skins
- Training room

For the implementation roadmap, see [the issue tracker](https://git.xeondev.com/RiduTimes/zigie/issues).

## Contributing
[Donate](https://boosty.to/xeondev/donate).

[Join project-specific discord server](https://zzz.xeondev.com).

[Join ReversedRooms discord server](https://discord.xeondev.com).

[Join ReversedRooms telegram channel](https://t.me/reversedrooms).
