# Roll rules

How the addon decides who is ahead for an item. Agreed 2026-12-22.

## What counts
- Each player's **first roll** counts. Later rolls are **extra** and change nothing, unless they are
  a tie-break.
- **Main spec:** the maximum equals the one set in the options (100 by default).
- **Off spec:** any lower maximum, such as `/roll 99`.
- **Invalid:** a higher maximum. It is listed, flagged, and never counts.

## Ranking
1. Main spec, highest first.
2. Off spec, highest first. Different lower maximums are not separated.
3. Players with nothing that counts, including those who passed.

## Ties
- Only a tie for **first place** needs a reroll.
- Each tied player's next roll with the same maximum as their first roll is their **tie-break**.
  The addon waits until every tied player has rolled. The highest wins, and the others drop out.
  If the highest is tied again, those players go to another round.
- A second roll in the same round, or a roll with another maximum, is extra.
- A late first roll still counts. A higher one takes the lead. An equal one joins the tie and owes
  every round from the first.
- Closing a roll while first place is tied keeps that item listening for rolls, until the tie is
  settled or another roll is opened.

## Loot master controls
Right-click a roll:
- **Don't count this roll:** gray and crossed out. The player's next roll takes its place.
- **Player passed:** withdraws everything the player has rolled so far.

Both can be undone, stay visible, and are labelled in the exported log. They are not synced.

## Passing in chat
- While a roll is open, a raid or party message that is only the word "pass" marks the player as
  passed. Capitals, spaces around it and closing punctuation do not matter.
- Players who never rolled are listed too.
- A roll made **after** passing counts as a new first roll, so a player can pass on main spec and
  then roll for off spec.

## Announcing a tie
A button, active only while first place is tied, names the tied players and asks them to roll again.
Nothing is sent without a click. It uses the same channels as opening a roll.
