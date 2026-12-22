# Port to WoW: Forever

Findings from 2026-12-22. "Export" is the API list in Atraeau/WoW-Addons, taken from Forever
1.60.1 build 70790 on 2026-11-05. Nothing here has been tested in-game.

## Confirmed against the export

| Where | Problem | Replacement |
|---|---|---|
| `EasyRollTracker.toc` | Interface is 80300 | 16001 |
| `consts.lua:19` | `GetAddOnMetadata` is gone. Runs at load, so it stops the addon | `C_AddOns.GetAddOnMetadata` |
| `Libs/ChatThrottleLib-r80` | Hooks the global `SendAddonMessage`, which is gone | Update the library |
| `EasyRollTracker.lua`, `components.lua` | `GetItemInfo` is gone | `C_Item.GetItemInfo` |
| `color.lua:141` | `GetItemQualityColor` is gone | `C_Item.GetItemQualityColor` |
| `EasyRollTracker.lua:459` | `PickupItem` is gone | `C_Item.PickupItem` |
| `EasyRollTracker.lua:434` | `MouseIsOver` is not in the export | The frame's own `IsMouseOver` |
| `EasyRollTracker.lua:332` | `GetMaxResize` | `GetResizeBounds` (3rd and 4th values) |

All events the addon registers exist in the export.

## Needs care
- **Two-part names.** Forever characters have a surname, returned as the second value of
  `UnitFullName` (reported by Atraeau's design journal). Our roll pattern does not allow spaces,
  and the sync code treats text after `-` as a realm. Both could misidentify players.
- **Specs.** The spec table holds retail specialization IDs.
- **Item links.** The pattern expects `|cff` colors. Newer clients may use another format.

## To confirm in-game
- Interface number: `/dump select(4, GetBuildInfo())`
- Exact text of a `/roll` message, solo and in a dungeon or raid group.
- Whether roll messages can be read inside instances.
- The raw text of an item link.

## Publishing on CurseForge (later)
- Needs a unique name, English summary and description, license, category, a 400x400 logo that
  is not webp, a .zip file and a changelog for each file.
- Forks are allowed if the license permits. Credit and link the original, say what changed, and
  do not copy its description.
- Not yet known: whether Forever is a selectable game version, and automatic packaging from GitHub.
