if eRollTracker == nil then eRollTracker = {} end
if eRollTracker.ext == nil then eRollTracker.ext = {} end

-- This needs to be handled separately because FramePoolMixin provides
-- very little control over refresh/init/destroy of its children.

-- Most anchors are set here, and not in the template itself.
-- The template doesn't know about the rest of the UI before
-- being created.

----------------------
-- Imported Aliases --
----------------------
-- Header `#include`s aren't supported.
-- This is the most concise workaround.

-- consts.lua
local const_path_icon_unknown = eRollTracker.ext.const_path_icon_unknown

-- color.lua
local ColorizeLayerSpec		= eRollTracker.ext.ColorizeLayerSpec
local ColorizeLayerRarity	= eRollTracker.ext.ColorizeLayerRarity

-----------------------
-- Utility Functions --
-----------------------
-- "" means no item is selected; don't hand it to the item API.
local function GetItemInfoIfSet(item)
	if item ~= "" then
		return C_Item.GetItemInfo(item)
	end
end
eRollTracker.ext.GetItemInfoIfSet = GetItemInfoIfSet

---------------------
-- Reset Functions --
---------------------
-- Functions to reset Frame templates to a cleared state.

local function ResetHeading(frame)
	frame.item = nil
	frame.icon:SetTexture(nil)
	frame.border:SetVertexColor(0.85, 0.85, 0.85)
	frame.label:SetText("")

	frame:ClearAllPoints()
	frame:Hide()
end
eRollTracker.ext.ResetHeading = ResetHeading

local function ResetEntry(frame)
	frame.data = nil
	frame.role:SetText("")
	frame.spec:SetText("")
	frame.name:SetText("")
	frame.label:SetText("")
	frame.roll:SetText("")
	frame.max:SetText("")

	frame.specBackground:SetVertexColor(0, 0, 0, 0)
	frame.state:Hide()
	frame.strike:Hide()

	frame:ClearAllPoints()
	frame:Hide()
end
eRollTracker.ext.ResetEntry = ResetEntry

local function ResetLabel(frame)
	frame.text:SetText("")
	frame:ClearAllPoints()
	frame:Hide()
end
eRollTracker.ext.ResetLabel = ResetLabel

local function ResetSeparator(frame)
	frame:ClearAllPoints()
	frame:Hide()
end
eRollTracker.ext.ResetSeparator = ResetSeparator

--------------------
-- Init Functions --
--------------------
-- Functions to init a newly created/acquired Frame template.

local const_heading_label_blank =
	"|cFFD95777~|r" ..
	"|cFFD9B857~|r" ..
	"|cFF77D957~|r" ..
	"|cFF5777D9~|r" ..
	"|cFFB857D9~|r"
local function InitHeading(frame, item)
	frame:SetParent(eRollTrackerFrame_Scroll_Layout)
	frame.item = item
	if item then
		local _, itemLink, itemRarity, _,_,_,_,_,_, itemIcon =
			GetItemInfoIfSet(item)
		if itemRarity ~= nil then
			ColorizeLayerRarity(frame.border, itemRarity)
		else
			frame.border:SetVertexColor(0.85, 0.85, 0.85)
		end

		if item == "" then
			frame.icon:SetTexture(const_path_icon_unknown)
			frame.label:SetText(const_heading_label_blank)
		elseif itemIcon == nil then
			frame.icon:SetTexture(const_path_icon_unknown)
			frame.label:SetText(item)
		else
			frame.icon:SetTexture(itemIcon)
			frame.label:SetText(itemLink)
		end
	end
end
eRollTracker.ext.InitHeading = InitHeading

local const_statecolor = {
	leader	= {1.00, 0.82, 0.00, 0.22},
	tie		= {0.20, 0.55, 1.00, 0.28},
}
-- `view` holds the texts to show; sub-rows are indented and have no name.
local function InitEntry(frame, view)
	frame:SetParent(eRollTrackerFrame_Scroll_Layout)
	frame:SetPoint("LEFT", eRollTrackerFrame_Scroll, "LEFT", 4, 0)
	frame:SetPoint("RIGHT", eRollTrackerFrame_Scroll, "RIGHT", -20, 0)

	-- Numbers and labels keep their width; the name is truncated to fit.
	frame.max:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
	frame.roll:SetPoint("RIGHT", frame.max, "LEFT")
	frame.label:SetPoint("RIGHT", frame.roll, "LEFT")
	frame.role:SetPoint("LEFT", frame, "LEFT", 2, 0)
	frame.spec:SetPoint("LEFT", frame.role, "RIGHT")
	frame.specBackground:SetPoint("CENTER", frame.spec)
	frame.name:ClearAllPoints()
	if view.sub then
		frame.name:SetPoint("LEFT", frame, "LEFT", 18, 0)
	else
		frame.name:SetPoint("LEFT", frame.spec, "RIGHT", 2, 0)
	end
	frame.name:SetPoint("RIGHT", frame.label, "LEFT", -2, 0)

	frame.spec:SetShadowColor(0, 0, 0, 0)
	frame.spec:SetShadowOffset(0, 0)

	-- empty columns give their space to the name
	local role = view.sub and "" or view.role
	local spec = view.sub and "" or view.spec
	frame.role:SetWidth(role == "" and 1 or 16)
	frame.spec:SetWidth(spec == "" and 1 or 28)
	frame.role:SetText(role)
	frame.spec:SetText(spec)
	if view.sub then
		frame.name:SetText(view.label)
	else
		frame.name:SetText(view.name)
		frame.label:SetText(view.label)
	end
	-- the name is anchored to the label, so it needs a size even when empty
	frame.label:SetWidth((view.sub or view.label == "") and 1 or 0)
	frame.roll:SetText(view.roll)
	frame.max:SetText(view.max)

	if view.state then
		frame.state:SetColorTexture(unpack(const_statecolor[view.state]))
		frame.state:Show()
	end
	if view.struck then
		frame.strike:SetPoint("LEFT", frame.name, "LEFT")
		frame.strike:SetPoint("RIGHT", frame.max, "RIGHT")
		frame.strike:Show()
	end
end
eRollTracker.ext.InitEntry = InitEntry

local function InitLabel(frame, text)
	frame:SetParent(eRollTrackerFrame_Scroll_Layout)
	frame:SetPoint("LEFT", eRollTrackerFrame_Scroll, "LEFT", 4, 0)
	frame:SetPoint("RIGHT", eRollTrackerFrame_Scroll, "RIGHT", -20, 0)
	frame.text:SetText(text)
end
eRollTracker.ext.InitLabel = InitLabel

local function InitSeparator(frame)
	frame:SetParent(eRollTrackerFrame_Scroll_Layout)
	frame:SetPoint("LEFT", eRollTrackerFrame_Scroll, "LEFT", 4, 0)
	frame:SetPoint("RIGHT", eRollTrackerFrame_Scroll, "RIGHT", -20, 0)
end
eRollTracker.ext.InitSeparator = InitSeparator
