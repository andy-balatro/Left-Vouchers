# Left Vouchers

A [Lovely](https://github.com/ethangreen-dev/lovely-injector) mod for Balatro that shows the vouchers you've redeemed as small cards down the left edge of the screen during a run, so they're always in view, like on stream. It doesn't need Steamodded.

- Vouchers stack down from the top-left corner, newest at the bottom. Ones from your deck or a challenge show from the start of the run.
- An upgraded voucher sits on its base one, so the pair takes one spot.
- Hover a voucher for its description. The tooltip opens to the right.
- It pairs with [Left Tags](https://github.com/andy-balatro/Left-Tags), which stacks skip tags up the same edge from the bottom. When the vouchers would run into the tags, they overlap to fit.
- Saved runs keep the vouchers in the order you got them.

The vouchers show by default. Hide and show them with **F9**, or with the checkbox on the **Left Vouchers** page of the game's settings (Options → Settings → **Andy's Mods**, the tab Andy's mods share). The shortcut can be changed there too: click it, press the keys, and let go. Esc clears it. Both are saved in `config/left-vouchers.jkr` in the game's save folder.

The layout is made for a 16:9 window. In narrower windows the vouchers get cut off at the left edge.

## Install

1. Install Lovely: download `lovely-x86_64-pc-windows-msvc.zip` from the [Lovely releases](https://github.com/ethangreen-dev/lovely-injector/releases) and copy `version.dll` into the Balatro game directory (Steam → Balatro → Manage → Browse local files).
2. Download `Left-Vouchers.zip` from the [latest release](https://github.com/andy-balatro/Left-Vouchers/releases/latest) and extract it into `%AppData%\Balatro\Mods`, so you get `Mods\Left-Vouchers\lovely.toml`.

## Development

Link the repo into the mods folder so edits apply on the next game launch (PowerShell, from this repo):

```powershell
New-Item -ItemType Junction -Path "$env:APPDATA\Balatro\Mods\Left-Vouchers" -Target "$PWD"
```

To check what got injected, look at `%AppData%\Balatro\Mods\lovely\dump\main.lua`. Errors go to `Mods\lovely\log`.

## Credits

The idea came from **0spice**, who asked in chat whether there was a mod that shows the vouchers on the game screen. **jojohnst** suggested putting them on the left, above the tags.

![0spice and jojohnst suggesting the mod in Twitch chat](docs/credits-chat.png)
