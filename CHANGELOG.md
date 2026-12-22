# Changelog

User-visible changes and why they were made. Newest first.

## Unreleased

Version 3.0.0, based on ErythroGuild/EasyRollTracker v2.3.1. Not yet tested in-game.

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
