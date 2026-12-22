if eRollTracker == nil then eRollTracker = {} end
if eRollTracker.ext == nil then eRollTracker.ext = {} end

-- Ranking of rolls for one item; the rules are in docs/roll-rules.md.
-- Pure Lua without WoW API calls, so that it can be tested outside the game.
--
-- A session only logs events. Standings are replayed from the log every time,
-- so setting or clearing `event.ignored` is all it takes to undo anything.

local const_tierrank = { main = 1, off = 2, none = 3 }

-- `maxroll` is the main spec maximum.
local function NewRollSession(maxroll)
	return { maxroll = maxroll, log = {} }
end
eRollTracker.ext.NewRollSession = NewRollSession

local function AddEvent(session, event)
	table.insert(session.log, event)
	return event
end

-- `roll` and `max` are numbers. Names must already be normalized.
local function AddRoll(session, name, roll, max)
	return AddEvent(session, { name = name, roll = roll, max = max })
end
eRollTracker.ext.AddRoll = AddRoll

-- A pass is an event without a roll.
local function AddPass(session, name)
	return AddEvent(session, { name = name })
end
eRollTracker.ext.AddPass = AddPass

-- Who is ahead for first place? Returns the players still in the running
-- and the set of those owing a tie-break.
local function ResolveTie(players)
	local group = {}
	for _, player in ipairs(players) do
		local best = group[1]
		if player.tier ~= "none" then
			if best == nil
				or const_tierrank[player.tier] < const_tierrank[best.tier]
				or (player.tier == best.tier and player.roll > best.roll)
			then
				group = { player }
			elseif player.tier == best.tier and player.roll == best.roll then
				table.insert(group, player)
			end
		end
	end

	local waiting = {}
	local round = 1
	while #group > 1 do
		local high = 0
		for _, player in ipairs(group) do
			local roll = player.breaks[round]
			if roll == nil then
				waiting[player] = true
			elseif roll > high then
				high = roll
			end
		end
		if next(waiting) then
			break
		end

		local remaining = {}
		for _, player in ipairs(group) do
			if player.breaks[round] == high then
				table.insert(remaining, player)
			end
		end
		group = remaining
		round = round + 1
	end
	return group, waiting
end

local function Withdraw(player)
	for _, item in ipairs(player.events) do
		if item.kind == "first" or item.kind == "tiebreak" or item.kind == "extra" then
			item.kind, item.round = "withdrawn", nil
		end
	end
	player.tier, player.roll, player.max, player.index = "none", nil, nil, player.seen
	player.breaks = {}
	player.passed = true
end

-- Returns the player states in order of their first event.
local function Replay(session)
	local players, byname = {}, {}
	for index, event in ipairs(session.log) do
		local player = byname[event.name]
		if player == nil then
			player = {
				name = event.name,
				tier = "none",
				seen = index,	-- arrival order without a counted roll
				index = index,	-- arrival order
				breaks = {},	-- tie-break rolls, by round
				used = {},	-- tiers with a counted roll, even if withdrawn since
				events = {},
			}
			byname[event.name] = player
			table.insert(players, player)
		end

		local item = { event = event }
		if event.ignored then
			item.kind = "ignored"
		elseif event.roll == nil then
			item.kind = "pass"
			Withdraw(player)
		elseif event.max > session.maxroll then
			item.kind = "invalid"
		elseif player.tier == "none" then
			local tier = event.max == session.maxroll and "main" or "off"
			if player.used[tier] then
				item.kind = "extra"	-- passing must not buy a second chance
			else
				item.kind = "first"
				player.tier, player.used[tier] = tier, true
				player.roll, player.max, player.index = event.roll, event.max, index
				player.passed = false
			end
		else
			local _, waiting = ResolveTie(players)
			if waiting[player] and event.max == player.max then
				table.insert(player.breaks, event.roll)
				item.kind, item.round = "tiebreak", #player.breaks
			else
				item.kind = "extra"
			end
		end
		table.insert(player.events, item)
	end
	return players
end

-- Returns {
--   players = { {
--     name = string,
--     tier = "main" | "off" | "none",
--     status = "leader" | "waiting" | "tied" | "passed" | nil,
--     events = { { event = logged event, kind = string, round = number? } },
--   } },                  -- in display order
--   tied = { name },      -- everyone tied for first, or empty
-- }
-- `kind` is "first", "tiebreak" (with `round`), "extra", "ignored",
-- "invalid", "withdrawn" or "pass".
-- "waiting" is a tied player who has yet to roll in the current round.
local function GetStandings(session)
	local players = Replay(session)
	local group, waiting = ResolveTie(players)

	local status = {}
	for _, player in ipairs(group) do
		if #group == 1 then
			status[player] = "leader"
		else
			status[player] = waiting[player] and "waiting" or "tied"
		end
	end

	table.sort(players, function(a, b)
		if a.tier ~= b.tier then
			return const_tierrank[a.tier] < const_tierrank[b.tier]
		end
		if a.roll ~= b.roll then
			return a.roll > b.roll
		end
		-- Players still in the running go first, and stay put as they reroll.
		if (status[a] == nil) ~= (status[b] == nil) then
			return status[a] ~= nil
		elseif status[a] then
			return a.index < b.index
		end
		-- The rest by tie-breaks, round by round. This keeps the winner of a
		-- settled tie ahead of the losers after someone else takes the lead.
		for round = 1, math.max(#a.breaks, #b.breaks) do
			local breaka = a.breaks[round] or math.huge	-- still to roll
			local breakb = b.breaks[round] or math.huge
			if breaka ~= breakb then
				return breaka > breakb
			end
		end
		return a.index < b.index
	end)

	local standings = { players = {}, tied = {} }
	for _, player in ipairs(players) do
		local record = {
			name = player.name,
			tier = player.tier,
			status = status[player] or (player.passed and "passed" or nil),
			events = player.events,
		}
		table.insert(standings.players, record)
		if record.status == "tied" or record.status == "waiting" then
			table.insert(standings.tied, record.name)
		end
	end
	return standings
end
eRollTracker.ext.GetStandings = GetStandings
