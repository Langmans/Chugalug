# Chugalug

[![CI](https://github.com/Langmans/Chugalug/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Chugalug/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Your potion, healthstone, mana gem or rune, the moment it fits. In combat too.

> [!NOTE]
> **Inspiration:** FullManaForever, which tells you when a mana potion fits. I wanted that for health too, with
> healthstones, gems and runes, and light enough to forget it is there.

![Three moments: missing mana shows the mana potion and gem, missing health the healing potion and healthstone, and a potion on cooldown comes back in grey](docs/icons.svg)

*Drawn, not a screenshot: in the game you see the items' own icons. The bars are your own unit frame's; Chugalug has none.*

- **Four places:** healing potion, healthstone, mana potion, and mana gem or rune. Potions share one cooldown and the rest
  another, so you can need both at once. Switch off what you don't want; a place you carry nothing for takes no room.
- **The moment it fits:** an icon shows when you miss as much as the item gives, so nothing goes to waste. All of it,
  its average, or below a percentage of your own.
- **The right one:** of what you carry and have the level for, the strongest that fits. A small potion for a small gap,
  a large one for a large gap. Or only ever your strongest.
- **When you are low** it shows anyway, below 20% to begin with, also when part of a large potion would be lost.
- **Runes cost health:** a Demonic or Dark Rune shows only while you have its price, and 30% of your health on top.
- **The cooldown:** the icon goes when you drink, comes back in grey for the last five seconds, and pops when it is ready.
  The sound is only for in combat, and can be any other from LibSharedMedia.
- **What counts:** potions that put you to sleep, hurt you afterwards or give almost nothing are off until you switch them
  on. Draughts show in battlegrounds only.
- **The look and the place:** ElvUI's look when you have it, plain otherwise. Moved with ElvUI, EllesmereUI, BlizzMove or
  the game's Edit Mode.

## Options

![The options of Chugalug: Show an example; Icons; Show an icon when; Which one; Always below %; Health to spare for a rune; Show; Grey for the last seconds; What counts; Sound; Only in combat; Icon size; and more](docs/options.svg)

## What the game doesn't allow

- **A click to drink:** which item an icon stands for may not change in combat, so it only shows. Drink from your bars.
- **Your health and mana as numbers:** the game hides them from addons in combat, but does draw with them. So
  no sound when a potion starts to fit, only when its cooldown is over.

It looks at your health and mana at most five times a second, only when they change, and not at all for what is on
cooldown.

| Command | |
|---|---|
| `/chug test` | shows an example, or stops it |
| `/chug options` | the options |

## Development

- `tools/items.mjs` made `Core/Items.lua` from the game's own tables, `tools/sound.mjs` made the sound.

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/Chugalug/blob/main/Licenses/README.md).
