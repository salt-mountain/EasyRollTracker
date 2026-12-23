# Easy Roll Tracker Forever

Tracks `/roll` results for loot in **World of Warcraft: Forever**. Link an item, say "roll", and see who
is winning, who is tied and who passed.

**Only you need the addon.** It reads everyone's rolls from chat, so it works for the whole raid.

## Features

- **Starts a roll by itself** when the raid leader or an assistant links an item with the word "roll", for example
  `/rw [Dragon's Call] ROLL`. In a party, the leader's party message does the same.
- **One row per player**, best roll first. Only the first roll counts; extra rolls are listed beneath it.
- **Main spec before off spec:** `/roll 100` ranks above any lower maximum, such as `/roll 99`.
- **Ties:** tied players are highlighted, and *Announce Tie* asks those who still have to reroll.
- **Passing:** players can type `pass` in party or raid chat.
- **Corrections:** right-click a player to ignore a roll, mark a pass or announce the winner. Ignoring and
  passing can be undone.
- **Only group or raid members count.** Rolls by bystanders are listed, but marked "Not in group".
- Names in class color, item tooltips, automatic closing and a log you can copy.

## How to use it

1. Type `/rt` to open the window.
2. If you are the raid leader, an assistant or the party leader, link the item in chat with the word
   "roll". You can also drag the item into the window and click **Open Roll**.
3. When everyone has rolled, click **Close Roll**. The winner is announced in chat.

If someone else leads the loot, just keep the window open. It follows their messages, even if they don't
have the addon.

To try it alone, leave your group and send `/say [item link] roll`.

| Command | |
|---|---|
| `/rt` | Shows or hides the window |
| `/rt config` | Opens the options |
| `/rt close` | Closes the current roll |
| `/rt clear` | Clears the list |
| `/rt reset` | Resets the list and all options |
| `/rt help` | Lists the commands |

`/rolltrack` and `/erolltracker` work too.

## Limitations

- One item can be open at a time.
- Corrections are not shared with other players who use the addon.
- The game can hide chat from addons during some encounters. Rolls made then are not listed. This has not
  been tested in dungeons and raids yet.
- The separate instance chat of matchmade groups is not read.
- The list is cleared when you log out or reload.

## Feedback

Please report bugs and ideas as a
[GitHub issue](https://github.com/salt-mountain/EasyRollTracker/issues). The exact rules for ranking, ties
and passes are in [roll-rules.md](https://github.com/salt-mountain/EasyRollTracker/blob/main/docs/roll-rules.md).

## Credits

This is a continuation of [Easy Roll Tracker](https://github.com/ErythroGuild/EasyRollTracker) by Ernest Gu
(ErythroGuild), which was made for retail WoW and is also
[on CurseForge](https://www.curseforge.com/wow/addons/easy-roll-tracker). It was ported to WoW: Forever, and
the ranking, ties, passes and starting rolls from chat were added. What changed is in the
[changelog](https://github.com/salt-mountain/EasyRollTracker/blob/main/CHANGELOG.md). Thanks also to
[everyone who helped with the original](https://github.com/salt-mountain/EasyRollTracker/blob/main/Acknowledgements.md).

Licensed under the
[Mozilla Public License 2.0](https://github.com/salt-mountain/EasyRollTracker/blob/main/License.md), like the
original.
