# Gift Manager

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe).

## What it does

**Gift Manager** automatically collects and accepts selected gifts when you enter the town, provided there is enough inventory space.

The mod checks for new available gifts whenever updated gift data is received from the server. Newly available gifts are automatically processed without requiring you to re-enter the town.

The mod checks your inventory and only accepts gifts for items that are not already at their inventory limit. This helps prevent unnecessary gifts from being accepted when your inventory is full.

It also removes the gift notification from the town screen, keeping the interface clean.

<!-- drh:show -->

## Features

- Automatically sends gifts of the selected type to eligible friends when leaving the loading screen or town screen, if enabled in the settings (disabled by default).
- Automatically accepts selected gifts when sufficient inventory space is available, without sending a gift back to the sender as the game normally does when accepting gifts manually.
- Checks inventory limits before accepting gifts.
- Optionally hides the gift notification from the town screen.
- Avoids accepting gifts when the corresponding inventory is full.

<!-- /drh:show -->

## How to use

1. Install and enable **Gift Manager** in the DRH Launcher.
2. Start the game.
3. Enter the town.
4. The mod automatically checks your inventory and available gifts.
5. Newly available eligible gifts are processed and accepted automatically.

No additional configuration or manual interaction is required.

## Installation

Install the mod through the DRH Launcher.

For information about creating and installing mods, see the [Making a mod guide](https://github.com/Tutez64/Dungeon-Rampage-Haxe/blob/master/docs/making-a-mod.md).

## Credits

- Built with [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe).
- Based on the [DRH Mods Template](https://github.com/Tutez64/DRH-Mods-Template).