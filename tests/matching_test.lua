-- Run from the repository root: lua5.1 tests/matching_test.lua
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = "+" } }
dofile("EasyRollTracker/matching.lua")
local ext = eRollTracker.ext

for _, text in ipairs({ "pass", "Pass", " PASS. ", "pass!!" }) do
	assert(ext.IsPass(text), text)
end
for _, text in ipairs({ "passing", "i pass", "pas", "pass on this", "pass?", "" }) do
	assert(not ext.IsPass(text), text)
end

local link = "|cnIQ4:|Hitem:19019::::::::60|h[Dragon's Call]|h|r"
for _, text in ipairs({ link .. " ROLL", "Roll for " .. link, "roll: " .. link, link .. " /roll!" }) do
	assert(ext.FindRollItem(text) == link, text)
end
for _, text in ipairs({
	link, "roll", link .. " rolls", "scroll " .. link, link .. link .. " roll",
	"Closed roll for " .. link,
	"|cffa335ee|Hitem:1|h[Roll]|h|r",	-- the word is part of the item
}) do
	assert(not ext.FindRollItem(text), text)
end

assert(ext.ItemKey(link) == ext.ItemKey("|cffff8000|Hitem:19019::::::::59|h[Dragon's Call]|h|r"))
assert(ext.ItemKey(link) ~= ext.ItemKey("|cnIQ4:|Hitem:19020|h[Dragon's Call]|h|r"))
assert(ext.ItemKey(" Thunderfury") == ext.ItemKey("thunderfury "))

assert(ext.NormalizeName("Cormack+Stormhammer") == "Cormack Stormhammer")
assert(ext.NormalizeName("Cormack-Stormhammer") == "Cormack Stormhammer")

local players = { { name = "Cormack Stormhammer", max = 100 }, { name = "Aldric Stormwind", max = 100 } }
local messages = ext.TieMessages(link, 87, players)
assert(#messages == 1 and messages[1] == "Tie at 87 for " .. link
	.. ": Cormack Stormhammer, Aldric Stormwind, please roll again (/roll 100).", messages[1])
assert(not ext.FindRollItem(messages[1]))

players[2].max = 50
assert(ext.TieMessages("x", 40, players)[1] == "Tie at 40 for x: Cormack Stormhammer (/roll 100), "
	.. "Aldric Stormwind (/roll 50), please roll again.")

local many = {}
for i = 1, 20 do many[i] = { name = "Cormack Stormhammer" .. i, max = 100 } end
messages = ext.TieMessages(link, 87, many)
assert(#messages > 1)
for _, message in ipairs(messages) do
	assert(#message <= 255 and not ext.FindRollItem(message))
end
assert(table.concat(messages):find("Stormhammer20", 1, true))

local winner = ext.WinnerText({ name = "Roll Stormhammer", roll = 87 })
assert(winner == "Roll Stormhammer (87)")
assert(not ext.FindRollItem("Winner of " .. link .. ": " .. winner .. "."))
assert(not ext.FindRollItem("Closed roll for " .. link .. ". Winner: " .. winner .. "."))

print("matching_test: OK")
