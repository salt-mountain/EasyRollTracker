# Roll rules

How the addon decides who is ahead for an item. Agreed 2026-12-22.

## Opening and closing
- **Open Roll** announces the item and opens it. So does a message from the raid leader or an
  assistant that has exactly one item link and the word "roll", such as `/rw [Dragon's Call] ROLL`.
  In a party the leader's party message does the same. The addon then announces nothing itself.
- Capitals do not matter. "roll" must be its own word. The addon's own "Closed roll for" message
  never opens anything.
- A second message for the item that is already open changes nothing, so reminders are safe.
- After closing on a tie, a message for the same item is a call to reroll and does not open it anew.
  Use Open Roll if the same item dropped twice.
- Chat only opens items. Close with the button, `/rt close`, auto-close or by opening another item.
- Opening another item closes the current one.
- Only the leader and assistants open and close rolls in other players' windows. Whoever opened a roll
  can also announce its closing, tie or winner in chat. For anyone else, Close Roll closes it in their
  own window, without a message.
- When not in a group, the player's own `/say` works for both this and passing, for testing.
- **Once an item is closed with a clear leader, rolling is done.** Later rolls are listed below the
  divider and change nothing.
- While first place is tied on the last closed item, rerolls by the tied players still count for it,
  until the tie is settled or another item is opened. This includes a tie that only appears after
  closing, for example because the winner passed.
- With nothing open, rolls are listed by number, without a leader or ties.
- The loot master controls below also work on closed items, because a winner may still pass.

## What counts
- Each player's **first roll** counts. Later rolls are **extra** and change nothing, unless they are
  a tie-break.
- **Main spec:** the maximum equals the one set in the options (100 by default).
- **Off spec:** any lower maximum, such as `/roll 99`.
- **Invalid:** a higher maximum. It is listed, flagged, and never counts.
- Only members of the current raid or party count; when solo, only the player. Other rolls are listed as
  "Not in group". On an item they are crossed out, and the loot master can choose "Count this roll",
  which also counts that player's later rolls for it.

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
- If someone takes the lead after a tie was settled, the tied players keep the order they reached.

## Loot master controls
Right-click a roll:
- **Don't count this roll:** gray and crossed out. The player's next roll takes its place. If the item
  is already closed, only a roll they had made before closing can.
- **Player passed:** withdraws everything the player has rolled so far.

Both can be undone, stay visible, and are labelled in the exported log. They are not synced.

## Passing in chat
- While a roll is open, a raid or party message that is only the word "pass" marks the player as
  passed. Capitals, spaces around it and closing punctuation do not matter, but
  "pass?" is a question and does nothing.
- After closing on a tie, the tied players can still pass.
- Players who never rolled are listed too.
- A roll made **after** passing counts as a new first roll, so a player can pass on main spec and
  then roll for off spec. Passing gives no second chance: after a main spec roll, another main spec
  roll is extra, and the same goes for off spec. Undo the pass or ignore the first roll instead.

## Announcing a tie
A button, active only while first place is tied, names the players who still have to
reroll and asks them to roll again. After a tied tie-break it shows that roll, not the first one.
Nothing is sent without a click. It uses the same channels as opening a roll.

## Announcing the winner
- **Close Roll** names the winner in its closing message, if there is a clear one. Auto-close and
  Clear All do not, since a mistaken roll may still need correcting.
- On the last closed item, the button above becomes **Announce Winner** once there is a clear winner,
  for example after a tie is settled or the winner passes.
- Right-clicking the leader offers **Announce winner**. If the item is still open, this closes it.
- The message shows the first roll, not the tie-breaks, and says so if it was off spec.
