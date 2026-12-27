# Decisions

Newest first. Each entry: what we decided, what else we considered, and why.

## 2026-12-27: Drawing the list
- **Decision:** redraw only the items that changed, each in its own parent frame, and nothing while the window is closed. `history.lua` marks what changed. The spec lookup and its tag are removed.
- **Considered:** limiting how many items the list keeps, or drawing only the rows in view.
- **Why:** every roll redrew the whole list, which took about 60 times longer after 40 items than now (measured outside the game). A limit would lose history, and drawing only visible rows needs a new scroll list. Blizzard's `ResizeLayoutFrame` measures each direct child, so hundreds of rows directly inside it stay slow even when unchanged.

## 2026-12-23: Name and releases
- **Decision:** publish as "Easy Roll Tracker Forever". The folder, commands and saved data keep their names. Publishing a GitHub release runs `.github/workflows/release.yml`, which packages the addon with BigWigsMods/packager and uploads it to CurseForge. This replaces `package.ps1`.
- **Considered:** a name without "Forever", and uploading by hand.
- **Why:** the original name is taken on CurseForge, and this addon only supports Forever. The packager supports Forever and is what most large addons use. Actions are pinned to a commit because they receive the upload key.
- **LibDataBroker:** kept. Its repository states no license, but it was written to be embedded, and Deadly Boss Mods and WeakAuras also ship it from there.

## 2026-12-22: Rolls from outside the group
- **Decision:** only rolls by members of the current raid or party count. Other rolls stay listed, marked "Not in group".
- **Considered:** counting every roll, or hiding rolls from outsiders.
- **Why:** a bystander must not win an item. Marking instead of hiding shows when a real member's name failed to match.
- **Limits:** a roll counts if a member's name cannot be read, since the roller could be that member. Name matching was confirmed in-game in a party and a two-player raid group.

## 2026-12-22: Repeat rolls and ties
- **Decision:** the first roll counts, ties for first place are settled by reroll, and the loot master can ignore a roll or mark a player as passed. Rules in `docs/roll-rules.md`.
- **Considered:** v2.3.1's advice to count a player's lowest roll, and letting the loot master pick which roll counts.
- **Why:** the original list could not show the order of repeat rolls. Ignoring a roll covers mistakes and passes with one control, and everything stays visible.

## 2026-12-22: Target client and libraries
- **Decision:** WoW: Forever is the primary target, and the CurseForge listing will be for Forever. Replace ChatThrottleLib, LibDBIcon and CallbackHandler with current versions. Keep LibStub, LibDataBroker and LibWindow.
- **Considered:** updating every library, or only ChatThrottleLib, the one known to be broken.
- **Why:** the three have newer releases or packages that list Forever. LibDataBroker is already current, no need was found to change LibStub, and LibWindow's Forever release is still an alpha.
- **LibDataBroker's license:** see 2026-12-23.

## 2026-12-22: Repository history
- **Decision:** start with a single import commit of v2.3.1, in a standalone repository.
- **Considered:** a GitHub fork, or keeping all 221 original commits.
- **Why:** the user preferred a fresh start. The original history is in the ErythroGuild repository.
