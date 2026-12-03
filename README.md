# Gift Manager

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe).

## What it does

**Gift Manager** automatically accepts selected gifts when you enter the Loading screen, provided there is enough inventory space.

The mod checks for eligible friends whenever updated friend data is received from the server. Gifts are automatically sent to eligible friends without requiring any manual interaction.

The mod checks your inventory and only accepts gifts for items that are not already at their inventory limit. This helps prevent unnecessary gifts from being accepted when your inventory is full.

It also removes the gift notification from the town screen, keeping the interface clean.

<!-- drh:show -->

## Features

- Automatically sends gifts of the selected type to eligible friends when the friends list is refreshed (disabled by default).
- Automatically accepts selected gifts on the loading screen when sufficient inventory space is available, without sending a gift back to the sender as the game normally does when accepting gifts manually.
- Checks inventory limits before accepting gifts and skips gifts when the corresponding inventory is full.
- Optionally hides the gift notification from the town screen.

<!-- /drh:show -->

## How to use

1. Install and enable **Gift Manager** in the DRH Launcher.
2. Start the game.
3. Enter the town.
4. The mod automatically sends gifts to eligible friends whenever the friends list is refreshed.
5. The mod automatically accepts selected gifts when the loading screen appears, provided there is enough inventory space.

No additional manual interaction is required. Gift sending is disabled by default and can be enabled in the mod settings.

## Installation

Install the mod through the DRH Launcher.

For information about creating and installing mods, see the [Making a mod guide](https://github.com/Tutez64/Dungeon-Rampage-Haxe/blob/master/docs/making-a-mod.md).

## Credits

- Built with [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe).
- Based on the [DRH Mods Template](https://github.com/Tutez64/DRH-Mods-Template).