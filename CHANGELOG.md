# Changelog

User-visible changes and why they were made. Newest first.

## 3.1.2 (unreleased)

- Rolls no longer get slower to list as the evening goes on. Every roll used to redraw all earlier
  items too; now only the item that changed is redrawn, and nothing while the window is closed.
- The addon no longer inspects everyone who rolls. It did so for the spec tag, which was always blank in
  Forever.

## 3.1.1 (unreleased)

- An empty box in the options keeps its previous value. An empty roll maximum used to mark every roll
  "Too high", and an empty auto-close delay closed rolls at once. If this happened to you, the default
  returns when you log in.
- "Highlight roll threshold" in the options is now called "Main spec roll maximum", which is what it sets.
- The addon calls itself "Easy Roll Tracker Forever" in the game too.
- `/rt reset` shows a hidden minimap button again right away, and the button's position is saved after a reset.
  It also closes the options window, which still showed the old settings.
- Right-clicking the minimap button while the options are open no longer keeps the main window from
  returning afterwards.

## 3.1.0 (2026-12-25)

First release for World of Warcraft: Forever.

Tested in-game solo, in a party and in a raid. The ranking rules are in
[roll-rules.md](https://github.com/salt-mountain/EasyRollTracker/blob/main/docs/roll-rules.md).

- Only a player's first roll counts. Repeat rolls are listed beneath it as extra rolls instead of
  appearing as separate entries, so the order of rolls can be seen.
- Main spec (the "Highlight roll threshold" in the options) ranks above off spec (any lower maximum). Rolls with a
  higher maximum are listed as "Too high" and never count.
- The leader is marked. A tie for first place is marked "Tie" or "Reroll", rerolls are shown as
  tie-breaks, and an "Announce Tie" button appears to ask the remaining players to roll again. A tie
  can still be settled after the roll is closed, until another item is opened.
- Right-click a roll to stop counting it, or to mark the player as passed. Both can be undone.
- Typing `pass` in party or raid chat while a roll is open marks you as passed. Tied players can also
  pass after it is closed.
- The raid leader or an assistant (in a party, the leader) can open a roll by linking one item with
  the word "roll" in chat. Outside a group your own `/say` works, for testing. Closing still takes the
  button, `/rt close`, auto-close or opening another item.
- Opening the item that is already open does nothing, so reminders and synced alerts no longer add
  extra headings. Opening another item closes the current one.
- The auto-close timer of an earlier item no longer closes a later one, and auto-close only applies
  to rolls you opened yourself.
- "Close Roll" does nothing when no roll is open. "Clear All" no longer announces the closing of a
  roll someone else opened.
- "Close Roll" names the winner in chat. "Announce Winner", as a button after closing or by right-clicking
  the leader, does so later or again. Auto-close leaves the name out so mistakes can be corrected first.
- In a raid, announcements go to raid chat if you cannot send raid warnings.
- Auto-close no longer causes an error outside a group. It closes the roll without a chat message there.
- "Close Roll" by someone who neither opened the roll nor leads the group only affects their own window.
  It used to announce the closing to the group although nobody else's addon closed it.
- Exported logs show the list in display order, with labels.
- New minimap button icon.
- Clicking into the item box or the exported log no longer causes an error.
- Only rolls by members of your raid or party count. Others are listed as "Not in group"; right-click one
  on an item and choose "Count this roll" to count it anyway.
- Items the game has not loaded yet no longer keep a question mark icon after their data arrives.

## 3.0.0 (not released separately)

Version 3.0.0, based on ErythroGuild/EasyRollTracker v2.3.1.

- Ported to World of Warcraft: Forever. Retail 8.3 is no longer supported.
- Replaced game functions that Forever removed or deprecated, so the addon can load and run.
- Item links in the newer color format are accepted, including shift-clicking a link into the
  item box.
- Chat messages the game hides from addons during chat lockdown are ignored instead of causing
  errors. Rolls sent then are not listed.
- "Clear All" and `/rt reset` no longer stop with an error.
- The spec tag stays blank for now, because Forever's talents differ from retail's specs.
- Spec lookup: an unknown spec or a player who cannot be inspected is left blank instead of
  causing errors or blocking everyone after them. Players waiting in line are now looked up.
- Links for items with random suffixes or a crafter are accepted.
- The "all chat prefix slots" warning appears only when the slots are actually full, and syncing
  stays on if the prefix is already registered.
- Characters with two-part names (first name and surname) now work: their rolls are listed, with
  class color and role, and roll alerts from them sync. Rolls from players outside your
  group are listed without those details.
- Updated the bundled CallbackHandler, ChatThrottleLib and LibDBIcon libraries for the new client.
