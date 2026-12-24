--------------------------------------------------------------------------------
-- Locals
--

local _, mod = ...
local frame = CappingFrame
local db = frame.db
local L = mod.L
local isForever = mod.isForever
local isRetail = mod.isRetail

local LibSharedMedia = LibStub("LibSharedMedia-3.0")
local FONT = LibSharedMedia.MediaType and LibSharedMedia.MediaType.FONT or "font"
local STATUSBAR = LibSharedMedia.MediaType and LibSharedMedia.MediaType.STATUSBAR or "statusbar"
local BORDER = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BORDER or "border"
local BACKGROUND = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BACKGROUND or "background"

local Ambiguate = Ambiguate
local concat = table.concat
local format = string.format
local floor = math.floor
local next = next
local sort = table.sort
local type = type
local CreateFrame = CreateFrame
local GetActiveMatchState = C_PvP.GetActiveMatchState
local GetClassColor = C_ClassColor.GetClassColor
local GetInstanceInfo = GetInstanceInfo
local GetNamePlates = C_NamePlate.GetNamePlates
local GetNumBattlefieldScores = GetNumBattlefieldScores
local GetScoreInfo = C_PvP.GetScoreInfo
local InCombatLockdown = InCombatLockdown
local RequestBattlefieldScoreData = RequestBattlefieldScoreData
local ScaleTo100 = CurveConstants.ScaleTo100
local SetBattlefieldScoreFaction = SetBattlefieldScoreFaction
local UnitClass = UnitClass
local UnitHealthPercent = UnitHealthPercent
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsPlayer = UnitIsPlayer
local UnitIsVisible = UnitIsVisible
local UnitName = UnitName
local UnitPowerPercent = UnitPowerPercent
local UnitPowerType = UnitPowerType
local CLASS_ICON_TCOORDS = CLASS_ICON_TCOORDS
local PowerBarColor = PowerBarColor
local PVPMatchScoreboard = PVPMatchScoreboard
local TALENT_SPEC_AND_CLASS = TALENT_SPEC_AND_CLASS

local MAX_ENEMIES = 15
local OUT_OF_RANGE_ALPHA = 0.55
local STALE_DATA_TIMEOUT_SECONDS = 10
local RAID_TARGET_POLL_INTERVAL_SECONDS = 0.5
local SCORE_FAST_POLL_INTERVAL_SECONDS = 5
local SCORE_SLOW_POLL_INTERVAL_SECONDS = 15

local CLASS_ICON_TEXTURE = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"

local DEFAULT_CLASS_POWER = {
	WARRIOR = "RAGE",
	PALADIN = "MANA",
	HUNTER = isForever and "MANA" or "FOCUS",
	ROGUE = "ENERGY",
	PRIEST = "MANA",
	DEATHKNIGHT = "RUNIC_POWER",
	SHAMAN = "MANA",
	MAGE = "MANA",
	WARLOCK = "MANA",
	MONK = "ENERGY",
	DRUID = "MANA",
	DEMONHUNTER = "FURY",
	EVOKER = "MANA",
}

local RAID_UNITS = {
	"raid1", "raid2", "raid3", "raid4", "raid5",
	"raid6", "raid7", "raid8", "raid9", "raid10",
	"raid11", "raid12", "raid13", "raid14", "raid15",
}

local RAID_TARGET_UNITS = {
	"raid1target", "raid2target", "raid3target", "raid4target", "raid5target",
	"raid6target", "raid7target", "raid8target", "raid9target", "raid10target",
	"raid11target", "raid12target", "raid13target", "raid14target", "raid15target",
}

local ARENA_UNITS = {
	arena1 = true,
	arena2 = true,
	arena3 = true,
	arena4 = true,
}

local CLICK_BINDINGS = {
	RIGHT = { "type2", "macrotext2" },
	MIDDLE = { "type3", "macrotext3" },
	BUTTON4 = { "type4", "macrotext4" },
	BUTTON5 = { "type5", "macrotext5" },
	["SHIFT-LEFT"] = { "shift-type1", "shift-macrotext1" },
	["SHIFT-RIGHT"] = { "shift-type2", "shift-macrotext2" },
	["SHIFT-MIDDLE"] = { "shift-type3", "shift-macrotext3" },
	["SHIFT-BUTTON4"] = { "shift-type4", "shift-macrotext4" },
	["SHIFT-BUTTON5"] = { "shift-type5", "shift-macrotext5" },
	["CTRL-LEFT"] = { "ctrl-type1", "ctrl-macrotext1" },
	["CTRL-RIGHT"] = { "ctrl-type2", "ctrl-macrotext2" },
	["CTRL-MIDDLE"] = { "ctrl-type3", "ctrl-macrotext3" },
	["CTRL-BUTTON4"] = { "ctrl-type4", "ctrl-macrotext4" },
	["CTRL-BUTTON5"] = { "ctrl-type5", "ctrl-macrotext5" },
	["ALT-LEFT"] = { "alt-type1", "alt-macrotext1" },
	["ALT-RIGHT"] = { "alt-type2", "alt-macrotext2" },
	["ALT-MIDDLE"] = { "alt-type3", "alt-macrotext3" },
	["ALT-BUTTON4"] = { "alt-type4", "alt-macrotext4" },
	["ALT-BUTTON5"] = { "alt-type5", "alt-macrotext5" },
}

local CLICK_LABELS = {
	RIGHT = L.rightButton,
	MIDDLE = L.middleButton,
	BUTTON4 = L.button4,
	BUTTON5 = L.button5,
	["SHIFT-LEFT"] = format("%s + %s", L.shiftKey, L.leftButton),
	["SHIFT-RIGHT"] = format("%s + %s", L.shiftKey, L.rightButton),
	["SHIFT-MIDDLE"] = format("%s + %s", L.shiftKey, L.middleButton),
	["SHIFT-BUTTON4"] = format("%s + %s", L.shiftKey, L.button4),
	["SHIFT-BUTTON5"] = format("%s + %s", L.shiftKey, L.button5),
	["CTRL-LEFT"] = format("%s + %s", L.ctrlKey, L.leftButton),
	["CTRL-RIGHT"] = format("%s + %s", L.ctrlKey, L.rightButton),
	["CTRL-MIDDLE"] = format("%s + %s", L.ctrlKey, L.middleButton),
	["CTRL-BUTTON4"] = format("%s + %s", L.ctrlKey, L.button4),
	["CTRL-BUTTON5"] = format("%s + %s", L.ctrlKey, L.button5),
	["ALT-LEFT"] = format("%s + %s", L.altKey, L.leftButton),
	["ALT-RIGHT"] = format("%s + %s", L.altKey, L.rightButton),
	["ALT-MIDDLE"] = format("%s + %s", L.altKey, L.middleButton),
	["ALT-BUTTON4"] = format("%s + %s", L.altKey, L.button4),
	["ALT-BUTTON5"] = format("%s + %s", L.altKey, L.button5),
}
frame.enemiesClickLabels = CLICK_LABELS

-- Step curve returning 1 below 99.5% HP and 0 at or above 99.5% (rounds to 100%)
local healthTextAlphaCurve = C_CurveUtil.CreateCurve()
healthTextAlphaCurve:SetType(1) -- Enum.LuaCurveType.Step
healthTextAlphaCurve:AddPoint(0.0, 1.0)
healthTextAlphaCurve:AddPoint(0.995, 0.0)

--------------------------------------------------------------------------------
-- State
--

local isActive = false
local isTestMode = false
local isLayoutUpdatePending = false
local isEnemyRosterUpdatePending = false
local isHidePending = false
local currentMaxPlayers = 0
local enemyFactionID = 0
local scoreboardFilterFactionID = -1
local defaultCarrierIcon = nil
local defaultCarrierTooltip = nil
local carrierAssaultStacks = 0
local carrierAssaultSpellName = nil
local carrierIconByName = {}
local carrierTooltipByName = {}

local nextEnemyID = 0
local enemyList = {}
local enemyByID = {}
local enemyByName = {}
local enemyByDirectUnit = {}
local unitEventFrameByUnit = {}
local unusedUnitEventFrames = {}
local arenaCarrierByUnit = {}
local targetedEnemy = nil

local scorePollIntervalSeconds = nil
local staleDataSignalMap = nil
local raidTargetSignalMap = nil
local scoreSignalMap = nil

local function SortEnemies(a, b)
	if a.classToken ~= b.classToken then
		return a.classToken < b.classToken
	end
	return a.fullName < b.fullName
end

local function GetEnemyForUnit(unit)
	local firstName, secondName = UnitName(unit)
	if not firstName then
		return nil
	end
	if secondName and secondName ~= "" then
		local fullName = format(isForever and "%s %s" or "%s-%s", firstName, secondName)
		return enemyByName[fullName]
	end
	return enemyByName[firstName]
end

local function GetVisibleDirectUnit(enemy)
	for unit in next, enemy.directUnits do
		if UnitIsVisible(unit) then
			return unit
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Frames
--

local mainFrame = CreateFrame("Frame", "CappingEnemiesFrame", UIParent)
mainFrame:SetClampedToScreen(true)
mainFrame:SetFrameStrata("MEDIUM")
mainFrame:SetFixedFrameStrata(true)
mainFrame:SetFrameLevel(1)
mainFrame:SetFixedFrameLevel(true)
mainFrame:Hide()

local arenaNameEventFrame = CreateFrame("Frame")

local mover = CreateFrame("Frame", nil, mainFrame)
mover:SetHeight(15)
mover:SetFrameStrata("MEDIUM")
mover:SetFixedFrameStrata(true)
mover:SetFrameLevel(5005)
mover:SetFixedFrameLevel(true)
mover:EnableMouse(true)
mover:RegisterForDrag("LeftButton")

local moverBackground = mover:CreateTexture()
moverBackground:SetAllPoints(mover)
moverBackground:SetColorTexture(0, 1, 0, 0.3)

local moverHeader = mover:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
moverHeader:SetAllPoints(mover)
moverHeader:SetText(L.enemiesAnchor)

local function HideEnemiesTooltip(owner)
	if mod.tooltip:GetOwner() == owner then
		mod.tooltip:Hide()
	end
end

local function SetEnemiesTooltipOwner(owner)
	local centerX = owner:GetCenter()
	local anchor = (centerX and centerX > UIParent:GetWidth() * 0.5) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
	mod.tooltip:SetOwner(owner, anchor)
end

local function Row_OnEnter(row)
	row.highlight:Show()
	SetEnemiesTooltipOwner(row)
	local className = row.className
	if className then
		local color = row.classToken and GetClassColor(row.classToken)
		local r, g, b = 1, 1, 1
		if color then
			r, g, b = color.r, color.g, color.b
		end
		local header = isRetail and format(TALENT_SPEC_AND_CLASS, row.talentSpec, className) or className
		mod.tooltip:SetText(header, r, g, b)
	end
	local focusLabel = CLICK_LABELS[db.profile.enemiesFocusClick]
	if focusLabel then
		mod.tooltip:AddLine(format(L.enemiesFocusTooltip, focusLabel), 1, 1, 1)
	end
	local pingLabel = CLICK_LABELS[db.profile.enemiesPingClick]
	if pingLabel then
		mod.tooltip:AddLine(format(L.enemiesPingTooltip, pingLabel), 1, 1, 1)
	end
	mod.tooltip:Show()
end

local function Row_OnLeave(row)
	row.highlight:Hide()
	HideEnemiesTooltip(row)
end

local function CarrierFrame_OnEnter(carrierFrame)
	if not carrierFrame.tooltipText then
		return
	end
	SetEnemiesTooltipOwner(carrierFrame)
	mod.tooltip:AddLine(carrierFrame.tooltipText, 1, 1, 1)
	if carrierFrame.stacks and carrierFrame.stacks > 0 and carrierFrame.spellName then
		local stackText = format(L.enemiesAssaultStacksTooltip, carrierFrame.stacks, carrierFrame.spellName)
		mod.tooltip:AddLine(stackText, 1, 1, 1)
	end
	mod.tooltip:Show()
end

local TargetCountFrame_OnEnter
do
	local targeterNames = {}

	function TargetCountFrame_OnEnter(targetCountFrame)
		if not targetCountFrame.targetCount or targetCountFrame.targetCount < 1 then
			return
		end
		SetEnemiesTooltipOwner(targetCountFrame)
		local text = format(L.enemiesTargetCountTooltip, targetCountFrame.targetCount)
		mod.tooltip:AddLine(text, 1, 1, 1)

		local nameCount = 0
		local raidTargeters = targetCountFrame.raidTargeters
		if raidTargeters then
			for i = 1, targetCountFrame.targetCount do
				local raidUnit = raidTargeters[i]
				local firstName, secondName = UnitName(raidUnit)
				if firstName then
					local displayName = (isForever and secondName and secondName ~= "") and format("%s %s", firstName, secondName) or firstName
					local _, classToken = UnitClass(raidUnit)
					local color = classToken and GetClassColor(classToken)
					nameCount = nameCount + 1
					targeterNames[nameCount] = color and color:WrapTextInColorCode(displayName) or displayName
				end
			end
		elseif targetCountFrame.testTargeters then
			for i = 1, #targetCountFrame.testTargeters do
				local targeter = targetCountFrame.testTargeters[i]
				local color = GetClassColor(targeter[2])
				nameCount = nameCount + 1
				targeterNames[nameCount] = color and color:WrapTextInColorCode(targeter[1]) or targeter[1]
			end
		end

		if nameCount > 0 then
			mod.tooltip:AddLine(concat(targeterNames, ", ", 1, nameCount), 1, 1, 1, true)
		end
		mod.tooltip:Show()
	end
end

local rows = {}
for i = 1, MAX_ENEMIES do
	local row = CreateFrame("Button", format("CappingEnemyButton%d", i), mainFrame, "SecureActionButtonTemplate")
	row:SetFrameStrata("LOW")
	row:SetFrameLevel(3)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp", "Button4Up", "Button5Up")
	row:SetAttribute("useOnKeyDown", false)
	row:SetScript("OnEnter", Row_OnEnter)
	row:SetScript("OnLeave", Row_OnLeave)
	row:SetScript("OnHide", Row_OnLeave)
	row:Hide()

	local rowFrameLevel = row:GetFrameLevel()
	local backdrop = CreateFrame("Frame", nil, row, "BackdropTemplate")
	backdrop:SetFrameLevel(rowFrameLevel - 1)
	row.backdrop = backdrop

	local classIcon = row:CreateTexture(nil, "ARTWORK")
	classIcon:SetTexture(CLASS_ICON_TEXTURE)
	row.classIcon = classIcon

	local healthBar = CreateFrame("StatusBar", nil, row)
	healthBar:SetFrameLevel(rowFrameLevel)
	healthBar:SetMinMaxValues(0, 1)
	healthBar:SetValue(1, 0)
	row.healthBar = healthBar

	local powerBar = CreateFrame("StatusBar", nil, row)
	powerBar:SetFrameLevel(rowFrameLevel)
	powerBar:SetMinMaxValues(0, 1)
	powerBar:SetValue(1, 0)
	row.powerBar = powerBar

	local targetBorder = CreateFrame("Frame", nil, row)
	targetBorder:SetFrameLevel(rowFrameLevel + 3)
	targetBorder:SetAllPoints(row)
	targetBorder:Hide()
	local edgeTop = targetBorder:CreateTexture(nil, "OVERLAY")
	edgeTop:SetColorTexture(1, 1, 1, 0.95)
	edgeTop:SetHeight(2)
	edgeTop:SetPoint("TOPLEFT")
	edgeTop:SetPoint("TOPRIGHT")
	local edgeBottom = targetBorder:CreateTexture(nil, "OVERLAY")
	edgeBottom:SetColorTexture(1, 1, 1, 0.95)
	edgeBottom:SetHeight(2)
	edgeBottom:SetPoint("BOTTOMLEFT")
	edgeBottom:SetPoint("BOTTOMRIGHT")
	local edgeLeft = targetBorder:CreateTexture(nil, "OVERLAY")
	edgeLeft:SetColorTexture(1, 1, 1, 0.95)
	edgeLeft:SetWidth(2)
	edgeLeft:SetPoint("TOPLEFT")
	edgeLeft:SetPoint("BOTTOMLEFT")
	local edgeRight = targetBorder:CreateTexture(nil, "OVERLAY")
	edgeRight:SetColorTexture(1, 1, 1, 0.95)
	edgeRight:SetWidth(2)
	edgeRight:SetPoint("TOPRIGHT")
	edgeRight:SetPoint("BOTTOMRIGHT")
	row.targetBorder = targetBorder

	local textOverlay = CreateFrame("Frame", nil, row)
	textOverlay:SetFrameLevel(rowFrameLevel + 2)
	textOverlay:SetAllPoints(healthBar)
	row.textOverlay = textOverlay

	local highlight = textOverlay:CreateTexture(nil, "ARTWORK")
	highlight:SetColorTexture(1, 1, 1, 0.12)
	highlight:SetAllPoints(healthBar)
	highlight:Hide()
	row.highlight = highlight

	local carrierFrame = CreateFrame("Frame", nil, row)
	carrierFrame:SetScript("OnEnter", CarrierFrame_OnEnter)
	carrierFrame:SetScript("OnLeave", HideEnemiesTooltip)
	carrierFrame:SetScript("OnHide", HideEnemiesTooltip)
	carrierFrame:EnableMouse(false)
	carrierFrame:SetMouseMotionEnabled(true)
	carrierFrame:Hide()
	row.carrierFrame = carrierFrame

	local carrierIcon = carrierFrame:CreateTexture(nil, "ARTWORK")
	carrierIcon:SetPoint("RIGHT", carrierFrame, "RIGHT", 0, 0)
	row.carrierIcon = carrierIcon

	local carrierStackText = carrierFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	carrierStackText:SetPoint("RIGHT", carrierIcon, "LEFT", -4, 0)
	carrierStackText:SetJustifyH("RIGHT")
	carrierStackText:SetWordWrap(false)
	carrierStackText:SetShadowOffset(1, -1)
	carrierStackText:Hide()
	row.carrierStackText = carrierStackText

	local healthText = textOverlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	healthText:SetPoint("RIGHT", textOverlay, "RIGHT", -4, 0)
	healthText:SetJustifyH("RIGHT")
	healthText:SetWordWrap(false)
	healthText:SetShadowOffset(1, -1)
	healthText:SetAlpha(0)
	row.healthText = healthText

	local targetCountFrame = CreateFrame("Frame", nil, row)
	targetCountFrame:SetScript("OnEnter", TargetCountFrame_OnEnter)
	targetCountFrame:SetScript("OnLeave", HideEnemiesTooltip)
	targetCountFrame:SetScript("OnHide", HideEnemiesTooltip)
	targetCountFrame:EnableMouse(false)
	targetCountFrame:SetMouseMotionEnabled(true)
	targetCountFrame:Hide()
	row.targetCountFrame = targetCountFrame

	local targetCountText = targetCountFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	targetCountText:SetPoint("LEFT", targetCountFrame, "LEFT", 0, 0)
	targetCountText:SetJustifyH("LEFT")
	targetCountText:SetWordWrap(false)
	targetCountText:SetShadowOffset(1, -1)
	row.targetCountText = targetCountText

	local nameText = textOverlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	nameText:SetPoint("LEFT", textOverlay, "LEFT", 4, 0)
	nameText:SetJustifyH("LEFT")
	nameText:SetWordWrap(false)
	nameText:SetShadowOffset(1, -1)
	row.nameText = nameText

	rows[i] = row
end

--------------------------------------------------------------------------------
-- Layout & Visuals
--

local function RefixEnemiesPosition()
	if InCombatLockdown() then
		isLayoutUpdatePending = true
		mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	local pos = db.profile.enemiesPosition
	mainFrame:ClearAllPoints()
	mainFrame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end
frame.RefixEnemiesPosition = RefixEnemiesPosition

mover:SetScript("OnEnter", function(owner)
	local tooltip = mod.tooltip
	tooltip:SetOwner(owner, db.profile.enemiesGrowUp and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
	tooltip:AddLine(L.anchorTooltip, 0.2, 1, 0.2, 1)
	tooltip:AddLine(L.enemiesAnchorTooltipNote, 1, 1, 1, 1)
	tooltip:Show()
end)
mover:SetScript("OnLeave", HideEnemiesTooltip)
mover:SetScript("OnHide", function(owner)
	HideEnemiesTooltip(owner)
	if not InCombatLockdown() then
		mainFrame:StopMovingOrSizing()
	end
end)
mover:SetScript("OnDragStart", function()
	if not InCombatLockdown() then
		mainFrame:StartMoving()
	end
end)
mover:SetScript("OnDragStop", function()
	if InCombatLockdown() then
		isLayoutUpdatePending = true
		mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	mainFrame:StopMovingOrSizing()
	local point, _, relPoint, x, y = mainFrame:GetPoint()
	x = floor(x + 0.5)
	y = floor(y + 0.5)
	db.profile.enemiesPosition = { point, relPoint, x, y }
	RefixEnemiesPosition()
	mod.NotifyOptions()
end)
mover:SetScript("OnMouseUp", function(_, button)
	if button == "RightButton" then
		mod.OpenOptions("enemies")
	end
end)

local function ApplyPowerBarColor(row, powerKey)
	local powerColor = PowerBarColor[powerKey]
	if powerColor then
		row.powerBar:SetStatusBarColor(powerColor.r, powerColor.g, powerColor.b)
	else
		row.powerBar:SetStatusBarColor(0, 0, 1)
	end
end

local function ClearRowClicks(row)
	row:SetAttribute("*type1", nil)
	row:SetAttribute("*macrotext1", nil)
	if row.focusClickBinding then
		row:SetAttribute(row.focusClickBinding[1], nil)
		row:SetAttribute(row.focusClickBinding[2], nil)
		row.focusClickBinding = nil
	end
	if row.pingClickBinding then
		row:SetAttribute(row.pingClickBinding[1], nil)
		row:SetAttribute(row.pingClickBinding[2], nil)
		row.pingClickBinding = nil
	end
	row:ClearAttribute("ping-receiver")
end

local function SetRowClicks(row, fullName)
	ClearRowClicks(row)
	local targetMacro = format("/targetexact %s", fullName)
	row:SetAttribute("*type1", "macro")
	row:SetAttribute("*macrotext1", targetMacro)

	local focusBinding = CLICK_BINDINGS[db.profile.enemiesFocusClick]
	if focusBinding then
		local focusMacro = format("/cleartarget\n%s\n/focus [@target,exists]\n/targetlasttarget", targetMacro)
		row:SetAttribute(focusBinding[1], "macro")
		row:SetAttribute(focusBinding[2], focusMacro)
		row.focusClickBinding = focusBinding
	end

	local pingBinding = CLICK_BINDINGS[db.profile.enemiesPingClick]
	if pingBinding then
		local pingMacro = format("/cleartarget\n%s\n/ping [@target,exists] 1\n/targetlasttarget", targetMacro)
		row:SetAttribute(pingBinding[1], "macro")
		row:SetAttribute(pingBinding[2], pingMacro)
		row.pingClickBinding = pingBinding
	end

	row:SetAttribute("ping-receiver", true)
end

local function UpdateRowCarrierAnchor(row)
	local profile = db.profile
	local carrierPosition = profile.enemiesCarrierIconPosition
	row.carrierFrame:ClearAllPoints()
	if carrierPosition == profile.enemiesTargetCountPosition and row.targetCountFrame:IsShown() then
		if carrierPosition == "LEFT" then
			row.carrierFrame:SetPoint("RIGHT", row.targetCountFrame, "LEFT", -4, 0)
		else
			row.carrierFrame:SetPoint("LEFT", row.targetCountFrame, "RIGHT", 4, 0)
		end
	else
		local borderOffset = profile.enemiesBorderName ~= "None" and profile.enemiesBorderOffset or 0
		if carrierPosition == "LEFT" then
			row.carrierFrame:SetPoint("RIGHT", row, "LEFT", -(borderOffset + 4), 0)
		else
			row.carrierFrame:SetPoint("LEFT", row, "RIGHT", borderOffset + 4, 0)
		end
	end
end

local function SetRowCarrierIcon(row, icon, stacks, spellName, tooltipText)
	if not icon or not db.profile.enemiesShowCarrierIcon then
		row.carrierFrame.tooltipText = nil
		row.carrierFrame.stacks = 0
		row.carrierFrame.spellName = nil
		row.carrierStackText:ClearText()
		row.carrierStackText:Hide()
		row.carrierFrame:Hide()
		return
	end
	row.carrierFrame.tooltipText = tooltipText
	if type(icon) == "table" then
		row.carrierIcon:SetTexture(icon[1])
		row.carrierIcon:SetTexCoord(icon[2], icon[3], icon[4], icon[5])
	else
		row.carrierIcon:SetTexture(icon)
		row.carrierIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	end
	if stacks and stacks > 0 then
		row.carrierFrame.stacks = stacks
		row.carrierFrame.spellName = spellName
		row.carrierStackText:SetFormattedText("%d", stacks)
		row.carrierStackText:Show()
		local textWidth = row.carrierStackText:GetStringWidth()
		row.carrierFrame:SetWidth(row.carrierIcon:GetWidth() + 4 + (textWidth > 14 and textWidth or 14))
	else
		row.carrierFrame.stacks = 0
		row.carrierFrame.spellName = nil
		row.carrierStackText:ClearText()
		row.carrierStackText:Hide()
		local iconWidth = row.carrierIcon:GetWidth()
		row.carrierFrame:SetWidth(iconWidth)
	end
	UpdateRowCarrierAnchor(row)
	row.carrierFrame:Show()
	if mod.tooltip:GetOwner() == row.carrierFrame then
		CarrierFrame_OnEnter(row.carrierFrame)
	end
end

local function ApplyRowClassAndDeadStyle(row, classToken, isDead)
	local coords = CLASS_ICON_TCOORDS[classToken]
	if coords then
		local left, right, top, bottom = coords[1], coords[2], coords[3], coords[4]
		local trimX = (right - left) * 0.07
		local trimY = (bottom - top) * 0.07
		row.classIcon:SetTexCoord(left + trimX, right - trimX, top + trimY, bottom - trimY)
	end
	row.classIcon:SetDesaturated(isDead)

	local textColor = db.profile.enemiesColorText
	local nameText = row.nameText
	if isDead then
		row.healthBar:SetStatusBarColor(0.28, 0.30, 0.33)
		row.healthBar:SetValue(1, 0)
		row.powerBar:SetValue(0, 0)
		nameText:SetTextColor(0.55, 0.55, 0.55, 1)
		row.healthText:ClearText()
		if db.profile.enemiesShowHealthText then
			row.healthText:SetText("0%")
			row.healthText:SetAlpha(1)
			row.healthText:Show()
		else
			row.healthText:Hide()
		end
	else
		local color = GetClassColor(classToken)
		if color then
			row.healthBar:SetStatusBarColor(color.r, color.g, color.b)
		else
			row.healthBar:SetStatusBarColor(0.6, 0.6, 0.6)
		end
		nameText:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4])
		if db.profile.enemiesShowHealthText then
			row.healthText:Show()
		else
			row.healthText:ClearText()
			row.healthText:Hide()
		end
	end
end

local function UpdateTargetCountText(enemy)
	local row = enemy.row
	if not row then return end
	local count = enemy.raidTargetCount
	local isShowing = db.profile.enemiesShowTargetCount and not enemy.isDead and count > 0
	if isShowing then
		row.targetCountFrame.targetCount = count
		row.targetCountFrame.raidTargeters = enemy.raidTargeters
		row.targetCountFrame.testTargeters = nil
		row.targetCountText:SetFormattedText("%d", count)
		local textWidth = row.targetCountText:GetStringWidth()
		row.targetCountFrame:SetWidth(textWidth > 14 and textWidth or 14)
		row.targetCountFrame:Show()
		if mod.tooltip:GetOwner() == row.targetCountFrame then
			TargetCountFrame_OnEnter(row.targetCountFrame)
		end
	else
		row.targetCountFrame.targetCount = 0
		row.targetCountFrame.raidTargeters = nil
		row.targetCountFrame.testTargeters = nil
		row.targetCountText:ClearText()
		row.targetCountFrame:Hide()
	end
	if row.carrierFrame:IsShown() and db.profile.enemiesCarrierIconPosition == db.profile.enemiesTargetCountPosition then
		UpdateRowCarrierAnchor(row)
	end
end

local function SetRowUnseen(enemy)
	local row = enemy.row
	if not row then return end
	row:SetAlpha(OUT_OF_RANGE_ALPHA)
	if not enemy.isDead then
		row.healthBar:SetValue(1, 0)
		row.powerBar:SetValue(1, 0)
		row.healthText:ClearText()
		row.healthText:SetAlpha(0)
	end
end

local function UpdateEnemyCarrierIcon(enemy)
	local hasCarrier = not enemy.isDead and next(enemy.arenaUnits) ~= nil
	local icon = hasCarrier and (carrierIconByName[enemy.fullName] or defaultCarrierIcon) or nil
	local tooltipText = hasCarrier and (carrierTooltipByName[enemy.fullName] or defaultCarrierTooltip) or nil
	if icon ~= enemy.carrierIcon or tooltipText ~= enemy.carrierTooltip then
		enemy.carrierIcon = icon
		enemy.carrierTooltip = tooltipText
		if enemy.row then
			SetRowCarrierIcon(enemy.row, icon, carrierAssaultStacks, carrierAssaultSpellName, tooltipText)
		end
	end
end

local function SetEnemyDead(enemy, isDead)
	if isDead == enemy.isDead then
		return
	end
	enemy.isDead = isDead
	if isDead then
		staleDataSignalMap:SignalAfter(enemy.id, STALE_DATA_TIMEOUT_SECONDS)
	else
		staleDataSignalMap:CancelSignal(enemy.id)
	end
	UpdateEnemyCarrierIcon(enemy)
	local row = enemy.row
	if row then
		ApplyRowClassAndDeadStyle(row, enemy.classToken, isDead)
		UpdateTargetCountText(enemy)
	end
end

local function UpdateRowFromUnit(enemy, unit, interpolation)
	local row = enemy.row
	if not row then return end

	local isDead = UnitIsDeadOrGhost(unit)
	SetEnemyDead(enemy, isDead)

	local isVisible = GetVisibleDirectUnit(enemy) ~= nil
	row:SetAlpha(isVisible and 1 or OUT_OF_RANGE_ALPHA)

	if not isDead then
		if isVisible then
			staleDataSignalMap:CancelSignal(enemy.id)
		elseif not staleDataSignalMap:HasSignal(enemy.id) then
			staleDataSignalMap:SignalAfter(enemy.id, STALE_DATA_TIMEOUT_SECONDS)
		end

		local healthFraction = UnitHealthPercent(unit, true)
		row.healthBar:SetValue(healthFraction, interpolation)
		if db.profile.enemiesShowHealthText then
			local healthPercent = UnitHealthPercent(unit, true, ScaleTo100)
			row.healthText:SetFormattedText("%.0f%%", healthPercent)
			local healthAlpha = UnitHealthPercent(unit, true, healthTextAlphaCurve)
			row.healthText:SetAlpha(healthAlpha)
		end

		if db.profile.enemiesPowerHeight > 0 then
			local powerType, powerToken = UnitPowerType(unit)
			if powerType and powerType ~= enemy.powerType then
				enemy.powerType = powerType
				ApplyPowerBarColor(row, powerToken or powerType)
			end
			local powerFraction = UnitPowerPercent(unit, powerType, false)
			row.powerBar:SetValue(powerFraction, interpolation)
		end
	end
end

local function ApplyEnemiesLayout()
	local profile = db.profile
	local fontFlags
	if profile.enemiesMonochrome and profile.enemiesOutline ~= "NONE" then
		fontFlags = "MONOCHROME," .. profile.enemiesOutline
	elseif profile.enemiesMonochrome then
		fontFlags = "MONOCHROME"
	elseif profile.enemiesOutline ~= "NONE" then
		fontFlags = profile.enemiesOutline
	end
	if profile.enemiesSlugRendering then
		fontFlags = fontFlags and (fontFlags .. ",SLUG") or "SLUG"
	end
	local fontPath = LibSharedMedia:Fetch(FONT, profile.enemiesFont)
	local barTexture = LibSharedMedia:Fetch(STATUSBAR, profile.enemiesBarTexture)
	local hasBorder = profile.enemiesBorderName ~= "None"
	local hasBackground = profile.enemiesBackgroundName ~= "None"
	local inset = hasBorder and floor(profile.enemiesBorderSize / 4) or 0
	local backdropInfo = {
		bgFile = hasBackground and LibSharedMedia:Fetch(BACKGROUND, profile.enemiesBackgroundName) or nil,
		edgeFile = hasBorder and LibSharedMedia:Fetch(BORDER, profile.enemiesBorderName) or nil,
		edgeSize = hasBorder and profile.enemiesBorderSize or nil,
		insets = { left = inset, right = inset, top = inset, bottom = inset },
	}

	local width = profile.enemiesWidth
	local height = profile.enemiesHeight
	local powerHeight = profile.enemiesPowerHeight
	local spacing = profile.enemiesSpacing
	local isGrowUp = profile.enemiesGrowUp
	local showClassIcon = profile.enemiesShowClassIcon
	local showHealthText = profile.enemiesShowHealthText
	local carrierPosition = profile.enemiesCarrierIconPosition
	local targetCountPosition = profile.enemiesTargetCountPosition
	local borderOffset = hasBorder and profile.enemiesBorderOffset or 0
	local fontSize = profile.enemiesFontSize
	local textShadow = profile.enemiesColorTextShadow
	local textColor = profile.enemiesColorText
	local targetCountColor = profile.enemiesColorTargetCount
	local carrierIconSize = height - 4
	if carrierIconSize < 12 then
		carrierIconSize = 12
	end
	local healthTextFontSize = fontSize - 1
	if healthTextFontSize < 8 then
		healthTextFontSize = 8
	end

	isLayoutUpdatePending = InCombatLockdown()
	if isLayoutUpdatePending then
		mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	else
		mainFrame:StopMovingOrSizing()
		RefixEnemiesPosition()
		mainFrame:SetSize(width, height)
		if isActive or isTestMode then
			mainFrame:Show()
		end
	end

	if profile.enemiesLock then
		if not isLayoutUpdatePending then
			mainFrame:SetClampRectInsets(0, 0, 0, 0)
		end
		mainFrame:SetMovable(false)
		mover:Hide()
	else
		mover:ClearAllPoints()
		if isGrowUp then
			mover:SetPoint("TOPLEFT", mainFrame, "BOTTOMLEFT")
			mover:SetPoint("TOPRIGHT", mainFrame, "BOTTOMRIGHT")
			if not isLayoutUpdatePending then
				mainFrame:SetClampRectInsets(0, 0, 0, -15)
			end
		else
			mover:SetPoint("BOTTOMLEFT", mainFrame, "TOPLEFT")
			mover:SetPoint("BOTTOMRIGHT", mainFrame, "TOPRIGHT")
			if not isLayoutUpdatePending then
				mainFrame:SetClampRectInsets(0, 0, 15, 0)
			end
		end
		mainFrame:SetMovable(true)
		mover:Show()
	end

	for i = 1, MAX_ENEMIES do
		local row = rows[i]
		if not isLayoutUpdatePending then
			row:SetSize(width, height)
			row:ClearAllPoints()
			if i == 1 then
				if isGrowUp then
					row:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 0, 0)
				else
					row:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 0, 0)
				end
			else
				if isGrowUp then
					row:SetPoint("BOTTOMLEFT", rows[i - 1], "TOPLEFT", 0, spacing)
				else
					row:SetPoint("TOPLEFT", rows[i - 1], "BOTTOMLEFT", 0, -spacing)
				end
			end
		end

		local backdrop = row.backdrop
		backdrop:ClearAllPoints()
		if hasBorder then
			backdrop:SetPoint("TOPLEFT", row, "TOPLEFT", -borderOffset, borderOffset)
			backdrop:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", borderOffset, -borderOffset)
		else
			backdrop:SetAllPoints(row)
		end
		if hasBorder or hasBackground then
			backdrop:Show()
			backdrop:SetBackdrop(backdropInfo)
			if hasBackground then
				backdrop:SetBackdropColor(profile.enemiesBackgroundColor[1], profile.enemiesBackgroundColor[2], profile.enemiesBackgroundColor[3], profile.enemiesBackgroundColor[4])
			end
			if hasBorder then
				backdrop:SetBackdropBorderColor(profile.enemiesBorderColor[1], profile.enemiesBorderColor[2], profile.enemiesBorderColor[3], profile.enemiesBorderColor[4])
			end
		else
			backdrop:ClearBackdrop()
			backdrop:Hide()
		end

		local barLeftOffset = 0
		if showClassIcon then
			row.classIcon:SetSize(height, height)
			row.classIcon:ClearAllPoints()
			row.classIcon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
			row.classIcon:Show()
			barLeftOffset = height
		else
			row.classIcon:Hide()
		end

		row.healthBar:SetStatusBarTexture(barTexture)
		row.healthBar:ClearAllPoints()
		row.healthBar:SetPoint("TOPLEFT", row, "TOPLEFT", barLeftOffset, 0)
		row.healthBar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, powerHeight)

		if powerHeight > 0 then
			row.powerBar:SetStatusBarTexture(barTexture)
			row.powerBar:ClearAllPoints()
			row.powerBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", barLeftOffset, 0)
			row.powerBar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
			row.powerBar:SetHeight(powerHeight)
			row.powerBar:Show()
		else
			row.powerBar:Hide()
		end

		row.carrierIcon:SetSize(carrierIconSize, carrierIconSize)
		row.carrierIcon:ClearAllPoints()
		row.carrierStackText:ClearAllPoints()
		if carrierPosition == "LEFT" then
			row.carrierIcon:SetPoint("RIGHT", row.carrierFrame, "RIGHT", 0, 0)
			row.carrierStackText:SetPoint("RIGHT", row.carrierIcon, "LEFT", -4, 0)
			row.carrierStackText:SetJustifyH("RIGHT")
		else
			row.carrierIcon:SetPoint("LEFT", row.carrierFrame, "LEFT", 0, 0)
			row.carrierStackText:SetPoint("LEFT", row.carrierIcon, "RIGHT", 4, 0)
			row.carrierStackText:SetJustifyH("LEFT")
		end
		row.carrierFrame:SetHeight(height)

		row.carrierStackText:SetFont(fontPath, fontSize, fontFlags)
		row.carrierStackText:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4])
		row.carrierStackText:SetShadowColor(textShadow[1], textShadow[2], textShadow[3], textShadow[4])
		if row.carrierStackText:IsShown() then
			local textWidth = row.carrierStackText:GetStringWidth()
			row.carrierFrame:SetWidth(carrierIconSize + 4 + (textWidth > 14 and textWidth or 14))
		else
			row.carrierFrame:SetWidth(carrierIconSize)
		end

		row.nameText:SetFont(fontPath, fontSize, fontFlags)
		row.nameText:SetShadowColor(textShadow[1], textShadow[2], textShadow[3], textShadow[4])
		if showHealthText then
			row.nameText:SetPoint("RIGHT", row.healthText, "LEFT", -4, 0)
		else
			row.nameText:SetPoint("RIGHT", row.textOverlay, "RIGHT", -4, 0)
		end

		row.healthText:SetFont(fontPath, healthTextFontSize, fontFlags)
		row.healthText:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4])
		row.healthText:SetShadowColor(textShadow[1], textShadow[2], textShadow[3], textShadow[4])

		row.targetCountText:SetFont(fontPath, fontSize, fontFlags)
		row.targetCountText:SetTextColor(targetCountColor[1], targetCountColor[2], targetCountColor[3], targetCountColor[4])
		row.targetCountText:SetShadowColor(textShadow[1], textShadow[2], textShadow[3], textShadow[4])
		row.targetCountText:ClearAllPoints()
		row.targetCountFrame:SetHeight(height)
		row.targetCountFrame:ClearAllPoints()
		if targetCountPosition == "LEFT" then
			row.targetCountFrame:SetPoint("RIGHT", row, "LEFT", -(borderOffset + 4), 0)
			row.targetCountText:SetPoint("RIGHT", row.targetCountFrame, "RIGHT", 0, 0)
			row.targetCountText:SetJustifyH("RIGHT")
		else
			row.targetCountFrame:SetPoint("LEFT", row, "RIGHT", borderOffset + 4, 0)
			row.targetCountText:SetPoint("LEFT", row.targetCountFrame, "LEFT", 0, 0)
			row.targetCountText:SetJustifyH("LEFT")
		end
		if row.targetCountFrame:IsShown() then
			local textWidth = row.targetCountText:GetStringWidth()
			row.targetCountFrame:SetWidth(textWidth > 14 and textWidth or 14)
		end
		UpdateRowCarrierAnchor(row)
	end

	for i = 1, #enemyList do
		local enemy = enemyList[i]
		local row = enemy.row
		if row then
			if not isLayoutUpdatePending then
				SetRowClicks(row, enemy.fullName)
			end
			ApplyRowClassAndDeadStyle(row, enemy.classToken, enemy.isDead)
			ApplyPowerBarColor(row, enemy.powerType or DEFAULT_CLASS_POWER[enemy.classToken] or "MANA")
			SetRowCarrierIcon(row, enemy.carrierIcon, carrierAssaultStacks, carrierAssaultSpellName, enemy.carrierTooltip)
			UpdateTargetCountText(enemy)
			if scorePollIntervalSeconds and not enemy.isDead then
				local unit = GetVisibleDirectUnit(enemy)
				if unit then
					UpdateRowFromUnit(enemy, unit, 0)
				elseif not staleDataSignalMap:HasSignal(enemy.id) then
					SetRowUnseen(enemy)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Tracking
--

local PollRaidTargets
do
	local previousRaidTargetCounts = {}

	function PollRaidTargets()
		local enemyCount = #enemyList
		if enemyCount == 0 then
			return
		end
		for i = 1, enemyCount do
			local enemy = enemyList[i]
			previousRaidTargetCounts[i] = enemy.raidTargetCount
			enemy.raidTargetCount = 0
			enemy.raidTargetUnit = nil
		end

		for i = 1, currentMaxPlayers do
			local targetUnit = RAID_TARGET_UNITS[i]
			if UnitIsPlayer(targetUnit) then
				local enemy = GetEnemyForUnit(targetUnit)
				if enemy then
					enemy.raidTargetCount = enemy.raidTargetCount + 1
					enemy.raidTargeters[enemy.raidTargetCount] = RAID_UNITS[i]
					if not enemy.raidTargetUnit then
						enemy.raidTargetUnit = targetUnit
					end
				end
			end
		end

		for i = 1, enemyCount do
			local enemy = enemyList[i]
			if enemy.raidTargetCount ~= previousRaidTargetCounts[i] then
				UpdateTargetCountText(enemy)
			elseif enemy.row and mod.tooltip:GetOwner() == enemy.row.targetCountFrame then
				TargetCountFrame_OnEnter(enemy.row.targetCountFrame)
			end
			local targetUnit = enemy.raidTargetUnit
			if targetUnit and not GetVisibleDirectUnit(enemy) then
				local isDead = UnitIsDeadOrGhost(targetUnit)
				if isDead ~= enemy.isDead then
					SetEnemyDead(enemy, isDead)
					if not isDead then
						SetRowUnseen(enemy)
					end
				end
			end
		end
	end
end

raidTargetSignalMap = C_Timer.NewTimedSignalMap(function()
	PollRaidTargets()
	if scorePollIntervalSeconds then
		raidTargetSignalMap:SignalAfter(1, RAID_TARGET_POLL_INTERVAL_SECONDS)
	end
end)

local function OnDirectUnitEvent(_, _, unit)
	local enemy = enemyByDirectUnit[unit]
	if enemy then
		UpdateRowFromUnit(enemy, unit, 1)
	end
end

local function UnregisterDirectUnitEvents(unit)
	local eventFrame = unitEventFrameByUnit[unit]
	if eventFrame then
		eventFrame:UnregisterAllEvents()
		unitEventFrameByUnit[unit] = nil
		unusedUnitEventFrames[#unusedUnitEventFrames + 1] = eventFrame
	end
end

local function RemoveDirectUnit(unit)
	local enemy = enemyByDirectUnit[unit]
	if not enemy then
		return
	end
	enemyByDirectUnit[unit] = nil
	UnregisterDirectUnitEvents(unit)
	enemy.directUnits[unit] = nil
	local nextDirectUnit = GetVisibleDirectUnit(enemy)
	if nextDirectUnit then
		UpdateRowFromUnit(enemy, nextDirectUnit, 1)
	else
		if enemy.row then
			enemy.row:SetAlpha(OUT_OF_RANGE_ALPHA)
		end
		if not enemy.isDead and not staleDataSignalMap:HasSignal(enemy.id) then
			staleDataSignalMap:SignalAfter(enemy.id, STALE_DATA_TIMEOUT_SECONDS)
		end
	end
end

local function AddDirectUnit(unit)
	local oldEnemy = enemyByDirectUnit[unit]
	local enemy = UnitIsPlayer(unit) and GetEnemyForUnit(unit) or nil
	if oldEnemy and oldEnemy ~= enemy then
		RemoveDirectUnit(unit)
	end
	if not enemy then
		return nil
	end
	enemyByDirectUnit[unit] = enemy
	enemy.directUnits[unit] = true
	if not unitEventFrameByUnit[unit] then
		local unusedCount = #unusedUnitEventFrames
		local eventFrame = unusedUnitEventFrames[unusedCount]
		if eventFrame then
			unusedUnitEventFrames[unusedCount] = nil
		else
			eventFrame = CreateFrame("Frame")
			eventFrame:SetScript("OnEvent", OnDirectUnitEvent)
		end
		eventFrame:RegisterUnitEvent("UNIT_HEALTH", unit)
		eventFrame:RegisterUnitEvent("UNIT_POWER_UPDATE", unit)
		eventFrame:RegisterUnitEvent("UNIT_DISPLAYPOWER", unit)
		unitEventFrameByUnit[unit] = eventFrame
	end
	if UnitIsVisible(unit) then
		UpdateRowFromUnit(enemy, unit, 0)
	end
	return enemy
end

local function ClearArenaCarrier(unit)
	local oldEnemy = arenaCarrierByUnit[unit]
	if not oldEnemy then
		return
	end
	arenaCarrierByUnit[unit] = nil
	oldEnemy.arenaUnits[unit] = nil
	UpdateEnemyCarrierIcon(oldEnemy)
end

local function UpdateArenaUnit(unit, updateReason)
	if updateReason == "cleared" then
		ClearArenaCarrier(unit)
		RemoveDirectUnit(unit)
		return
	end
	local enemy = GetEnemyForUnit(unit)
	if arenaCarrierByUnit[unit] and arenaCarrierByUnit[unit] ~= enemy then
		ClearArenaCarrier(unit)
	end
	if enemy then
		if enemy.isDead and not enemy.arenaUnits[unit] and not UnitIsDeadOrGhost(unit) then
			SetEnemyDead(enemy, false)
			SetRowUnseen(enemy)
		end
		arenaCarrierByUnit[unit] = enemy
		enemy.arenaUnits[unit] = true
		UpdateEnemyCarrierIcon(enemy)
		if updateReason == "unseen" or not UnitIsVisible(unit) then
			RemoveDirectUnit(unit)
		else
			AddDirectUnit(unit)
		end
	else
		RemoveDirectUnit(unit)
	end
end

local function ResetAndHideRow(row)
	row.classToken = nil
	row.className = nil
	row.talentSpec = nil
	ClearRowClicks(row)
	row.targetBorder:Hide()
	row.nameText:ClearText()
	row.healthText:ClearText()
	row.healthText:SetAlpha(0)
	SetRowCarrierIcon(row, nil)
	row.targetCountFrame.targetCount = 0
	row.targetCountFrame.raidTargeters = nil
	row.targetCountFrame.testTargeters = nil
	row.targetCountText:ClearText()
	row.targetCountFrame:Hide()
	row:Hide()
end

local function BindEnemyRows()
	isEnemyRosterUpdatePending = false
	for i = 1, MAX_ENEMIES do
		local row = rows[i]
		local enemy = enemyList[i]
		if enemy then
			local previousRow = enemy.row
			enemy.row = row
			SetRowClicks(row, enemy.fullName)
			row.nameText:SetText(enemy.fullName)
			row.classToken = enemy.classToken
			row.className = enemy.className
			row.talentSpec = enemy.talentSpec
			row.targetBorder:SetShown(enemy.isTarget)
			ApplyRowClassAndDeadStyle(row, enemy.classToken, enemy.isDead)
			ApplyPowerBarColor(row, enemy.powerType or DEFAULT_CLASS_POWER[enemy.classToken] or "MANA")
			SetRowCarrierIcon(row, enemy.carrierIcon, carrierAssaultStacks, carrierAssaultSpellName, enemy.carrierTooltip)
			UpdateTargetCountText(enemy)

			local directUnit = GetVisibleDirectUnit(enemy)
			if directUnit then
				UpdateRowFromUnit(enemy, directUnit, 0)
			elseif enemy.isDead then
				SetRowUnseen(enemy)
			elseif previousRow ~= row or not staleDataSignalMap:HasSignal(enemy.id) then
				staleDataSignalMap:CancelSignal(enemy.id)
				SetRowUnseen(enemy)
			end
			row:Show()
		else
			ResetAndHideRow(row)
		end
	end
end

scoreSignalMap = C_Timer.NewTimedSignalMap(function()
	if not PVPMatchScoreboard:IsShown() then
		RequestBattlefieldScoreData()
	end
	if scorePollIntervalSeconds then
		scoreSignalMap:SignalAfter(1, scorePollIntervalSeconds)
	end
end)

local function SetScorePollInterval(interval)
	if scorePollIntervalSeconds == interval then
		return
	end
	scorePollIntervalSeconds = interval
	scoreSignalMap:SignalAfter(1, interval)
end

local function RefreshEnemyRosterFromScoreboard()
	if scoreboardFilterFactionID ~= -1 and scoreboardFilterFactionID ~= enemyFactionID then
		if PVPMatchScoreboard:IsShown() then
			return false
		end
		scoreboardFilterFactionID = -1
		SetBattlefieldScoreFaction(-1)
	end
	local scoreCount = GetNumBattlefieldScores()
	if scoreCount == 0 then
		return false
	end

	local updatedEnemyList = {}
	local updatedEnemyByID = {}
	local updatedEnemyByName = {}
	for i = 1, scoreCount do
		local info = GetScoreInfo(i)
		if info and info.faction == enemyFactionID and info.name ~= "" then
			local fullName = isForever and info.name or Ambiguate(info.name, "none")
			local enemy = enemyByName[fullName]
			if not enemy then
				nextEnemyID = nextEnemyID + 1
				enemy = {
					id = nextEnemyID,
					fullName = fullName,
					classToken = info.classToken,
					className = info.className,
					talentSpec = isRetail and info.talentSpec or nil,
					isDead = false,
					isTarget = false,
					powerType = nil,
					carrierIcon = nil,
					carrierTooltip = nil,
					raidTargetCount = 0,
					raidTargeters = {},
					directUnits = {},
					raidTargetUnit = nil,
					arenaUnits = {},
					row = nil,
				}
			elseif isRetail then
				enemy.talentSpec = info.talentSpec
				if enemy.row then
					enemy.row.talentSpec = info.talentSpec
				end
			end
			updatedEnemyList[#updatedEnemyList + 1] = enemy
			updatedEnemyByID[enemy.id] = enemy
			updatedEnemyByName[fullName] = enemy
		end
	end

	if #updatedEnemyList == 0 then
		return false
	end

	sort(updatedEnemyList, SortEnemies)

	local isEnemyRosterChanged = #updatedEnemyList ~= #enemyList
	if not isEnemyRosterChanged then
		for i = 1, #updatedEnemyList do
			if updatedEnemyList[i] ~= enemyList[i] then
				isEnemyRosterChanged = true
				break
			end
		end
	end

	if isEnemyRosterChanged then
		-- Cancel stale data signals and drop references for enemies no longer on the scoreboard
		for fullName, oldEnemy in next, enemyByName do
			if not updatedEnemyByName[fullName] then
				staleDataSignalMap:CancelSignal(oldEnemy.id)
				for directUnit in next, oldEnemy.directUnits do
					enemyByDirectUnit[directUnit] = nil
					UnregisterDirectUnitEvents(directUnit)
				end
				for arenaUnit in next, oldEnemy.arenaUnits do
					arenaCarrierByUnit[arenaUnit] = nil
				end
				if targetedEnemy == oldEnemy then
					targetedEnemy = nil
				end
				if oldEnemy.row then
					oldEnemy.row.targetBorder:Hide()
					oldEnemy.row = nil
				end
			end
		end

		enemyList = updatedEnemyList
		enemyByID = updatedEnemyByID
		enemyByName = updatedEnemyByName

		if InCombatLockdown() then
			isEnemyRosterUpdatePending = true
			mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		else
			BindEnemyRows()
		end
	end

	if #enemyList >= currentMaxPlayers then
		SetScorePollInterval(SCORE_SLOW_POLL_INTERVAL_SECONDS)
	else
		SetScorePollInterval(SCORE_FAST_POLL_INTERVAL_SECONDS)
	end
	return isEnemyRosterChanged
end

staleDataSignalMap = C_Timer.NewTimedSignalMap(function(enemyID)
	local enemy = enemyByID[enemyID]
	if not enemy then
		return
	end
	if enemy.isDead then
		local directUnit = GetVisibleDirectUnit(enemy)
		if directUnit then
			if UnitIsDeadOrGhost(directUnit) then
				staleDataSignalMap:SignalAfter(enemyID, STALE_DATA_TIMEOUT_SECONDS)
			else
				SetEnemyDead(enemy, false)
				UpdateRowFromUnit(enemy, directUnit, 0)
			end
			return
		end
		local raidTargetUnit = enemy.raidTargetUnit
		if raidTargetUnit and UnitIsPlayer(raidTargetUnit) and GetEnemyForUnit(raidTargetUnit) == enemy and UnitIsDeadOrGhost(raidTargetUnit) then
			staleDataSignalMap:SignalAfter(enemyID, STALE_DATA_TIMEOUT_SECONDS)
			return
		end
		SetEnemyDead(enemy, false)
		SetRowUnseen(enemy)
	elseif not GetVisibleDirectUnit(enemy) then
		SetRowUnseen(enemy)
	end
end)

hooksecurefunc("SetBattlefieldScoreFaction", function(factionID)
	scoreboardFilterFactionID = factionID or -1
end)

--------------------------------------------------------------------------------
-- Events
--

local function UpdateTargetUnit()
	local newTarget = AddDirectUnit("target")
	if newTarget ~= targetedEnemy then
		if targetedEnemy then
			targetedEnemy.isTarget = false
			if targetedEnemy.row then
				targetedEnemy.row.targetBorder:Hide()
			end
		end
		targetedEnemy = newTarget
		if targetedEnemy then
			targetedEnemy.isTarget = true
			if targetedEnemy.row then
				targetedEnemy.row.targetBorder:Show()
			end
		end
	end
end

local function RefreshAllEnemyUnits()
	local namePlates = GetNamePlates()
	for i = 1, #namePlates do
		local plate = namePlates[i]
		if plate.namePlateUnitToken then
			AddDirectUnit(plate.namePlateUnitToken)
		end
	end
	UpdateTargetUnit()
	AddDirectUnit("focus")
	if defaultCarrierIcon then
		for unit in next, ARENA_UNITS do
			UpdateArenaUnit(unit)
		end
	end
	PollRaidTargets()
end

PVPMatchScoreboard:HookScript("OnHide", function()
	if scorePollIntervalSeconds and scoreboardFilterFactionID ~= -1 and scoreboardFilterFactionID ~= enemyFactionID and GetActiveMatchState() < 4 then
		if RefreshEnemyRosterFromScoreboard() then
			RefreshAllEnemyUnits()
		end
	end
end)

local function HideEnemiesFrame()
	isHidePending = false
	isLayoutUpdatePending = false
	isEnemyRosterUpdatePending = false
	for i = 1, MAX_ENEMIES do
		local row = rows[i]
		ResetAndHideRow(row)
	end
	mainFrame:Hide()
end

local function StopTestMode()
	if not isTestMode then
		return
	end
	isTestMode = false
	if not isActive then
		mover:Hide()
		if InCombatLockdown() then
			isHidePending = true
			mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		else
			HideEnemiesFrame()
		end
	end
end

local function StopLiveUpdates()
	scorePollIntervalSeconds = nil
	scoreSignalMap:CancelAllSignals()
	raidTargetSignalMap:CancelAllSignals()
	staleDataSignalMap:CancelAllSignals()
	mainFrame:UnregisterEvent("UPDATE_BATTLEFIELD_SCORE")
	mainFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
	mainFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
	mainFrame:UnregisterEvent("PLAYER_TARGET_CHANGED")
	mainFrame:UnregisterEvent("PLAYER_FOCUS_CHANGED")
	mainFrame:UnregisterEvent("ARENA_OPPONENT_UPDATE")
	mainFrame:UnregisterEvent("PVP_MATCH_COMPLETE")
	for unit in next, unitEventFrameByUnit do
		UnregisterDirectUnitEvents(unit)
	end
	arenaNameEventFrame:UnregisterAllEvents()
end

local function StopEnemiesTracking()
	isActive = false
	StopLiveUpdates()

	nextEnemyID = 0
	enemyList = {}
	enemyByID = {}
	enemyByName = {}
	enemyByDirectUnit = {}
	arenaCarrierByUnit = {}
	targetedEnemy = nil
	isLayoutUpdatePending = false
	isEnemyRosterUpdatePending = false
	mover:Hide()
	if InCombatLockdown() then
		isHidePending = true
		mainFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	else
		mainFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
		HideEnemiesFrame()
	end
end

local function StartEnemiesTracking()
	enemyFactionID = mod.GetPlayerFaction() == "Horde" and 1 or 0 -- Enum.PvPFaction.Horde = 0, Alliance = 1
	isActive = true
	isHidePending = false
	mainFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")

	ApplyEnemiesLayout()
	mainFrame:RegisterEvent("UPDATE_BATTLEFIELD_SCORE")
	mainFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
	mainFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
	mainFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
	mainFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
	mainFrame:RegisterEvent("PVP_MATCH_COMPLETE")
	if defaultCarrierIcon then
		mainFrame:RegisterEvent("ARENA_OPPONENT_UPDATE")
		arenaNameEventFrame:RegisterUnitEvent("UNIT_NAME_UPDATE", "arena1", "arena2", "arena3", "arena4")
	end

	SetScorePollInterval(SCORE_FAST_POLL_INTERVAL_SECONDS)
	RequestBattlefieldScoreData()
	RefreshEnemyRosterFromScoreboard()
	RefreshAllEnemyUnits()
	raidTargetSignalMap:SignalAfter(1, RAID_TARGET_POLL_INTERVAL_SECONDS)
end

local UpdateTestEnemies

mainFrame:SetScript("OnEvent", function(_, event, unit, updateReason)
	if event == "UPDATE_BATTLEFIELD_SCORE" then
		if RefreshEnemyRosterFromScoreboard() then
			RefreshAllEnemyUnits()
		end
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		AddDirectUnit(unit)
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		RemoveDirectUnit(unit)
	elseif event == "PLAYER_TARGET_CHANGED" then
		UpdateTargetUnit()
	elseif event == "PLAYER_FOCUS_CHANGED" then
		AddDirectUnit("focus")
	elseif event == "ARENA_OPPONENT_UPDATE" then
		if ARENA_UNITS[unit] then
			UpdateArenaUnit(unit, updateReason)
		end
	elseif event == "PVP_MATCH_COMPLETE" then
		StopLiveUpdates()
	elseif event == "PLAYER_REGEN_ENABLED" then
		mainFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
		if isHidePending then
			HideEnemiesFrame()
			return
		end
		if isLayoutUpdatePending then
			ApplyEnemiesLayout()
			if isTestMode then
				UpdateTestEnemies()
			end
		end
		if isEnemyRosterUpdatePending then
			BindEnemyRows()
		end
	end
end)

arenaNameEventFrame:SetScript("OnEvent", function(_, _, unit)
	UpdateArenaUnit(unit)
end)

--------------------------------------------------------------------------------
-- Hooks Called by Core, Modules & Options
--

function frame.EnterEnemiesZone()
	StopTestMode()
	local _, instanceType, _, _, maxPlayers = GetInstanceInfo()
	if instanceType ~= "pvp" or maxPlayers == 0 or maxPlayers > MAX_ENEMIES then
		currentMaxPlayers = 0
		return
	end
	currentMaxPlayers = maxPlayers
	if db.profile.enemiesEnabled then
		StartEnemiesTracking()
	end
end

function frame.ExitEnemiesZone()
	currentMaxPlayers = 0
	defaultCarrierIcon = nil
	defaultCarrierTooltip = nil
	carrierAssaultStacks = 0
	carrierAssaultSpellName = nil
	carrierIconByName = {}
	carrierTooltipByName = {}
	if isActive then
		StopEnemiesTracking()
	else
		StopTestMode()
	end
end

function mod.SetCurrentAssaultCount(count, spellName)
	if count == carrierAssaultStacks and spellName == carrierAssaultSpellName then
		return
	end
	carrierAssaultStacks = count
	carrierAssaultSpellName = spellName
	if isActive then
		for i = 1, #enemyList do
			local enemy = enemyList[i]
			if enemy.row and enemy.carrierIcon then
				SetRowCarrierIcon(enemy.row, enemy.carrierIcon, count, spellName, enemy.carrierTooltip)
			end
		end
	end
end

function mod.SetDefaultCarrierIcon(icon, tooltipText)
	defaultCarrierIcon = icon
	defaultCarrierTooltip = tooltipText
	if isActive and icon then
		mainFrame:RegisterEvent("ARENA_OPPONENT_UPDATE")
		arenaNameEventFrame:RegisterUnitEvent("UNIT_NAME_UPDATE", "arena1", "arena2", "arena3", "arena4")
		for unit in next, ARENA_UNITS do
			UpdateArenaUnit(unit)
		end
	end
end

function mod.SetCarrierIcon(fullName, icon, tooltipText)
	if carrierIconByName[fullName] == icon and carrierTooltipByName[fullName] == tooltipText then
		return
	end
	carrierIconByName[fullName] = icon
	carrierTooltipByName[fullName] = tooltipText
	if isActive then
		local enemy = enemyByName[fullName]
		if enemy then
			UpdateEnemyCarrierIcon(enemy)
		end
	end
end

local TEST_ENEMIES = {
	{ name = "Malfurion", classToken = "DRUID", className = LOCALIZED_CLASS_NAMES_MALE.DRUID, talentSpec = isRetail and GetSpecializationNameForSpecID(105) or nil, health = 1.0, power = 1.0, isDead = false, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
	{ name = "Sylvanas", classToken = "HUNTER", className = LOCALIZED_CLASS_NAMES_MALE.HUNTER, talentSpec = isRetail and GetSpecializationNameForSpecID(254) or nil, health = 0.88, power = 0.72, isDead = false, isTarget = false, targetCount = 1, targeters = { { "Khadgar", "MAGE" } }, isUnseen = false, carrierIcon = nil },
	{ name = "Jaina", classToken = "MAGE", className = LOCALIZED_CLASS_NAMES_MALE.MAGE, talentSpec = isRetail and GetSpecializationNameForSpecID(64) or nil, health = 1.0, power = 0.0, isDead = true, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
	{ name = "Uther", classToken = "PALADIN", className = LOCALIZED_CLASS_NAMES_MALE.PALADIN, talentSpec = isRetail and GetSpecializationNameForSpecID(70) or nil, health = 1.0, power = 0.9, isDead = false, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
	{ name = "Anduin", classToken = "PRIEST", className = LOCALIZED_CLASS_NAMES_MALE.PRIEST, talentSpec = isRetail and GetSpecializationNameForSpecID(256) or nil, health = 0.92, power = 0.65, isDead = false, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
	{ name = "Valeera", classToken = "ROGUE", className = LOCALIZED_CLASS_NAMES_MALE.ROGUE, talentSpec = isRetail and GetSpecializationNameForSpecID(259) or nil, health = 0.64, power = 0.80, isDead = false, isTarget = true, targetCount = 3, targeters = { { "Bolvar", "PALADIN" }, { "Tyrande", "PRIEST" }, { "Rexxar", "HUNTER" } }, isUnseen = false, carrierIcon = nil },
	{ name = "Thrall", classToken = "SHAMAN", className = LOCALIZED_CLASS_NAMES_MALE.SHAMAN, talentSpec = isRetail and GetSpecializationNameForSpecID(262) or nil, health = 0.76, power = 0.50, isDead = false, isTarget = false, targetCount = 2, targeters = { { "Baine", "WARRIOR" }, { "Cenarius", "DRUID" } }, isUnseen = false, carrierIcon = 132486, carrierTooltip = L.enemiesFlagCarrierTooltip, carrierStacks = isRetail and 4 or nil, carrierSpellName = isRetail and C_Spell.GetSpellName(46392) or nil },
	{ name = "Gul'dan", classToken = "WARLOCK", className = LOCALIZED_CLASS_NAMES_MALE.WARLOCK, talentSpec = isRetail and GetSpecializationNameForSpecID(265) or nil, health = 1.0, power = 1.0, isDead = false, isTarget = false, targetCount = 0, isUnseen = true, carrierIcon = nil },
	{ name = "Garrosh", classToken = "WARRIOR", className = LOCALIZED_CLASS_NAMES_MALE.WARRIOR, talentSpec = isRetail and GetSpecializationNameForSpecID(71) or nil, health = 1.0, power = 0.45, isDead = false, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
	{ name = "Varian", classToken = "WARRIOR", className = LOCALIZED_CLASS_NAMES_MALE.WARRIOR, talentSpec = isRetail and GetSpecializationNameForSpecID(72) or nil, health = 0.42, power = 0.25, isDead = false, isTarget = false, targetCount = 0, isUnseen = false, carrierIcon = nil },
}

function UpdateTestEnemies()
	for i = 1, MAX_ENEMIES do
		local row = rows[i]
		local testEnemy = TEST_ENEMIES[i]
		if testEnemy then
			row.classToken = testEnemy.classToken
			row.className = testEnemy.className
			row.talentSpec = testEnemy.talentSpec
			ClearRowClicks(row)

			row.nameText:SetText(testEnemy.name)
			ApplyRowClassAndDeadStyle(row, testEnemy.classToken, testEnemy.isDead)
			ApplyPowerBarColor(row, DEFAULT_CLASS_POWER[testEnemy.classToken] or "MANA")
			row.healthBar:SetValue(testEnemy.health, 0)
			row.powerBar:SetValue(testEnemy.power, 0)

			if not testEnemy.isDead and db.profile.enemiesShowHealthText then
				if testEnemy.health < 0.995 then
					row.healthText:SetFormattedText("%.0f%%", testEnemy.health * 100)
					row.healthText:SetAlpha(1)
				else
					row.healthText:ClearText()
					row.healthText:SetAlpha(0)
				end
			end

			row.targetBorder:SetShown(testEnemy.isTarget)

			local isShowingCount = db.profile.enemiesShowTargetCount and not testEnemy.isDead and testEnemy.targetCount > 0
			if isShowingCount then
				row.targetCountFrame.targetCount = testEnemy.targetCount
				row.targetCountFrame.raidTargeters = nil
				row.targetCountFrame.testTargeters = testEnemy.targeters
				row.targetCountText:SetFormattedText("%d", testEnemy.targetCount)
				local textWidth = row.targetCountText:GetStringWidth()
				row.targetCountFrame:SetWidth(textWidth > 14 and textWidth or 14)
				row.targetCountFrame:Show()
			else
				row.targetCountFrame.targetCount = 0
				row.targetCountFrame.raidTargeters = nil
				row.targetCountFrame.testTargeters = nil
				row.targetCountText:ClearText()
				row.targetCountFrame:Hide()
			end

			SetRowCarrierIcon(row, testEnemy.carrierIcon, testEnemy.carrierStacks, testEnemy.carrierSpellName, testEnemy.carrierTooltip)
			row:SetAlpha(testEnemy.isUnseen and OUT_OF_RANGE_ALPHA or 1)
			row:Show()
		else
			ResetAndHideRow(row)
		end
	end
end

function frame.TestEnemies()
	if not db.profile.enemiesEnabled or isActive or InCombatLockdown() then
		return
	end
	isTestMode = true
	ApplyEnemiesLayout()
	UpdateTestEnemies()
end
frame.StopTestEnemies = StopTestMode

function frame.UpdateEnemiesProfile()
	if db.profile.enemiesEnabled then
		if currentMaxPlayers > 0 and not isActive then
			StartEnemiesTracking()
		elseif isActive or isTestMode then
			ApplyEnemiesLayout()
			if isTestMode and not InCombatLockdown() then
				UpdateTestEnemies()
			end
		elseif frame.IsTesting() then
			frame.TestEnemies()
		end
	elseif isActive then
		StopEnemiesTracking()
	elseif isTestMode then
		StopTestMode()
	end
end
