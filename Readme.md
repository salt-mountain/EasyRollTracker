# Easy Roll Tracker

A lightweight addon to list `/roll` results in a raid,
with many convenience features. Open the tracking window
with `/rt` or `/rolltrack`.

**Feedback, suggestions, and criticism are welcome!**
Open a [new GitHub issue][6] for the fastest response,
but comments in other places will get to me eventually.

### Limitations
- Only one roll can be open at a time
- Loot master corrections (ignored rolls, passes) are
not synced to other players
- Rolls the game hides from addons during chat lockdown
are not listed
- Specs are fetched one-at-a-time, and subject to server
limits (need to send inspect request and be in range).
They stay blank on WoW: Forever for now

### Major features

- Listing and sorting all `/roll` results in group
- Tracking the number rolled out of
- Ranking main spec (`/roll 100`) over off spec (any lower
number); only a player's first roll counts
- Spotting ties for first place, listing the tie-break
rerolls and announcing who still has to roll
- Announcing the winner when closing, or by right-clicking them
- Right-click a roll to ignore it or mark the player as passed
- Passing by typing `pass` in party or raid chat
- Opening a roll when the raid leader or an assistant (in a
party, the leader) links one item with the word "roll"
- Announcing loot rolls: `/rw` in a raid (raid chat if you are not the
leader or an assistant), party chat in a party
- A variety of customizable options

### Commands

*These can be opened with any of the addon aliases:*
*`/rt`, `/rolltrack`, or `/erolltracker`.*

- `/rt`: toggles main window
- `/rt help`, `h`, `?`: prints a list of available commands
- `/rt config`, `opt`, `options`: opens the addon settings
- `/rt close`: closes the current roll
- `/rt clear`: clears the main window
- `/rt reset`: reset all addon data

### Minor features

- Slash command (`/rt`) interface
- Minimap button for quick access
- Displaying spec and role indicators
- Formatting names with class color
- Highlighting out-of-bounds rolls
- Drag-and-drop or shift-click items
- Items can be dragged onto editbox
- Parses valid plaintext to itemlinks
- Option to only allow valid itemlinks
- Tooltip preview of items
- Option to automatically close rolls after a delay
- Export logs of all items/rolls onscreen
- Option to auto-export when history is cleared
- Resizable window
- Maximize by double-clicking titlebar / resize handle

*The project can be found on CurseForge [here][1].*

*Download the latest release from GitHub [here][2].*

*A roadmap for future releases can be found [here][3].*

*Screenshots (including historical versions) hosted*
*on Imgur [here][4].*

*Latest CurseForge screenshots are [here][5].*

[1]: https://www.curseforge.com/wow/addons/easy-roll-tracker
[2]: https://github.com/ErythroGuild/EasyRollTracker/releases/latest
[3]: https://github.com/ErythroGuild/EasyRollTracker/milestones
[4]: https://imgur.com/a/AZu9CpG
[5]: https://www.curseforge.com/wow/addons/easy-roll-tracker/screenshots
[6]: https://github.com/ErythroGuild/EasyRollTracker/issues/new
