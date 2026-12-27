if eRollTracker == nil then eRollTracker = {} end
if eRollTracker.ext == nil then eRollTracker.ext = {} end

---------------------
-- Library Imports --
---------------------
local LibDB		= LibStub("LibDataBroker-1.1")
local LibDBIcon	= LibStub("LibDBIcon-1.0")
local LibWindow = LibStub("LibWindow-1.1")

----------------------
-- Member Variables --
----------------------
eRollTracker.wasMainWindowShown = false	-- whether main window should be shown after closing options window
eRollTracker.item = ""		-- this should be a valid itemLink
eRollTracker.history = eRollTracker.ext.NewHistory()	-- everything listed
eRollTracker.shownrows = {}	-- ids of the rows on screen
eRollTracker.echoes = {}	-- own announcements not yet seen in chat
eRollTracker.specqueue = {}	-- list of players to query specs
eRollTracker.inspecting = nil	-- specqueue item with an inspect request in flight
eRollTracker.pools = {
	heading		= CreateFramePool("Frame", eRollTrackerFrame_Scroll_Layout,"eRollTracker_Template_Heading"),
	entry		= CreateFramePool("Frame", eRollTrackerFrame_Scroll_Layout,"eRollTracker_Template_Entry"),
	separator	= CreateFramePool("Frame", eRollTrackerFrame_Scroll_Layout,"eRollTracker_Template_Separator"),
	label		= CreateFramePool("Frame", eRollTrackerFrame_Scroll_Layout,"eRollTracker_Template_Label"),
}	-- reuse frames to prevent excess created frames
eRollTracker.events = {}	-- syntactic sugar for OnEvent handlers

----------------------
-- Imported Aliases --
----------------------
-- Header `#include`s aren't supported.
-- This is the most concise workaround.

-- consts.lua
local const_text_addonname		= eRollTracker.ext.const_text_addonname
local const_version				= eRollTracker.ext.const_version
local const_time_doubleclick	= eRollTracker.ext.const_time_doubleclick
local const_frame_size_ignore	= eRollTracker.ext.const_frame_size_ignore
local const_path_icon_LDB		= eRollTracker.ext.const_path_icon_LDB
local const_path_icon_unknown	= eRollTracker.ext.const_path_icon_unknown

-- color.lua
local const_colortable	= eRollTracker.ext.const_colortable
local const_classcolor	= eRollTracker.ext.const_classcolor

local Colorize		= eRollTracker.ext.Colorize
local ColorizeName	= eRollTracker.ext.ColorizeName
local ColorizeSpec	= eRollTracker.ext.ColorizeSpec
local ColorizeSpecBW = eRollTracker.ext.ColorizeSpecBW
local ColorizeLayerSpec		= eRollTracker.ext.ColorizeLayerSpec
local ColorizeLayerRarity	= eRollTracker.ext.ColorizeLayerRarity

-- components.lua
local ResetHeading		= eRollTracker.ext.ResetHeading
local ResetEntry		= eRollTracker.ext.ResetEntry
local ResetSeparator	= eRollTracker.ext.ResetSeparator
local ResetLabel		= eRollTracker.ext.ResetLabel

local InitHeading	= eRollTracker.ext.InitHeading
local InitEntry		= eRollTracker.ext.InitEntry
local InitSeparator	= eRollTracker.ext.InitSeparator

local InitLabel		= eRollTracker.ext.InitLabel

local GetItemInfoIfSet	= eRollTracker.ext.GetItemInfoIfSet

-- matching.lua
local NormalizeName	= eRollTracker.ext.NormalizeName
local IsPass		= eRollTracker.ext.IsPass
local FindRollItem	= eRollTracker.ext.FindRollItem
local TieMessages	= eRollTracker.ext.TieMessages
local WinnerText	= eRollTracker.ext.WinnerText

-- rolls.lua, history.lua
local NewHistory	= eRollTracker.ext.NewHistory
local OpenItem		= eRollTracker.ext.OpenItem
local CloseItem		= eRollTracker.ext.CloseItem
local RecordRoll	= eRollTracker.ext.RecordRoll
local RecordPass	= eRollTracker.ext.RecordPass
local IsRerollCall	= eRollTracker.ext.IsRerollCall
local GetTie		= eRollTracker.ext.GetTie
local GetWinner		= eRollTracker.ext.GetWinner
local BuildRows		= eRollTracker.ext.BuildRows
local ToggleIgnored	= eRollTracker.ext.ToggleIgnored
local CanUndoPass	= eRollTracker.ext.CanUndoPass
local TogglePass	= eRollTracker.ext.TogglePass

-----------------------
-- Utility Functions --
-----------------------
local const_roleicon = {
	TANK	= CreateAtlasMarkup("roleicon-tiny-tank"),
	HEALER	= CreateAtlasMarkup("roleicon-tiny-healer"),
	DAMAGER	= CreateAtlasMarkup("roleicon-tiny-dps"),
	NONE	= "",
}
-- Normalized full name of a unit, or nil. The second value tells whether there is
-- a name that cannot be read (yet).
local function GetFullName(unit)
	local first, surname = UnitName(unit)
	-- comparing secret values raises errors
	if issecretvalue(first) or issecretvalue(surname) or first == UNKNOWNOBJECT then
		return nil, true
	end
	if first == nil then
		return nil
	end
	if surname and surname ~= "" then
		first = first .. " " .. surname
	end
	return NormalizeName(first)
end

-- Unit token of the player or group member with this name, or nil. The second value
-- tells whether they might be a member whose name cannot be read.
local function FindUnit(name)
	name = NormalizeName(name)
	local own, unsure = GetFullName("player")
	if own == name then
		return "player"
	end
	local prefix = IsInRaid() and "raid" or "party"
	for i = 1, GetNumGroupMembers() do
		local member, hidden = GetFullName(prefix .. i)
		if member == name then
			return prefix .. i
		end
		unsure = unsure or hidden
	end
	return nil, unsure
end

local function ParseRollText(text)
	local name, roll, max = string.match(text, "^(.+) rolls (%d+) %(1%-(%d+)%)$")
	return name ~= nil, name, roll, max
end

local const_spectable = {
	[1455] = "new",	-- Death Knight
	[ 250] = "BDK", [ 251] = "FRS", [ 252] = "UNH",
	[1456] = "new",	-- Demon Hunter
	[ 577] = "HAV", [ 581] = "VDH",
	[1447] = "new",	-- Druid
	[ 102] = "OWL", [ 103] = "CAT", [ 104] = "BR" , [ 105] = "RST",
	[1448] = "new",	-- Hunter
	[ 253] = "BM" , [ 254] = "MM" , [ 255] = "SV" ,
	[1449] = "new",	-- Mage
	[  62] = "ARC", [  63] = "HOT", [  64] = "FRS",
	[1450] = "new",	-- Monk
	[ 268] = "BRM", [ 270] = "MW" , [ 269] = "WW" ,
	[1451] = "new",	-- Paladin
	[  65] = "HLY", [  66] = "PT" , [  70] = "RET",
	[1452] = "new",	-- Priest
	[ 256] = "DSC", [ 257] = "HLY", [ 258] = "SHA",
	[1453] = "new",	-- Rogue
	[ 259] = "SIN", [ 260] = "OUT", [ 261] = "SUB",
	[1444] = "new",	-- Shaman
	[ 262] = "ELE", [ 263] = "ENH", [ 264] = "RST",
	[1454] = "new",	-- Warlock
	[ 265] = "AFF", [ 266] = "DMN", [ 267] = "DST",
	[1446] = "new",	-- Warrior
	[  71] = "ARM", [  72] = "FY" , [  73] = "PT" ,
}
-- Inspect one queued player at a time, giving up on those who never answer.
local function InspectNext()
	local GUID, query = next(eRollTracker.specqueue)
	eRollTracker.inspecting = query
	if query == nil then
		return
	end
	local tries = 0
	local function inspect()
		if eRollTracker.inspecting ~= query then
			return	-- answered or cleared
		end
		-- looked up every time, since raid tokens shift with the roster
		local unit = UnitTokenFromGUID(GUID)
		if unit == nil or tries == 3 then
			eRollTracker.specqueue[GUID] = nil
			InspectNext()
			return
		end
		tries = tries + 1
		NotifyInspect(unit)
		C_Timer.After(2.000, inspect)
	end
	inspect()
end

local function QueueSpec(unit, name)
	local GUID = unit and UnitGUID(unit)
	if GUID == nil or issecretvalue(GUID) then
		return
	end
	if eRollTracker.specqueue[GUID] == nil then
		eRollTracker.specqueue[GUID] = { name = name }
	end
	if eRollTracker.inspecting == nil then
		InspectNext()
	end
end

-- Remember what is known about a player, for their rows.
local function NotePlayer(name, unit)
	local players = eRollTracker.history.players
	players[name] = players[name] or {}
	if unit then
		players[name].class = UnitClassBase(unit)
		players[name].role = UnitGroupRolesAssigned(unit)
		QueueSpec(unit, name)
	end
end

local function getItemLink(itemtext)
	local regex_find_itemlink = "(|c[^|]-|Hitem:[^|]-|h.-|h|r)"
	local _,_, itemlink = string.find(itemtext, regex_find_itemlink)
	if itemlink == nil then
		return ""
	else
		return itemlink
	end
end

local function ResetAddonData(isAcceptCallback)
	if isAcceptCallback == nil then
		StaticPopup_Show("EASYROLLTRACKER_RESET")
		return
	elseif isAcceptCallback == true then
		eRollTracker_ClearAll()
	
		EasyRollTrackerDB = {
			options = {
				maxRollThreshold = 100,
				onlyAllowValidItems = true,
				autoCloseRoll = false,
				autoCloseDelay = 150,
				exportOnClear = false,
			},
			unmaximize = { width = 250, height = 320 },
			libwindow = {},
			ldbicon = { hide = false },
		}
	
		eRollTrackerFrame:ClearAllPoints()
		eRollTrackerFrame:SetPoint("CENTER")
		eRollTrackerFrame:SetSize(250, 320)
	
		eRollTrackerFrame_Options:Hide()	-- it still shows the old settings
		LibWindow.RegisterConfig(eRollTrackerFrame, EasyRollTrackerDB.libwindow)
		LibWindow.SavePosition(eRollTrackerFrame)
		LibDBIcon:Refresh("Easy Roll Tracker Icon", EasyRollTrackerDB.ldbicon)
	
		eRollTrackerFrame:Hide()
	end
end

local function PrintHelpText()
	local function ColorCommand(cmd)
		return Colorize(cmd, const_colortable["Erythro"])
	end

	print(
		const_text_addonname ..
		" (" .. const_version .. ")" ..
		" commands:"
	)

	print(ColorCommand("  /rt:") .. " toggles the main window")
	print(ColorCommand("  /rt help:")	.. " lists available commands")
	print(ColorCommand("  /rt config:")	.. " opens the addon settings")
	print(ColorCommand("  /rt close:")	.. " closes the current roll")
	print(ColorCommand("  /rt clear:")	.. " clears the main window")
	print(ColorCommand("  /rt reset:")	.. " reset all data/settings")
end

local function SetItem(itemstring)
	-- Validate item here (if enabled).
	-- local itemID, itemLink = GetItemInfo(itemstring)
	-- local is_itemLink = (itemID ~= nil)
	-- if is_itemLink then
	-- 	eRollTracker.item = itemLink
	-- else
	-- 	eRollTracker.item = itemstring
	-- end
end

local function ToggleVisible()
	if (eRollTrackerFrame:IsShown()) then
		eRollTrackerFrame:Hide()
	else
		eRollTrackerFrame:Show()
		LibWindow.RestorePosition(eRollTrackerFrame)
	end
end

-- View display update functions for the current roll item.
local function UpdateItemIcon()
	local itemLink = eRollTracker.item
	if itemLink then
		local _,_, itemRarity, _,_,_,_,_,_, itemIcon =
			GetItemInfoIfSet(itemLink)
		if itemRarity ~= nil then
			ColorizeLayerRarity(eRollTrackerFrame_Item.border, itemRarity)
		else
			eRollTrackerFrame_Item.border:SetVertexColor(0.85, 0.85, 0.85)
		end

		if itemLink == "" then
			eRollTrackerFrame_Item_Icon.icon:SetTexture(nil)	-- hides texture
		elseif itemIcon == nil then
			eRollTrackerFrame_Item_Icon.icon:SetTexture(const_path_icon_unknown)
		else
			eRollTrackerFrame_Item_Icon.icon:SetTexture(itemIcon)
		end
	end
end
local function UpdateItemText()
	eRollTrackerFrame_EditItem:SetText(eRollTracker.item)
end
local function ClearItem()
	eRollTracker.item = ""
	UpdateItemIcon()
	UpdateItemText()
end

-- How a row's roll and label are shown.
local function EntryView(row)
	local info = eRollTracker.history.players[row.name] or {}
	local view = {
		role = const_roleicon[info.role] or "",
		spec = "",
		specID = info.specID,
		name = Colorize(row.name, const_classcolor[info.class]),
		roll = row.roll and tostring(row.roll) or "",
		max = row.max and tostring(row.max) or "",
		label = row.label or "",
		sub = row.sub,
		struck = row.kind == "ignored",
	}
	if const_spectable[info.specID] then
		view.spec = ColorizeSpecBW(const_spectable[info.specID], info.specID)
	end

	if view.struck then
		view.name = Colorize(row.name, const_colortable["gray"])
		view.roll = Colorize(view.roll, const_colortable["gray"])
		view.max = Colorize(view.max, const_colortable["gray"])
		view.label = Colorize(view.label, const_colortable["gray"])
	elseif row.max and row.max > row.maxroll then
		view.roll = Colorize(view.roll, const_colortable["red"])
		view.max = Colorize(view.max, const_colortable["red"])
	elseif row.max then
		view.max = Colorize(view.max,
			const_colortable[row.max == row.maxroll and "gray" or "darkgray"])
	end

	if not row.sub and row.status == "leader" then
		view.state = "leader"
		view.label = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12|t"
	elseif not row.sub and (row.status == "tied" or row.status == "waiting") then
		view.state = "tie"
		view.label = Colorize(view.label, const_colortable["orange"])
	end
	return view
end

local function AcquireRow(row)
	local frame
	if row.type == "heading" then
		frame = eRollTracker.pools.heading:Acquire()
		ResetHeading(frame)
		InitHeading(frame, row.block.item)
	elseif row.type == "separator" then
		frame = eRollTracker.pools.separator:Acquire()
		ResetSeparator(frame)
		InitSeparator(frame)
	elseif row.type == "label" then
		frame = eRollTracker.pools.label:Acquire()
		ResetLabel(frame)
		InitLabel(frame, row.text)
	else
		frame = eRollTracker.pools.entry:Acquire()
		ResetEntry(frame)
		local view = EntryView(row)
		InitEntry(frame, view)
		if view.spec ~= "" and not view.sub then
			ColorizeLayerSpec(frame.specBackground, view.specID)
		end
		frame.data = row
	end
	return frame
end

local function IsLeaderOrAssistant()
	return UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
end

-- Whether this player may tell the group about an item: their own rolls, or any
-- as leader or assistant. Other clients only obey those two.
local function CanSpeakFor(block)
	return block.own or not IsInGroup() or IsLeaderOrAssistant()
end

-- The announce button takes space from the list only while there is a tie, or a
-- winner of the last closed item, that this player may announce.
local function UpdateAnnounceButton()
	local history = eRollTracker.history
	local tied = GetTie(history) ~= nil
	local block = history.current or history.last
	local shown = block ~= nil and CanSpeakFor(block)
		and (tied or (not block.open and GetWinner(block) ~= nil))
	eRollTrackerFrame_ButtonAnnounce:SetText(tied and "Announce Tie" or "Announce Winner")
	eRollTrackerFrame_ButtonAnnounce:SetShown(shown)
	eRollTrackerFrame_Scroll:SetPoint("BOTTOM",
		shown and eRollTrackerFrame_ButtonAnnounce or eRollTrackerFrame_ButtonClear, "TOP", 0, 6)
end

-- Rebuild the whole list from the history.
local function Render()
	local scroll = eRollTrackerFrame_Scroll:GetVerticalScroll()
	for _, pool in pairs(eRollTracker.pools) do
		pool:ReleaseAll()
	end
	UpdateAnnounceButton()

	local previous = eRollTrackerFrame_Scroll_Layout_PadTop
	local shown, added = {}, false
	for _, row in ipairs(BuildRows(eRollTracker.history)) do
		local frame = AcquireRow(row)
		frame:SetPoint("TOP", previous, "BOTTOM")
		frame:Show()
		previous = frame
		shown[row.id] = true
		added = not eRollTracker.shownrows[row.id]	-- ends up about the last row
	end
	eRollTracker.shownrows = shown
	eRollTrackerFrame_Scroll_Layout_PadBottom:SetPoint("TOP", previous, "BOTTOM")
	eRollTrackerFrame_Scroll_Layout:Layout()

	eRollTrackerFrame_Scroll:UpdateScrollChildRect()
	local max_scroll = eRollTrackerFrame_Scroll:GetVerticalScrollRange()
	eRollTrackerFrame_Scroll:SetVerticalScroll(added and max_scroll or math.min(scroll, max_scroll))
end

-- Show an item in the item box.
local function ShowItem(item)
	eRollTracker.item = item
	UpdateItemIcon()
	UpdateItemText()
end

-- Open an item's roll without announcing it. Returns nil if it is already open.
-- Only rolls opened by this player close automatically.
local function StartRoll(item, own)
	local block = OpenItem(eRollTracker.history, item,
		EasyRollTrackerDB.options.maxRollThreshold, own)
	if block == nil then
		return nil
	end
	Render()

	if own and EasyRollTrackerDB.options.autoCloseRoll then
		C_Timer.After(EasyRollTrackerDB.options.autoCloseDelay, function()
			if eRollTracker.history.current == block then
				-- No winner, since a mistaken roll may still need correcting. No
				-- message when solo: the game blocks /say without a click.
				eRollTracker.CloseRoll(false, not IsInGroup())
			end
		end)
	end
	return block
end

local function Announce(message)
	local channel = "SAY"
	if IsInRaid() then
		-- only the leader and assistants can send raid warnings
		channel = IsLeaderOrAssistant() and "RAID_WARNING" or "RAID"
	elseif IsInGroup() then
		channel = "PARTY"
	end
	C_ChatInfo.SendChatMessage(message, channel)
end

----------------------
-- Global Functions --
----------------------
-- These are easily accessible from XML.

-- A prettified title string, including the AddOn version string.
function eRollTracker_OnLoad(self)
	local str_version = Colorize(const_version, const_colortable["gray"])
	str_title = const_text_addonname .. " " .. str_version
	self.title:SetText(str_title)
	self.clickprev = GetTime();
	
	self:RegisterForDrag("LeftButton")
	table.insert(UISpecialFrames, "eRollTrackerFrame")

	local addon_registered = C_ChatInfo.RegisterAddonMessagePrefix("eRollTrack")
	if addon_registered == Enum.RegisterAddonMessagePrefixResult.MaxPrefixes then
		StaticPopup_Show("EASYROLLTRACKER_CHATPREFIXFULL")
	else
		self:RegisterEvent("CHAT_MSG_ADDON")
	end

	self:RegisterEvent("ADDON_LOADED")
	self:RegisterEvent("RAID_ROSTER_UPDATE")
	self:RegisterEvent("GROUP_ROSTER_UPDATE")
	self:RegisterEvent("PARTY_LEADER_CHANGED")
	self:RegisterEvent("CHAT_MSG_SYSTEM")
	self:RegisterEvent("INSPECT_READY")
	self:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	self:RegisterEvent("CHAT_MSG_SAY")
	self:RegisterEvent("CHAT_MSG_PARTY")
	self:RegisterEvent("CHAT_MSG_PARTY_LEADER")
	self:RegisterEvent("CHAT_MSG_RAID")
	self:RegisterEvent("CHAT_MSG_RAID_LEADER")
	self:RegisterEvent("CHAT_MSG_RAID_WARNING")
end

-- Toggle maximizing the window. Saves previous size to SavedVariables.
function eRollTracker_ToggleMaximize()
	local width, height = eRollTrackerFrame:GetSize()
	local width_max, height_max = select(3, eRollTrackerFrame:GetResizeBounds())

	local function IsEqual(x, y)
		return math.abs(x - y) < const_frame_size_ignore
	end

	if IsEqual(width, width_max) and IsEqual(height, height_max) then
		local width, height = 250, 320
		if EasyRollTrackerDB.unmaximize ~= nil then
			width = EasyRollTrackerDB.unmaximize["width"]
			height = EasyRollTrackerDB.unmaximize["height"]
		end
		eRollTrackerFrame:SetSize(width, height)
	else
		EasyRollTrackerDB.unmaximize = {
			["width"] = width,
			["height"] = height
		}
		eRollTrackerFrame:SetSize(width_max, height_max)
	end
end

-- Detect double clicks on window titlebar.
function eRollTracker_OnMouseDown(self, button)
	if eRollTrackerFrame_TitleHitbox:IsMouseOver() then
		local click = GetTime()
		-- 500ms is Windows' default interval
		if click - self.clickprev < const_time_doubleclick then
			eRollTracker_ToggleMaximize()
			-- clear double click buffer by setting threshold back in time
			self.clickprev = GetTime() - const_time_doubleclick
		else
			self.clickprev = GetTime()
		end
	end
end

-- Use LibWindow to save the position in a resolution-independent way.
function eRollTracker_StopPositioning()
	eRollTrackerFrame:StopMovingOrSizing()
	LibWindow.SavePosition(eRollTrackerFrame)
end

-- Open the Interface settings menu to the panel for this AddOn.
function eRollTracker_ShowOptions()
	if eRollTrackerFrame_Options:IsShown() then
		return
	end
	eRollTracker.wasMainWindowShown = eRollTrackerFrame:IsShown()
	eRollTrackerFrame:Hide()
	eRollTrackerFrame_Options:Show()
end

-- Show the export logs window (fully populated).
function eRollTracker_ExportLogs()
	if eRollTrackerFrame_ExportLogs:IsShown() then
		eRollTrackerFrame_ExportLogs:Hide()
	end
	
	local log = "Exported on: " .. date("%F %T") .. "|n|n"
	for _, row in ipairs(BuildRows(eRollTracker.history)) do
		if row.type == "heading" then
			log = log .. row.block.item .. "|n"
		elseif row.type == "separator" then
			log = log .. "--------" .. "|n|n"
		elseif row.type == "label" then
			log = log .. row.text .. ":|n"
		else
			log = log .. (row.sub and "    - " or "> ") .. row.name
			if row.roll then
				log = log .. ": " .. row.roll .. "/" .. row.max
			end
			if row.label then
				log = log .. " [" .. row.label .. "]"
			end
			log = log .. "|n"
		end
	end

	eRollTrackerFrame_ExportLogs_Scroll_Logs.text = log
	eRollTrackerFrame_ExportLogs:Show()
	if eRollTrackerFrame:IsShown() == false then
		eRollTrackerFrame:Show()
	end
end

-- Use the item data on the cursor to update internal variables.
function eRollTracker_AcceptCursor()
	local type, itemID, itemLink = GetCursorInfo();
	if type=="item" and itemLink then
		eRollTracker.item = itemLink
		ClearCursor()
		UpdateItemIcon()
		UpdateItemText()
		if eRollTrackerFrame_Item:IsMouseOver() then
			eRollTracker_ShowTooltip()
		end
	end
end
function eRollTracker_AcceptText()
	local itemtext = eRollTrackerFrame_EditItem:GetText()
	if EasyRollTrackerDB.options.onlyAllowValidItems then
		itemtext = getItemLink(itemtext)
		eRollTrackerFrame_EditItem:SetText(itemtext)
	end
	eRollTracker.item = itemtext
	UpdateItemIcon()
end
function eRollTracker_SendCursor()
	local type, itemID, itemLink = GetCursorInfo()
	if type=="item" and itemLink then
		eRollTracker.item = itemLink
		ClearCursor()
		UpdateItemIcon()
		UpdateItemText()
		eRollTracker_ShowTooltip()
	else
		local _, itemLinkSelf = GetItemInfoIfSet(eRollTracker.item)
		if itemLinkSelf ~= nil then
			C_Item.PickupItem(eRollTracker.item);
			eRollTracker.item = ""
			UpdateItemIcon()
			UpdateItemText()
			eRollTracker_HideTooltip()
		end
	end
	-- some code repetition is necessary here;
	-- otherwise we end up in a loop of calling Accept/Send.
end

-- Tooltip display handling for the main Item.
function eRollTracker_ShowTooltip()
	local _, itemLink = GetItemInfoIfSet(eRollTracker.item)
	if itemLink ~= nil then
		GameTooltip:ClearLines()
		GameTooltip:SetOwner(eRollTrackerFrame_Item, "ANCHOR_NONE")
		GameTooltip:SetPoint("TOPLEFT", eRollTrackerFrame_Item, "BOTTOMLEFT", 0, -4)
		GameTooltip:SetHyperlink(itemLink)
		GameTooltip:Show()
	end
end
function eRollTracker_HideTooltip()
	GameTooltip:Hide()
	GameTooltip:ClearLines()
	GameTooltip:ClearAllPoints()
end

----------------------------
-- Global State Functions --
----------------------------
-- These functions also handle state transitions for the addon,
-- setting properties based on whether a roll is currently open.

function eRollTracker_OpenRoll()
	local item = eRollTracker.item
	local _, itemLink = GetItemInfoIfSet(item)
	item = itemLink or item
	if StartRoll(item, true) == nil then
		return
	end
	local message = "Roll for " .. item
	eRollTracker.echoes[message] = true
	Announce(message)
	ChatThrottleLib:SendAddonMessage("ALERT", "eRollTrack", "<v1>H:" .. item, "RAID")
end

function eRollTracker.CloseRoll(namewinner, silent)
	local block = CloseItem(eRollTracker.history)
	if block == nil then
		return
	end
	local speak = CanSpeakFor(block)
	if speak then
		ChatThrottleLib:SendAddonMessage("ALERT", "eRollTrack", "<v1>S:", "RAID")
	end
	ClearItem()
	Render()
	if silent or not speak then
		return
	end
	local winner = namewinner and GetWinner(block)
	Announce("Closed roll for " .. block.item
		.. (winner and (". Winner: " .. WinnerText(winner) .. ".") or ""))
end

function eRollTracker_CloseRoll()
	eRollTracker.CloseRoll(true)
end

-- Closes the item if it is still open: with a winner, rolling is done.
local function AnnounceWinner(block)
	if block.open then
		eRollTracker_CloseRoll()
		return
	end
	local winner = GetWinner(block)
	if winner then
		Announce("Winner of " .. block.item .. ": " .. WinnerText(winner) .. ".")
	end
end

-- The announce button: a tie, or else the winner of the last closed item.
function eRollTracker_Announce()
	local block, waiting = GetTie(eRollTracker.history)
	if block then
		for _, message in ipairs(TieMessages(block.item, waiting[1].roll, waiting)) do
			Announce(message)
		end
	elseif eRollTracker.history.last then
		AnnounceWinner(eRollTracker.history.last)
	end
end

function eRollTracker_ClearAll()
	local current = eRollTracker.history.current
	if current and current.own then
		eRollTracker.CloseRoll(false)
	else
		CloseItem(eRollTracker.history)	-- not ours to announce
		ClearItem()
	end

	if EasyRollTrackerDB.options.exportOnClear then
		eRollTracker_ExportLogs()
	end

	eRollTracker.history = NewHistory()
	eRollTracker.specqueue = {}
	eRollTracker.inspecting = nil
	Render()
end

-- Loot master controls, opened by right-clicking a row of an item.
function eRollTracker_ShowRowMenu(frame)
	local row = frame.data
	if row.block == nil then
		return	-- rolls made with nothing open
	end
	MenuUtil.CreateContextMenu(frame, function(_, root)
		root:CreateTitle(row.name)
		local winner = GetWinner(row.block)
		if winner and winner.name == row.name and CanSpeakFor(row.block) then
			root:CreateButton("Announce winner", function()
				-- standings may have changed while the menu was open
				local now = GetWinner(row.block)
				if now and now.name == row.name then
					AnnounceWinner(row.block)
				end
			end)
		end
		if row.event.roll then
			root:CreateButton(row.event.ignored and "Count this roll" or "Don't count this roll",
				function()
					ToggleIgnored(row)
					Render()
				end)
		end
		root:CreateButton(CanUndoPass(row) and "Undo pass" or "Player passed", function()
			TogglePass(row)
			Render()
		end)
	end)
end

--------------------
-- Event Handlers --
--------------------

-- Dispatcher for arbitrary event types.
function eRollTrackerFrame_OnEvent(self, event, ...)
	eRollTracker.events[event](self, ...)
end

-- Event: RAID_/GROUP_ROSTER_UPDATE
-- Updates the button status
-- (whether or not a client can broadcast roll alerts).
function eRollTracker.events:RAID_ROSTER_UPDATE()
	-- print("raid roster update")
end
function eRollTracker.events:GROUP_ROSTER_UPDATE()
	UpdateAnnounceButton()	-- the leader may have changed
end
function eRollTracker.events:PARTY_LEADER_CHANGED()
	UpdateAnnounceButton()
end

-- Event: CHAT_MSG_ADDON
function eRollTracker.events:CHAT_MSG_ADDON(...)
	local prefix, text, channel, sender, target, zoneChannelID, localID, name, instanceID = ...
	if prefix ~= "eRollTrack" then
		return
	end
	local unit = FindUnit(sender)
	-- ignore our own messages and anyone outside the group
	if unit == nil or unit == "player" then
		return
	end
	if UnitIsGroupLeader(unit) or UnitIsGroupAssistant(unit) then
		local regex_find_comm = "^<v(%d+)>([HS]):(.*)"
		local _,_, version, type, data =
			string.find(text, regex_find_comm)
		if version == "1" then
			if type == "S" then
				if CloseItem(eRollTracker.history) then
					ClearItem()
					Render()
				end
			elseif type == "H" then
				if StartRoll(data, false) then
					ShowItem(data)
				end
			end
		end
	end
end

-- Passing and opening rolls from chat.
local function OnChatMessage(channel, text, sender, ...)
	local guid = select(10, ...)	-- the event's 12th value
	if issecretvalue(text) or issecretvalue(sender) then return end

	local unit
	if guid and not issecretvalue(guid) then
		unit = UnitTokenFromGUID(guid)
	end
	unit = unit or FindUnit(sender)
	local own = unit ~= nil and UnitIsUnit(unit, "player")
	-- /say only counts for the player's own testing outside a group
	if channel == "SAY" and (IsInGroup() or not own) then return end

	if IsPass(text) then
		local name = unit and GetFullName(unit) or NormalizeName(sender)
		if RecordPass(eRollTracker.history, name) then
			NotePlayer(name, unit)
			Render()
		end
		return
	end

	-- Our own Open Roll announcement coming back; the item may be closed by now.
	if own and eRollTracker.echoes[text] then
		eRollTracker.echoes[text] = nil
		return
	end

	local item = FindRollItem(text)
	if item == nil or IsRerollCall(eRollTracker.history, item) then return end
	local mayopen
	if channel == "SAY" then
		mayopen = true
	elseif unit and (channel == "RAID") == IsInRaid() then
		mayopen = UnitIsGroupLeader(unit) or (IsInRaid() and UnitIsGroupAssistant(unit))
	end
	if mayopen and StartRoll(item, own) then
		ShowItem(item)
	end
end

function eRollTracker.events:CHAT_MSG_SAY(...)
	OnChatMessage("SAY", ...)
end
function eRollTracker.events:CHAT_MSG_PARTY(...)
	OnChatMessage("PARTY", ...)
end
function eRollTracker.events:CHAT_MSG_RAID(...)
	OnChatMessage("RAID", ...)
end
eRollTracker.events.CHAT_MSG_PARTY_LEADER = eRollTracker.events.CHAT_MSG_PARTY
eRollTracker.events.CHAT_MSG_RAID_LEADER = eRollTracker.events.CHAT_MSG_RAID
eRollTracker.events.CHAT_MSG_RAID_WARNING = eRollTracker.events.CHAT_MSG_RAID

-- Event: INSPECT_READY
-- Updates any spec info that still needs to be filled in.
function eRollTracker.events:INSPECT_READY(...)
	local inspecteeGUID = ...
	local query = eRollTracker.specqueue[inspecteeGUID]
	if query ~= nil then
		local unit = UnitTokenFromGUID(inspecteeGUID)
		local specID = unit and C_SpecializationInfo.GetInspectSpecialization(unit)
		local spec = const_spectable[specID]

		-- Unknown specs (including 0) stay blank.
		local info = eRollTracker.history.players[query.name]
		if spec ~= nil and info then
			info.specID = specID
			Render()
		end

		eRollTracker.specqueue[inspecteeGUID] = nil
		ClearInspectPlayer()
		if eRollTracker.inspecting == query then
			InspectNext()
		end
	end
end

-- Event: CHAT_MSG_SYSTEM
-- If found, insert a new roll entry into the list.
function eRollTracker.events:CHAT_MSG_SYSTEM(...)
	local text = ...
	-- Chat lockdown makes text "secret"; string functions on it raise errors.
	if issecretvalue(text) then return end
	local isRoll, player, roll, max = ParseRollText(text)
	if isRoll then
		local unit, unsure = FindUnit(player)
		local name = unit and GetFullName(unit) or NormalizeName(player)
		NotePlayer(name, unit)
		RecordRoll(eRollTracker.history, name, tonumber(roll), tonumber(max),
			EasyRollTrackerDB.options.maxRollThreshold, unit == nil and not unsure)
		Render()
	end
end

-- Event: GET_ITEM_INFO_RECEIVED
-- Items this client has not seen yet load late: fill in their icon and quality.
function eRollTracker.events:GET_ITEM_INFO_RECEIVED(itemID, success)
	if not success then return end	-- asking again would repeat the event forever
	local pattern = "|Hitem:" .. itemID .. "%f[%D]"
	if eRollTracker.item and eRollTracker.item:find(pattern) then
		UpdateItemIcon()
	end
	for _, block in ipairs(eRollTracker.history.blocks) do
		if block.item and block.item:find(pattern) then
			Render()
			return
		end
	end
end

-- Event: ADDON_LOADED
-- Handle anything dependent on loading SavedVariables.
function eRollTracker.events:ADDON_LOADED(...)
	local addonName = ...
	if addonName == "EasyRollTracker" then
		if EasyRollTrackerDB == nil then
			EasyRollTrackerDB = {}
		end

		-- Default options
		if EasyRollTrackerDB.options == nil then
			EasyRollTrackerDB.options = {}
		end
		-- 3.1.0 and earlier saved an empty number box as 0
		if (EasyRollTrackerDB.options.maxRollThreshold or 0) == 0 then
			EasyRollTrackerDB.options.maxRollThreshold = 100
		end
		if EasyRollTrackerDB.options.onlyAllowValidItems == nil then
			EasyRollTrackerDB.options.onlyAllowValidItems = true
		end
		if EasyRollTrackerDB.options.autoCloseRoll == nil then
			EasyRollTrackerDB.options.autoCloseRoll = false
		end
		if (EasyRollTrackerDB.options.autoCloseDelay or 0) == 0 then
			EasyRollTrackerDB.options.autoCloseDelay = 150
		end
		if EasyRollTrackerDB.options.exportOnClear == nil then
			EasyRollTrackerDB.options.exportOnClear = false
		end

		-- LibWindow: resolution-independent positioning
		-- Registration needs to happen after addon loads,
		-- otherwise XML frames aren't defined yet.
		if EasyRollTrackerDB.libwindow == nil then
			EasyRollTrackerDB.libwindow = {}
		end
		LibWindow.RegisterConfig(eRollTrackerFrame, EasyRollTrackerDB.libwindow)
		LibWindow.RestorePosition(eRollTrackerFrame)

		-- The main window makes way for the options window, and returns after it.
		eRollTrackerFrame_Options:HookScript("OnHide", function()
			if eRollTracker.wasMainWindowShown then
				eRollTrackerFrame:Show()
			end
		end)
		eRollTrackerFrame:HookScript("OnShow", function()
			if eRollTrackerFrame_Options:IsShown() then
				eRollTracker.wasMainWindowShown = true
				eRollTrackerFrame:Hide()
			end
		end)

		-- LDBIcon: minimap button
		local name_LDB_icon = "Easy Roll Tracker Icon"

		local function MinimapTooltip(tooltip)
			tooltip:ClearLines()
			local version = Colorize(const_version, const_colortable["gray"])
			tooltip:AddDoubleLine(const_text_addonname, version)
			local l_click = Colorize(" toggle showing the addon window.", const_colortable["white"])
			local r_click = Colorize(" open the configuration window.", const_colortable["white"])
			tooltip:AddLine("Left-Click:" .. l_click)
			tooltip:AddLine("Right-Click:" .. r_click)
		end

		-- First create a Data Broker to bind the minimap button to.
		local LDB_icon = LibDB:NewDataObject(name_LDB_icon, {
			type = "launcher",
			icon = const_path_icon_LDB,
			tocname = "EasyRollTracker",
			label = "Easy Roll Tracker Forever",
			OnTooltipShow = MinimapTooltip,
			OnClick = function(frame, button)
				if button == "LeftButton" then
					ToggleVisible()
				elseif button == "RightButton" then
					eRollTracker_ShowOptions()
				end
			end
		})

		if EasyRollTrackerDB.ldbicon == nil then
			-- default value: *do* show minimap
			EasyRollTrackerDB.ldbicon = { hide = false }
		end
		LibDBIcon:Register(name_LDB_icon, LDB_icon, EasyRollTrackerDB.ldbicon)
	end
end

--------------------
-- Slash Commands --
--------------------
SLASH_EASYROLLTRACKER1, SLASH_EASYROLLTRACKER2, SLASH_EASYROLLTRACKER3 =
	"/erolltracker", "/rolltrack", "/rt"
function SlashCmdList.EASYROLLTRACKER(msg, editBox)
	local cmd = string.lower(msg)
	if cmd == "help" or cmd == "h" or cmd == "?" then
		PrintHelpText()
	elseif cmd == "config" or cmd == "opt" or cmd == "options" then
		eRollTracker_ShowOptions()
	elseif cmd == "close" then
		eRollTrackerFrame_ButtonsRoll_CloseRoll:Click()
	elseif cmd == "clear" then
		eRollTrackerFrame_ButtonClear:Click()
	elseif cmd == "reset" then
		ResetAddonData()
	else
		ToggleVisible()
	end
end

-------------------
-- Popup Dialogs --
-------------------
local const_text_confirmReset =
	"This will reset all " .. const_text_addonname .. " data." .. "|n" ..
	"Are you sure?"
StaticPopupDialogs["EASYROLLTRACKER_RESET"] = {
	showAlert = true,
	text = const_text_confirmReset,
	button1 = "Yes",
	button2 = "Cancel",
	OnAccept = function()
		ResetAddonData(true)
	end,
	whileDead = true,
	hideOnEscape = true,
	timeout = 300,
}

local const_text_chatPrefixFull =
	"All chat prefix slots have been registered." .. "|n" ..
	const_text_addonname .. " can no longer sync your display" .. "|n" ..
	"with the rest of the raid."
StaticPopupDialogs["EASYROLLTRACKER_CHATPREFIXFULL"] = {
	showAlert = true,
	text = const_text_chatPrefixFull,
	button1 = "Okay",
	whileDead = true,
	hideOnEscape = true,
	timeout = 300,
}