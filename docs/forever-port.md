# Port to WoW: Forever

Findings from 2026-12-22. "Export" is the API list in Atraeau/WoW-Addons, taken from Forever
1.60.1 build 70790 on 2026-11-05. In-game results are listed separately below.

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

## Confirmed in-game by the user, 2026-12-22
- Interface number is 16001.
- A solo `/roll` prints `Cormack Stormhammer rolls 27 (1-100)`: first name, space, surname.
- Rolls in a party and in a two-player raid group are read and matched to members (2026-12-23).
- Tested in a raid, no changes needed (2026-12-25).

## Found in Blizzard's Forever UI source
Source: https://github.com/Gethe/wow-ui-source, branch `forever`, 1.60.1.71542.
- All Blizzard UI templates we inherit from still exist.
- Item links are colored with `|cnIQ<quality>:` instead of `|cff` codes.
- Blizzard code calls `ChatFrameUtil.InsertLink`. `ChatEdit_InsertLink` is only a deprecated alias.
- Frame pools no longer have `EnumerateInactive`.
- First name and surname are joined with
  `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR`.
- `CHAT_MSG_SYSTEM` is marked `SecretInChatMessagingLockdown`: addons cannot read roll messages
  during a chat lockdown. Blizzard's `SecretPredicatesDocumentation.lua` lists boss encounters,
  challenge modes, PvP matches and "communication-restricted" maps "such as a dungeon or raid".
  Which Forever maps count is unknown. If dungeons and raids do, the addon lists no rolls there.
- Talents: Blizzard's Inspect Talents button uses `NotifyInspect` and `INSPECT_READY`, as we do.
  The points in each tree are shown from the inspected trait config
  (`Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID`). Forever seems to have one spec ID per class.

## Still open
- Specs: our table holds retail specialization IDs, so the tag stays blank. Idea: show the talent
  tree with the most points instead. Not confirmed that addons can read it.
- Whether rolls can be read during a boss fight. The raid test did not record this separately.

## Publishing on CurseForge
- Needs a unique name, English summary and description, license, category, a 400x400 logo that
  is not webp, a .zip file and a changelog for each file.
- Forks are allowed if the license permits. Credit and link the original, say what changed, and
  do not copy its description.
- Releases: set the version in the `.toc` and date the `CHANGELOG.md` heading, then publish a GitHub release
  with a new tag such as `v3.1.0` or `v3.1.0-beta1`. The Action does the rest, and replaces the release's notes with
  `CHANGELOG.md`. Pushing a `v*` tag alone also works. It needs the repository secret
  `CF_API_KEY` and `## X-Curse-Project-ID` in the `.toc`.
- BigWigsMods/packager uploads interface 16001 as a Forever version.
