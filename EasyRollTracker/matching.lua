if eRollTracker == nil then eRollTracker = {} end
if eRollTracker.ext == nil then eRollTracker.ext = {} end

-- Matching of chat text, names and items.
-- Pure Lua without WoW API calls, so that it can be tested outside the game.

local const_regex_itemlink = "|c[^|]-|Hitem:[^|]-|h.-|h|r"
local const_maxlength_chat = 255	-- bytes

-- Surnames are joined by a game-defined separator in some places and "-" in others.
local const_surname_pattern =
	Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR:gsub("%p", "%%%0")
local function NormalizeName(name)
	return (name:gsub(const_surname_pattern, " "):gsub("%-", " "))
end
eRollTracker.ext.NormalizeName = NormalizeName

-- "pass", ignoring capitals, surrounding spaces and closing punctuation.
-- "pass?" is a question.
local function IsPass(text)
	return text:lower():match("^%s*pass[%s%p]*$") ~= nil and not text:find("?", 1, true)
end
eRollTracker.ext.IsPass = IsPass

-- The item link of a message that opens a roll, or nil.
local function FindRollItem(text)
	local link = text:match(const_regex_itemlink)
	local rest, count = text:gsub(const_regex_itemlink, " ")
	if count ~= 1 then
		return nil
	end
	rest = rest:lower()
	-- the addon's own closing, tie and winner messages never open anything
	if rest:find("^%s*closed roll for") or rest:find("^%s*tie at %d+ for ")
		or rest:find("^%s*winner of ") then
		return nil
	end
	if rest:find("%f[%w]roll%f[%W]") then
		return link
	end
end
eRollTracker.ext.FindRollItem = FindRollItem

-- Links to one item differ between clients (color code, linking player's level),
-- so compare only the item ID and the displayed name.
local function ItemKey(item)
	local id, name = item:match("|Hitem:(%d+)[^|]*|h(.-)|h")
	if id then
		return id .. name
	end
	return (item:lower():match("^%s*(.-)%s*$"))
end
eRollTracker.ext.ItemKey = ItemKey

-- `winner` is { name, roll, offspec }.
local function WinnerText(winner)
	return winner.name .. " (" .. winner.roll .. (winner.offspec and ", off spec" or "") .. ")"
end
eRollTracker.ext.WinnerText = WinnerText

-- `players` is a list of { name = string, max = number } still to reroll.
-- Returns as many messages as the chat length limit requires.
local function TieMessages(item, roll, players)
	local samemax = true
	for _, player in ipairs(players) do
		samemax = samemax and player.max == players[1].max
	end

	local head = "Tie at " .. roll .. " for " .. item .. ": "
	local tail = ", please roll again"
	if samemax then
		tail = tail .. " (/roll " .. players[1].max .. ")."
	else
		tail = tail .. "."
	end

	local messages, names = {}, nil
	for _, player in ipairs(players) do
		local name = player.name
		if not samemax then
			name = name .. " (/roll " .. player.max .. ")"
		end
		local joined = names and (names .. ", " .. name) or name
		if names and #head + #joined + #tail > const_maxlength_chat then
			table.insert(messages, head .. names .. tail)
			joined = name
		end
		names = joined
	end
	table.insert(messages, head .. names .. tail)
	return messages
end
eRollTracker.ext.TieMessages = TieMessages
