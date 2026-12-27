if eRollTracker == nil then eRollTracker = {} end
if eRollTracker.ext == nil then eRollTracker.ext = {} end

-- Everything listed in the main window, and which item a roll belongs to.
-- Pure Lua without WoW API calls, so that it can be tested outside the game.
--
-- `blocks` are in display order: items, and loose rolls made with nothing open.
-- `current` is the open item. `last` is the most recently closed one, until
-- another is opened. `players` holds what is known about each name.
-- Whatever alters a block sets its `changed`, so that only those are redrawn.

local NewRollSession	= eRollTracker.ext.NewRollSession
local AddRoll			= eRollTracker.ext.AddRoll
local AddPass			= eRollTracker.ext.AddPass
local GetStandings		= eRollTracker.ext.GetStandings
local ItemKey			= eRollTracker.ext.ItemKey

local const_kindlabel = {
	extra		= "Extra roll",
	ignored		= "Ignored",
	invalid		= "Too high",
	withdrawn	= "Withdrawn",
	pass		= "Passed",
}

local function KindLabel(item)
	if item.kind == "ignored" and item.event.outsider then
		return "Not in group"
	end
	return const_kindlabel[item.kind]
end

local function NewHistory()
	return { blocks = {}, players = {} }
end
eRollTracker.ext.NewHistory = NewHistory

local function CloseItem(history)
	local block = history.current
	if block then
		block.open, block.changed = false, true
		history.current, history.last = nil, block
	end
	return block
end
eRollTracker.ext.CloseItem = CloseItem

-- Returns the new block, or nil if this item is already open.
local function OpenItem(history, item, maxroll, own)
	local key = ItemKey(item)
	if history.current and history.current.key == key then
		return nil
	end
	CloseItem(history)
	local block = {
		item = item,
		key = key,
		session = NewRollSession(maxroll),
		open = true,
		own = own,	-- opened by this player
	}
	table.insert(history.blocks, block)
	if history.last then
		history.last.changed = true	-- its tie can no longer be rerolled
	end
	history.current, history.last = block, nil
	return block
end
eRollTracker.ext.OpenItem = OpenItem

local function GetStatus(block, name)
	for _, player in ipairs(GetStandings(block.session).players) do
		if player.name == name then
			return player.status
		end
	end
end

-- Whether the loot master chose to count a roll by this outsider.
local function IsAdmitted(session, name)
	for _, event in ipairs(session.log) do
		if event.name == name and event.outsider and not event.ignored then
			return true
		end
	end
	return false
end

-- `maxroll` is only used for rolls made with nothing open. Rolls by an
-- `outsider` start out ignored, until the loot master counts one of them.
local function RecordRoll(history, name, roll, max, maxroll, outsider)
	local block = history.current
	if block == nil and history.last and GetStatus(history.last, name) == "waiting" then
		block = history.last
	end
	if block then
		local admitted = outsider and IsAdmitted(block.session, name)
		local event = AddRoll(block.session, name, roll, max)
		block.changed = true
		if outsider then
			event.outsider, event.ignored = true, not admitted or nil
		end
		return
	end

	local loose = history.blocks[#history.blocks]
	if loose == nil or loose.rolls == nil then
		loose = { rolls = {}, maxroll = maxroll }
		table.insert(history.blocks, loose)
	end
	table.insert(loose.rolls, { name = name, roll = roll, max = max, index = #loose.rolls + 1,
		outsider = outsider })
	loose.changed = true
end
eRollTracker.ext.RecordRoll = RecordRoll

-- Returns whether the pass was for anything. After closing, only players in an
-- unsettled tie have something left to pass on.
local function RecordPass(history, name)
	local block = history.current
	if block == nil and history.last then
		local status = GetStatus(history.last, name)
		if status == "waiting" or status == "tied" then
			block = history.last
		end
	end
	if block then
		AddPass(block.session, name)
		block.changed = true
		return true
	end
	return false
end
eRollTracker.ext.RecordPass = RecordPass

-- The item whose first place is tied and can still be rerolled, and who has to.
-- Returns nil, or the block and a list of { name, roll, max }.
local function GetTie(history)
	local block = history.current or history.last
	if block == nil then
		return nil
	end
	local waiting = {}
	for _, player in ipairs(GetStandings(block.session).players) do
		if player.status == "waiting" then
			local roll, max	-- of the first roll, or the last tie-break
			for _, item in ipairs(player.events) do
				if item.kind == "first" or item.kind == "tiebreak" then
					roll, max = item.event.roll, item.event.max
				end
			end
			table.insert(waiting, { name = player.name, roll = roll, max = max })
		end
	end
	if #waiting > 0 then
		return block, waiting
	end
end
eRollTracker.ext.GetTie = GetTie

-- The clear winner of an item so far, as { name, roll, offspec }, or nil.
local function GetWinner(block)
	local player = GetStandings(block.session).players[1]
	if player and player.status == "leader" then
		for _, item in ipairs(player.events) do
			if item.kind == "first" then
				return { name = player.name, roll = item.event.roll, offspec = player.tier == "off" }
			end
		end
	end
end
eRollTracker.ext.GetWinner = GetWinner

-- Whether announcing this item in chat asks for rerolls of the tie it was
-- closed on, rather than opening it anew.
local function IsRerollCall(history, item)
	return history.current == nil and history.last ~= nil
		and history.last.key == ItemKey(item) and GetTie(history) ~= nil
end
eRollTracker.ext.IsRerollCall = IsRerollCall

-- The row for a player's counted roll, or what best explains the lack of one.
local function MainEvent(player)
	local pass
	for _, item in ipairs(player.events) do
		if item.kind == "first" then
			return item
		elseif item.kind == "pass" then
			pass = item
		end
	end
	return pass or player.events[1]
end

local function ItemRows(history, block, rows)
	table.insert(rows, { type = "heading", id = block, block = block })

	local offspec, noroll
	for _, player in ipairs(GetStandings(block.session).players) do
		if player.tier == "off" and not offspec then
			offspec = true
			table.insert(rows, { type = "label", id = block.session, text = "Off spec" })
		elseif player.tier == "none" and offspec and not noroll then
			noroll = true
			table.insert(rows, { type = "label", id = block.session.log, text = "No roll" })
		end

		local function Row(item, sub)
			table.insert(rows, {
				type = "entry",
				id = item.event,
				block = block,
				name = player.name,
				roll = item.event.roll,
				max = item.event.max,
				maxroll = block.session.maxroll,
				kind = item.kind,
				round = item.round,
				status = player.status,
				sub = sub,
				event = item.event,
				events = player.events,
			})
			return rows[#rows]
		end

		local main = MainEvent(player)
		local row = Row(main, false)
		if player.status == "leader" then
			row.label = "Leader"
		elseif player.status == "waiting" and (block.open or block == history.last) then
			row.label = "Reroll"
		elseif player.status == "waiting" or player.status == "tied" then
			row.label = "Tie"
		elseif player.status == "passed" then
			row.label = "Passed"
		else
			row.label = KindLabel(main)
		end

		for _, item in ipairs(player.events) do
			if item ~= main then
				local sub = Row(item, true)
				if item.kind == "tiebreak" then
					sub.label = "Tie-break " .. item.round
				elseif item.kind == "ignored" and item.event.roll == nil then
					sub.label = "Ignored pass"
				else
					sub.label = KindLabel(item)
				end
			end
		end
	end

	if not block.open then
		block.separator = block.separator or {}	-- only an identity
		table.insert(rows, { type = "separator", id = block.separator })
	end
end

local function LooseRows(block, rows)
	local sorted = {}
	for _, roll in ipairs(block.rolls) do
		table.insert(sorted, roll)
	end
	table.sort(sorted, function(a, b)
		if a.roll ~= b.roll then
			return a.roll > b.roll
		end
		return a.index < b.index
	end)
	for _, roll in ipairs(sorted) do
		table.insert(rows, {
			type = "entry",
			id = roll,
			name = roll.name,
			roll = roll.roll,
			max = roll.max,
			maxroll = block.maxroll,
			label = roll.outsider and "Not in group"
				or roll.max > block.maxroll and const_kindlabel.invalid or nil,
		})
	end
end

-- What to show for one block, top to bottom, added to `rows`. `id` tells rows
-- apart between rebuilds.
local function BlockRows(history, block, rows)
	if block.rolls then
		LooseRows(block, rows)
	else
		ItemRows(history, block, rows)
	end
	return rows
end
eRollTracker.ext.BlockRows = BlockRows

-- Everything there is to show.
local function BuildRows(history)
	local rows = {}
	for _, block in ipairs(history.blocks) do
		BlockRows(history, block, rows)
	end
	return rows
end
eRollTracker.ext.BuildRows = BuildRows

-- Loot master controls. `row` is an entry row of an item.
local function ToggleIgnored(row)
	row.event.ignored = not row.event.ignored or nil
	row.block.changed = true
end
eRollTracker.ext.ToggleIgnored = ToggleIgnored

local function CanUndoPass(row)
	return row.status == "passed" or row.kind == "pass"
end
eRollTracker.ext.CanUndoPass = CanUndoPass

local function TogglePass(row)
	row.block.changed = true
	if row.status == "passed" then
		-- every pass since the player last had a roll that counted
		for i = #row.events, 1, -1 do
			local item = row.events[i]
			if item.kind == "pass" then
				item.event.ignored = true
			elseif item.kind == "withdrawn" then
				break
			end
		end
	elseif row.kind == "pass" then
		row.event.ignored = true
	else
		AddPass(row.block.session, row.name)
	end
end
eRollTracker.ext.TogglePass = TogglePass
