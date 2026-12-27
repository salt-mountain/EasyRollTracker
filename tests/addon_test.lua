-- Run from the repository root: lua5.1 tests/addon_test.lua
-- Loads the real addon files on a minimal stand-in for the game. The stand-in follows our
-- reading of the game's API, creates any frame that is asked for, and does not load the XML:
-- passing here does not prove that something works in-game.

---------------
-- Stand-in --
---------------
-- A frame that remembers text, checks and visibility. Capitalized names it does not know are
-- methods that do nothing, others are children.
local Frame = {}
Frame.__index = function(self, key)
	if Frame[key] then
		return Frame[key]
	elseif key:find("^%u") then
		return function() end
	end
	local child = setmetatable({ parent = self, scripts = {}, points = {} }, Frame)
	rawset(self, key, child)
	return child
end
local function NewFrame() return setmetatable({ scripts = {}, shown = false, value = "", points = {} }, Frame) end
function Frame:GetParent() return rawget(self, "parent") end
function Frame:SetText(text) self.value = text end
function Frame:GetText() return rawget(self, "value") end
function Frame:SetNumber(number) self.value = tostring(number) end
function Frame:GetNumber() return tonumber(self.value) or 0 end	-- 0 when empty
function Frame:SetChecked(checked) self.checked = checked end
function Frame:GetChecked() return rawget(self, "checked") end
function Frame:HookScript(name, handler)
	self.scripts[name] = self.scripts[name] or {}
	table.insert(self.scripts[name], handler)
end
function Frame:SetShown(shown)
	if shown ~= self:IsShown() then
		self.shown = shown
		for _, handler in ipairs(self.scripts[shown and "OnShow" or "OnHide"] or {}) do
			handler(self)
		end
	end
end
function Frame:Show() self:SetShown(true) end
function Frame:Hide() self:SetShown(false) end
function Frame:IsShown() return rawget(self, "shown") == true end
function Frame:SetParent(parent) self.parent = parent end
function Frame:ClearAllPoints() self.points = {} end
local function DependsOn(frame, other, visited)
	if frame == other then return true end
	visited[frame] = true
	for _, anchor in pairs(frame.points) do
		if not visited[anchor] and DependsOn(anchor, other, visited) then return true end
	end
	return false
end
function Frame:SetPoint(point, to)
	if type(to) == "table" then
		assert(not DependsOn(to, self, {}), "circular anchors")	-- an error in the game too
		self.points[point] = to
	end
end
local scroll, scrollrange, layouts = 0, 0, 0
function Frame:Layout() layouts = layouts + 1 end
function Frame:GetVerticalScroll() return scroll end
function Frame:SetVerticalScroll(value) scroll = value end
function Frame:GetVerticalScrollRange() return scrollrange end

-- Frames from the XML files.
setmetatable(_G, { __index = function(_, key)
	if type(key) == "string" and key:find("^eRollTrackerFrame") then
		local frame = NewFrame()
		rawset(_G, key, frame)
		return frame
	end
end })

local members, kind		-- units by token; nil, "party" or "raid"
local sent, synced, timers

local function role(unit) return members[unit] and members[unit].role end
function IsInRaid() return kind == "raid" end
function IsInGroup() return kind ~= nil end
function GetNumGroupMembers() return kind and 5 or 0 end
function UnitName(unit)	-- first name, surname
	if members[unit] then return members[unit].name:match("^(%S+) (%S+)$") end
end
local function NewGUID(name) return "guid of " .. name end
function UnitGUID(unit) return members[unit] and NewGUID(members[unit].name) end
function UnitTokenFromGUID(guid)
	for unit, member in pairs(members) do
		if NewGUID(member.name) == guid then return unit end
	end
end
function UnitIsUnit(a, b) return UnitGUID(a) == UnitGUID(b) end
function UnitIsGroupLeader(unit) return role(unit) == "leader" end
function UnitIsGroupAssistant(unit) return role(unit) == "assistant" end
function UnitClassBase(unit) return members[unit].class or "WARRIOR" end
function UnitGroupRolesAssigned(unit) return members[unit].duty or "NONE" end
function issecretvalue() return false end
function GetTime() return 0 end
function CreateAtlasMarkup(atlas) return atlas end
function StaticPopup_Show() end
-- Reuses frames, last released first. Releasing one hides it and clears its anchors.
local acquired, inuse = 0, 0
function CreateFramePool()
	local pool, free, active = {}, {}, {}
	function pool:Acquire()
		acquired, inuse = acquired + 1, inuse + 1
		local frame = table.remove(free) or NewFrame()
		active[frame] = true
		return frame
	end
	function pool:Release(frame)
		assert(active[frame], "not in use")
		active[frame] = nil
		inuse = inuse - 1
		frame:Hide()
		frame:ClearAllPoints()
		table.insert(free, frame)
	end
	return pool
end
UNKNOWNOBJECT = "Unknown"
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = "+" } }
Enum = { RegisterAddonMessagePrefixResult = { MaxPrefixes = 3 } }
C_AddOns = { GetAddOnMetadata = function() return "0.0.0" end }
C_Item = { GetItemInfo = function() end }
C_Timer = { After = function(delay, run) table.insert(timers, { delay = delay, run = run }) end }
C_ChatInfo = {
	RegisterAddonMessagePrefix = function() return 0 end,
	SendChatMessage = function(text, channel) table.insert(sent, channel .. ": " .. text) end,
}
ChatThrottleLib = { SendAddonMessage = function(_, _, _, text) table.insert(synced, text) end }
UISpecialFrames, StaticPopupDialogs, SlashCmdList = {}, {}, {}

local icon = {}		-- the minimap button
local libs = {
	["LibDataBroker-1.1"] = { NewDataObject = function(_, _, object) return object end },
	["LibDBIcon-1.0"] = {
		Register = function(_, name, object, db)
			icon.name, icon.object, icon.db, icon.shown = name, object, db, not db.hide
		end,
		Refresh = function(_, name, db)
			assert(name == icon.name)
			icon.db, icon.shown = db, not db.hide
		end,
		Show = function(_, name) assert(name == icon.name) icon.shown = true end,
		Hide = function(_, name) assert(name == icon.name) icon.shown = false end,
	},
	["LibWindow-1.1"] = NewFrame(),
}
function LibStub(name) return assert(libs[name], name) end

for line in io.lines("EasyRollTracker/EasyRollTracker.toc") do
	local file = line:match("^([%w_]+%.lua)%s*$")
	if file then dofile("EasyRollTracker/" .. file) end
end

-------------
-- Helpers --
-------------
local itemA = "|cnIQ4:|Hitem:1|h[A]|h|r"
local itemB = "|cnIQ4:|Hitem:2|h[B]|h|r"
local me, lead, helper, member = "Me Myself", "Lead Er", "Hel Per", "Mem Ber"

local function fire(event, ...) eRollTrackerFrame_OnEvent(eRollTrackerFrame, event, ...) end
local function load() fire("ADDON_LOADED", "EasyRollTracker") end

-- Start over in a group of this kind (nil for solo), with this role for the player.
local function setup(newkind, myrole)
	kind, sent, synced, timers = newkind, {}, {}, {}
	members = { player = { name = me, role = myrole } }
	if kind then
		members[kind .. 1] = { name = lead, role = myrole ~= "leader" and "leader" or nil }
		members[kind .. 2] = { name = helper, role = kind == "raid" and "assistant" or nil }
		members[kind .. 3] = { name = member }
	end
	eRollTracker.history = eRollTracker.ext.NewHistory()
	eRollTracker.echoes = {}
	eRollTracker.item = ""
	eRollTrackerFrame_EditItem:SetText("")
	EasyRollTrackerDB = nil
	load()
	eRollTrackerFrame:Hide()
	eRollTrackerFrame:Show()
end

local function chat(channel, sender, text, guid)
	fire("CHAT_MSG_" .. channel, text, sender, nil, nil, nil, nil, nil, nil, nil, nil, nil,
		guid or NewGUID(sender))
end
local function sync(sender, text) fire("CHAT_MSG_ADDON", "eRollTrack", text, "RAID", sender) end
local function roll(name, value) fire("CHAT_MSG_SYSTEM", name .. " rolls " .. value .. " (1-100)") end
local function open(item)
	eRollTracker.item = item
	eRollTracker_OpenRoll()
end
local function current()
	local block = eRollTracker.history.current
	return block and block.item
end
local function status(name)
	for _, row in ipairs(eRollTracker.ext.BuildRows(eRollTracker.history)) do
		if row.name == name and not row.sub then return row.status or row.label end
	end
end
local function expectsent(...)
	local want, got = table.concat({ ... }, "\n"), table.concat(sent, "\n")
	assert(got == want, "\nwant " .. want .. "\ngot  " .. got)
	sent = {}
end
-- Runs the oldest timer with this delay, if any.
local function elapse(delay)
	for i, timer in ipairs(timers) do
		if timer.delay == delay then
			table.remove(timers, i).run()
			return true
		end
	end
	return false
end

------------------------------
-- Chat channels and rights --
------------------------------
-- group, own role, channel, sender, whether a link with "roll" opens the item
for _, case in ipairs({
	{ nil, nil, "SAY", me, true },
	{ nil, nil, "SAY", member, false },
	{ "party", "leader", "SAY", me, false },
	{ "party", nil, "PARTY_LEADER", lead, true },
	{ "party", nil, "PARTY", member, false },
	{ "party", nil, "PARTY", me, false },
	{ "party", "leader", "PARTY_LEADER", me, true },
	{ "party", nil, "PARTY", "Out Sider", false },
	{ "raid", nil, "RAID_LEADER", lead, true },
	{ "raid", nil, "RAID_WARNING", lead, true },
	{ "raid", nil, "RAID", helper, true },
	{ "raid", nil, "RAID_WARNING", helper, true },
	{ "raid", nil, "RAID", member, false },
	{ "raid", nil, "RAID", me, false },
	{ "raid", "assistant", "RAID", me, true },
	{ "raid", nil, "PARTY", lead, false },	-- only their subgroup sees it
	{ "raid", nil, "RAID", "Out Sider", false },
}) do
	local newkind, myrole, channel, sender, opens = unpack(case, 1, 5)
	setup(newkind, myrole)
	chat(channel, sender, itemA .. " roll")
	assert((current() == itemA) == opens,
		table.concat({ tostring(newkind), tostring(myrole), channel, sender }, " "))
	assert(eRollTrackerFrame_EditItem:GetText() == (opens and itemA or ""))
	expectsent()	-- the leader's message is announcement enough
end

-- the sender is known by GUID, or else by name
setup("raid")
chat("RAID", "Hel", itemA .. " roll", NewGUID(helper))
assert(current() == itemA)
setup("raid")
fire("CHAT_MSG_RAID", itemA .. " roll", "Hel-Per")
assert(current() == itemA)

-- the same rights apply to messages from other players' addons
for _, case in ipairs({
	{ "party", lead, true }, { "party", member, false },
	{ "raid", lead, true }, { "raid", helper, true }, { "raid", member, false },
	{ "raid", "Out Sider", false }, { "raid", me, false },
}) do
	local newkind, sender, obeyed = unpack(case)
	setup(newkind)
	sync(sender, "<v1>H:" .. itemA)
	assert((current() == itemA) == obeyed, newkind .. " " .. sender)
	setup(newkind)
	chat(newkind == "raid" and "RAID_LEADER" or "PARTY_LEADER", lead, itemA .. " roll")
	sync(sender, "<v1>S:")
	assert((current() == nil) == obeyed, newkind .. " " .. sender)
end

-- our own message coming back does nothing, even as leader
setup("raid", "leader")
sync(me, "<v1>H:" .. itemA)
assert(current() == nil)

-- passing
for _, case in ipairs({
	{ nil, "SAY", me, true },
	{ "party", "SAY", me, false },
	{ "party", "PARTY", member, true },
	{ "raid", "RAID", member, true },
	{ "raid", "PARTY", member, true },
}) do
	local newkind, channel, sender, passes = unpack(case, 1, 4)
	setup(newkind, "leader")
	open(itemA)
	chat(channel, sender, "pass")
	assert((status(sender) == "passed") == passes, tostring(newkind) .. " " .. channel)
end

-- rolls by group members count, those by others do not
setup("raid")
chat("RAID_LEADER", lead, itemA .. " roll")
roll("Out Sider", 99)
roll(member, 12)
assert(status(member) == "leader" and status("Out Sider") == "Not in group")

-- where announcements go; our own coming back does not reopen a closed item
for _, case in ipairs({
	{ nil, nil, "SAY", "SAY" },
	{ "party", nil, "PARTY", "PARTY" },
	{ "party", "leader", "PARTY", "PARTY_LEADER" },
	{ "raid", nil, "RAID", "RAID" },
	{ "raid", "assistant", "RAID_WARNING", "RAID_WARNING" },
	{ "raid", "leader", "RAID_WARNING", "RAID_WARNING" },
}) do
	local newkind, myrole, channel, event = unpack(case, 1, 4)
	setup(newkind, myrole)
	open(itemA)
	expectsent(channel .. ": Roll for " .. itemA)
	assert(synced[1] == "<v1>H:" .. itemA)
	roll(me, 50)
	eRollTracker_CloseRoll()
	expectsent(channel .. ": Closed roll for " .. itemA .. ". Winner: " .. me .. " (50).")
	assert(synced[2] == "<v1>S:")
	chat(event, me, "Roll for " .. itemA)
	assert(current() == nil)
end

-- someone who neither opened the roll nor leads only closes it for themselves
setup("raid")
chat("RAID_LEADER", lead, itemA .. " roll")
eRollTracker_CloseRoll()
assert(current() == nil and #synced == 0)
expectsent()

----------------
-- Auto-close --
----------------
local function autoclose(...)
	setup(...)
	EasyRollTrackerDB.options.autoCloseRoll = true
end

-- closes our own roll, without naming a winner
autoclose("raid", "leader")
open(itemA)
roll(member, 50)
sent = {}
assert(elapse(150) and current() == nil)
expectsent("RAID_WARNING: Closed roll for " .. itemA)

-- silent when solo
autoclose()
open(itemA)
sent = {}
assert(elapse(150) and current() == nil)
expectsent()

-- the timer of an earlier roll leaves later ones alone, even for the same item
autoclose("party", "leader")
open(itemA)
open(itemB)
assert(elapse(150) and current() == itemB)
eRollTracker_CloseRoll()
open(itemB)
assert(elapse(150) and current() == itemB)
assert(elapse(150) and current() == nil)

-- not for someone else's roll, nor when turned off
autoclose("raid", "assistant")
chat("RAID_LEADER", lead, itemA .. " roll")
assert(not elapse(150) and current() == itemA)
setup("raid", "leader")
open(itemA)
assert(not elapse(150) and current() == itemA)

---------------------
-- Announce button --
---------------------
local function expectbutton(want)
	local button = eRollTrackerFrame_ButtonAnnounce
	local got = button:IsShown() and button:GetText() or nil
	assert(got == want, "want " .. tostring(want) .. ", got " .. tostring(got))
end

setup("raid", "leader")
open(itemA)
expectbutton(nil)
roll(member, 50)
expectbutton(nil)	-- Close Roll names the winner
roll(helper, 50)
expectbutton("Announce Tie")
sent = {}
eRollTracker_Announce()
expectsent("RAID_WARNING: Tie at 50 for " .. itemA .. ": " .. member .. ", " .. helper
	.. ", please roll again (/roll 100).")
eRollTracker_CloseRoll()
expectsent("RAID_WARNING: Closed roll for " .. itemA)
expectbutton("Announce Tie")	-- can still be settled
roll(member, 3)
sent = {}
eRollTracker_Announce()
expectsent("RAID_WARNING: Tie at 50 for " .. itemA .. ": " .. helper .. ", please roll again (/roll 100).")
roll(helper, 7)
expectbutton("Announce Winner")
eRollTracker_Announce()
expectsent("RAID_WARNING: Winner of " .. itemA .. ": " .. helper .. " (50).")
open(itemB)
expectbutton(nil)

-- only for those who may speak for the roll, also when that changes
setup("raid")
chat("RAID_LEADER", lead, itemA .. " roll")
roll(member, 50)
roll(helper, 50)
expectbutton(nil)
members.player.role = "assistant"
fire("GROUP_ROSTER_UPDATE")
expectbutton("Announce Tie")
members.player.role = nil
fire("PARTY_LEADER_CHANGED")
expectbutton(nil)

setup("raid")
open(itemA)
roll(member, 50)
roll(helper, 50)
expectbutton("Announce Tie")	-- opened it themselves

-------------
-- Options --
-------------
local window = eRollTrackerFrame_Options
local function apply(maxroll, delay)
	eRollTrackerFrame_Options_OnShow(window)
	window.maxRollThreshold.editbox:SetText(maxroll)
	window.autoCloseDelay.editbox:SetText(delay)
	eRollTrackerFrame_Options_OnAccept(window.applyButton)
end
local function expectoptions(maxroll, delay)
	local options = EasyRollTrackerDB.options
	assert(options.maxRollThreshold == maxroll, options.maxRollThreshold)
	assert(options.autoCloseDelay == delay, options.autoCloseDelay)
end

setup()
expectoptions(100, 150)
apply("50", "20")
expectoptions(50, 20)
apply("", "")	-- would make every roll too high and close items at once
expectoptions(50, 20)
apply("0", "0")
expectoptions(50, 20)

-- a 0 saved by 3.1.0 is repaired, other settings are kept
EasyRollTrackerDB = { options = { maxRollThreshold = 0, autoCloseDelay = 0, exportOnClear = true } }
load()
expectoptions(100, 150)
assert(EasyRollTrackerDB.options.exportOnClear == true)
EasyRollTrackerDB = { options = { maxRollThreshold = 1000, autoCloseDelay = 5 } }
load()
expectoptions(1000, 5)

-- the main window makes way for the options and returns, however often they are opened
setup()
eRollTrackerFrame:Show()
for _ = 1, 3 do
	eRollTracker_ShowOptions()
	assert(window:IsShown() and not eRollTrackerFrame:IsShown())
	eRollTracker_ShowOptions()	-- already open
	window:Hide()
	assert(eRollTrackerFrame:IsShown())
end
eRollTrackerFrame:Hide()
eRollTracker_ShowOptions()
window:Hide()
assert(not eRollTrackerFrame:IsShown())
eRollTracker_ShowOptions()
SlashCmdList.EASYROLLTRACKER("")	-- /rt waits for the options to close
assert(window:IsShown() and not eRollTrackerFrame:IsShown())
window:Hide()
assert(eRollTrackerFrame:IsShown())
local hooks = #window.scripts.OnHide
eRollTracker_ShowOptions()
window:Hide()
assert(#window.scripts.OnHide == hooks, "handlers pile up")

-- a reset brings the minimap button back, and later moves of it are saved
setup()
EasyRollTrackerDB.ldbicon.hide = true
load()
assert(not icon.shown)
eRollTracker_ShowOptions()
SlashCmdList.EASYROLLTRACKER("reset")
StaticPopupDialogs.EASYROLLTRACKER_RESET.OnAccept()
assert(icon.shown and icon.db == EasyRollTrackerDB.ldbicon)
assert(not window:IsShown() and not eRollTrackerFrame:IsShown())

-------------
-- Drawing --
-------------
-- The rows on screen as text, following their anchors from the bottom up.
local function screen()
	local lines = {}
	local frame = eRollTrackerFrame_Scroll_Layout_PadBottom.points.TOP
	while frame ~= eRollTrackerFrame_Scroll_Layout_PadTop do
		assert(frame:IsShown() and frame.parent:IsShown())
		-- the layout measures its direct children, so there must be few of them
		assert(frame.parent ~= eRollTrackerFrame_Scroll_Layout)
		local texts = {}
		for _, key in ipairs({ "role", "name", "label", "roll", "max", "text" }) do
			table.insert(texts, tostring(frame[key]:GetText()))
		end
		table.insert(lines, 1, table.concat(texts, " "))
		frame = frame.points.TOP
	end
	assert(inuse == #lines + #eRollTracker.history.blocks, "frames left behind")
	return table.concat(lines, "\n"), #lines
end

-- a partial redraw always shows the same as drawing everything anew
math.randomseed(1)
local names = { me, lead, helper, member, "Out Sider" }
local actions = {
	function() open(math.random(2) == 1 and itemA or itemB) end,
	function() eRollTracker_CloseRoll() end,
	function() chat("RAID", names[math.random(4)], "pass") end,
	function() eRollTrackerFrame:SetShown(not eRollTrackerFrame:IsShown()) end,
	function() fire("GET_ITEM_INFO_RECEIVED", math.random(2), true) end,
	function()	-- a member changes role, or their class becomes known
		local unit = members["raid" .. math.random(3)]
		unit.duty = ({ "TANK", "HEALER", "DAMAGER" })[math.random(3)]
		unit.class = ({ "MAGE", "PRIEST" })[math.random(2)]
	end,
	function()	-- the right-click menu
		local rows = {}
		for _, row in ipairs(eRollTracker.ext.BuildRows(eRollTracker.history)) do
			if row.event then table.insert(rows, row) end
		end
		local row = rows[math.random(math.max(#rows, 1))]
		if row then
			MenuUtil = { CreateContextMenu = function(_, build)
				local buttons = {}
				build(nil, { CreateTitle = function() end,
					CreateButton = function(_, _, click) table.insert(buttons, click) end })
				buttons[math.random(#buttons)]()
			end }
			eRollTracker_ShowRowMenu({ data = row })
		end
	end,
}
for _ = 1, 60 do
	setup("raid", "leader")
	for _ = 1, 40 do
		local action = actions[math.random(#actions * 2)]
		if action then
			action()
		else
			roll(names[math.random(#names)], math.random(3))	-- many ties
		end
		if eRollTrackerFrame:IsShown() then
			local partial = screen()
			eRollTracker.drawnhistory = nil
			eRollTrackerFrame:Hide()
			eRollTrackerFrame:Show()
			assert(partial == screen(), "\npartial:\n" .. partial .. "\nfull:\n" .. screen())
		end
	end
end

-- a roll costs the same however long the list is
local function cost(items)
	setup("raid", "leader")
	for i = 1, items do
		open("|cnIQ4:|Hitem:" .. 100 + i .. "|h[Item]|h|r")
		for _, name in ipairs(names) do roll(name, 50) end
	end
	open(itemA)
	acquired = 0
	roll(member, 50)
	return acquired
end
assert(cost(0) == 2 and cost(40) == 2, "a heading and one roll")
layouts = 0
fire("GET_ITEM_INFO_RECEIVED", 5, true)	-- not in the list
assert(layouts == 0)
fire("GET_ITEM_INFO_RECEIVED", 1, true)
assert(layouts == 1)

-- nothing is drawn while the window is closed; opening it catches up
eRollTrackerFrame:Hide()
acquired = 0
roll(helper, 60)
eRollTracker_CloseRoll()
assert(acquired == 0)
eRollTrackerFrame:Show()
local text, count = screen()
assert(count == 40 * 7 + 4 and text:find(helper, 1, true), count)
eRollTracker_ClearAll()
assert(screen() == "")

-- a new last row scrolls to the bottom, anything else keeps the position
setup("raid", "leader")
open(itemA)
roll(member, 50)
scroll, scrollrange = 10, 500
roll(helper, 60)
assert(scroll == 10)
roll(lead, 40)
assert(scroll == 500)
scrollrange = 300	-- the list got shorter
roll(me, 45)
assert(scroll == 300)
scroll, scrollrange = 0, 0

----------
-- Name --
----------
eRollTracker_OnLoad(eRollTrackerFrame)
for where, text in pairs({
	title = eRollTrackerFrame.title:GetText(),
	minimap = icon.object.label,
	reset = StaticPopupDialogs.EASYROLLTRACKER_RESET.text,
	prefix = StaticPopupDialogs.EASYROLLTRACKER_CHATPREFIXFULL.text,
}) do
	assert(text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("Easy Roll Tracker Forever", 1, true),
		where .. ": " .. text)
end

print("addon_test: OK")
