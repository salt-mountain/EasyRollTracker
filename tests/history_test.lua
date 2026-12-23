-- Run from the repository root: lua5.1 tests/history_test.lua
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = "+" } }
for _, file in ipairs({ "rolls", "matching", "history" }) do
	dofile("EasyRollTracker/" .. file .. ".lua")
end
local ext = eRollTracker.ext

local itemA = "|cnIQ4:|Hitem:1::::::::60|h[A]|h|r"
local itemA2 = "|cffa335ee|Hitem:1::::::::12|h[A]|h|r"
local itemB = "|cnIQ4:|Hitem:2|h[B]|h|r"

local history
local function new() history = ext.NewHistory() end
local function open(item) return ext.OpenItem(history, item, 100) end
local function roll(name, value, max)
	ext.RecordRoll(history, ext.NormalizeName(name), value, max or 100, 100)
end

-- Rows as "name roll label" (sub-rows start with "+"), headings and dividers.
local function expect(want)
	local got = {}
	for _, row in ipairs(ext.BuildRows(history)) do
		if row.type == "entry" then
			table.insert(got, (row.sub and "+" or "") .. row.name .. " " .. (row.roll or "-")
				.. (row.label and " " .. row.label or ""))
		elseif row.type == "heading" then
			table.insert(got, "[" .. row.block.item:match("%[(.)%]") .. "]")
		else
			table.insert(got, row.text or "---")
		end
	end
	got = table.concat(got, ", ")
	assert(got == want, "\nwant " .. want .. "\ngot  " .. got)
end

local function row(name, kind)
	for _, r in ipairs(ext.BuildRows(history)) do
		if r.name == name and (kind == nil or r.kind == kind) then return r end
	end
end

-- the same opening arriving twice, in either order and format
for _, order in ipairs({ { itemA, itemA2 }, { itemA2, itemA } }) do
	new()
	assert(open(order[1]))
	assert(not open(order[2]))
	expect("[A]")
end

-- opening a second item closes the first
new()
open(itemA)
roll("A", 50)
local first = history.current
open(itemB)
assert(history.current ~= first and not first.open)
expect("[A], A 50 Leader, ---, [B]")

-- an auto-close timer holds its block, which is no longer current
ext.CloseItem(history)
assert(history.current == nil and not ext.CloseItem(history))

-- reroll after closing on a tie; others go below the divider
new()
open(itemA)
roll("A", 90)
roll("B", 90)
ext.CloseItem(history)
roll("C", 99)
roll("A", 10)
expect("[A], A 90 Tie, +A 10 Tie-break 1, B 90 Reroll, ---, C 99")
local block, waiting = ext.GetTie(history)
assert(block == history.last and #waiting == 1 and waiting[1].name == "B")
roll("B", 20)
expect("[A], B 90 Leader, +B 20 Tie-break 1, A 90, +A 10 Tie-break 1, ---, C 99")
assert(not ext.GetTie(history))
-- late roll after the tie is settled
roll("A", 100)
expect("[A], B 90 Leader, +B 20 Tie-break 1, A 90, +A 10 Tie-break 1, ---, A 100, C 99")

-- a winner passing after closing reveals a tie that accepts rerolls
new()
open(itemA)
roll("A", 95)
roll("B", 90)
roll("C", 90)
ext.CloseItem(history)
ext.TogglePass(row("A"))
roll("B", 5)
roll("C", 6)
expect("[A], C 90 Leader, +C 6 Tie-break 1, B 90, +B 5 Tie-break 1, A - Passed, +A 95 Withdrawn, ---")

-- opening another item ends the rerolls
new()
open(itemA)
roll("A", 90)
roll("B", 90)
ext.CloseItem(history)
open(itemB)
ext.CloseItem(history)
roll("A", 10)
assert(not ext.GetTie(history))
expect("[A], A 90 Tie, B 90 Tie, ---, [B], ---, A 10")

-- two formats of one name are one player
new()
open(itemA)
roll("Cormack+Stormhammer", 40)
roll("Cormack-Stormhammer", 50)
roll("Cormack Stormhammer", 60)
expect("[A], Cormack Stormhammer 40 Leader, +Cormack Stormhammer 50 Extra roll, "
	.. "+Cormack Stormhammer 60 Extra roll")

-- off spec is set apart, and loot master controls can be undone
new()
open(itemA)
roll("A", 10)
roll("B", 80, 99)
ext.TogglePass(row("A"))
expect("[A], Off spec, B 80 Leader, No roll, A - Passed, +A 10 Withdrawn")
assert(ext.CanUndoPass(row("A")))
ext.TogglePass(row("A"))
expect("[A], A 10 Leader, +A - Ignored pass, Off spec, B 80")
ext.ToggleIgnored(row("A"))
expect("[A], Off spec, B 80 Leader, No roll, A 10 Ignored, +A - Ignored pass")
ext.ToggleIgnored(row("A"))
expect("[A], A 10 Leader, +A - Ignored pass, Off spec, B 80")

-- loose rolls are listed by number
new()
roll("A", 5)
roll("B", 500, 1000)
roll("C", 70)
expect("B 500 Too high, C 70, A 5")

-- after closing on a tie: announcing the item again asks for rerolls, and tied players may pass
new()
open(itemA)
assert(not ext.IsRerollCall(history, itemA))
roll("A", 90)
roll("B", 90)
roll("C", 50)
assert(not ext.IsRerollCall(history, itemA))	-- still open: a reminder, handled by OpenItem
ext.CloseItem(history)
assert(ext.IsRerollCall(history, itemA2) and not ext.IsRerollCall(history, itemB))
assert(not ext.RecordPass(history, "C") and not ext.RecordPass(history, "D"))
roll("A", 10)
assert(ext.RecordPass(history, "A"))
expect("[A], B 90 Leader, C 50, A - Passed, +A 90 Withdrawn, +A 10 Withdrawn, ---")
assert(not ext.IsRerollCall(history, itemA))	-- settled: opens it anew
assert(not ext.RecordPass(history, "B"))
new()
assert(not ext.RecordPass(history, "A"))

-- winner
local function winner(want)
	local w = ext.GetWinner(history.current or history.last)
	local got = w and ext.WinnerText(w)
	assert(got == want, tostring(got))
end
new()
open(itemA)
winner(nil)
roll("A", 95, 99)
winner("A (95, off spec)")
roll("B", 40)
roll("C", 40)
winner(nil)	-- tied
ext.CloseItem(history)
roll("B", 7)
roll("C", 8)
winner("C (40)")
assert(ext.RecordPass(history, "C") == false)	-- settled: the loot master marks the pass
ext.TogglePass(row("C", "first"))
winner("B (40)")

-- a repeated tie is announced with the latest roll
local function tie(want)
	local _, waiting = ext.GetTie(history)
	assert(waiting and waiting[1].roll == want, waiting and waiting[1].roll)
end
new()
open(itemA)
roll("A", 1, 2)
roll("B", 1, 2)
tie(1)
roll("A", 2, 2)
tie(1)	-- B has not rerolled yet
roll("B", 2, 2)
tie(2)

-- rolls by outsiders only count if the loot master says so
new()
open(itemA)
ext.RecordRoll(history, "X", 99, 100, 100, true)
roll("A", 50)
expect("[A], A 50 Leader, X 99 Not in group")
ext.ToggleIgnored(row("X"))
expect("[A], X 99 Leader, A 50")
roll("B", 99)
ext.RecordRoll(history, "X", 70, 100, 100, true)	-- once counted, their tie-break is too
roll("B", 7)
expect("[A], X 99 Leader, +X 70 Tie-break 1, B 99, +B 7 Tie-break 1, A 50")
new()
ext.RecordRoll(history, "X", 99, 100, 100, true)
expect("X 99 Not in group")

print("history_test: OK")
