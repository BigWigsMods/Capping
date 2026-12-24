
--------------------------------------------------------------------------------
-- Locals
--

local addonName, mod = ...
local frame = CreateFrame("Frame", "CappingFrame", UIParent)
local tooltip = CreateFrame("GameTooltip", "CappingTooltip", UIParent, "GameTooltipTemplate")
mod.tooltip = tooltip
local HideBarTooltip
local L = mod.L
mod.isRetail = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
frame.isRetail = mod.isRetail
mod.isForever = WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
mod.isVanilla = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC
mod.isTBC = WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC
mod.isWrath = WOW_PROJECT_ID == WOW_PROJECT_WRATH_CLASSIC
mod.isCata = WOW_PROJECT_ID == WOW_PROJECT_CATACLYSM_CLASSIC
mod.isMists = WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC
mod.isClassic = not mod.isRetail and not mod.isForever
mod.flavor = mod.isRetail and "retail" or mod.isForever and "forever" or mod.isVanilla and "vanilla" or mod.isTBC and "tbc" or mod.isWrath and "wrath" or mod.isCata and "cata" or mod.isMists and "mists" or "classic"
--mod.isRetail = GetGameType() == "standard" -- XXX 12.1.7

local format, type = string.format, type
local db, core
local zoneIds = {}

local activeBars = { }
frame.bars = activeBars

local candy = LibStub("LibCandyBar-3.0")
local LibSharedMedia = LibStub("LibSharedMedia-3.0")
local FONT = LibSharedMedia.MediaType and LibSharedMedia.MediaType.FONT or "font"
local STATUSBAR = LibSharedMedia.MediaType and LibSharedMedia.MediaType.STATUSBAR or "statusbar"
local BORDER = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BORDER or "border"
local BACKGROUND = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BACKGROUND or "background"
LibSharedMedia:Register(FONT, "Noto Sans Medium", "Interface\\AddOns\\Capping\\Media\\NotoSans-Medium.otf", 130) -- 130 = latin + cyrillic
local defaultFont
do
	local loc = GetLocale()
	local isWest = loc ~= "koKR" and loc ~= "zhCN" and loc ~= "zhTW"
	defaultFont = isWest and "Noto Sans Medium" or LibSharedMedia:GetDefault(FONT)
end
local minBarWidth, minBarHeight, maxBarWidth, maxBarHeight = 120, 10, 550, 100
frame.minBarWidth = minBarWidth
frame.maxBarWidth = maxBarWidth
frame.minBarHeight = minBarHeight
frame.maxBarHeight = maxBarHeight

local function GetIconTexCoord(width, height, baseTexCoord)
	local zoom = baseTexCoord and 1 or (1 - db.profile.iconZoom) -- Don't zoom POI/atlas icons since they don't have spell icon borders
	local zoomedOffset = 1 - ((1 - zoom) / 2)
	local offsetX, offsetY = zoomedOffset, zoomedOffset

	if db.profile.iconKeepAspectRatio then
		if width > height then
			offsetY = 1 - (1 - (height / width) * zoom) / 2
		elseif height > width then
			offsetX = 1 - (1 - (width / height) * zoom) / 2
		end
	end

	local u1, u2, v1, v2 = 1 - offsetX, offsetX, 1 - offsetY, offsetY
	if baseTexCoord then
		local left, right, top, bottom = baseTexCoord[1], baseTexCoord[2], baseTexCoord[3], baseTexCoord[4]
		local du = right - left
		local dv = bottom - top
		return left + du * u1, left + du * u2, top + dv * v1, top + dv * v2
	end
	return u1, u2, v1, v2
end

--------------------------------------------------------------------------------
-- Profile
--

local defaults = {
	profile = {
		lock = false,
		position = {"CENTER", "CENTER", 0, 0, "UIParent"},
		copyCustomAnchorWidth = false,
		fontSize = 10,
		barTexture = "Blizzard Raid Bar",
		outline = "NONE",
		monochrome = false,
		slugRendering = false,
		font = defaultFont,
		width = 200,
		height = 20,
		barHeightOffset = 0,
		icon = true,
		detachedIcon = false,
		iconOffset = 2,
		iconWidthOffset = 0,
		iconZoom = 0.14,
		iconKeepAspectRatio = true,
		text = true,
		textOffsetX = 0,
		textOffsetY = 0,
		timeText = true,
		timeOffsetX = 0,
		timeOffsetY = 0,
		timeDecimals = 10,
		fill = false,
		growUp = false,
		spacing = 0,
		alignText = "LEFT",
		alignTime = "RIGHT",
		alignIcon = "LEFT",
		borderName = "None",
		borderColor = {0, 0, 0, 1},
		borderOffset = 0,
		borderSize = 1,
		backgroundName = "Solid",
		backgroundColor = {0, 0, 0, 0.75},
		colorText = {1, 1, 1, 1},
		colorTextShadow = {0, 0, 0, 1},
		colorAlliance = {0, 0, 1, 1},
		colorHorde = {1, 0, 0, 1},
		colorQueue = {0.6, 0.6, 0.6, 1},
		colorOther = {1, 1, 0, 1},
		queueBars = true,
		useMasterForQueue = true,
		barOnShift = "SAY",
		barOnControl = "INSTANCE_CHAT",
		barOnAlt = "NONE",
		autoTurnIn = true,
		autoRelease = false,
		graveyardTimer = true,
		flagCarriers = true,
		targetFriendlyCarrierKeybind = "",
		targetEnemyCarrierKeybind = "",
		enemiesEnabled = true,
		enemiesLock = false,
		enemiesPosition = {"RIGHT", "RIGHT", -350, 175},
		enemiesWidth = 175,
		enemiesHeight = 24,
		enemiesPowerHeight = 3,
		enemiesSpacing = 2,
		enemiesGrowUp = false,
		enemiesBarTexture = "Blizzard Raid Bar",
		enemiesBorderName = "None",
		enemiesBorderColor = {0, 0, 0, 1},
		enemiesBorderSize = 1,
		enemiesBorderOffset = 0,
		enemiesBackgroundName = "Solid",
		enemiesBackgroundColor = {0, 0, 0, 0.75},
		enemiesFont = defaultFont,
		enemiesFontSize = 12,
		enemiesOutline = "NONE",
		enemiesMonochrome = false,
		enemiesSlugRendering = false,
		enemiesColorText = {1, 1, 1, 1},
		enemiesColorTextShadow = {0, 0, 0, 1},
		enemiesColorTargetCount = {1, 1, 1, 1},
		enemiesShowClassIcon = true,
		enemiesShowHealthText = true,
		enemiesShowTargetCount = true,
		enemiesTargetCountPosition = "RIGHT",
		enemiesShowCarrierIcon = true,
		enemiesCarrierIconPosition = "LEFT",
		enemiesFocusClick = "RIGHT",
		enemiesPingClick = "MIDDLE",
		timeElapsed = true,
		timeElapsedFont = defaultFont,
		timeElapsedFontSize = 12,
		timeElapsedOutline = "NONE",
		timeElapsedMonochrome = false,
		timeElapsedSlugRendering = false,
		timeElapsedColorText = {1, 1, 1, 1},
		timeElapsedColorTextShadow = {0, 0, 0, 1},
		timeElapsedOffsetX = 0,
		timeElapsedOffsetY = -4,
	},
}
frame.defaultProfile = defaults.profile

local barFont, barFontFlags, barTexture = nil, nil, nil
local RefixPosition, UpdateMover, UpdateProfile, NotifyOptions, ApplyBarLayout, UpdateAutoReleaseState, UpdateTimeElapsedState, UpdateGraveyardTimerState, UpdateFlagCarriersState
do
	local bitband, pcall = bit.band, pcall
	local defaultProfile = defaults.profile
	local activeAnchorFrame = nil
	local hookedAnchorFrames = {}
	local backdropTbl

	local validFramePoints = {
		["TOPLEFT"] = true, ["TOPRIGHT"] = true, ["BOTTOMLEFT"] = true, ["BOTTOMRIGHT"] = true,
		["TOP"] = true, ["BOTTOM"] = true, ["LEFT"] = true, ["RIGHT"] = true, ["CENTER"] = true,
	}
	local function IsValidFramePoint(point)
		return validFramePoints[point]
	end
	frame.IsValidFramePoint = IsValidFramePoint

	local function IsValidFrame(frameName)
		if type(frameName) ~= "string" then return false end
		local targetFrame = _G[frameName]
		if targetFrame == frame or targetFrame == tooltip then return false end
		if type(targetFrame) ~= "table" or type(targetFrame.IsObjectType) ~= "function" or type(targetFrame.IsForbidden) ~= "function" or type(targetFrame.GetWidth) ~= "function" then
			return false
		else
			local success, isForbidden = pcall(targetFrame.IsForbidden, targetFrame)
			if not success or isForbidden then return false end

			local isFrameSuccess, isFrame = pcall(targetFrame.IsObjectType, targetFrame, "Frame")
			if not isFrameSuccess or not isFrame then return false end

			local hasWidthResult, width = pcall(targetFrame.GetWidth, targetFrame)
			if not hasWidthResult or type(width) ~= "number" then return false end
		end

		-- Frames with forbidden aspects, Enum.ForbiddenAspect.UntrustedLayoutScriptExecution = 8
		if type(targetFrame.GetInheritableForbiddenAspects) == "function" then
			local success, value = pcall(targetFrame.GetInheritableForbiddenAspects, targetFrame, 1)
			if not success or bitband(value, 8) == 8 then return false end
		end

		return true
	end
	frame.IsValidFrame = IsValidFrame

	local IsValidMedia
	do
		local IsKnownFile = C_UIFileAsset and C_UIFileAsset.IsKnownFile
		function IsValidMedia(mediaType, mediaName)
			local mediaPath = LibSharedMedia:IsValid(mediaType, mediaName) and LibSharedMedia:Fetch(mediaType, mediaName)
			if type(mediaPath) ~= "string" then
				return false
			elseif IsKnownFile then
				local result = IsKnownFile(mediaPath)
				return result
			end
			return true
		end
	end

	local function CopyTable(settingsTable)
		local copy = {}
		for key, value in next, settingsTable do
			if type(value) == "table" then
				copy[key] = CopyTable(value)
			else
				copy[key] = value
			end
		end
		return copy
	end

	local function ValidateColor(current, default, alphaLimit)
		for i = 1, 3 do
			local n = current[i]
			if type(n) ~= "number" or n < 0 or n > 1 then
				current[1] = default[1] -- If 1 entry is bad, reset the whole table
				current[2] = default[2]
				current[3] = default[3]
				current[4] = default[4]
				return
			end
		end
		if alphaLimit then
			if type(current[4]) ~= "number" or current[4] < alphaLimit or current[4] > 1 then
				current[4] = default[4]
			end
		elseif current[4] then
			current[4] = nil
		end
	end

	function NotifyOptions()
		local acr = LibStub("AceConfigRegistry-3.0", true)
		if acr then
			acr:NotifyChange("Capping")
		end
	end
	mod.NotifyOptions = NotifyOptions

	local function OnAnchorSizeChanged(self, width)
		if self == activeAnchorFrame then
			width = math.min(maxBarWidth, math.max(minBarWidth, math.floor(width + 0.5)))
			if width ~= db.profile.width then
				db.profile.width = width
				frame:SetWidth(width)
				for bar in next, activeBars do
					bar:SetWidth(width)
				end
				NotifyOptions()
			end
		end
	end

	function RefixPosition()
		local pos = db.profile.position
		frame:ClearAllPoints()
		if pos[5] == defaultProfile.position[5] or IsValidFrame(pos[5]) then
			frame:SetPoint(pos[1], pos[5], pos[2], pos[3], pos[4])
		else
			frame:SetPoint(defaultProfile.position[1], defaultProfile.position[5], defaultProfile.position[2], defaultProfile.position[3], defaultProfile.position[4])
		end
	end
	frame.RefixPosition = RefixPosition

	function UpdateMover()
		local mover = frame.mover
		if db.profile.lock then
			frame:StopMovingOrSizing()
			frame:SetMovable(false)
			frame:SetClampRectInsets(0, 0, 0, 0)
			mover:Hide()
		else
			mover:ClearAllPoints()
			if db.profile.growUp then
				mover:SetPoint("TOPLEFT", frame, "BOTTOMLEFT")
				mover:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT")
			else
				mover:SetPoint("BOTTOMLEFT", frame, "TOPLEFT")
				mover:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT")
			end
			if db.profile.position[5] == defaultProfile.position[5] then
				frame:SetMovable(true)
				if db.profile.growUp then
					frame:SetClampRectInsets(0, 0, 0, -15)
				else
					frame:SetClampRectInsets(0, 0, 15, 0)
				end
			else
				frame:StopMovingOrSizing()
				frame:SetMovable(false)
				frame:SetClampRectInsets(0, 0, 0, 0)
			end
			mover:Show()
		end
	end

	local invalidCarrierKeybinds = {
		BUTTON1 = true, BUTTON2 = true, ESCAPE = true, UNKNOWN = true,
		LSHIFT = true, LCTRL = true, LALT = true,
		RSHIFT = true, RCTRL = true, RALT = true,
	}

	local validEnemiesClickBindings = {
		NONE = true,
		RIGHT = true, MIDDLE = true, BUTTON4 = true, BUTTON5 = true,
		["SHIFT-LEFT"] = true, ["SHIFT-RIGHT"] = true, ["SHIFT-MIDDLE"] = true, ["SHIFT-BUTTON4"] = true, ["SHIFT-BUTTON5"] = true,
		["CTRL-LEFT"] = true, ["CTRL-RIGHT"] = true, ["CTRL-MIDDLE"] = true, ["CTRL-BUTTON4"] = true, ["CTRL-BUTTON5"] = true,
		["ALT-LEFT"] = true, ["ALT-RIGHT"] = true, ["ALT-MIDDLE"] = true, ["ALT-BUTTON4"] = true, ["ALT-BUTTON5"] = true,
	}

	local function ValidateMainSettings()
		for k, v in next, db.profile do
			local defaultType = type(defaultProfile[k])
			if defaultType == "nil" then
				db.profile[k] = nil
			elseif type(v) ~= defaultType then
				if defaultType == "table" then
					db.profile[k] = CopyTable(defaultProfile[k])
				else
					db.profile[k] = defaultProfile[k]
				end
			end
		end

		ValidateColor(db.profile.borderColor, defaultProfile.borderColor, 0)
		ValidateColor(db.profile.backgroundColor, defaultProfile.backgroundColor, 0)
		ValidateColor(db.profile.colorText, defaultProfile.colorText, 0)
		ValidateColor(db.profile.colorTextShadow, defaultProfile.colorTextShadow, 0)
		ValidateColor(db.profile.colorAlliance, defaultProfile.colorAlliance, 0)
		ValidateColor(db.profile.colorHorde, defaultProfile.colorHorde, 0)
		ValidateColor(db.profile.colorQueue, defaultProfile.colorQueue, 0)
		ValidateColor(db.profile.colorOther, defaultProfile.colorOther, 0)
		ValidateColor(db.profile.enemiesBorderColor, defaultProfile.enemiesBorderColor, 0.3)
		ValidateColor(db.profile.enemiesBackgroundColor, defaultProfile.enemiesBackgroundColor, 0.3)
		ValidateColor(db.profile.enemiesColorText, defaultProfile.enemiesColorText, 0.3)
		ValidateColor(db.profile.enemiesColorTextShadow, defaultProfile.enemiesColorTextShadow, 0)
		ValidateColor(db.profile.enemiesColorTargetCount, defaultProfile.enemiesColorTargetCount, 0.3)
		ValidateColor(db.profile.timeElapsedColorText, defaultProfile.timeElapsedColorText, 0.3)
		ValidateColor(db.profile.timeElapsedColorTextShadow, defaultProfile.timeElapsedColorTextShadow, 0)

		if db.profile.borderOffset < 0 or db.profile.borderOffset > 32 or math.floor(db.profile.borderOffset+0.5) ~= db.profile.borderOffset then
			db.profile.borderOffset = defaultProfile.borderOffset
		end
		if db.profile.borderSize < 1 or db.profile.borderSize > 32 or math.floor(db.profile.borderSize+0.5) ~= db.profile.borderSize then
			db.profile.borderSize = defaultProfile.borderSize
		end
		if db.profile.fontSize < 10 or db.profile.fontSize > 200 or math.floor(db.profile.fontSize+0.5) ~= db.profile.fontSize then
			db.profile.fontSize = defaultProfile.fontSize
		end
		if db.profile.outline ~= "NONE" and db.profile.outline ~= "OUTLINE" and db.profile.outline ~= "THICKOUTLINE" then
			db.profile.outline = defaultProfile.outline
		end
		if db.profile.alignText ~= "LEFT" and db.profile.alignText ~= "CENTER" and db.profile.alignText ~= "RIGHT" then
			db.profile.alignText = defaultProfile.alignText
		end
		if db.profile.alignTime ~= "LEFT" and db.profile.alignTime ~= "CENTER" and db.profile.alignTime ~= "RIGHT" then
			db.profile.alignTime = defaultProfile.alignTime
		end
		if db.profile.alignIcon ~= "LEFT" and db.profile.alignIcon ~= "RIGHT" then
			db.profile.alignIcon = defaultProfile.alignIcon
		end
		if db.profile.barOnShift ~= "NONE" and db.profile.barOnShift ~= "SAY" and db.profile.barOnShift ~= "INSTANCE_CHAT" then
			db.profile.barOnShift = defaultProfile.barOnShift
		end
		if db.profile.barOnControl ~= "NONE" and db.profile.barOnControl ~= "SAY" and db.profile.barOnControl ~= "INSTANCE_CHAT" then
			db.profile.barOnControl = defaultProfile.barOnControl
		end
		if db.profile.barOnAlt ~= "NONE" and db.profile.barOnAlt ~= "SAY" and db.profile.barOnAlt ~= "INSTANCE_CHAT" then
			db.profile.barOnAlt = defaultProfile.barOnAlt
		end
		if db.profile.iconOffset < 1 or db.profile.iconOffset > 100 or math.floor(db.profile.iconOffset+0.5) ~= db.profile.iconOffset then
			db.profile.iconOffset = defaultProfile.iconOffset
		end
		if db.profile.iconWidthOffset < -50 or db.profile.iconWidthOffset > 50 or math.floor(db.profile.iconWidthOffset+0.5) ~= db.profile.iconWidthOffset then
			db.profile.iconWidthOffset = defaultProfile.iconWidthOffset
		end
		if db.profile.iconZoom < 0 or db.profile.iconZoom > 0.5 then
			db.profile.iconZoom = defaultProfile.iconZoom
		end
		if db.profile.textOffsetX < -100 or db.profile.textOffsetX > 100 or math.floor(db.profile.textOffsetX+0.5) ~= db.profile.textOffsetX then
			db.profile.textOffsetX = defaultProfile.textOffsetX
		end
		if db.profile.textOffsetY < -100 or db.profile.textOffsetY > 100 or math.floor(db.profile.textOffsetY+0.5) ~= db.profile.textOffsetY then
			db.profile.textOffsetY = defaultProfile.textOffsetY
		end
		if db.profile.timeOffsetX < -100 or db.profile.timeOffsetX > 100 or math.floor(db.profile.timeOffsetX+0.5) ~= db.profile.timeOffsetX then
			db.profile.timeOffsetX = defaultProfile.timeOffsetX
		end
		if db.profile.timeOffsetY < -100 or db.profile.timeOffsetY > 100 or math.floor(db.profile.timeOffsetY+0.5) ~= db.profile.timeOffsetY then
			db.profile.timeOffsetY = defaultProfile.timeOffsetY
		end
		if db.profile.timeDecimals < 0 or db.profile.timeDecimals > 60 or math.floor(db.profile.timeDecimals+0.5) ~= db.profile.timeDecimals then
			db.profile.timeDecimals = defaultProfile.timeDecimals
		end
		if db.profile.spacing < 0 or db.profile.spacing > 20 or math.floor(db.profile.spacing+0.5) ~= db.profile.spacing then
			db.profile.spacing = defaultProfile.spacing
		end
		if db.profile.width < minBarWidth or db.profile.width > maxBarWidth or math.floor(db.profile.width+0.5) ~= db.profile.width then
			db.profile.width = defaultProfile.width
		end
		if db.profile.height < minBarHeight or db.profile.height > maxBarHeight or math.floor(db.profile.height+0.5) ~= db.profile.height then
			db.profile.height = defaultProfile.height
		end
		if db.profile.barHeightOffset < -100 or db.profile.barHeightOffset > 0 or math.floor(db.profile.barHeightOffset+0.5) ~= db.profile.barHeightOffset then
			db.profile.barHeightOffset = defaultProfile.barHeightOffset
		end

		local pos = db.profile.position
		if type(pos[1]) ~= "string" or type(pos[2]) ~= "string"
		or type(pos[3]) ~= "number" or type(pos[4]) ~= "number"
		or not IsValidFramePoint(pos[1]) or not IsValidFramePoint(pos[2])
		or pos[3] < -10000 or pos[3] > 10000 or pos[4] < -10000 or pos[4] > 10000 then
			if db.profile.copyCustomAnchorWidth or pos[5] ~= defaultProfile.position[5] then
				db.profile.width = defaultProfile.width
			end
			db.profile.position = CopyTable(defaultProfile.position)
			db.profile.copyCustomAnchorWidth = defaultProfile.copyCustomAnchorWidth
		else
			local x = math.floor(pos[3]+0.5)
			if x ~= pos[3] then
				pos[3] = x
			end
			local y = math.floor(pos[4]+0.5)
			if y ~= pos[4] then
				pos[4] = y
			end
			if type(pos[5]) ~= "string" or pos[5] == "" then
				pos[5] = defaultProfile.position[5]
			end
		end

		local friendlyKeybind = db.profile.targetFriendlyCarrierKeybind:upper()
		if friendlyKeybind ~= "" then
			local baseKey = friendlyKeybind:gsub("SHIFT%-", ""):gsub("CTRL%-", ""):gsub("ALT%-", "")
			if baseKey == "" or invalidCarrierKeybinds[baseKey] or friendlyKeybind:find("%s") then
				friendlyKeybind = ""
			end
		end
		db.profile.targetFriendlyCarrierKeybind = friendlyKeybind
		local enemyKeybind = db.profile.targetEnemyCarrierKeybind:upper()
		if enemyKeybind ~= "" then
			local baseKey = enemyKeybind:gsub("SHIFT%-", ""):gsub("CTRL%-", ""):gsub("ALT%-", "")
			if baseKey == "" or invalidCarrierKeybinds[baseKey] or enemyKeybind:find("%s") or enemyKeybind == friendlyKeybind then
				enemyKeybind = ""
			end
		end
		db.profile.targetEnemyCarrierKeybind = enemyKeybind

		if db.profile.enemiesWidth < 100 or db.profile.enemiesWidth > 400 or math.floor(db.profile.enemiesWidth+0.5) ~= db.profile.enemiesWidth then
			db.profile.enemiesWidth = defaultProfile.enemiesWidth
		end
		if db.profile.enemiesHeight < 14 or db.profile.enemiesHeight > 60 or math.floor(db.profile.enemiesHeight+0.5) ~= db.profile.enemiesHeight then
			db.profile.enemiesHeight = defaultProfile.enemiesHeight
		end
		if db.profile.enemiesPowerHeight < 0 or db.profile.enemiesPowerHeight > 12 or math.floor(db.profile.enemiesPowerHeight+0.5) ~= db.profile.enemiesPowerHeight then
			db.profile.enemiesPowerHeight = defaultProfile.enemiesPowerHeight
		end
		if db.profile.enemiesSpacing < 0 or db.profile.enemiesSpacing > 20 or math.floor(db.profile.enemiesSpacing+0.5) ~= db.profile.enemiesSpacing then
			db.profile.enemiesSpacing = defaultProfile.enemiesSpacing
		end
		if db.profile.enemiesBorderSize < 1 or db.profile.enemiesBorderSize > 32 or math.floor(db.profile.enemiesBorderSize+0.5) ~= db.profile.enemiesBorderSize then
			db.profile.enemiesBorderSize = defaultProfile.enemiesBorderSize
		end
		if db.profile.enemiesBorderOffset < 0 or db.profile.enemiesBorderOffset > 32 or math.floor(db.profile.enemiesBorderOffset+0.5) ~= db.profile.enemiesBorderOffset then
			db.profile.enemiesBorderOffset = defaultProfile.enemiesBorderOffset
		end
		if db.profile.enemiesFontSize < 8 or db.profile.enemiesFontSize > 32 or math.floor(db.profile.enemiesFontSize+0.5) ~= db.profile.enemiesFontSize then
			db.profile.enemiesFontSize = defaultProfile.enemiesFontSize
		end
		if db.profile.enemiesOutline ~= "NONE" and db.profile.enemiesOutline ~= "OUTLINE" and db.profile.enemiesOutline ~= "THICKOUTLINE" then
			db.profile.enemiesOutline = defaultProfile.enemiesOutline
		end
		if db.profile.enemiesTargetCountPosition ~= "LEFT" and db.profile.enemiesTargetCountPosition ~= "RIGHT" then
			db.profile.enemiesTargetCountPosition = defaultProfile.enemiesTargetCountPosition
		end
		if db.profile.enemiesCarrierIconPosition ~= "LEFT" and db.profile.enemiesCarrierIconPosition ~= "RIGHT" then
			db.profile.enemiesCarrierIconPosition = defaultProfile.enemiesCarrierIconPosition
		end
		if not validEnemiesClickBindings[db.profile.enemiesFocusClick] then
			db.profile.enemiesFocusClick = defaultProfile.enemiesFocusClick
		end
		if not validEnemiesClickBindings[db.profile.enemiesPingClick] then
			db.profile.enemiesPingClick = defaultProfile.enemiesPingClick
		end
		if db.profile.enemiesFocusClick ~= "NONE" and db.profile.enemiesFocusClick == db.profile.enemiesPingClick then
			if db.profile.enemiesFocusClick ~= defaultProfile.enemiesPingClick then
				db.profile.enemiesPingClick = defaultProfile.enemiesPingClick
			else
				db.profile.enemiesPingClick = "NONE"
			end
		end

		local enemiesPos = db.profile.enemiesPosition
		if type(enemiesPos[1]) ~= "string" or type(enemiesPos[2]) ~= "string"
		or type(enemiesPos[3]) ~= "number" or type(enemiesPos[4]) ~= "number"
		or not IsValidFramePoint(enemiesPos[1]) or not IsValidFramePoint(enemiesPos[2])
		or enemiesPos[3] < -10000 or enemiesPos[3] > 10000 or enemiesPos[4] < -10000 or enemiesPos[4] > 10000 then
			db.profile.enemiesPosition = CopyTable(defaultProfile.enemiesPosition)
		else
			local ex = math.floor(enemiesPos[3]+0.5)
			if ex ~= enemiesPos[3] then
				enemiesPos[3] = ex
			end
			local ey = math.floor(enemiesPos[4]+0.5)
			if ey ~= enemiesPos[4] then
				enemiesPos[4] = ey
			end
		end

		if db.profile.timeElapsedFontSize < 8 or db.profile.timeElapsedFontSize > 200 or math.floor(db.profile.timeElapsedFontSize+0.5) ~= db.profile.timeElapsedFontSize then
			db.profile.timeElapsedFontSize = defaultProfile.timeElapsedFontSize
		end
		if db.profile.timeElapsedOutline ~= "NONE" and db.profile.timeElapsedOutline ~= "OUTLINE" and db.profile.timeElapsedOutline ~= "THICKOUTLINE" then
			db.profile.timeElapsedOutline = defaultProfile.timeElapsedOutline
		end
		if db.profile.timeElapsedOffsetX < -10000 or db.profile.timeElapsedOffsetX > 10000 or math.floor(db.profile.timeElapsedOffsetX+0.5) ~= db.profile.timeElapsedOffsetX then
			db.profile.timeElapsedOffsetX = defaultProfile.timeElapsedOffsetX
		end
		if db.profile.timeElapsedOffsetY < -10000 or db.profile.timeElapsedOffsetY > 0 or math.floor(db.profile.timeElapsedOffsetY+0.5) ~= db.profile.timeElapsedOffsetY then
			db.profile.timeElapsedOffsetY = defaultProfile.timeElapsedOffsetY
		end
	end

	local function ValidateMediaSettings()
		if not IsValidMedia(FONT, db.profile.font) then
			db.profile.font = defaultProfile.font
		end
		if not IsValidMedia(STATUSBAR, db.profile.barTexture) then
			db.profile.barTexture = defaultProfile.barTexture
		end
		if db.profile.borderName ~= "None" and not IsValidMedia(BORDER, db.profile.borderName) then
			db.profile.borderName = defaultProfile.borderName -- If the border is suddenly invalid then reset the size and offset also
			db.profile.borderSize = defaultProfile.borderSize
			db.profile.borderOffset = defaultProfile.borderOffset
		end
		if db.profile.backgroundName ~= "None" and not IsValidMedia(BACKGROUND, db.profile.backgroundName) then
			db.profile.backgroundName = defaultProfile.backgroundName
		end
		if not IsValidMedia(FONT, db.profile.enemiesFont) then
			db.profile.enemiesFont = defaultProfile.enemiesFont
		end
		if not IsValidMedia(STATUSBAR, db.profile.enemiesBarTexture) then
			db.profile.enemiesBarTexture = defaultProfile.enemiesBarTexture
		end
		if db.profile.enemiesBorderName ~= "None" and not IsValidMedia(BORDER, db.profile.enemiesBorderName) then
			db.profile.enemiesBorderName = defaultProfile.enemiesBorderName -- If the border is suddenly invalid then reset the size and offset also
			db.profile.enemiesBorderSize = defaultProfile.enemiesBorderSize
			db.profile.enemiesBorderOffset = defaultProfile.enemiesBorderOffset
		end
		if db.profile.enemiesBackgroundName ~= "None" and not IsValidMedia(BACKGROUND, db.profile.enemiesBackgroundName) then
			db.profile.enemiesBackgroundName = defaultProfile.enemiesBackgroundName
		end
		if not IsValidMedia(FONT, db.profile.timeElapsedFont) then
			db.profile.timeElapsedFont = defaultProfile.timeElapsedFont
		end
	end

	local function ValidateAnchorFrame()
		activeAnchorFrame = nil
		if db.profile.position[5] ~= defaultProfile.position[5] then
			if not IsValidFrame(db.profile.position[5]) then
				db.profile.position = CopyTable(defaultProfile.position)
				db.profile.copyCustomAnchorWidth = defaultProfile.copyCustomAnchorWidth
				db.profile.width = defaultProfile.width
			elseif db.profile.copyCustomAnchorWidth then
				local targetFrame = _G[db.profile.position[5]]
				if not hookedAnchorFrames[targetFrame] then
					local success = pcall(frame.HookScript, targetFrame, "OnSizeChanged", OnAnchorSizeChanged)
					if not success then
						db.profile.copyCustomAnchorWidth = defaultProfile.copyCustomAnchorWidth
						db.profile.width = defaultProfile.width
						return
					end
					hookedAnchorFrames[targetFrame] = true
				end
				activeAnchorFrame = targetFrame

				db.profile.width = math.min(maxBarWidth, math.max(minBarWidth, math.floor(targetFrame:GetWidth() + 0.5)))
			end
		elseif db.profile.copyCustomAnchorWidth then
			db.profile.copyCustomAnchorWidth = defaultProfile.copyCustomAnchorWidth
			db.profile.width = defaultProfile.width
		end
	end

	local function RebuildStyleCache()
		if db.profile.monochrome and db.profile.outline ~= "NONE" then
			barFontFlags = "MONOCHROME," .. db.profile.outline
		elseif db.profile.monochrome then
			barFontFlags = "MONOCHROME"
		elseif db.profile.outline ~= "NONE" then
			barFontFlags = db.profile.outline
		else
			barFontFlags = nil
		end
		if db.profile.slugRendering then
			barFontFlags = barFontFlags and (barFontFlags .. ",SLUG") or "SLUG"
		end
		barFont = LibSharedMedia:Fetch(FONT, db.profile.font)
		barTexture = LibSharedMedia:Fetch(STATUSBAR, db.profile.barTexture)
		local inset = db.profile.borderName ~= "None" and math.floor(db.profile.borderSize / 4) or 0
		backdropTbl = {
			bgFile = db.profile.backgroundName ~= "None" and LibSharedMedia:Fetch(BACKGROUND, db.profile.backgroundName) or nil,
			edgeFile = db.profile.borderName ~= "None" and LibSharedMedia:Fetch(BORDER, db.profile.borderName) or nil,
			edgeSize = db.profile.borderName ~= "None" and db.profile.borderSize or nil,
			insets = { left = inset, right = inset, top = inset, bottom = inset },
		}
	end

	local function ApplyBackdrop(backdropFrame)
		backdropFrame:Show()
		backdropFrame:SetBackdrop(backdropTbl)
		if db.profile.backgroundName ~= "None" then
			backdropFrame:SetBackdropColor(db.profile.backgroundColor[1], db.profile.backgroundColor[2], db.profile.backgroundColor[3], db.profile.backgroundColor[4])
		end
		if db.profile.borderName ~= "None" then
			backdropFrame:SetBackdropBorderColor(db.profile.borderColor[1], db.profile.borderColor[2], db.profile.borderColor[3], db.profile.borderColor[4])
		end
	end

	function ApplyBarLayout(bar)
		local height = db.profile.height
		local iconWidth = height
		if db.profile.icon and db.profile.iconWidthOffset ~= 0 then
			iconWidth = math.max(height + db.profile.iconWidthOffset, 1)
			bar.candyBarIconFrame:SetWidth(iconWidth)
		end

		local barHeightOffset = 0
		if db.profile.icon and (db.profile.detachedIcon or db.profile.iconWidthOffset ~= 0) then
			if db.profile.detachedIcon then
				barHeightOffset = db.profile.barHeightOffset
				if -barHeightOffset >= height then
					barHeightOffset = 0
				end
				bar.candyBarIconFrame:ClearAllPoints()
				if db.profile.alignIcon == "LEFT" then
					bar.candyBarIconFrame:SetPoint("TOPLEFT", bar, "TOPLEFT", -db.profile.iconOffset, 0)
					bar.candyBarIconFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", -db.profile.iconOffset, 0)
				else
					bar.candyBarIconFrame:SetPoint("TOPRIGHT", bar, "TOPRIGHT", db.profile.iconOffset, 0)
					bar.candyBarIconFrame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", db.profile.iconOffset, 0)
				end
			end
			bar.candyBarBar:ClearAllPoints()
			if db.profile.alignIcon == "LEFT" then
				bar.candyBarBar:SetPoint("TOPLEFT", bar, "TOPLEFT", iconWidth, barHeightOffset)
				bar.candyBarBar:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", iconWidth, 0)
				bar.candyBarBar:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, barHeightOffset)
				bar.candyBarBar:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
			else
				bar.candyBarBar:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -iconWidth, barHeightOffset)
				bar.candyBarBar:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -iconWidth, 0)
				bar.candyBarBar:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, barHeightOffset)
				bar.candyBarBar:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
			end
		end

		bar.candyBarLabel:ClearAllPoints()
		bar.candyBarLabel:SetPoint("TOPLEFT", bar.candyBarBar, "TOPLEFT", 2 + db.profile.textOffsetX, -barHeightOffset / 2 + db.profile.textOffsetY)
		bar.candyBarLabel:SetPoint("BOTTOMRIGHT", bar.candyBarBar, "BOTTOMRIGHT", -2 + db.profile.textOffsetX, barHeightOffset / 2 + db.profile.textOffsetY)
		bar.candyBarDuration:ClearAllPoints()
		bar.candyBarDuration:SetPoint("TOPLEFT", bar.candyBarBar, "TOPLEFT", 2 + db.profile.timeOffsetX, -barHeightOffset / 2 + db.profile.timeOffsetY)
		bar.candyBarDuration:SetPoint("BOTTOMRIGHT", bar.candyBarBar, "BOTTOMRIGHT", -2 + db.profile.timeOffsetX, barHeightOffset / 2 + db.profile.timeOffsetY)

		if db.profile.borderName ~= "None" or db.profile.backgroundName ~= "None" then
			local border = bar.candyBarBackdrop
			border:ClearAllPoints()
			local borderOffset = db.profile.borderName ~= "None" and db.profile.borderOffset or 0
			if db.profile.icon and db.profile.detachedIcon then
				border:SetPoint("TOPLEFT", bar.candyBarBar, "TOPLEFT", -borderOffset, borderOffset)
				border:SetPoint("BOTTOMRIGHT", bar.candyBarBar, "BOTTOMRIGHT", borderOffset, -borderOffset)
				local iconBorder = bar.candyBarIconFrameBackdrop
				iconBorder:ClearAllPoints()
				iconBorder:SetPoint("TOPLEFT", bar.candyBarIconFrame, "TOPLEFT", -borderOffset, borderOffset)
				iconBorder:SetPoint("BOTTOMRIGHT", bar.candyBarIconFrame, "BOTTOMRIGHT", borderOffset, -borderOffset)
				ApplyBackdrop(iconBorder)
			else
				bar.candyBarIconFrameBackdrop:ClearBackdrop()
				bar.candyBarIconFrameBackdrop:Hide()
				border:SetPoint("TOPLEFT", bar, "TOPLEFT", -borderOffset, borderOffset)
				border:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", borderOffset, -borderOffset)
			end
			ApplyBackdrop(border)
		else
			bar.candyBarBackdrop:ClearBackdrop()
			bar.candyBarBackdrop:Hide()
			bar.candyBarIconFrameBackdrop:ClearBackdrop()
			bar.candyBarIconFrameBackdrop:Hide()
		end

		return iconWidth
	end

	function UpdateProfile()
		ValidateMainSettings()
		if IsLoggedIn() then
			ValidateMediaSettings()
			ValidateAnchorFrame()
		end
		RebuildStyleCache()

		frame:SetSize(db.profile.width, db.profile.height)
		UpdateMover()
		RefixPosition()

		for bar in next, activeBars do
			bar:SetSize(db.profile.width, db.profile.height)
			bar:SetTexture(barTexture)
			bar:SetFont(barFont, db.profile.fontSize, barFontFlags)
			if not bar.paused then
				bar:SetFill(db.profile.fill)
			end
			bar:SetLabelVisibility(db.profile.text)
			bar.candyBarLabel:SetJustifyH(db.profile.alignText)
			if not bar.paused then
				bar:SetTimeVisibility(db.profile.timeText)
				bar:SetDecimalsThreshold(db.profile.timeDecimals)
			end
			bar.candyBarDuration:SetJustifyH(db.profile.alignTime)
			bar:SetIconVisibility(db.profile.icon)
			bar:SetIconPosition(db.profile.alignIcon)
			local colorid = bar:Get("capping:colorid")
			local color = colorid and db.profile[colorid]
			if color then
				bar:SetColor(color[1], color[2], color[3], color[4])
			end
			bar:SetTextColor(db.profile.colorText[1], db.profile.colorText[2], db.profile.colorText[3], db.profile.colorText[4])
			bar:SetShadowColor(db.profile.colorTextShadow[1], db.profile.colorTextShadow[2], db.profile.colorTextShadow[3], db.profile.colorTextShadow[4])

			local iconWidth = ApplyBarLayout(bar)

			-- For SetJustifyH to update, it requires a SetText with different text.
			-- So we store the value, reset the text, and set it again.
			local labelText = bar:GetLabel()
			bar.candyBarLabel:ClearText()
			bar:SetLabel(labelText)
			if bar.paused then
				local durationText = bar.candyBarDuration:GetText()
				if durationText and durationText ~= "" then
					bar.candyBarDuration:ClearText()
					bar.candyBarDuration:SetText(durationText)
				end
			elseif bar:IsTimeVisible() then
				bar.candyBarDuration:ClearText()
				bar.durationBinding:UpdateFontString()
			end

			local baseTexCoord = bar:Get("capping:icontexcoord")
			bar.candyBarIconFrame:SetTexCoord(GetIconTexCoord(iconWidth, db.profile.height, baseTexCoord))
		end

		if not db.profile.queueBars then
			for bar in next, activeBars do
				if bar:Get("capping:queueid") and bar:Get("capping:colorid") == "colorQueue" then
					activeBars[bar] = nil
					bar:Stop()
				end
			end
		end

		if UpdateAutoReleaseState then
			UpdateAutoReleaseState()
		end
		if UpdateTimeElapsedState then
			UpdateTimeElapsedState()
		end
		if UpdateGraveyardTimerState then
			UpdateGraveyardTimerState()
		end
		if UpdateFlagCarriersState then
			UpdateFlagCarriersState()
		end
		if frame.UpdateEnemiesProfile then
			frame.UpdateEnemiesProfile()
		end

		frame.UpdateBarClickState()
		frame.RearrangeBars()
	end
	frame.UpdateProfile = UpdateProfile

	db = LibStub("AceDB-3.0"):New("CappingSettings", defaults, true)
	frame.db = db
	do
		local function OnProfileUpdate()
			UpdateProfile()
			NotifyOptions()
		end
		db.RegisterCallback(frame, "OnProfileChanged", OnProfileUpdate)
		db.RegisterCallback(frame, "OnProfileCopied", OnProfileUpdate)
		db.RegisterCallback(frame, "OnProfileReset", OnProfileUpdate)
	end

	ValidateMainSettings()
	RebuildStyleCache()
end

--------------------------------------------------------------------------------
-- API
--
do
	local API = {}
	local public = {}
	local baseCaptureTimeSeconds = 0
	local RefreshScoreAndWinBars
	local HasPendingBlitzResetWidget, RestorePendingBlitzResetBars
	local hordeFaction = L.horde == "Horde" and "Horde" or "Horde/"..L.horde
	local allianceFaction = L.alliance == "Alliance" and "Alliance" or "Alliance/"..L.alliance
	local function CancelTimer(timer)
		if timer then
			timer:Cancel()
		end
	end
	local function SuppressBarChat() end
	local function FormatBarReportWithoutTime(bar)
		local label = bar:GetLabel()
		local englishName = bar:Get("capping:englishname")
		if englishName and englishName ~= label then
			label = englishName .."/".. label
		end
		local colorid = bar:Get("capping:colorid")
		local faction = colorid == "colorHorde" and hordeFaction or colorid == "colorAlliance" and allianceFaction or nil
		if faction then
			return format("%s (%s)", label, faction)
		end
		return label
	end
	local function ConfigurePausedBar(bar, customChat)
		bar:Pause()
		bar:SetFill(false)
		bar:SetTimeVisibility(false)
		bar:Set("capping:customchat", customChat == true and FormatBarReportWithoutTime or customChat or SuppressBarChat)
	end
	function API:PauseBar(bar, customChat)
		ConfigurePausedBar(bar, customChat)
	end
	do
		local BarOnEnter, BarOnLeave, ClearBarClickProxy, GetActiveClickChannel, SyncModifierEvent
		do
			local clickProxy = CreateFrame("Button", nil, frame, "InsecureActionButtonTemplate")
			clickProxy:Hide()
			clickProxy:RegisterForClicks("AnyUp")
			clickProxy:SetAttribute("useOnKeyDown", false)
			clickProxy:SetAttribute("type", "macro")

			local modifierEventRegistered = false
			local NewTicker = C_Timer.NewTicker
			local tooltipBar = nil
			local tooltipTicker = nil

			function HideBarTooltip(bar)
				if tooltipBar and (not bar or tooltipBar == bar) then
					tooltipBar = nil
					tooltipTicker = CancelTimer(tooltipTicker)
					tooltip:Hide()
				end
			end

			local function RefreshBarTooltip()
				if not tooltipBar or not activeBars[tooltipBar] then
					HideBarTooltip()
					return
				end
				local tooltipFunc = tooltipBar:Get("capping:tooltip")
				if not tooltipFunc then
					HideBarTooltip()
					return
				end
				local centerX = tooltipBar:GetCenter()
				local anchor = (centerX and centerX > UIParent:GetWidth() * 0.5) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
				tooltip:SetOwner(tooltipBar, anchor)
				tooltipFunc(tooltip, tooltipBar)
				if tooltip:NumLines() > 0 then
					tooltip:Show()
				else
					tooltip:Hide()
				end
			end

			function GetActiveClickChannel()
				if db.profile.barOnShift ~= "NONE" and IsShiftKeyDown() then
					return db.profile.barOnShift
				elseif db.profile.barOnControl ~= "NONE" and IsControlKeyDown() then
					return db.profile.barOnControl
				elseif db.profile.barOnAlt ~= "NONE" and IsAltKeyDown() then
					return db.profile.barOnAlt
				end
			end

			local function UpdateBarMouseState()
				local enabled = GetActiveClickChannel() ~= nil
				if not enabled then
					ClearBarClickProxy()
				end
				for bar in next, activeBars do
					bar:SetMouseMotionEnabled(enabled or bar:Get("capping:tooltip") ~= nil)
					if enabled and not clickProxy.bar and bar:IsMouseOver() then
						BarOnEnter(bar)
					end
				end
			end

			function SyncModifierEvent()
				local shouldListen = next(activeBars) ~= nil
					and (db.profile.barOnShift ~= "NONE" or db.profile.barOnControl ~= "NONE" or db.profile.barOnAlt ~= "NONE")
				if shouldListen and not modifierEventRegistered then
					modifierEventRegistered = true
					core:RegisterEvent("MODIFIER_STATE_CHANGED", UpdateBarMouseState)
				elseif not shouldListen and modifierEventRegistered then
					modifierEventRegistered = false
					core:UnregisterEvent("MODIFIER_STATE_CHANGED")
				end
			end

			frame.UpdateBarClickState = function()
				SyncModifierEvent()
				UpdateBarMouseState()
			end

			local channelSlash = {
				SAY = _G.SLASH_SAY1,
				INSTANCE_CHAT = _G.SLASH_INSTANCE_CHAT1 or _G.SLASH_INSTANCE_CHAT3,
				RAID = _G.SLASH_RAID1,
				PARTY = _G.SLASH_PARTY1,
			}

			local function BuildReportMacroText(bar, channel)
				if not activeBars[bar] then return end
				if channel == "INSTANCE_CHAT" and not IsInGroup(2) then -- LE_PARTY_CATEGORY_INSTANCE = 2
					if IsInRaid() then
						channel = "RAID"
					elseif IsInGroup(1) then -- LE_PARTY_CATEGORY_HOME = 1
						channel = "PARTY"
					else
						return
					end
				end
				local slash = channelSlash[channel]
				if not slash then return end
				local custom = bar:Get("capping:customchat")
				if not custom then
					local timeLeft = bar.durationBinding:GetFormattedText()
					if not timeLeft or timeLeft == "" then return end
					if not timeLeft:find("[:%.]") then
						timeLeft = #timeLeft == 1 and "0:0"..timeLeft or "0:"..timeLeft
					end
					local reportText = FormatBarReportWithoutTime(bar)
					return format("%s Capping: %s - %s", slash, timeLeft, reportText)
				else
					local msg = custom(bar)
					if msg then
						return format("%s Capping: %s", slash, msg)
					end
				end
			end

			clickProxy:SetScript("PreClick", function(self)
				local bar = self.bar
				if not bar or not activeBars[bar] then
					self:SetAttribute("macrotext", nil)
					return
				end
				local channel = GetActiveClickChannel()
				if not channel then
					self:SetAttribute("macrotext", nil)
					UpdateBarMouseState()
					return
				end
				local macroText = BuildReportMacroText(bar, channel)
				if not macroText then
					self:SetAttribute("macrotext", nil)
					return
				end
				if InCombatLockdown() then
					self:SetAttribute("macrotext", nil)
					print(L.cannotReportInCombat)
					return
				end
				self:SetAttribute("macrotext", macroText)
			end)

			clickProxy:SetScript("PostClick", function(self)
				self:SetAttribute("macrotext", nil)
			end)

			clickProxy:SetScript("OnLeave", function()
				ClearBarClickProxy()
			end)

			function BarOnEnter(bar)
				local hasTooltip = bar:Get("capping:tooltip")
				if hasTooltip and activeBars[bar] then
					tooltipBar = bar
					RefreshBarTooltip()
					if not tooltipTicker then
						tooltipTicker = NewTicker(0.5, RefreshBarTooltip)
					end
				end
				if not GetActiveClickChannel() then
					if not hasTooltip then
						UpdateBarMouseState()
					end
					return
				end
				clickProxy.bar = bar
				local strata = bar:GetFrameStrata()
				clickProxy:ClearAllPoints()
				clickProxy:SetFrameStrata(strata)
				clickProxy:SetFrameLevel(bar:GetFrameLevel() + 5)
				clickProxy:SetAllPoints(bar)
				clickProxy:Show()
			end

			function BarOnLeave(bar)
				if clickProxy.bar ~= bar then
					HideBarTooltip(bar)
				end
			end

			function ClearBarClickProxy(bar)
				if clickProxy.bar and (not bar or clickProxy.bar == bar) then
					local prevBar = clickProxy.bar
					clickProxy.bar = nil
					clickProxy:SetAttribute("macrotext", nil)
					clickProxy:Hide()
					clickProxy:ClearAllPoints()
					if not prevBar:IsMouseOver() then
						HideBarTooltip(prevBar)
					end
				end
			end
		end

		local RearrangeBars
		do
			-- Ripped from BigWigs bar sorter
			local function barSorter(a, b)
				local priorityA = a:Get("capping:priority")
				local priorityB = b:Get("capping:priority")
				if priorityA and not priorityB then
					return true
				elseif priorityB and not priorityA then
					return
				else
					return a:GetRemainingTime() < b:GetRemainingTime()
				end
			end
			RearrangeBars = function()
				local tmp = {}
				for bar in next, activeBars do
					tmp[#tmp + 1] = bar
				end
				table.sort(tmp, barSorter)
				local lastBar = nil
				local up = db.profile.growUp
				local spacing = db.profile.spacing
				for i = 1, #tmp do
					local bar = tmp[i]
					bar:ClearAllPoints()
					if up then
						if lastBar then -- Growing from a bar
							bar:SetPoint("BOTTOMLEFT", lastBar, "TOPLEFT", 0, spacing)
							bar:SetPoint("BOTTOMRIGHT", lastBar, "TOPRIGHT", 0, spacing)
						else -- Growing from the anchor
							bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
						end
						lastBar = bar
					else
						if lastBar then -- Growing from a bar
							bar:SetPoint("TOPLEFT", lastBar, "BOTTOMLEFT", 0, -spacing)
							bar:SetPoint("TOPRIGHT", lastBar, "BOTTOMRIGHT", 0, -spacing)
						else -- Growing from the anchor
							bar:SetPoint("TOPLEFT", frame, "TOPLEFT")
						end
						lastBar = bar
					end
				end
			end
			frame.RearrangeBars = RearrangeBars
		end

		function API:StartBar(name, remaining, icon, colorid, priority, maxBarTime)
			for bar in next, activeBars do
				if bar:GetLabel() == name then
					activeBars[bar] = nil
					bar:Stop()
				end
			end
			local bar = candy:New(barTexture, db.profile.width, db.profile.height)
			activeBars[bar] = true

			bar:Set("capping:colorid", colorid)
			if priority then
				bar:Set("capping:priority", priority)
			end
			local iconTex, baseTexCoord
			if type(icon) == "table" then
				iconTex = icon[1]
				baseTexCoord = {icon[2], icon[3], icon[4], icon[5]}
				bar:Set("capping:icontexcoord", baseTexCoord)
			else
				iconTex = icon
			end

			bar:SetParent(frame)
			bar:SetFrameLevel(100)
			bar:SetDuration(remaining)
			bar:SetFont(barFont, db.profile.fontSize, barFontFlags)
			local barColor = db.profile[colorid]
			bar:SetColor(barColor[1], barColor[2], barColor[3], barColor[4])
			bar:SetBackgroundColor(0, 0, 0, 0)
			bar:SetTextColor(db.profile.colorText[1], db.profile.colorText[2], db.profile.colorText[3], db.profile.colorText[4])
			bar:SetShadowColor(db.profile.colorTextShadow[1], db.profile.colorTextShadow[2], db.profile.colorTextShadow[3], db.profile.colorTextShadow[4])
			bar.candyBarLabel:SetJustifyH(db.profile.alignText)
			bar.candyBarDuration:SetJustifyH(db.profile.alignTime)
			bar:SetLabelVisibility(db.profile.text)
			bar:SetTimeVisibility(db.profile.timeText)
			bar:SetDecimalsThreshold(db.profile.timeDecimals)
			bar:SetIconVisibility(db.profile.icon)
			bar:SetIconPosition(db.profile.alignIcon)
			bar:SetFill(db.profile.fill)
			bar:SetScript("OnEnter", BarOnEnter)
			bar:SetScript("OnLeave", BarOnLeave)
			bar:EnableMouse(false)
			if GetActiveClickChannel() then
				bar:SetMouseMotionEnabled(true)
			end
			SyncModifierEvent()
			bar:Start(maxBarTime)
			local iconWidth = ApplyBarLayout(bar)
			bar:SetLabel(name)
			bar:SetIcon(iconTex, GetIconTexCoord(iconWidth, db.profile.height, baseTexCoord))
			RearrangeBars()
			return bar
		end
		public.StartBar = API.StartBar

		function API:SetBarTooltip(bar, tooltipFunc)
			bar:Set("capping:tooltip", tooltipFunc)
			if tooltipFunc then
				bar:SetMouseMotionEnabled(true)
				if bar:IsMouseOver() then
					BarOnEnter(bar)
				end
			else
				HideBarTooltip(bar)
				local clickEnabled = GetActiveClickChannel() ~= nil
				bar:SetMouseMotionEnabled(clickEnabled)
			end
		end

		local function OnBarStopped()
			if next(activeBars) then
				RearrangeBars()
			else
				SyncModifierEvent()
			end
		end

		function API:StopBar(text)
			local dirty = nil
			for bar in next, activeBars do
				if bar:GetLabel() == text then
					activeBars[bar] = nil
					bar:Stop()
					dirty = true
				end
			end
			if dirty then
				OnBarStopped()
			end
		end
		public.StopBar = API.StopBar
		CappingAPI = public

		function API:StopBarByData(data, value)
			local dirty = nil
			for bar in next, activeBars do
				local barValue = bar:Get(data)
				if barValue ~= nil and (value == nil or barValue == value) then
					activeBars[bar] = nil
					bar:Stop()
					dirty = true
				end
			end
			if dirty then
				OnBarStopped()
			end
		end

		candy.RegisterCallback(API, "LibCandyBar_Stop", function(_, bar)
			ClearBarClickProxy(bar)
			HideBarTooltip(bar)
			if activeBars[bar] then
				activeBars[bar] = nil
				OnBarStopped()
				if bar:Get("capping:poiid") or bar:Get("capping:poireset") then
					RefreshScoreAndWinBars()
				end
			end
		end)

		function API:StopAllBars()
			for bar in next, activeBars do
				activeBars[bar] = nil
				bar:Stop()
			end
			SyncModifierEvent()
		end
	end

	function API:GetBar(text)
		for bar in next, activeBars do
			if bar:GetLabel() == text then
				return bar
			end
		end
	end

	function API:GetBarByData(data, value)
		for bar in next, activeBars do
			if bar:Get(data) == value then
				return bar
			end
		end
	end

	do
		local eventMap = {}
		frame:SetScript("OnEvent", function(_, event, ...)
			for k,v in next, eventMap[event] do
				if type(v) == "function" then
					v(...)
				else
					k[v](k, ...)
				end
			end
		end)

		function API:RegisterEvent(event, func)
			if not eventMap[event] then eventMap[event] = {} end
			eventMap[event][self] = func or event
			frame:RegisterEvent(event)
		end
		function API:UnregisterEvent(event)
			if not eventMap[event] then return end
			eventMap[event][self] = nil
			if not next(eventMap[event]) then
				frame:UnregisterEvent(event)
				eventMap[event] = nil
			end
		end
	end

	function API:RegisterZone(id)
		zoneIds[id] = self
	end

	local NewTimer = C_Timer.NewTimer
	function API:Timer(duration, func)
		return NewTimer(duration, func)
	end
	function API:CancelTimer(timer)
		CancelTimer(timer)
	end

	do
		local unitTable1 = {
			"target", "targettarget",
			"mouseover", "mouseovertarget",
			"focus", "focustarget",
		}
		local unitTable2, unitTable3 = {}, {}
		for i = 1, 40 do
			unitTable1[#unitTable1 + 1] = "nameplate" .. i
			unitTable2[i] = "nameplate" .. i .. "target"
			unitTable3[i] = "raid" .. i .. "target"
		end
		local collection, hpBars, reset, blocked, started = {}, {}, {}, {}, false
		local count1, count2, count3 = #unitTable1, #unitTable2, #unitTable3
		local UnitGUID, strsplit = UnitGUID, strsplit
		local UnitHealth, UnitHealthMax = UnitHealth, UnitHealthMax
		local SendAddonMessage = C_ChatInfo.SendAddonMessage
		local scanTimer, parse2Timer, parse3Timer = nil, nil, nil
		local curMod = nil

		local function ScanUnitTable(unitTable, count)
			for i = 1, count do
				local unit = unitTable[i]
				local guid = UnitGUID(unit)
				if guid then
					local _, _, _, _, _, strid = strsplit("-", guid)
					if strid and collection[strid] and not blocked[strid] then
						local maxHP = UnitHealthMax(unit)
						if maxHP > 0 then
							blocked[strid] = true
							local hp = UnitHealth(unit) / maxHP * 100
							SendAddonMessage("Capping", format("%s:%.1f", strid, hp), "INSTANCE_CHAT")
						end
					end
				end
			end
		end

		local function parse2()
			parse2Timer = nil
			if started then
				ScanUnitTable(unitTable2, count2)
			end
		end
		local function parse3()
			parse3Timer = nil
			if started then
				ScanUnitTable(unitTable3, count3)
			end
		end
		local function HealthScan()
			scanTimer = nil
			if started then
				CancelTimer(parse2Timer)
				CancelTimer(parse3Timer)
				scanTimer = NewTimer(1, HealthScan)
				parse2Timer = NewTimer(0.01, parse2) -- Break up parsing
				parse3Timer = NewTimer(0.02, parse3)

				for id, counter in next, reset do
					reset[id] = counter + 1
					if counter > 20 then
						local bar = hpBars[id]
						if bar and activeBars[bar] then
							bar:Stop()
						end
						hpBars[id] = nil
						reset[id] = nil
					end
				end

				blocked = {}
				ScanUnitTable(unitTable1, count1)
			end
		end

		local function FormatHealthBarChat(bar)
			local label = bar:GetLabel()
			local englishName = bar:Get("capping:englishname")
			local pct = bar.candyBarDuration:GetText()
			if englishName and englishName ~= label then
				return format("%s/%s - %s", englishName, label, pct)
			end
			return format("%s - %s", label, pct)
		end

		local function CHAT_MSG_ADDON(prefix, msg, channel)
			if prefix == "Capping" and channel == "INSTANCE_CHAT" then
				local strid, strhp = strsplit(":", msg)
				local hp = tonumber(strhp)
				local tbl = strid and collection[strid]
				if tbl and hp and hp <= 100 and hp >= 0 and not (hp < 0 or hp > 100) then -- Check hp is 0-100 and isn't NaN
					local bar = hpBars[strid]
					if bar and activeBars[bar] then
						if hp > 0 and hp < 100 then
							reset[strid] = 0
						end
						bar.candyBarBar:SetValue(hp)
						bar.candyBarDuration:SetFormattedText("%.1f%%", hp)
					elseif hp < 100 and hp > 0 then
						bar = curMod:StartBar(tbl[1], 100, tbl[3], tbl[4], true)
						bar:Pause()
						bar:SetTimeVisibility(true)
						bar.candyBarBar:SetValue(hp)
						bar.candyBarDuration:SetFormattedText("%.1f%%", hp)
						bar:Set("capping:englishname", tbl[2])
						bar:Set("capping:customchat", FormatHealthBarChat)
						reset[strid] = 0
						hpBars[strid] = bar
					else
						hpBars[strid] = nil
						reset[strid] = nil
					end
				end
			end
		end

		function API:SetupHealthCheck(npcId, npcName, englishName, icon, color)
			curMod = self
			collection[npcId] = {npcName, englishName, icon, color}
			if not started then
				started = true
				C_ChatInfo.RegisterAddonMessagePrefix("Capping")
				core:RegisterEvent("CHAT_MSG_ADDON", CHAT_MSG_ADDON)
				scanTimer = NewTimer(1, HealthScan)
			end
		end

		function API:StopHealthCheck()
			started = false
			curMod = nil
			scanTimer = CancelTimer(scanTimer)
			parse2Timer = CancelTimer(parse2Timer)
			parse3Timer = CancelTimer(parse3Timer)
			collection, hpBars, reset, blocked = {}, {}, {}, {}
			core:UnregisterEvent("CHAT_MSG_ADDON")
		end
	end

	do
		local englishFinalScore = not L.finalScore:find("^Final") and "Final"
		local isYouNeedBasesTranslated = L.youNeedBases ~= "You need %d |4base:bases;"
		local isEnemyNeedsBasesTranslated = L.enemyNeedsBases ~= "Enemy needs %d |4base:bases;"
		local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
		local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
		local GetIconAndTextWidgetVisualizationInfo = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo
		local GetBattlefieldArenaFaction = GetBattlefieldArenaFaction
		local UnitFactionGroup = UnitFactionGroup
		local ceil, floor, max, min, abs = math.ceil, math.floor, math.max, math.min, math.abs
		local strmatch, tonumber = string.match, tonumber

		local activeMod = nil
		local scoreWidgetID = nil
		local scoreWidgetIDs = nil
		local allianceWidgetID = nil
		local hordeWidgetID = nil
		local basesWidgetID = nil
		local basesIconState = 2
		local tickIntervalSeconds = nil
		local pointsPerBasePerTick = nil
		local pointsPerBasePerSecond = nil
		local totalNumberOfBases = nil
		local baseAssaultFlagCastTimeSeconds = 0
		local hasBaseResets = false
		local blitzBaseScoreTimeSeconds = 0
		local baseResetNeutralDelaySeconds = 0
		local onFlagCapture = nil

		local maxScore, scoreAlliance, scoreHorde = 0, 0, 0
		local lastTickTime = 0
		local updateTimer = nil
		local winTimer = nil
		local customModuleWinState = nil

		-- Legacy delta-inference fallback state for modes without basesWidgetID or pointsPerBasePerTick
		local fallbackTickInterval = 0
		local fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
		local fallbackIdleTimer = nil

		local OnAssaultTimerExpired

		local function GetPlayerFaction()
			local factionIndex = GetBattlefieldArenaFaction()
			if factionIndex == 1 then
				return "Alliance"
			elseif factionIndex == 0 then
				return "Horde"
			end
			local faction = UnitFactionGroup("player")
			return faction
		end
		mod.GetPlayerFaction = GetPlayerFaction

		local function GetFactionBarStyle(faction)
			if faction == "Alliance" then
				return 132486, "colorAlliance" -- Interface/Icons/INV_BannerPVP_02
			elseif faction == "Horde" then
				return 132485, "colorHorde" -- Interface/Icons/INV_BannerPVP_01
			end
			return 136001, "colorOther" -- Interface/Icons/spell_misc_hellifrepvpcombatmorale
		end

		local function FormatTooltipTime(seconds)
			local rounded = floor(max(0, seconds) + 0.5)
			return format("%d:%02d", floor(rounded / 60), rounded % 60)
		end

		local function StopWinConditionBar()
			winTimer = CancelTimer(winTimer)
			customModuleWinState = nil
			if activeMod then
				activeMod:StopBarByData("capping:wincondition", true)
			end
		end

		local function StopFinalScoreBar(targetMod)
			local modInstance = targetMod or activeMod
			if modInstance then
				modInstance:StopBarByData("capping:finalscore", true)
			end
		end

		local function StartFinalScoreBar(targetMod, finalScoreText, duration, faction)
			local modInstance = targetMod or activeMod
			if not modInstance then return end
			modInstance:StopBarByData("capping:finalscore", true)
			if duration and duration <= 0 then return end
			local icon, colorid = GetFactionBarStyle(faction)
			local bar = modInstance:StartBar(finalScoreText, duration or 3600, icon, colorid)
			bar:Set("capping:finalscore", true)
			if englishFinalScore then
				bar:Set("capping:englishname", englishFinalScore)
			end
			if not duration then
				ConfigurePausedBar(bar, true)
			end
		end

		local function UpdateFinalScoreBar(finalScoreAlliance, finalScoreHorde, duration, winningFaction, driftTolerance)
			if not activeMod then return end
			if duration and duration <= 0 then
				StopFinalScoreBar()
				return
			end
			local finalScoreText = format(L.finalScore, finalScoreAlliance, finalScoreHorde)
			local _, colorid = GetFactionBarStyle(winningFaction)
			local existingBar = activeMod:GetBarByData("capping:finalscore", true)
			local isPaused = not duration
			if not existingBar or (not existingBar.paused) ~= (not isPaused) or existingBar:GetLabel() ~= finalScoreText or existingBar:Get("capping:colorid") ~= colorid then
				StartFinalScoreBar(activeMod, finalScoreText, duration, winningFaction)
			elseif duration then
				local remainingTime = existingBar:GetRemainingTime()
				if abs(duration - remainingTime) > (driftTolerance or 1) then
					-- Server score ticks can vary slightly (e.g. ~1016ms or ~2016ms),
					-- causing long unchanged stretches to drift unless we re-sync the bar duration.
					existingBar:SetDuration(duration)
					frame.RearrangeBars()
				end
			end
		end

		local function GetTimeUntilNextTick(tickInterval)
			local elapsedSinceTick = lastTickTime > 0 and (GetTime() - lastTickTime) or -1
			if elapsedSinceTick >= 0 and elapsedSinceTick < tickInterval + 0.5 then
				return max(0.05, tickInterval - elapsedSinceTick)
			end
			return tickInterval * 0.5
		end

		local function GetPendingBaseTimes(faction)
			local factionColor = faction == "Alliance" and "colorAlliance" or "colorHorde"
			local pendingBaseTimes = {}
			for bar in next, activeBars do
				if bar:Get("capping:poiid") and bar:Get("capping:colorid") == factionColor then
					local remainingTime = bar:GetRemainingTime()
					if remainingTime and remainingTime > 0 then
						pendingBaseTimes[#pendingBaseTimes + 1] = remainingTime
					end
				end
			end
			if #pendingBaseTimes > 1 then
				table.sort(pendingBaseTimes)
			end
			return pendingBaseTimes
		end

		function API:GetPendingBaseTimes(faction)
			return GetPendingBaseTimes(faction)
		end

		local function CountMatchingIcons(icons, targetState)
			local count = 0
			for i = 1, #icons do
				if icons[i].iconState == targetState then
					count = count + 1
				end
			end
			return count
		end

		local function ReadBasesWidget()
			if not basesWidgetID then
				return nil, nil
			end
			local widgetData = GetDoubleStateIconRowVisualizationInfo(basesWidgetID)
			if not widgetData or widgetData.shownState ~= 1 or not widgetData.leftIcons or not widgetData.rightIcons then
				return nil, nil
			end
			local basesAlliance = CountMatchingIcons(widgetData.leftIcons, basesIconState)
			local basesHorde = CountMatchingIcons(widgetData.rightIcons, basesIconState)
			return basesAlliance, basesHorde
		end

		local function ParseClassicScoreText(text)
			local scoreStr, maxStr = strmatch(text, "%d+[^%d]+(%d+)[^%d]+(%d+)") -- e.g. "Bases: 2  Victory Points: 500/1600"
			if not scoreStr then
				scoreStr, maxStr = strmatch(text, "(%d+)[^%d]+(%d+)") -- e.g. "500/1600"
			end
			if scoreStr then
				return tonumber(scoreStr), tonumber(maxStr)
			end
			return nil, nil
		end

		local function ReadScoreWidget(widgetInfo)
			local id = widgetInfo and widgetInfo.widgetID
			if (scoreWidgetID and (not id or id == scoreWidgetID)) or (id and scoreWidgetIDs and scoreWidgetIDs[id]) then
				local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(id or scoreWidgetID)
				if widgetData and widgetData.leftBarMax and widgetData.leftBarMax > 0 then
					scoreWidgetID = id or scoreWidgetID
					return widgetData.leftBarValue, widgetData.rightBarValue, widgetData.leftBarMax
				end
			elseif allianceWidgetID and (id == allianceWidgetID or id == hordeWidgetID) then
				local allianceTbl = GetIconAndTextWidgetVisualizationInfo(allianceWidgetID)
				local hordeTbl = GetIconAndTextWidgetVisualizationInfo(hordeWidgetID)
				if allianceTbl and allianceTbl.text and hordeTbl and hordeTbl.text then
					local allianceScore, allianceMaxScore = ParseClassicScoreText(allianceTbl.text)
					local hordeScore = ParseClassicScoreText(hordeTbl.text)
					if allianceScore and hordeScore and allianceMaxScore and allianceMaxScore > 0 then
						return allianceScore, hordeScore, allianceMaxScore
					end
				end
			end
			return nil
		end

		local function GetTimeLeftToAssaultBase(targetBaseCount, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
			local totalBases = #pointsPerBasePerSecond
			local losingTargetRate = pointsPerBasePerSecond[targetBaseCount]
			local winningRemainingRate = pointsPerBasePerSecond[totalBases - targetBaseCount] or 0
			local remainingWinning, remainingLosing = winningScoreRemaining, losingScoreRemaining
			local activeWinningBases, activeLosingBases = winningBases, losingBases
			local winningPendingBaseIndex, losingPendingBaseIndex = 1, 1
			local segmentStart = 0
			local bestFinishTime = nil

			while remainingWinning > 0 do
				while winningPendingBaseTimes and winningPendingBaseTimes[winningPendingBaseIndex] and winningPendingBaseTimes[winningPendingBaseIndex] <= segmentStart do
					activeWinningBases = activeWinningBases + 1
					winningPendingBaseIndex = winningPendingBaseIndex + 1
				end
				while losingPendingBaseTimes and losingPendingBaseTimes[losingPendingBaseIndex] and losingPendingBaseTimes[losingPendingBaseIndex] <= segmentStart do
					activeLosingBases = activeLosingBases + 1
					losingPendingBaseIndex = losingPendingBaseIndex + 1
				end

				local nextWinningPendingBase = winningPendingBaseTimes and winningPendingBaseTimes[winningPendingBaseIndex]
				local nextLosingPendingBase = losingPendingBaseTimes and losingPendingBaseTimes[losingPendingBaseIndex]
				local nextBreak = nextWinningPendingBase and nextLosingPendingBase and min(nextWinningPendingBase, nextLosingPendingBase) or nextWinningPendingBase or nextLosingPendingBase
				local segmentWinningRate = pointsPerBasePerSecond[min(totalBases, activeWinningBases)] or 0
				local segmentLosingRate = pointsPerBasePerSecond[min(totalBases, activeLosingBases)] or 0
				if not nextBreak and segmentWinningRate == 0 then
					break
				end

				local reachesNextBreak = nextBreak and (segmentWinningRate == 0 or (nextBreak - segmentStart) < remainingWinning / segmentWinningRate)
				local segmentLength = reachesNextBreak and (nextBreak - segmentStart) or (remainingWinning / segmentWinningRate)
				local effectiveLosingRate = min(segmentLosingRate, losingTargetRate)
				local afterCaptureMargin = (losingTargetRate * remainingWinning - winningRemainingRate * remainingLosing) - baseCaptureTimeSeconds * winningRemainingRate * (losingTargetRate - effectiveLosingRate)
				local afterCaptureDecay = losingTargetRate * segmentWinningRate - winningRemainingRate * segmentLosingRate
				local segmentBestOffset = nil

				if afterCaptureDecay > 0 then
					if afterCaptureMargin > 0 then
						segmentBestOffset = min(segmentLength, afterCaptureMargin / afterCaptureDecay)
					end
				elseif afterCaptureMargin - afterCaptureDecay * segmentLength > 0 then
					segmentBestOffset = segmentLength
				end

				if effectiveLosingRate > 0 then
					local duringCaptureMargin = effectiveLosingRate * remainingWinning - winningRemainingRate * remainingLosing
					local duringCaptureDecay = effectiveLosingRate * segmentWinningRate - winningRemainingRate * segmentLosingRate
					local duringCaptureOffset = nil
					if duringCaptureDecay > 0 then
						if duringCaptureMargin > 0 then
							duringCaptureOffset = min(segmentLength, duringCaptureMargin / duringCaptureDecay)
						end
					elseif duringCaptureMargin - duringCaptureDecay * segmentLength > 0 then
						duringCaptureOffset = segmentLength
					end
					if duringCaptureOffset and (not segmentBestOffset or duringCaptureOffset > segmentBestOffset) then
						segmentBestOffset = duringCaptureOffset
					end
				end

				if segmentBestOffset then
					bestFinishTime = segmentStart + segmentBestOffset
				end

				if not reachesNextBreak then
					break
				end

				remainingWinning = remainingWinning - segmentWinningRate * segmentLength
				remainingLosing = max(0, remainingLosing - segmentLosingRate * segmentLength)
				segmentStart = nextBreak
			end

			if bestFinishTime then
				local assaultDeadline = bestFinishTime - baseAssaultFlagCastTimeSeconds
				if assaultDeadline > 0.05 then
					return assaultDeadline
				end
			end
			return nil
		end

		local function GetMinBasesNeededToWin(winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
			local totalBases = #pointsPerBasePerSecond
			for baseCount = 1, totalBases do
				local assaultDeadline = GetTimeLeftToAssaultBase(baseCount, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
				if assaultDeadline then
					return baseCount, assaultDeadline
				end
			end
			return nil, nil
		end

		local function AddWinTooltipHeader(tooltipFrame, losingFaction, currentScoreAlliance, currentScoreHorde, finalScoreAlliance, finalScoreHorde, finalTime)
			local losingName = losingFaction == "Alliance" and L.alliance or L.horde
			local title = format(L.tooltipWinConditions, losingName)
			if losingFaction == "Alliance" then
				tooltipFrame:AddLine(title, 0.3, 0.65, 1)
			else
				tooltipFrame:AddLine(title, 1, 0.3, 0.3)
			end

			local currentText = format(L.tooltipCurrentScore, currentScoreAlliance, currentScoreHorde)
			if finalScoreAlliance and finalScoreHorde then
				local finalText = format(L.finalScore, finalScoreAlliance, finalScoreHorde)
				if finalTime then
					local finalTimeText = FormatTooltipTime(finalTime)
					finalText = format("%s (%s)", finalText, finalTimeText)
				end
				tooltipFrame:AddDoubleLine(currentText, finalText, 0.8, 0.8, 0.8, 1, 1, 1)
			else
				tooltipFrame:AddLine(currentText, 0.8, 0.8, 0.8)
			end
			tooltipFrame:AddLine(" ")
		end

		local function AddWinTooltipStatus(tooltipFrame, minBasesNeeded, totalBases)
			if not minBasesNeeded then
				tooltipFrame:AddLine(L.tooltipNoComeback, 1, 0.4, 0.4)
				return false
			end
			local majorityBases = floor(totalBases * 0.5) + 1
			if minBasesNeeded > majorityBases then
				local notEnoughText = format(L.tooltipBasesNotEnough, minBasesNeeded - 1)
				tooltipFrame:AddLine(notEnoughText, 1, 0.4, 0.4)
			end
			return true
		end

		local function AddWinTooltipRow(tooltipFrame, baseCount, minBasesNeeded, rightText)
			local leftText = format(L.tooltipBasesCount, baseCount)
			if baseCount == minBasesNeeded then
				tooltipFrame:AddDoubleLine(leftText, rightText, 1, 0.82, 0, 0.2, 1, 0.2)
			else
				tooltipFrame:AddDoubleLine(leftText, rightText, 1, 1, 1, 0.9, 0.9, 0.9)
			end
		end

		local function UpdateWinConditionBar(winningFaction, losingFaction, minBasesNeeded, deadline, forceRestart, tooltipFunc)
			local playerFaction = GetPlayerFaction()
			local isPlayerWinning = winningFaction == playerFaction
			local isOutcome = not minBasesNeeded
			local isMaxBases = minBasesNeeded and totalNumberOfBases and minBasesNeeded >= totalNumberOfBases
			local isPaused = (isOutcome or not deadline or isMaxBases) and true or false

			local mode, barFaction, label, englishLabel
			if isOutcome then
				mode = isPlayerWinning and "won" or "lost"
				barFaction = playerFaction
				label = isPlayerWinning and L.youveWon or L.youveLost
			else
				mode = isPlayerWinning and "enemy" or "you"
				barFaction = losingFaction
				label = format(isPlayerWinning and L.enemyNeedsBases or L.youNeedBases, minBasesNeeded)
				if isPlayerWinning and isEnemyNeedsBasesTranslated then
					englishLabel = minBasesNeeded == 1 and "Enemy needs 1 base" or format("Enemy needs %d bases", minBasesNeeded)
				elseif not isPlayerWinning and isYouNeedBasesTranslated then
					englishLabel = minBasesNeeded == 1 and "You need 1 base" or format("You need %d bases", minBasesNeeded)
				end
			end

			local icon, colorid = GetFactionBarStyle(barFaction)
			local bar = activeMod:GetBarByData("capping:wincondition", true)
			if bar and (not bar.paused) == (not isPaused) and bar:Get("capping:winmode") == mode and bar:Get("capping:winbases") == minBasesNeeded and bar:Get("capping:colorid") == colorid then
				if isPaused then
					if deadline then
						CancelTimer(winTimer)
						winTimer = NewTimer(deadline + 0.05, OnAssaultTimerExpired)
					end
					return
				elseif not forceRestart then
					local remainingTime = bar:GetRemainingTime()
					-- Should prevent another < 2s win condition bar appearing when the bar needs to change from e.g. 3 to 4 bases needed.
					if abs(deadline - remainingTime) > (remainingTime < 5 and 0.1 or 1) then
						bar:SetDuration(deadline)
						frame.RearrangeBars()
						CancelTimer(winTimer)
						winTimer = NewTimer(deadline + 0.05, OnAssaultTimerExpired)
					end
					return
				end
			end

			winTimer = CancelTimer(winTimer)
			activeMod:StopBarByData("capping:wincondition", true)
			local newBar = activeMod:StartBar(label, isPaused and 3600 or deadline, icon, colorid)
			if englishLabel then
				newBar:Set("capping:englishname", englishLabel)
			end
			if isPaused then
				ConfigurePausedBar(newBar, not isOutcome)
			end
			newBar:Set("capping:wincondition", true)
			newBar:Set("capping:winmode", mode)
			if minBasesNeeded then
				newBar:Set("capping:winbases", minBasesNeeded)
			end
			activeMod:SetBarTooltip(newBar, tooltipFunc)

			if deadline then
				winTimer = NewTimer(deadline + 0.05, OnAssaultTimerExpired)
			end
		end

		local function AddWinTooltipLines(tooltipFrame, losingFaction, currentScoreAlliance, currentScoreHorde, finalScoreAlliance, finalScoreHorde, finalDuration, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes, minBasesNeeded, minDeadline)
			local rates = pointsPerBasePerSecond
			AddWinTooltipHeader(tooltipFrame, losingFaction, currentScoreAlliance, currentScoreHorde, finalScoreAlliance, finalScoreHorde, finalDuration)
			if not AddWinTooltipStatus(tooltipFrame, minBasesNeeded, #rates) then
				return
			end
			for baseCount = minBasesNeeded, #rates do
				local assaultDeadline = baseCount == minBasesNeeded and minDeadline or GetTimeLeftToAssaultBase(baseCount, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
				if assaultDeadline then
					local losingTargetRate = rates[baseCount]
					local winDuration = losingTargetRate > 0 and (losingScoreRemaining / losingTargetRate) or 0
					local assaultDeadlineText = FormatTooltipTime(assaultDeadline)
					local winDurationText = FormatTooltipTime(winDuration)
					local rightText = format(L.tooltipWinConditionRow, assaultDeadlineText, winDurationText)
					AddWinTooltipRow(tooltipFrame, baseCount, minBasesNeeded, rightText)
				end
			end
		end

		local function EstimateRemainingScoresAndTime()
			local elapsed = max(0, GetTime() - customModuleWinState.timestamp)
			local rateAlliance = pointsPerBasePerSecond[customModuleWinState.basesAlliance] or 0
			local rateHorde = pointsPerBasePerSecond[customModuleWinState.basesHorde] or 0
			-- Keep remaining > 0 until real score updates confirm maxScore, so the bar doesn't vanish early (e.g. 1990/2000)
			return max(0.01, customModuleWinState.scoreRemainingAlliance - rateAlliance * elapsed),
				max(0.01, customModuleWinState.scoreRemainingHorde - rateHorde * elapsed),
				max(0, customModuleWinState.finalDuration - elapsed)
		end

		local function OrderByWinningFaction(winningFaction, remainingAlliance, remainingHorde, basesAlliance, basesHorde, pendingAlliance, pendingHorde)
			if winningFaction == "Alliance" then
				return "Horde", remainingAlliance, remainingHorde, basesAlliance, basesHorde, pendingAlliance, pendingHorde
			end
			return "Alliance", remainingHorde, remainingAlliance, basesHorde, basesAlliance, pendingHorde, pendingAlliance
		end

		local function PredictFinalScore(currentScoreAlliance, currentScoreHorde, targetScore, increaseAlliance, increaseHorde, firstTickDelay, tickInterval)
			local ticksToWinAlliance = increaseAlliance > 0 and ceil((targetScore - currentScoreAlliance) / increaseAlliance) or 10000
			local ticksToWinHorde = increaseHorde > 0 and ceil((targetScore - currentScoreHorde) / increaseHorde) or 10000
			if ticksToWinAlliance >= 10000 and ticksToWinHorde >= 10000 then
				return nil
			end
			local finalScoreAlliance, finalScoreHorde = targetScore, targetScore
			local winningTicks, winningFaction
			if ticksToWinHorde < ticksToWinAlliance then
				finalScoreAlliance = currentScoreAlliance + (ticksToWinHorde * increaseAlliance)
				winningTicks, winningFaction = ticksToWinHorde, "Horde"
			elseif ticksToWinAlliance < ticksToWinHorde then
				finalScoreHorde = currentScoreHorde + (ticksToWinAlliance * increaseHorde)
				winningTicks, winningFaction = ticksToWinAlliance, "Alliance"
			else
				winningTicks = ticksToWinAlliance
			end
			local finalDuration = firstTickDelay + (winningTicks - 1) * tickInterval
			return finalScoreAlliance, finalScoreHorde, finalDuration, winningFaction
		end

		local function BuildCustomModuleWinTooltip(tooltipFrame)
			if not customModuleWinState or not pointsPerBasePerSecond then return end
			local scoreRemainingAlliance, scoreRemainingHorde, remainingFinalDuration = EstimateRemainingScoresAndTime()
			local targetScore = customModuleWinState.maxScore
			local currentScoreAlliance = max(0, min(targetScore, floor(targetScore - scoreRemainingAlliance + 0.5)))
			local currentScoreHorde = max(0, min(targetScore, floor(targetScore - scoreRemainingHorde + 0.5)))
			local alliancePendingBaseTimes = GetPendingBaseTimes("Alliance")
			local hordePendingBaseTimes = GetPendingBaseTimes("Horde")

			local losingFaction, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes = OrderByWinningFaction(customModuleWinState.winningFaction, scoreRemainingAlliance, scoreRemainingHorde, customModuleWinState.basesAlliance, customModuleWinState.basesHorde, alliancePendingBaseTimes, hordePendingBaseTimes)
			local minBasesNeeded, minDeadline = GetMinBasesNeededToWin(winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
			AddWinTooltipLines(tooltipFrame, losingFaction, currentScoreAlliance, currentScoreHorde, customModuleWinState.finalScoreAlliance, customModuleWinState.finalScoreHorde, remainingFinalDuration, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes, minBasesNeeded, minDeadline)
		end

		local function UpdateCustomModuleWinCondition(state)
			local rates = pointsPerBasePerSecond
			if not state or not rates or not activeMod or not state.winningFaction or state.maxScore <= 0 or state.scoreRemainingAlliance <= 0 or state.scoreRemainingHorde <= 0 then
				StopWinConditionBar()
				return
			end

			local alliancePendingBaseTimes = GetPendingBaseTimes("Alliance")
			local hordePendingBaseTimes = GetPendingBaseTimes("Horde")
			local winningFaction = state.winningFaction
			local losingFaction, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes = OrderByWinningFaction(winningFaction, state.scoreRemainingAlliance, state.scoreRemainingHorde, state.basesAlliance, state.basesHorde, alliancePendingBaseTimes, hordePendingBaseTimes)

			local minBasesNeeded, deadline = GetMinBasesNeededToWin(winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
			local currentTime = GetTime()

			customModuleWinState = {
				timestamp = currentTime,
				maxScore = state.maxScore,
				scoreRemainingAlliance = state.scoreRemainingAlliance,
				scoreRemainingHorde = state.scoreRemainingHorde,
				basesAlliance = state.basesAlliance,
				basesHorde = state.basesHorde,
				winningFaction = winningFaction,
				finalScoreAlliance = state.finalScoreAlliance,
				finalScoreHorde = state.finalScoreHorde,
				finalDuration = state.finalDuration,
			}

			UpdateWinConditionBar(winningFaction, losingFaction, minBasesNeeded, deadline, state.forceRestart, BuildCustomModuleWinTooltip)
		end

		local function ReevaluateCustomModuleWinState(forceRestart)
			if not customModuleWinState or not pointsPerBasePerSecond then return end
			local scoreRemainingAlliance, scoreRemainingHorde, remainingFinalDuration = EstimateRemainingScoresAndTime()
			UpdateCustomModuleWinCondition({
				maxScore = customModuleWinState.maxScore,
				winningFaction = customModuleWinState.winningFaction,
				scoreRemainingAlliance = scoreRemainingAlliance,
				scoreRemainingHorde = scoreRemainingHorde,
				basesAlliance = customModuleWinState.basesAlliance,
				basesHorde = customModuleWinState.basesHorde,
				finalScoreAlliance = customModuleWinState.finalScoreAlliance,
				finalScoreHorde = customModuleWinState.finalScoreHorde,
				finalDuration = remainingFinalDuration,
				forceRestart = forceRestart,
			})
		end

		local function CountPendingBasesFinishedBy(pendingBaseTimes, tickTime)
			local count = 0
			for i = 1, #pendingBaseTimes do
				if pendingBaseTimes[i] + 0.1 <= tickTime then
					count = count + 1
				end
			end
			return count
		end

		local function PredictNormalScore()
			local currentScoreAlliance, currentScoreHorde, targetScore = ReadScoreWidget()
			if not currentScoreAlliance or currentScoreAlliance >= targetScore or currentScoreHorde >= targetScore then
				return nil
			end
			local currentBasesAlliance, currentBasesHorde = ReadBasesWidget()
			if not currentBasesAlliance then
				return nil
			end
			local alliancePendingBaseTimes = GetPendingBaseTimes("Alliance")
			local hordePendingBaseTimes = GetPendingBaseTimes("Horde")
			if currentBasesAlliance == 0 and currentBasesHorde == 0 and #alliancePendingBaseTimes == 0 and #hordePendingBaseTimes == 0 then
				return nil
			end

			local tickInterval = tickIntervalSeconds or 2
			local maxKnownBases = #pointsPerBasePerTick
			local nextTick = GetTimeUntilNextTick(tickInterval)
			local lastPendingBaseTime = max(alliancePendingBaseTimes[#alliancePendingBaseTimes] or 0, hordePendingBaseTimes[#hordePendingBaseTimes] or 0)

			local simulatedScoreAlliance, simulatedScoreHorde = currentScoreAlliance, currentScoreHorde
			local tickTime = nextTick
			local finalScoreAlliance, finalScoreHorde, finalDuration, winningFaction

			if lastPendingBaseTime > 0 then
				while tickTime <= lastPendingBaseTime + 0.1 do
					local landedAlliance = CountPendingBasesFinishedBy(alliancePendingBaseTimes, tickTime)
					local landedHorde = CountPendingBasesFinishedBy(hordePendingBaseTimes, tickTime)
					local basesAlliance = min(maxKnownBases, currentBasesAlliance + landedAlliance)
					local basesHorde = min(maxKnownBases, currentBasesHorde + landedHorde)
					if basesAlliance > 0 then
						simulatedScoreAlliance = simulatedScoreAlliance + pointsPerBasePerTick[basesAlliance]
					end
					if basesHorde > 0 then
						simulatedScoreHorde = simulatedScoreHorde + pointsPerBasePerTick[basesHorde]
					end
					if simulatedScoreAlliance >= targetScore or simulatedScoreHorde >= targetScore then
						finalDuration = tickTime
						if simulatedScoreAlliance >= targetScore and simulatedScoreHorde >= targetScore then
							finalScoreAlliance, finalScoreHorde = targetScore, targetScore
						elseif simulatedScoreHorde >= targetScore then
							finalScoreAlliance, finalScoreHorde, winningFaction = simulatedScoreAlliance, targetScore, "Horde"
						else
							finalScoreAlliance, finalScoreHorde, winningFaction = targetScore, simulatedScoreHorde, "Alliance"
						end
						break
					end
					tickTime = tickTime + tickInterval
				end
			end

			if not finalDuration then
				local postBasesAlliance = min(maxKnownBases, currentBasesAlliance + #alliancePendingBaseTimes)
				local postBasesHorde = min(maxKnownBases, currentBasesHorde + #hordePendingBaseTimes)
				local postIncreaseAlliance = postBasesAlliance > 0 and pointsPerBasePerTick[postBasesAlliance] or 0
				local postIncreaseHorde = postBasesHorde > 0 and pointsPerBasePerTick[postBasesHorde] or 0
				finalScoreAlliance, finalScoreHorde, finalDuration, winningFaction = PredictFinalScore(simulatedScoreAlliance, simulatedScoreHorde, targetScore, postIncreaseAlliance, postIncreaseHorde, tickTime, tickInterval)
				if not finalDuration then
					return nil
				end
			end

			local losingFaction, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes
			local minBasesNeeded, deadline
			if pointsPerBasePerSecond and winningFaction then
				local elapsedIntoTick = tickInterval - nextTick
				local currentRateAlliance = pointsPerBasePerSecond[min(#pointsPerBasePerSecond, currentBasesAlliance)] or 0
				local currentRateHorde = pointsPerBasePerSecond[min(#pointsPerBasePerSecond, currentBasesHorde)] or 0
				local actualRemainingAlliance = max(0.01, (targetScore - currentScoreAlliance) - currentRateAlliance * elapsedIntoTick)
				local actualRemainingHorde = max(0.01, (targetScore - currentScoreHorde) - currentRateHorde * elapsedIntoTick)
				losingFaction, winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes = OrderByWinningFaction(winningFaction, actualRemainingAlliance, actualRemainingHorde, currentBasesAlliance, currentBasesHorde, alliancePendingBaseTimes, hordePendingBaseTimes)
				minBasesNeeded, deadline = GetMinBasesNeededToWin(winningScoreRemaining, losingScoreRemaining, winningBases, losingBases, winningPendingBaseTimes, losingPendingBaseTimes)
			end

			return {
				currentScoreAlliance = currentScoreAlliance,
				currentScoreHorde = currentScoreHorde,
				finalScoreAlliance = finalScoreAlliance,
				finalScoreHorde = finalScoreHorde,
				finalDuration = finalDuration,
				winningFaction = winningFaction,
				losingFaction = losingFaction,
				winningScoreRemaining = winningScoreRemaining,
				losingScoreRemaining = losingScoreRemaining,
				winningBases = winningBases,
				losingBases = losingBases,
				winningPendingBaseTimes = winningPendingBaseTimes,
				losingPendingBaseTimes = losingPendingBaseTimes,
				minBasesNeeded = minBasesNeeded,
				deadline = deadline,
			}
		end

		local function BuildNormalWinTooltip(tooltipFrame)
			if not pointsPerBasePerSecond then return end
			local state = PredictNormalScore()
			if not state or not state.winningFaction then return end
			AddWinTooltipLines(tooltipFrame, state.losingFaction, state.currentScoreAlliance, state.currentScoreHorde, state.finalScoreAlliance, state.finalScoreHorde, state.finalDuration, state.winningScoreRemaining, state.losingScoreRemaining, state.winningBases, state.losingBases, state.winningPendingBaseTimes, state.losingPendingBaseTimes, state.minBasesNeeded, state.deadline)
		end

		local function UpdateNormalScoreBars(forceWinRestart)
			local state = PredictNormalScore()
			if not state then
				StopFinalScoreBar()
				StopWinConditionBar()
				return
			end

			UpdateFinalScoreBar(state.finalScoreAlliance, state.finalScoreHorde, state.finalDuration, state.winningFaction, 1)

			if pointsPerBasePerSecond then
				if not state.winningFaction then
					StopWinConditionBar()
				else
					UpdateWinConditionBar(state.winningFaction, state.losingFaction, state.minBasesNeeded, state.deadline, forceWinRestart, BuildNormalWinTooltip)
				end
			end
		end

		local function CountActiveBlitzScoreTimers(timers, tickTime)
			local count = 0
			for i = 1, #timers do
				if timers[i] > tickTime + 0.1 then
					count = count + 1
				end
			end
			return count
		end

		local function CountActiveBlitzPendingBases(pendingBaseTimes, tickTime)
			local count = 0
			for i = 1, #pendingBaseTimes do
				local captureTime = pendingBaseTimes[i]
				if tickTime >= captureTime + 0.1 and captureTime + blitzBaseScoreTimeSeconds > tickTime + 0.1 then
					count = count + 1
				end
			end
			return count
		end

		local function GetBlitzComebackTime(losingScore, targetScore, endDuration, nextTick, tickInterval, losingScoreTimers, losingPendingBaseTimes, availableTimes, maxSimultaneousBases)
			local simulatedScore = losingScore
			local tickTime = nextTick
			local peakActiveBases = 0
			while tickTime < endDuration - 0.1 do
				local activeBases = CountActiveBlitzScoreTimers(losingScoreTimers, tickTime) + CountActiveBlitzPendingBases(losingPendingBaseTimes, tickTime) + CountPendingBasesFinishedBy(availableTimes, tickTime)
				if activeBases > maxSimultaneousBases then
					activeBases = maxSimultaneousBases
				end
				if activeBases > peakActiveBases then
					peakActiveBases = activeBases
				end
				if activeBases > 0 then
					simulatedScore = simulatedScore + pointsPerBasePerTick[activeBases]
					if simulatedScore >= targetScore then
						return tickTime, peakActiveBases
					end
				end
				tickTime = tickTime + tickInterval
			end
			return nil, peakActiveBases
		end

		local function GetBlitzWinBaseCount(winningScoreRemaining, losingScoreRemaining)
			local totalBases = #pointsPerBasePerTick
			for baseCount = 1, totalBases - 1 do
				local losingTickPoints = pointsPerBasePerTick[baseCount]
				local winningRemainingTickPoints = pointsPerBasePerTick[totalBases - baseCount]
				if losingTickPoints * winningScoreRemaining > winningRemainingTickPoints * losingScoreRemaining then
					return baseCount
				end
			end
			return totalBases
		end

		local function PredictBlitzScore()
			local currentScoreAlliance, currentScoreHorde, targetScore = ReadScoreWidget()
			if not currentScoreAlliance or currentScoreAlliance >= targetScore or currentScoreHorde >= targetScore then
				return nil
			end
			local totalBases = #pointsPerBasePerTick

			local resetTimers = {}
			local allianceScoreTimers, hordeScoreTimers = {}, {}
			local alliancePendingBaseTimes, hordePendingBaseTimes = {}, {}
			local maxDuration = 0
			for bar in next, activeBars do
				if bar:Get("capping:poireset") then
					local remainingTime = bar:GetRemainingTime()
					if remainingTime and remainingTime > 0.1 then
						local colorid = bar:Get("capping:colorid")
						local scoringRemaining = remainingTime - baseResetNeutralDelaySeconds
						resetTimers[#resetTimers + 1] = remainingTime
						if scoringRemaining > 0.1 then
							if colorid == "colorAlliance" then
								allianceScoreTimers[#allianceScoreTimers + 1] = scoringRemaining
							elseif colorid == "colorHorde" then
								hordeScoreTimers[#hordeScoreTimers + 1] = scoringRemaining
							end
							if scoringRemaining > maxDuration then
								maxDuration = scoringRemaining
							end
						end
					end
				elseif bar:Get("capping:poiid") then
					local remainingTime = bar:GetRemainingTime()
					if remainingTime and remainingTime > 0.1 then
						local colorid = bar:Get("capping:colorid")
						if colorid == "colorAlliance" then
							alliancePendingBaseTimes[#alliancePendingBaseTimes + 1] = remainingTime
						elseif colorid == "colorHorde" then
							hordePendingBaseTimes[#hordePendingBaseTimes + 1] = remainingTime
						end
						local pendingBaseScoreEnd = remainingTime + blitzBaseScoreTimeSeconds
						if pendingBaseScoreEnd > maxDuration then
							maxDuration = pendingBaseScoreEnd
						end
					end
				end
			end

			local tickInterval = tickIntervalSeconds or 2
			local nextTick = GetTimeUntilNextTick(tickInterval)

			local projectedScoreAlliance, projectedScoreHorde = currentScoreAlliance, currentScoreHorde
			local endDuration = maxDuration
			local reachedMax = false
			if maxDuration > 0 then
				local tickTime = nextTick
				while tickTime < maxDuration - 0.1 do
					local basesAlliance = CountActiveBlitzScoreTimers(allianceScoreTimers, tickTime) + CountActiveBlitzPendingBases(alliancePendingBaseTimes, tickTime)
					local basesHorde = CountActiveBlitzScoreTimers(hordeScoreTimers, tickTime) + CountActiveBlitzPendingBases(hordePendingBaseTimes, tickTime)
					if basesAlliance > 0 then
						projectedScoreAlliance = min(targetScore, projectedScoreAlliance + pointsPerBasePerTick[min(basesAlliance, totalBases)])
					end
					if basesHorde > 0 then
						projectedScoreHorde = min(targetScore, projectedScoreHorde + pointsPerBasePerTick[min(basesHorde, totalBases)])
					end
					if projectedScoreAlliance >= targetScore or projectedScoreHorde >= targetScore then
						endDuration = tickTime
						reachedMax = true
						break
					end
					tickTime = tickTime + tickInterval
				end
			end

			local winningFaction, losingFaction, losingScoreRemaining, minBasesNeeded, winTimes
			local maxBases = totalBases
			if reachedMax then
				if not (projectedScoreAlliance >= targetScore and projectedScoreHorde >= targetScore) then
					local losingScore, losingPendingBaseTimes, winningPendingBaseTimes
					local losingScoreTimers, winningScoreTimers, lockedWinningScore, projectedLosingScore
					if projectedScoreHorde >= targetScore then
						winningFaction, losingFaction = "Horde", "Alliance"
						losingScore = currentScoreAlliance
						projectedLosingScore, lockedWinningScore = projectedScoreAlliance, currentScoreHorde
						winningPendingBaseTimes, losingPendingBaseTimes = hordePendingBaseTimes, alliancePendingBaseTimes
						winningScoreTimers, losingScoreTimers = hordeScoreTimers, allianceScoreTimers
					else
						winningFaction, losingFaction = "Alliance", "Horde"
						losingScore = currentScoreHorde
						projectedLosingScore, lockedWinningScore = projectedScoreHorde, currentScoreAlliance
						winningPendingBaseTimes, losingPendingBaseTimes = alliancePendingBaseTimes, hordePendingBaseTimes
						winningScoreTimers, losingScoreTimers = allianceScoreTimers, hordeScoreTimers
					end
					local lockedPendingBaseTimes = {}
					for i = 1, #winningPendingBaseTimes do
						if winningPendingBaseTimes[i] <= baseAssaultFlagCastTimeSeconds + 0.1 then
							lockedPendingBaseTimes[#lockedPendingBaseTimes + 1] = winningPendingBaseTimes[i]
						end
					end
					local freeBaseCount = max(0, totalBases - #resetTimers - #losingPendingBaseTimes - #lockedPendingBaseTimes)
					local captureDelaySeconds = baseAssaultFlagCastTimeSeconds + baseCaptureTimeSeconds
					local availableTimes = {}
					if captureDelaySeconds < endDuration - 0.1 then
						for _ = 1, freeBaseCount do
							availableTimes[#availableTimes + 1] = captureDelaySeconds
						end
					end
					for i = 1, #resetTimers do
						local readyTime = resetTimers[i] + captureDelaySeconds
						if readyTime < endDuration - 0.1 then
							availableTimes[#availableTimes + 1] = readyTime
						end
					end
					if #availableTimes > 0 then
						for baseCount = 1, totalBases do
							local winTime, peakActiveBases = GetBlitzComebackTime(losingScore, targetScore, endDuration, nextTick, tickInterval, losingScoreTimers, losingPendingBaseTimes, availableTimes, baseCount)
							if peakActiveBases < baseCount then
								maxBases = baseCount - 1
								break
							end
							if winTime then
								if not minBasesNeeded then
									minBasesNeeded = baseCount
									winTimes = {}
								end
								winTimes[baseCount] = winTime
							end
						end
					end
					-- Avoid showing "You've lost" if the winning team only reaches maxScore via an interruptible pending base
					if not minBasesNeeded and #lockedPendingBaseTimes < #winningPendingBaseTimes then
						local tickTime = nextTick
						while tickTime < maxDuration - 0.1 do
							local lockedBases = CountActiveBlitzScoreTimers(winningScoreTimers, tickTime) + CountActiveBlitzPendingBases(lockedPendingBaseTimes, tickTime)
							if lockedBases > 0 then
								lockedWinningScore = min(targetScore, lockedWinningScore + pointsPerBasePerTick[min(lockedBases, totalBases)])
							end
							if lockedWinningScore >= targetScore then
								break
							end
							tickTime = tickTime + tickInterval
						end
						if lockedWinningScore < targetScore then
							losingScoreRemaining = max(1, targetScore - projectedLosingScore)
							minBasesNeeded = GetBlitzWinBaseCount(targetScore - lockedWinningScore, losingScoreRemaining)
							maxBases = totalBases
						end
					end
				end
			elseif projectedScoreAlliance ~= projectedScoreHorde then
				local winningProjectedScore, losingProjectedScore
				if projectedScoreHorde > projectedScoreAlliance then
					winningFaction, losingFaction = "Horde", "Alliance"
					winningProjectedScore, losingProjectedScore = projectedScoreHorde, projectedScoreAlliance
				else
					winningFaction, losingFaction = "Alliance", "Horde"
					winningProjectedScore, losingProjectedScore = projectedScoreAlliance, projectedScoreHorde
				end
				losingScoreRemaining = targetScore - losingProjectedScore
				minBasesNeeded = GetBlitzWinBaseCount(targetScore - winningProjectedScore, losingScoreRemaining)
			end

			return {
				currentScoreAlliance = currentScoreAlliance,
				currentScoreHorde = currentScoreHorde,
				maxDuration = maxDuration,
				projectedScoreAlliance = projectedScoreAlliance,
				projectedScoreHorde = projectedScoreHorde,
				endDuration = endDuration,
				reachedMax = reachedMax,
				winningFaction = winningFaction,
				losingFaction = losingFaction,
				losingScoreRemaining = losingScoreRemaining,
				minBasesNeeded = minBasesNeeded,
				maxBases = maxBases,
				winTimes = winTimes,
			}
		end

		local function BuildBlitzWinTooltip(tooltipFrame)
			if not pointsPerBasePerTick then return end
			local blitzState = PredictBlitzScore()
			if not blitzState or not blitzState.winningFaction then return end

			local finalScoreAlliance = blitzState.maxDuration > 0 and blitzState.projectedScoreAlliance or nil
			local finalScoreHorde = blitzState.maxDuration > 0 and blitzState.projectedScoreHorde or nil
			local finalTime = blitzState.reachedMax and blitzState.endDuration or nil
			AddWinTooltipHeader(tooltipFrame, blitzState.losingFaction, blitzState.currentScoreAlliance, blitzState.currentScoreHorde, finalScoreAlliance, finalScoreHorde, finalTime)

			if not AddWinTooltipStatus(tooltipFrame, blitzState.minBasesNeeded, #pointsPerBasePerTick) then
				return
			end

			local tickInterval = tickIntervalSeconds or 2
			for baseCount = blitzState.minBasesNeeded, blitzState.maxBases do
				local winDuration = blitzState.winTimes and blitzState.winTimes[baseCount]
				if not winDuration then
					local rate = pointsPerBasePerTick[baseCount] / tickInterval
					winDuration = rate > 0 and (blitzState.losingScoreRemaining / rate) or 0
				end
				local winDurationText = FormatTooltipTime(winDuration)
				local rightText = format(L.tooltipBlitzWinIn, winDurationText)
				AddWinTooltipRow(tooltipFrame, baseCount, blitzState.minBasesNeeded, rightText)
			end
		end

		local function UpdateBlitzScoreBars()
			local blitzState = PredictBlitzScore()
			if not blitzState then
				StopFinalScoreBar()
				StopWinConditionBar()
				return
			end

			-- Update win-condition bar before any Final bar early returns
			if not blitzState.winningFaction then
				StopWinConditionBar()
			else
				UpdateWinConditionBar(blitzState.winningFaction, blitzState.losingFaction, blitzState.minBasesNeeded, nil, false, BuildBlitzWinTooltip)
			end

			if blitzState.maxDuration <= 0 then
				StopFinalScoreBar()
				return
			end

			local duration = blitzState.reachedMax and blitzState.endDuration or nil
			UpdateFinalScoreBar(blitzState.projectedScoreAlliance, blitzState.projectedScoreHorde, duration, blitzState.winningFaction, 1.5)
		end

		local function OnFallbackIdleTimeout()
			fallbackIdleTimer = nil
			fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
			StopFinalScoreBar()
		end

		local function UpdateFallbackScoreBar()
			if scoreAlliance >= maxScore or scoreHorde >= maxScore or (fallbackIncreaseAlliance <= 0 and fallbackIncreaseHorde <= 0) then
				StopFinalScoreBar()
				return
			end

			local nextTick = GetTimeUntilNextTick(fallbackTickInterval)
			local finalScoreAlliance, finalScoreHorde, finalDuration, winningFaction = PredictFinalScore(scoreAlliance, scoreHorde, maxScore, fallbackIncreaseAlliance, fallbackIncreaseHorde, nextTick, fallbackTickInterval)
			if finalDuration then
				UpdateFinalScoreBar(finalScoreAlliance, finalScoreHorde, finalDuration, winningFaction, 1)
			end
		end

		local function OnScoreUpdateTimer()
			updateTimer = nil
			if hasBaseResets then
				RestorePendingBlitzResetBars()
			end
			if pointsPerBasePerTick and hasBaseResets then
				UpdateBlitzScoreBars()
			elseif pointsPerBasePerTick and basesWidgetID then
				UpdateNormalScoreBars(false)
			else
				UpdateFallbackScoreBar()
			end
		end

		local function ScheduleScoreUpdate()
			if not updateTimer then
				updateTimer = NewTimer(0.05, OnScoreUpdateTimer)
			end
		end

		function OnAssaultTimerExpired()
			winTimer = nil
			if pointsPerBasePerTick and basesWidgetID and not hasBaseResets then
				UpdateNormalScoreBars(true)
			elseif customModuleWinState and pointsPerBasePerSecond then
				ReevaluateCustomModuleWinState(true)
			end
		end

		function RefreshScoreAndWinBars()
			if pointsPerBasePerTick and (hasBaseResets or basesWidgetID) and activeMod then
				ScheduleScoreUpdate()
			elseif customModuleWinState and pointsPerBasePerSecond then
				ReevaluateCustomModuleWinState(false)
			end
		end

		local function UPDATE_UI_WIDGET(widgetInfo)
			if not widgetInfo then return end
			if hasBaseResets and HasPendingBlitzResetWidget(widgetInfo.widgetID) then
				ScheduleScoreUpdate()
				return
			end
			if pointsPerBasePerTick and basesWidgetID and not hasBaseResets and widgetInfo.widgetID == basesWidgetID then
				ScheduleScoreUpdate()
				return
			end

			local newAlliance, newHorde, newMax = ReadScoreWidget(widgetInfo)
			if not newAlliance then return end
			local currentTime = GetTime()

			if pointsPerBasePerTick and (hasBaseResets or basesWidgetID) then
				local scoreIncreaseAlliance = maxScore > 0 and (newAlliance - scoreAlliance) or 0
				local scoreIncreaseHorde = maxScore > 0 and (newHorde - scoreHorde) or 0
				if maxScore > 0 and scoreIncreaseAlliance == 0 and scoreIncreaseHorde == 0 and newMax == maxScore then
					return
				end
				local isFlagCapture = not hasBaseResets and (scoreIncreaseAlliance > 65 or scoreIncreaseHorde > 65)
				if not isFlagCapture and (scoreIncreaseAlliance > 0 or scoreIncreaseHorde > 0) then
					lastTickTime = currentTime
				end
				maxScore, scoreAlliance, scoreHorde = newMax, newAlliance, newHorde
				if isFlagCapture and onFlagCapture and scoreAlliance < maxScore and scoreHorde < maxScore then
					onFlagCapture()
				end
				if scoreAlliance >= maxScore or scoreHorde >= maxScore then
					updateTimer = CancelTimer(updateTimer)
					if hasBaseResets then
						UpdateBlitzScoreBars()
					else
						UpdateNormalScoreBars(false)
					end
				else
					ScheduleScoreUpdate()
				end
				return
			end

			-- Legacy fallback for modes without basesWidgetID or pointsPerBasePerTick
			if maxScore == 0 then
				lastTickTime = currentTime
				maxScore, scoreAlliance, scoreHorde = newMax, newAlliance, newHorde
				return
			end

			local scoreIncreaseAlliance = newAlliance - scoreAlliance
			local scoreIncreaseHorde = newHorde - scoreHorde
			if scoreIncreaseAlliance == 0 and scoreIncreaseHorde == 0 then return end

			local isFlagCapture = scoreIncreaseAlliance > 65 or scoreIncreaseHorde > 65
			if isFlagCapture or scoreIncreaseAlliance < 0 or scoreIncreaseHorde < 0 or newAlliance >= newMax or newHorde >= newMax then
				-- >65 increase means captured a flag/cart in EotS/DG/Darkspear. Scores can also reduce in old DG
				lastTickTime = currentTime
				maxScore, scoreAlliance, scoreHorde = newMax, newAlliance, newHorde
				fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
				updateTimer = CancelTimer(updateTimer)
				fallbackIdleTimer = CancelTimer(fallbackIdleTimer)
				StopFinalScoreBar()
				if isFlagCapture and onFlagCapture and newAlliance < newMax and newHorde < newMax then
					onFlagCapture()
				end
				return
			end

			local elapsed = currentTime - lastTickTime
			if not tickIntervalSeconds and elapsed > 12 then
				lastTickTime = currentTime
				maxScore, scoreAlliance, scoreHorde = newMax, newAlliance, newHorde
				fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
				updateTimer = CancelTimer(updateTimer)
				return
			end

			if elapsed > 0.5 then
				lastTickTime = currentTime
				maxScore, scoreAlliance, scoreHorde = newMax, newAlliance, newHorde
				fallbackIncreaseAlliance, fallbackIncreaseHorde = scoreIncreaseAlliance, scoreIncreaseHorde
				-- Use verified tick interval if configured, otherwise round elapsed to the nearest second
				fallbackTickInterval = tickIntervalSeconds or max(1, floor(elapsed + 0.5))
				CancelTimer(fallbackIdleTimer)
				fallbackIdleTimer = NewTimer(tickIntervalSeconds and max(6, tickIntervalSeconds * 3) or 12, OnFallbackIdleTimeout)
				ScheduleScoreUpdate()
			else
				-- Both teams tick in two separate events 0.00s apart, merge the second faction into the pending update
				if scoreIncreaseAlliance > 0 then
					scoreAlliance = newAlliance
					fallbackIncreaseAlliance = scoreIncreaseAlliance
				end
				if scoreIncreaseHorde > 0 then
					scoreHorde = newHorde
					fallbackIncreaseHorde = scoreIncreaseHorde
				end
			end
		end

		local function GetTotalPointsPerSecond(pointsPerTick, tickInterval, totalBases)
			if not pointsPerTick or not tickInterval or tickInterval <= 0 then
				return nil
			end
			local count = totalBases or #pointsPerTick
			if count == 0 then
				return nil
			end
			local derived = {}
			for i = 1, count do
				local points = pointsPerTick[i]
				if not points then
					return nil
				end
				derived[i] = points / tickInterval
			end
			return derived
		end

		function API:StartWinCondition(config)
			activeMod = self
			StopWinConditionBar()
			local resets = config.baseResetTimeSeconds and config.baseResetTimeSeconds > 0
			if not config.hasFlagCaps and not resets then
				pointsPerBasePerSecond = config.pointsPerBasePerSecond or GetTotalPointsPerSecond(config.pointsPerBasePerTick, config.tickIntervalSeconds, config.totalNumberOfBases)
			else
				pointsPerBasePerSecond = nil
			end
			totalNumberOfBases = config.totalNumberOfBases
			baseAssaultFlagCastTimeSeconds = config.baseAssaultFlagCastTimeSeconds or 0
		end

		function API:UpdateWinCondition(state)
			UpdateCustomModuleWinCondition(state)
		end

		function API:StopWinCondition()
			StopWinConditionBar()
			activeMod = nil
			pointsPerBasePerSecond = nil
			totalNumberOfBases = nil
			baseAssaultFlagCastTimeSeconds = 0
		end

		function API:StartFinalScoreBar(finalScoreText, duration, faction)
			StartFinalScoreBar(self, finalScoreText, duration, faction)
		end

		function API:StopFinalScoreBar()
			StopFinalScoreBar(self)
		end

		function API:StartScorePredictor(config)
			updateTimer = CancelTimer(updateTimer)
			fallbackIdleTimer = CancelTimer(fallbackIdleTimer)
			lastTickTime, fallbackTickInterval = 0, 0
			maxScore, scoreAlliance, scoreHorde = 0, 0, 0
			fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
			self:StartWinCondition(config)
			tickIntervalSeconds = config.tickIntervalSeconds
			scoreWidgetID = config.widgetID
			scoreWidgetIDs = config.widgetIDs
			allianceWidgetID = config.allianceWidgetID
			hordeWidgetID = config.hordeWidgetID
			basesWidgetID = config.basesWidgetID
			basesIconState = config.basesIconState or 2
			onFlagCapture = config.onFlagCapture
			pointsPerBasePerTick = config.pointsPerBasePerTick
			local resetTimeSeconds = config.baseResetTimeSeconds or 0
			blitzBaseScoreTimeSeconds = config.baseScoreTimeSeconds or resetTimeSeconds
			hasBaseResets = resetTimeSeconds > 0
			baseResetNeutralDelaySeconds = (hasBaseResets and blitzBaseScoreTimeSeconds > 0) and max(0, resetTimeSeconds - blitzBaseScoreTimeSeconds) or 0

			self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
			if pointsPerBasePerTick and (hasBaseResets or basesWidgetID) then
				local initialAlliance, initialHorde, initialMax = ReadScoreWidget()
				if initialAlliance then
					maxScore, scoreAlliance, scoreHorde = initialMax, initialAlliance, initialHorde
				end
				-- Wait 0.05s so UPDATE_UI_WIDGET events queued during a /reload loading screen are ignored
				ScheduleScoreUpdate()
			end
		end

		function API:StopScorePredictor()
			updateTimer = CancelTimer(updateTimer)
			fallbackIdleTimer = CancelTimer(fallbackIdleTimer)
			StopFinalScoreBar(self)
			self:StopWinCondition()
			tickIntervalSeconds = nil
			scoreWidgetID = nil
			scoreWidgetIDs = nil
			allianceWidgetID = nil
			hordeWidgetID = nil
			basesWidgetID = nil
			basesIconState = 2
			onFlagCapture = nil
			pointsPerBasePerTick = nil
			hasBaseResets = false
			blitzBaseScoreTimeSeconds = 0
			baseResetNeutralDelaySeconds = 0
			maxScore, scoreAlliance, scoreHorde = 0, 0, 0
			lastTickTime, fallbackTickInterval = 0, 0
			fallbackIncreaseAlliance, fallbackIncreaseHorde = 0, 0
			self:UnregisterEvent("UPDATE_UI_WIDGET")
		end
	end

	do
		local GetPOITextureCoords = C_Minimap.GetPOITextureCoords
		local conflictPOIs = nil
		local conflictIcons = nil
		local atlasColors = nil
		local poiEnglishNames = nil
		local baseResetIcons = nil
		local baseResetWidgets = nil
		local poiStatusPOIs = nil
		local onPOIChange = nil
		local baseResetTimeSeconds = 0
		local curMod = nil
		local path = {136441}
		local GetIconData = function(icon)
			path[2], path[3], path[4], path[5] = GetPOITextureCoords(icon)
			return path
		end
		local landmarkCache = {}
		local landmarkConflictCache = {}
		local pendingInitialResetWidgets = {}
		local poiInitialized = false
		local GetAreaPOIForMap = C_AreaPoiInfo.GetAreaPOIForMap
		local GetAreaPOIInfo = C_AreaPoiInfo.GetAreaPOIInfo
		local GetAtlasInfo = C_Texture.GetAtlasInfo
		local GetBestMapForUnit = C_Map.GetBestMapForUnit
		local GetStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetStatusBarWidgetVisualizationInfo
		local max, min = math.max, math.min

		local function GetPOIIcon(icon, atlasName)
			if icon then
				return GetIconData(icon)
			elseif atlasName then
				local atlasTbl = GetAtlasInfo(atlasName)
				return atlasTbl and { -- Begin Icon Texture
					atlasTbl.file,
					atlasTbl.leftTexCoord,
					atlasTbl.rightTexCoord,
					atlasTbl.topTexCoord,
					atlasTbl.bottomTexCoord,
				} -- End Icon Texture
			end
		end

		local function GetConflictColor(areaPoiID, icon, atlasName)
			if conflictPOIs and conflictPOIs[areaPoiID] then
				return conflictPOIs[areaPoiID][1]
			elseif icon and conflictIcons and conflictIcons[icon] then
				return conflictIcons[icon]
			elseif atlasName and atlasColors and atlasColors[atlasName] then
				return atlasColors[atlasName]
			end
		end

		local function SetPOIEnglishName(bar, areaPoiID, isReset)
			local englishName = (poiEnglishNames and poiEnglishNames[areaPoiID]) or (conflictPOIs and conflictPOIs[areaPoiID] and conflictPOIs[areaPoiID][2])
			if englishName then
				if isReset then
					local englishLabel = format("%s (Reset)", englishName)
					bar:Set("capping:englishname", englishLabel)
				else
					bar:Set("capping:englishname", englishName)
				end
			end
		end

		local function TryRestoreBlitzResetBar(widgetID, areaPoiID, name, icon, resetColor)
			local widgetData = GetStatusBarWidgetVisualizationInfo(widgetID)
			if widgetData and widgetData.shownState == 1 and widgetData.barValue and widgetData.barValue > 0 and widgetData.barMax and widgetData.barMax > 0 then
				-- Blizzard's base timer widget counts scoring time (45s) instead of the time until you can cap the base again (50s)
				-- and drops 45 -> 44 immediately on capture, so add 1 + delay to recover full reset time.
				local delay = max(0, baseResetTimeSeconds - widgetData.barMax)
				local remaining = min(baseResetTimeSeconds, widgetData.barValue + 1 + delay)
				local resetLabel = format(L.nodeReset, name)
				local iconData = GetIconData(icon)
				local bar = curMod:StartBar(resetLabel, remaining, iconData, resetColor, nil, baseResetTimeSeconds)
				bar:Set("capping:poireset", areaPoiID)
				SetPOIEnglishName(bar, areaPoiID, true)
				return true
			end
			return false
		end

		function HasPendingBlitzResetWidget(widgetID)
			return pendingInitialResetWidgets[widgetID] ~= nil
		end

		-- Restore timers after UI Reload once via OnScoreUpdateTimer.
		-- On /reload, WoW queues widget updates during the loading screen and triggers them like a "catch up" (5>4>3>2 instantly) right
		-- after UPDATE_BATTLEFIELD_STATUS, so reading early produces bad timers.
		-- Using a delay catches late widgets without respawning cancelled bars.
		function RestorePendingBlitzResetBars()
			if not next(pendingInitialResetWidgets) or not curMod then
				return
			end
			local curMapID = GetBestMapForUnit("player")
			if not curMapID then
				return
			end
			for widgetID, areaPoiID in next, pendingInitialResetWidgets do
				local poiInfo = GetAreaPOIInfo(curMapID, areaPoiID)
				local resetColor = poiInfo and poiInfo.textureIndex and baseResetIcons and baseResetIcons[poiInfo.textureIndex]
				local resetWidgetPair = baseResetWidgets and baseResetWidgets[areaPoiID]
				if not resetColor or not resetWidgetPair or resetWidgetPair[resetColor] ~= widgetID then
					pendingInitialResetWidgets[widgetID] = nil
				elseif TryRestoreBlitzResetBar(widgetID, areaPoiID, poiInfo.name, poiInfo.textureIndex, resetColor) then
					pendingInitialResetWidgets[widgetID] = nil
				end
			end
		end

		local function AREA_POIS_UPDATED()
			local curMapID = GetBestMapForUnit("player")
			if not curMapID then return end
			local pois = GetAreaPOIForMap(curMapID)
			if #pois == 0 then return end
			local isInitial = not poiInitialized
			poiInitialized = true
			local poiChanged = false
			for i = 1, #pois do
				local tbl = GetAreaPOIInfo(curMapID, pois[i])
				if tbl then
					local name, icon, atlasName, areaPoiID = tbl.name, tbl.textureIndex, tbl.atlasName, tbl.areaPoiID
					local visual = icon or atlasName
					if visual then
						local prevVisual = landmarkCache[name]
						if prevVisual ~= visual then
							local prevConflictColor = landmarkConflictCache[name]
							local conflictColor = GetConflictColor(areaPoiID, icon, atlasName)
							landmarkCache[name] = visual
							landmarkConflictCache[name] = conflictColor
							poiChanged = true
							if not isInitial and baseResetWidgets then
								local resetWidgetPair = baseResetWidgets[areaPoiID]
								if resetWidgetPair then
									if resetWidgetPair.colorAlliance then
										pendingInitialResetWidgets[resetWidgetPair.colorAlliance] = nil
									end
									if resetWidgetPair.colorHorde then
										pendingInitialResetWidgets[resetWidgetPair.colorHorde] = nil
									end
								end
							end
							if conflictColor then
								if not isInitial then
									curMod:StopBarByData("capping:poireset", areaPoiID)
									local iconData = GetPOIIcon(icon, atlasName)
									local bar = curMod:StartBar(name, baseCaptureTimeSeconds, iconData, conflictColor)
									bar:Set("capping:poiid", areaPoiID)
									SetPOIEnglishName(bar, areaPoiID)
								end
							else
								curMod:StopBar(name)
								curMod:StopBarByData("capping:poireset", areaPoiID)
								if baseResetTimeSeconds > 0 and baseResetIcons and icon then
									local resetColor = baseResetIcons[icon]
									if resetColor then
										if prevConflictColor == resetColor then
											local resetLabel = format(L.nodeReset, name)
											local iconData = GetIconData(icon)
											local bar = curMod:StartBar(resetLabel, baseResetTimeSeconds, iconData, resetColor)
											bar:Set("capping:poireset", areaPoiID)
											SetPOIEnglishName(bar, areaPoiID, true)
										elseif isInitial and baseResetWidgets then
											-- Queue for OnScoreUpdateTimer, to restore timers AFTER /reload widget draining completes
											local resetWidgetPair = baseResetWidgets[areaPoiID]
											local resetWidgetID = resetWidgetPair and resetWidgetPair[resetColor]
											if resetWidgetID then
												pendingInitialResetWidgets[resetWidgetID] = areaPoiID
											end
										end
									end
								end
								local statusColor = poiStatusPOIs and poiStatusPOIs[areaPoiID]
								if statusColor then
									local iconData = GetPOIIcon(icon, atlasName)
									local bar = curMod:StartBar(name, 3600, iconData, statusColor, true)
									ConfigurePausedBar(bar)
								end
							end
							if onPOIChange and not isInitial then
								onPOIChange(areaPoiID, prevConflictColor)
							end
						end
					end
				end
			end
			if poiChanged then
				RefreshScoreAndWinBars()
			end
		end

		function API:StartFlagCaptures(config)
			baseCaptureTimeSeconds = config.baseCaptureTimeSeconds or 0
			conflictPOIs = config.conflictPOIs
			conflictIcons = config.conflictIcons
			atlasColors = config.atlasColors
			poiEnglishNames = config.englishNames
			baseResetTimeSeconds = config.baseResetTimeSeconds or 0
			baseResetIcons = config.baseResetIcons
			baseResetWidgets = config.baseResetWidgets
			poiStatusPOIs = config.statusPOIs
			onPOIChange = config.onPOIChange
			landmarkCache = {}
			landmarkConflictCache = {}
			pendingInitialResetWidgets = {}
			poiInitialized = false
			curMod = self
			self:RegisterEvent("AREA_POIS_UPDATED", AREA_POIS_UPDATED)
			AREA_POIS_UPDATED()
		end

		function API:StopFlagCaptures()
			conflictPOIs = nil
			conflictIcons = nil
			atlasColors = nil
			poiEnglishNames = nil
			baseResetIcons = nil
			baseResetWidgets = nil
			poiStatusPOIs = nil
			onPOIChange = nil
			landmarkCache = {}
			landmarkConflictCache = {}
			pendingInitialResetWidgets = {}
			poiInitialized = false
			curMod = nil
			baseCaptureTimeSeconds = 0
			baseResetTimeSeconds = 0
			self:UnregisterEvent("AREA_POIS_UPDATED")
		end

		function API:RestoreFlagCaptures(inProgressDataTbl, maxBarTime)
			local uiMapID = GetBestMapForUnit("player")
			if not uiMapID then return end
			local pois = GetAreaPOIForMap(uiMapID)
			for i = 1, #pois do
				local tbl = GetAreaPOIInfo(uiMapID, pois[i])
				if tbl then
					local name, icon, atlasName, areaPoiID = tbl.name, tbl.textureIndex, tbl.atlasName, tbl.areaPoiID
					local timer = inProgressDataTbl[areaPoiID]
					local conflictColor = timer and GetConflictColor(areaPoiID, icon, atlasName)
					if conflictColor then
						local visual = icon or atlasName
						landmarkCache[name] = visual
						landmarkConflictCache[name] = conflictColor
						local iconData = GetPOIIcon(icon, atlasName)
						local bar = self:StartBar(name, timer, iconData, conflictColor, nil, maxBarTime)
						bar:Set("capping:poiid", areaPoiID)
						SetPOIEnglishName(bar, areaPoiID)
					end
				end
			end
		end
	end

	if not mod.isRetail then
		local GRAVEYARD_WAVE_INTERVAL = 31.5

		local GetActiveMatchState = mod.isForever and C_PvP.GetActiveMatchState or nil
		local GetAreaSpiritHealerTime = GetAreaSpiritHealerTime
		local GetInstanceInfo = GetInstanceInfo
		local GetNumGroupMembers = GetNumGroupMembers
		local GetTime = GetTime
		local UnitFactionGroup = UnitFactionGroup
		local UnitGUID = UnitGUID
		local UnitIsDeadOrGhost = UnitIsDeadOrGhost
		local abs, ceil, min = math.abs, math.ceil, math.min

		local graveyardOwner = {}
		local activeGraveyardMod = nil
		local graveyardRequiredPlayers = 2
		local graveyardBarColor = nil
		local isGraveyardTracking = false
		local graveyardRepeatTimer = nil
		local lastWaveTime = 0
		local firstResurrectTime = 0
		local waveResurrectCount = 0
		local deadGUIDs = {}

		local StartGraveyardBar
		local function OnGraveyardTimerDone()
			graveyardRepeatTimer = nil
			if isGraveyardTracking then
				StartGraveyardBar(GRAVEYARD_WAVE_INTERVAL)
			end
		end

		function StartGraveyardBar(remainingSeconds)
			if not activeGraveyardMod or remainingSeconds <= 0 then return end
			graveyardRepeatTimer = CancelTimer(graveyardRepeatTimer)
			local bar = activeGraveyardMod:StartBar(L.resurrection, remainingSeconds, 135955, graveyardBarColor, nil, GRAVEYARD_WAVE_INTERVAL) -- Interface/Icons/Spell_Holy_Resurrection
			bar:Set("capping:graveyard", true)
			bar:Set("capping:englishname", "Resurrection")
			graveyardRepeatTimer = NewTimer(remainingSeconds, OnGraveyardTimerDone)
		end

		local function TriggerWave(elapsedSeconds)
			local currentTime = GetTime()
			-- Ignore duplicate triggers when multiple players resurrect on the same wave
			if currentTime - lastWaveTime < 5 then
				return
			end
			lastWaveTime = currentTime
			firstResurrectTime = 0
			waveResurrectCount = 0
			StartGraveyardBar(GRAVEYARD_WAVE_INTERVAL - (elapsedSeconds or 0))
		end

		local function AREA_SPIRIT_HEALER_IN_RANGE()
			local remainingSeconds = GetAreaSpiritHealerTime()
			if not remainingSeconds or remainingSeconds <= 0 then return end
			-- GetAreaSpiritHealerTime() returns a whole number, so add 0.5s
			local estimatedRemaining = remainingSeconds + 0.5
			local existingBar = activeGraveyardMod:GetBarByData("capping:graveyard", true)
			local currentRemaining = existingBar and existingBar:GetRemainingTime()
			-- Don't restart the bar for small changes (+/- 1s)
			if not currentRemaining or abs(estimatedRemaining - currentRemaining) > 1 then
				StartGraveyardBar(estimatedRemaining)
			end
		end

		local function OnRaidUnitEvent(_, _, unit)
			local guid = UnitGUID(unit)
			if not guid then return end
			if UnitIsDeadOrGhost(unit) then
				deadGUIDs[guid] = true
			elseif deadGUIDs[guid] then
				deadGUIDs[guid] = nil
				local currentTime = GetTime()
				if currentTime - lastWaveTime < 5 then
					return
				end
				-- Wait for multiple teammates to resurrect within 1.5s to ignore single-target rezzes and late updates
				if firstResurrectTime > 0 and currentTime - firstResurrectTime <= 1.5 then
					waveResurrectCount = waveResurrectCount + 1
					if waveResurrectCount >= graveyardRequiredPlayers then
						local elapsed = currentTime - firstResurrectTime
						TriggerWave(elapsed)
					end
				else
					firstResurrectTime = currentTime
					waveResurrectCount = 1
				end
			end
		end

		local raidUnitGroups = {
			{"raid1", "raid2", "raid3", "raid4"},
			{"raid5", "raid6", "raid7", "raid8"},
			{"raid9", "raid10", "raid11", "raid12"},
			{"raid13", "raid14", "raid15", "raid16"},
			{"raid17", "raid18", "raid19", "raid20"},
			{"raid21", "raid22", "raid23", "raid24"},
			{"raid25", "raid26", "raid27", "raid28"},
			{"raid29", "raid30", "raid31", "raid32"},
			{"raid33", "raid34", "raid35", "raid36"},
			{"raid37", "raid38", "raid39", "raid40"},
		}
		local raidUnitFrames = {}
		for i = 1, 10 do
			local unitFrame = CreateFrame("Frame")
			unitFrame:SetScript("OnEvent", OnRaidUnitEvent)
			raidUnitFrames[i] = unitFrame
		end

		local function GROUP_ROSTER_UPDATE()
			local updatedDead = {}
			for i = 1, GetNumGroupMembers() do
				local unit = ("raid%d"):format(i)
				local guid = UnitGUID(unit)
				if guid and UnitIsDeadOrGhost(unit) then
					updatedDead[guid] = true
				end
			end
			deadGUIDs = updatedDead
		end

		local PVP_MATCH_STATE_CHANGED
		if mod.isForever then
			function PVP_MATCH_STATE_CHANGED()
				if GetActiveMatchState() == 3 then -- Enum.PvPMatchState.Engaged
					API.UnregisterEvent(graveyardOwner, "PVP_MATCH_STATE_CHANGED")
					-- First wave starts ~1.5s after gates open
					StartGraveyardBar(GRAVEYARD_WAVE_INTERVAL + 1.5)
				end
			end
		end

		local function DisableGraveyardTracking()
			if not isGraveyardTracking then return end
			isGraveyardTracking = false
			for i = 1, 10 do
				raidUnitFrames[i]:UnregisterAllEvents()
			end
			if mod.isForever then
				API.UnregisterEvent(graveyardOwner, "PVP_MATCH_STATE_CHANGED")
			end
			API.UnregisterEvent(graveyardOwner, "AREA_SPIRIT_HEALER_IN_RANGE")
			API.UnregisterEvent(graveyardOwner, "PLAYER_UNGHOST")
			API.UnregisterEvent(graveyardOwner, "GROUP_ROSTER_UPDATE")
			graveyardRepeatTimer = CancelTimer(graveyardRepeatTimer)
			lastWaveTime = 0
			firstResurrectTime = 0
			waveResurrectCount = 0
			deadGUIDs = {}
			if activeGraveyardMod then
				activeGraveyardMod:StopBarByData("capping:graveyard", true)
			end
		end

		local function EnableGraveyardTracking()
			if not isGraveyardTracking then
				isGraveyardTracking = true
				graveyardBarColor = UnitFactionGroup("player") == "Horde" and "colorHorde" or "colorAlliance"
				GROUP_ROSTER_UPDATE()
				local _, _, _, _, maxPlayers = GetInstanceInfo()
				graveyardRequiredPlayers = maxPlayers > 15 and 4 or 2
				local frameCount = min(ceil(maxPlayers / 4), 10)
				for i = 1, frameCount do
					local units = raidUnitGroups[i]
					raidUnitFrames[i]:RegisterUnitEvent("UNIT_HEALTH", units[1], units[2], units[3], units[4])
				end
				if mod.isForever and GetActiveMatchState() < 3 then -- Waiting (1) or StartUp (2)
					API.RegisterEvent(graveyardOwner, "PVP_MATCH_STATE_CHANGED", PVP_MATCH_STATE_CHANGED)
				end
				API.RegisterEvent(graveyardOwner, "AREA_SPIRIT_HEALER_IN_RANGE", AREA_SPIRIT_HEALER_IN_RANGE)
				API.RegisterEvent(graveyardOwner, "PLAYER_UNGHOST", TriggerWave)
				API.RegisterEvent(graveyardOwner, "GROUP_ROSTER_UPDATE", GROUP_ROSTER_UPDATE)
				AREA_SPIRIT_HEALER_IN_RANGE()
			end
		end

		function UpdateGraveyardTimerState()
			if activeGraveyardMod and db.profile.graveyardTimer then
				EnableGraveyardTracking()
			else
				DisableGraveyardTracking()
			end
		end

		function API:StartGraveyardTimer()
			activeGraveyardMod = self
			UpdateGraveyardTimerState()
		end

		function API:StopGraveyardTimer()
			if not activeGraveyardMod then return end
			DisableGraveyardTracking()
			activeGraveyardMod = nil
			graveyardRequiredPlayers = 2
			graveyardBarColor = nil
		end
	end

	do
		local ClearOverrideBindings = ClearOverrideBindings
		local hasPing = not mod.isClassic
		local GetClassColor = C_ClassColor.GetClassColor
		local InCombatLockdown = InCombatLockdown
		local RegisterAttributeDriver, UnregisterAttributeDriver = RegisterAttributeDriver, UnregisterAttributeDriver
		local RegisterUnitWatch, UnregisterUnitWatch = RegisterUnitWatch, UnregisterUnitWatch
		local SetOverrideBindingClick = SetOverrideBindingClick
		local UnitCanAttack = UnitCanAttack
		local UnitClass = UnitClass
		local UnitExists = UnitExists
		local UnitFactionGroup = UnitFactionGroup
		local UnitHealthPercent = UnitHealthPercent
		local ScaleTo100 = CurveConstants.ScaleTo100
		local UnitInRaid = UnitInRaid
		local UnitIsFriend = UnitIsFriend
		local UnitIsVisible = UnitIsVisible
		local UnitName = UnitName

		local carrierOwner = {}
		local activeCarrierConfig = nil
		local isCarrierTracking = false
		local isDisplayPositioned = false
		local isButtonsPositioned = false
		local playerTeam = "Alliance"
		local enemyTeam = "Horde"
		local carrierFactionByUnit = {}
		local carrierUnitByFaction = {}
		local friendlyArenaUnit = nil
		local friendlyRaidUnit = nil

		local function HideCarrierTooltip(owner)
			if tooltip:GetOwner() == owner then
				tooltip:Hide()
			end
		end

		local UpdateCarrierHealth, UpdateCarrierUnit
		local carrierFrames = {}
		local factionOrder = {"Alliance", "Horde"}
		for i = 1, 2 do
			local faction = factionOrder[i]
			local colorKey = faction == "Alliance" and "colorAlliance" or "colorHorde"
			local button = CreateFrame("Button", "CappingFlagCarrier" .. faction, UIParent, "SecureActionButtonTemplate")
			button:SetFrameStrata("HIGH")
			button:SetSize(180, 22)
			if hasPing then
				button:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
			elseif not mod.isVanilla then
				button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			else
				button:RegisterForClicks("LeftButtonUp")
			end
			button:SetAttribute("useOnKeyDown", false)
			button:SetAttribute("*type1", "target")
			if not mod.isVanilla then
				button:SetAttribute("*type2", "focus")
			end
			button:Hide()

			local display = CreateFrame("Frame", nil, UIParent)
			display:SetFrameStrata("HIGH")
			display:SetFrameLevel(button:GetFrameLevel() + 2)
			display:SetSize(180, 22)
			display:Hide()
			display:SetScript("OnEnter", function()
				HideBarTooltip()
				tooltip:SetOwner(display, "ANCHOR_BOTTOM")
				tooltip:SetText(L.carrierOutOfRange, 1, 1, 1)
				tooltip:Show()
			end)
			display:SetScript("OnLeave", HideCarrierTooltip)
			display:SetScript("OnHide", HideCarrierTooltip)
			display:EnableMouse(false)
			display:SetMouseMotionEnabled(true)

			local highlight = button:CreateTexture(nil, "BACKGROUND")
			highlight:SetAllPoints()
			highlight:Hide()
			button:SetScript("OnEnter", function()
				local color = db.profile[colorKey]
				highlight:SetColorTexture(color[1], color[2], color[3], 0.25)
				highlight:Show()
				HideBarTooltip()
				tooltip:SetOwner(button, "ANCHOR_BOTTOM")
				local carrier = carrierFrames[faction]
				local className = carrier.className
				if className then
					local classColor = carrier.classToken and GetClassColor(carrier.classToken)
					local r, g, b = 1, 1, 1
					if classColor then
						r, g, b = classColor.r, classColor.g, classColor.b
					end
					tooltip:SetText(className, r, g, b)
				end
				if not mod.isVanilla then
					tooltip:AddLine(L.enemiesRightClick, 1, 1, 1)
				end
				if hasPing then
					tooltip:AddLine(L.enemiesMiddleClick, 1, 1, 1)
				end
				if tooltip:NumLines() > 0 then
					tooltip:Show()
				end
			end)
			button:SetScript("OnLeave", function()
				highlight:Hide()
				HideCarrierTooltip(button)
			end)
			button:SetScript("OnShow", function()
				display:SetMouseMotionEnabled(false)
				HideCarrierTooltip(display)
				if isCarrierTracking then
					if faction == playerTeam and friendlyRaidUnit then
						display:SetAlpha(1)
					else
						local unit = carrierUnitByFaction[faction] or button:GetAttribute("unit")
						if unit and UnitExists(unit) then
							UpdateCarrierUnit(unit, false)
						end
					end
				end
			end)
			button:SetScript("OnHide", function()
				highlight:Hide()
				HideCarrierTooltip(button)
				display:SetMouseMotionEnabled(true)
				if isCarrierTracking then
					local unit = carrierUnitByFaction[faction]
					if unit and (not UnitIsVisible(unit) or (faction == playerTeam and not UnitIsFriend("player", unit))) then
						UpdateCarrierHealth(faction, true)
					end
				end
			end)

			local nameText = display:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			nameText:SetWordWrap(false)
			local healthText = display:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			healthText:SetWordWrap(false)

			carrierFrames[faction] = {
				button = button,
				display = display,
				nameText = nameText,
				healthText = healthText,
			}
		end

		local carrierUnitFrame = CreateFrame("Frame")

		local carrierKeybindButton = CreateFrame("Button", "CappingFlagCarrierKeybind", UIParent, "SecureActionButtonTemplate")
		carrierKeybindButton:SetSize(1, 1)
		carrierKeybindButton:Hide()
		carrierKeybindButton:RegisterForClicks("AnyDown", "AnyUp")
		carrierKeybindButton:SetAttribute("type", "macro")
		carrierKeybindButton:SetAttribute("*macrotext1", "/target [@arena1,help][@arena2,help]")
		carrierKeybindButton:SetAttribute("*macrotext2", "/target [@arena1,harm][@arena2,harm]")

		local function ApplyTextAlignment(carrier, isRightAligned)
			carrier.nameText:ClearAllPoints()
			carrier.healthText:ClearAllPoints()
			if isRightAligned then
				carrier.nameText:SetPoint("RIGHT", carrier.display, "RIGHT", 0, 0)
				carrier.nameText:SetJustifyH("RIGHT")
				carrier.healthText:SetPoint("RIGHT", carrier.nameText, "LEFT", -6, 0)
				carrier.healthText:SetJustifyH("RIGHT")
			else
				carrier.nameText:SetPoint("LEFT", carrier.display, "LEFT", 0, 0)
				carrier.nameText:SetJustifyH("LEFT")
				carrier.healthText:SetPoint("LEFT", carrier.nameText, "RIGHT", 6, 0)
				carrier.healthText:SetJustifyH("LEFT")
			end
		end

		local function ClearFactionDisplay(faction)
			carrierUnitByFaction[faction] = nil
			local carrier = carrierFrames[faction]
			carrier.className = nil
			carrier.classToken = nil
			carrier.nameText:ClearText()
			carrier.healthText:ClearText()
			carrier.display:Hide()
		end

		local function GetCarrierFaction(unit, isUnseen)
			if isUnseen and carrierFactionByUnit[unit] then
				return carrierFactionByUnit[unit]
			elseif UnitIsFriend("player", unit) then
				return playerTeam
			elseif UnitCanAttack("player", unit) then
				return enemyTeam
			end
			local faction = UnitFactionGroup(unit)
			if faction == "Alliance" or faction == "Horde" then
				return faction
			end
			return carrierFactionByUnit[unit]
		end

		function UpdateCarrierHealth(faction, isUnseen)
			local arenaUnit = carrierUnitByFaction[faction]
			if not arenaUnit then return end
			local carrier = carrierFrames[faction]
			if faction == playerTeam and friendlyRaidUnit and arenaUnit == friendlyArenaUnit then
				local isOutOfRange = isUnseen or not UnitIsVisible(arenaUnit) or not UnitIsFriend("player", arenaUnit)
				carrier.display:SetAlpha(isOutOfRange and 0.5 or 1)
				local healthPercent = UnitHealthPercent(friendlyRaidUnit, true, ScaleTo100)
				carrier.healthText:SetFormattedText("%.0f%%", healthPercent)
			elseif isUnseen or not UnitIsVisible(arenaUnit) then
				carrier.display:SetAlpha(0.5)
				carrier.healthText:SetText("??%")
			else
				carrier.display:SetAlpha(1)
				local healthPercent = UnitHealthPercent(arenaUnit, true, ScaleTo100)
				carrier.healthText:SetFormattedText("%.0f%%", healthPercent)
			end
		end

		local function TryPositionFrames()
			if not activeCarrierConfig then return false end
			local widgetFrames = UIWidgetTopCenterContainerFrame and UIWidgetTopCenterContainerFrame.widgetFrames
			if not widgetFrames then return false end
			local alliancePoint, allianceRelativeTo, allianceRelativePoint, allianceOffsetX, isAllianceRightAligned
			local hordePoint, hordeRelativeTo, hordeRelativePoint, hordeOffsetX
			if activeCarrierConfig.widgetID then
				local scoreWidget = widgetFrames[activeCarrierConfig.widgetID]
				if not scoreWidget or not scoreWidget.LeftBar or not scoreWidget.RightBar then
					return false
				end
				alliancePoint, allianceRelativeTo, allianceRelativePoint, allianceOffsetX, isAllianceRightAligned = "RIGHT", scoreWidget.LeftBar, "LEFT", -35, true
				hordePoint, hordeRelativeTo, hordeRelativePoint, hordeOffsetX = "LEFT", scoreWidget.RightBar, "RIGHT", 35
			else
				local allianceWidget = widgetFrames[activeCarrierConfig.allianceWidgetID]
				local hordeWidget = widgetFrames[activeCarrierConfig.hordeWidgetID]
				if not allianceWidget or not hordeWidget then
					return false
				end
				local allianceRight = allianceWidget:GetRight()
				local allianceIconRight = allianceWidget.DynamicIconButton and allianceWidget.DynamicIconButton:GetRight()
				local allianceOffset = (allianceRight and allianceIconRight) and (allianceIconRight - allianceRight + 4) or 36
				local hordeRight = hordeWidget:GetRight()
				local hordeIconRight = hordeWidget.DynamicIconButton and hordeWidget.DynamicIconButton:GetRight()
				local hordeOffset = (hordeRight and hordeIconRight) and (hordeIconRight - hordeRight + 4) or 36
				alliancePoint, allianceRelativeTo, allianceRelativePoint, allianceOffsetX, isAllianceRightAligned = "LEFT", allianceWidget, "RIGHT", allianceOffset, false
				hordePoint, hordeRelativeTo, hordeRelativePoint, hordeOffsetX = "LEFT", hordeWidget, "RIGHT", hordeOffset
			end

			local allianceCarrier = carrierFrames.Alliance
			local hordeCarrier = carrierFrames.Horde
			if not isDisplayPositioned then
				allianceCarrier.display:ClearAllPoints()
				allianceCarrier.display:SetPoint(alliancePoint, allianceRelativeTo, allianceRelativePoint, allianceOffsetX, 0)
				ApplyTextAlignment(allianceCarrier, isAllianceRightAligned)
				hordeCarrier.display:ClearAllPoints()
				hordeCarrier.display:SetPoint(hordePoint, hordeRelativeTo, hordeRelativePoint, hordeOffsetX, 0)
				ApplyTextAlignment(hordeCarrier, false)
				isDisplayPositioned = true
			end

			if not InCombatLockdown() then
				allianceCarrier.button:ClearAllPoints()
				allianceCarrier.button:SetPoint(alliancePoint, allianceRelativeTo, allianceRelativePoint, allianceOffsetX, 0)
				hordeCarrier.button:ClearAllPoints()
				hordeCarrier.button:SetPoint(hordePoint, hordeRelativeTo, hordeRelativePoint, hordeOffsetX, 0)
				isButtonsPositioned = true
			end
			return true
		end

		local function ApplySecureDrivers()
			local friendlyButton = carrierFrames[playerTeam].button
			local enemyButton = carrierFrames[enemyTeam].button
			RegisterAttributeDriver(friendlyButton, "unit", "[@arena1,help] arena1; [@arena2,help] arena2; nil")
			RegisterAttributeDriver(enemyButton, "unit", "[@arena1,harm] arena1; [@arena2,harm] arena2; nil")
			if hasPing then
				friendlyButton:SetAttribute("*type3", "macro")
				friendlyButton:SetAttribute("*macrotext3", "/ping [@arena1,help][@arena2,help] 4")
				friendlyButton:SetAttribute("ping-receiver", true)
				enemyButton:SetAttribute("*type3", "macro")
				enemyButton:SetAttribute("*macrotext3", "/ping [@arena1,harm][@arena2,harm] 1")
				enemyButton:SetAttribute("ping-receiver", true)
			end
			RegisterUnitWatch(carrierFrames.Alliance.button)
			RegisterUnitWatch(carrierFrames.Horde.button)
		end

		local function ApplyCarrierKeybinds()
			ClearOverrideBindings(carrierKeybindButton)
			local friendlyKey = db.profile.targetFriendlyCarrierKeybind
			if friendlyKey ~= "" then
				SetOverrideBindingClick(carrierKeybindButton, true, friendlyKey, "CappingFlagCarrierKeybind", "LeftButton")
			end
			local enemyKey = db.profile.targetEnemyCarrierKeybind
			if enemyKey ~= "" then
				SetOverrideBindingClick(carrierKeybindButton, true, enemyKey, "CappingFlagCarrierKeybind", "RightButton")
			end
		end

		local function ClearSecureDrivers()
			ClearOverrideBindings(carrierKeybindButton)
			for _, carrier in next, carrierFrames do
				local button = carrier.button
				UnregisterUnitWatch(button)
				UnregisterAttributeDriver(button, "unit")
				button:SetAttribute("unit", nil)
				if hasPing then
					button:SetAttribute("*type3", nil)
					button:SetAttribute("*macrotext3", nil)
					button:ClearAttribute("ping-receiver")
				end
				button:Hide()
				button:ClearAllPoints()
			end
			isButtonsPositioned = false
		end

		local function PLAYER_REGEN_ENABLED()
			API.UnregisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED")
			if isCarrierTracking then
				if not isButtonsPositioned then
					TryPositionFrames()
				end
				if isButtonsPositioned then
					ApplySecureDrivers()
				end
				ApplyCarrierKeybinds()
			else
				ClearSecureDrivers()
			end
		end

		local GROUP_ROSTER_UPDATE
		local function SetFriendlyCarrier(arenaUnit, raidUnit)
			local oldArenaUnit = friendlyArenaUnit
			local oldRaidUnit = friendlyRaidUnit
			if arenaUnit == oldArenaUnit and raidUnit == oldRaidUnit then return end
			friendlyArenaUnit = arenaUnit
			friendlyRaidUnit = raidUnit
			if (friendlyArenaUnit ~= nil) ~= (oldArenaUnit ~= nil) then
				if friendlyArenaUnit then
					API.RegisterEvent(carrierOwner, "GROUP_ROSTER_UPDATE", GROUP_ROSTER_UPDATE)
				else
					API.UnregisterEvent(carrierOwner, "GROUP_ROSTER_UPDATE")
				end
			end
			if friendlyRaidUnit ~= oldRaidUnit then
				if friendlyRaidUnit then
					carrierUnitFrame:RegisterUnitEvent("UNIT_HEALTH", "arena1", "arena2", friendlyRaidUnit)
					carrierUnitFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "arena1", "arena2", friendlyRaidUnit)
				else
					carrierUnitFrame:RegisterUnitEvent("UNIT_HEALTH", "arena1", "arena2")
					carrierUnitFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "arena1", "arena2")
				end
			end
		end

		local function ClearCarrierUnit(unit)
			if unit == friendlyArenaUnit then
				SetFriendlyCarrier(nil, nil)
			end
			local faction = carrierFactionByUnit[unit]
			carrierFactionByUnit[unit] = nil
			if faction and carrierUnitByFaction[faction] == unit then
				ClearFactionDisplay(faction)
			end
		end

		function UpdateCarrierUnit(unit, isUnseen)
			local firstName, secondName = UnitName(unit)
			if not firstName and not UnitExists(unit) then
				ClearCarrierUnit(unit)
				return
			end
			local raidIndex = UnitInRaid(unit)
			local raidUnit = raidIndex and format("raid%d", raidIndex) or nil
			local faction = raidUnit and playerTeam or GetCarrierFaction(unit, isUnseen)
			if not faction then return end
			local oldFaction = carrierFactionByUnit[unit]
			if oldFaction and oldFaction ~= faction and carrierUnitByFaction[oldFaction] == unit then
				ClearFactionDisplay(oldFaction)
			end
			carrierFactionByUnit[unit] = faction
			carrierUnitByFaction[faction] = unit
			if faction == playerTeam then
				SetFriendlyCarrier(unit, raidUnit or (unit == friendlyArenaUnit and friendlyRaidUnit or nil))
			elseif unit == friendlyArenaUnit then
				SetFriendlyCarrier(nil, nil)
			end

			local displayUnit = faction == playerTeam and friendlyRaidUnit or unit
			if displayUnit ~= unit then
				local displayFirstName, displaySecondName = UnitName(displayUnit)
				if displayFirstName then
					firstName, secondName = displayFirstName, displaySecondName
				end
			end

			local carrier = carrierFrames[faction]
			if firstName then
				if mod.isForever and secondName then
					carrier.nameText:SetFormattedText("%s %s", firstName, secondName)
				else
					carrier.nameText:SetText(firstName)
				end
			end
			local className, classToken = UnitClass(displayUnit)
			carrier.className = className
			carrier.classToken = classToken
			local color = classToken and GetClassColor(classToken)
			if color then
				carrier.nameText:SetTextColor(color.r, color.g, color.b)
			else
				carrier.nameText:SetTextColor(1, 1, 1)
			end
			UpdateCarrierHealth(faction, isUnseen)
			carrier.display:Show()
		end

		function GROUP_ROSTER_UPDATE()
			if not friendlyArenaUnit then return end
			local raidIndex = UnitInRaid(friendlyArenaUnit)
			local raidUnit = raidIndex and format("raid%d", raidIndex) or nil
			SetFriendlyCarrier(friendlyArenaUnit, raidUnit)
			if carrierUnitByFaction[playerTeam] == friendlyArenaUnit then
				UpdateCarrierHealth(playerTeam, false)
			end
		end

		carrierUnitFrame:SetScript("OnEvent", function(_, event, unit)
			if unit == friendlyRaidUnit then
				UpdateCarrierHealth(playerTeam, false)
			elseif event == "UNIT_NAME_UPDATE" then
				UpdateCarrierUnit(unit)
			else
				local faction = carrierFactionByUnit[unit]
				if faction and carrierUnitByFaction[faction] == unit and (unit ~= friendlyArenaUnit or friendlyRaidUnit) then
					UpdateCarrierHealth(faction, false)
				else
					UpdateCarrierUnit(unit)
				end
			end
		end)

		local function ARENA_OPPONENT_UPDATE(unit, updateReason)
			if unit ~= "arena1" and unit ~= "arena2" then return end
			if updateReason == "cleared" then
				ClearCarrierUnit(unit)
			elseif updateReason == "unseen" then
				local faction = carrierFactionByUnit[unit]
				if faction and carrierUnitByFaction[faction] == unit then
					UpdateCarrierHealth(faction, true)
				else
					UpdateCarrierUnit(unit, true)
				end
			else
				UpdateCarrierUnit(unit, false)
			end
		end

		local function UPDATE_UI_WIDGET()
			if TryPositionFrames() then
				API.UnregisterEvent(carrierOwner, "UPDATE_UI_WIDGET")
				if not InCombatLockdown() then
					ApplySecureDrivers()
				else
					API.RegisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED", PLAYER_REGEN_ENABLED)
				end
			end
		end

		local function EnableFlagCarriers()
			playerTeam = mod.GetPlayerFaction() == "Horde" and "Horde" or "Alliance"
			enemyTeam = playerTeam == "Alliance" and "Horde" or "Alliance"
			isCarrierTracking = true
			isDisplayPositioned = false
			isButtonsPositioned = false
			carrierFactionByUnit = {}
			carrierUnitByFaction = {}
			friendlyArenaUnit = nil
			friendlyRaidUnit = nil

			API.RegisterEvent(carrierOwner, "ARENA_OPPONENT_UPDATE", ARENA_OPPONENT_UPDATE)
			carrierUnitFrame:RegisterUnitEvent("UNIT_HEALTH", "arena1", "arena2")
			carrierUnitFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "arena1", "arena2")
			carrierUnitFrame:RegisterUnitEvent("UNIT_NAME_UPDATE", "arena1", "arena2")

			local isPositioned = TryPositionFrames()
			if not isPositioned then
				API.RegisterEvent(carrierOwner, "UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
			end
			if not InCombatLockdown() then
				if isPositioned then
					ApplySecureDrivers()
				end
				ApplyCarrierKeybinds()
			else
				API.RegisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED", PLAYER_REGEN_ENABLED)
			end

			UpdateCarrierUnit("arena1")
			UpdateCarrierUnit("arena2")
		end

		local function DisableFlagCarriers()
			API.UnregisterEvent(carrierOwner, "ARENA_OPPONENT_UPDATE")
			API.UnregisterEvent(carrierOwner, "GROUP_ROSTER_UPDATE")
			API.UnregisterEvent(carrierOwner, "UPDATE_UI_WIDGET")
			carrierUnitFrame:UnregisterAllEvents()
			carrierFactionByUnit = {}
			carrierUnitByFaction = {}
			friendlyArenaUnit = nil
			friendlyRaidUnit = nil
			isCarrierTracking = false
			isDisplayPositioned = false
			ClearFactionDisplay("Alliance")
			ClearFactionDisplay("Horde")
			if not InCombatLockdown() then
				API.UnregisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED")
				ClearSecureDrivers()
			else
				API.RegisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED", PLAYER_REGEN_ENABLED)
			end
		end

		function UpdateFlagCarriersState()
			if activeCarrierConfig and db.profile.flagCarriers then
				if not isCarrierTracking then
					EnableFlagCarriers()
				elseif not InCombatLockdown() then
					ApplyCarrierKeybinds()
				else
					API.RegisterEvent(carrierOwner, "PLAYER_REGEN_ENABLED", PLAYER_REGEN_ENABLED)
				end
			elseif isCarrierTracking then
				DisableFlagCarriers()
			end
		end

		function API:StartFlagCarriers(config)
			activeCarrierConfig = config
			UpdateFlagCarriersState()
		end

		function API:StopFlagCarriers()
			if not activeCarrierConfig then return end
			activeCarrierConfig = nil
			if isCarrierTracking then
				DisableFlagCarriers()
			end
		end
	end

	do
		local IsRatedSoloRBG = C_PvP.IsRatedSoloRBG
		local IsRatedBattleground = C_PvP.IsRatedBattleground
		local IsInBrawl = C_PvP.IsInBrawl
		local GetActiveBrawlInfo = C_PvP.GetActiveBrawlInfo
		local modeKeys = {
			normal = true,
			solo = true,
			rated = true,
			brawl = true,
		}

		function API:GetActiveMode()
			if not mod.isRetail then
				return "normal"
			elseif IsRatedSoloRBG() then
				return "solo"
			elseif IsRatedBattleground() then
				return "rated"
			elseif IsInBrawl() then
				local brawlInfo = GetActiveBrawlInfo()
				return "brawl", brawlInfo and brawlInfo.brawlID or nil
			end
			return "normal"
		end
		mod.GetActiveMode = API.GetActiveMode

		local function BuildModeConfig(zoneConfig, modeConfig)
			local config = {}
			for k, v in next, zoneConfig do
				if not modeKeys[k] then
					config[k] = v
				end
			end
			for k, v in next, modeConfig do
				config[k] = v
			end
			return config
		end

		function API:StartZone(zoneConfig)
			local mode = self:GetActiveMode()
			local modeConfig = zoneConfig[mode]
			if not modeConfig then
				return
			end

			local config = BuildModeConfig(zoneConfig, modeConfig)
			if config.baseCaptureTimeSeconds then
				self:StartFlagCaptures(config)
			end
			if config.widgetID or config.widgetIDs or config.allianceWidgetID then
				self:StartScorePredictor(config)
			end
		end

		function API:StopZone()
			self:StopScorePredictor()
			self:StopFlagCaptures()
		end
	end

	function mod:NewMod()
		local t = {}
		for k,v in next, API do
			t[k] = v
		end
		return t, L, frame
	end
end

--------------------------------------------------------------------------------
-- Core
--

core = mod:NewMod()
mod.core = core
function core:PLAYER_LOGIN()
	self:UnregisterEvent("PLAYER_LOGIN")
	UpdateProfile()
	-- Fix flag carriers for some people
	C_CVar.SetCVar("showArenaEnemyCastbar", "1")
	C_CVar.SetCVar("showArenaEnemyFrames", "1")
	C_CVar.SetCVar("showArenaEnemyPets", "1")
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
end
core:RegisterEvent("PLAYER_LOGIN")

do
	local prevZone = nil
	local pendingZone, pendingZoneID = nil, nil
	local isAutoReleaseRegistered = false
	local GetInstanceInfo = GetInstanceInfo
	local GetBattlefieldStatus = GetBattlefieldStatus
	local GetSelfResurrectOptions = C_DeathInfo.GetSelfResurrectOptions
	local RepopMe = RepopMe

	local function PLAYER_DEAD()
		local options = GetSelfResurrectOptions()
		if options then
			for i = 1, #options do
				if options[i].canUse then
					return
				end
			end
		end
		RepopMe()
	end

	function UpdateAutoReleaseState()
		if prevZone and prevZone ~= "arena" and db.profile.autoRelease then
			if not isAutoReleaseRegistered then
				isAutoReleaseRegistered = true
				core:RegisterEvent("PLAYER_DEAD", PLAYER_DEAD)
			end
		elseif isAutoReleaseRegistered then
			isAutoReleaseRegistered = false
			core:UnregisterEvent("PLAYER_DEAD")
		end
	end

	if C_PvP.GetActiveMatchDuration then
		local GetActiveMatchState = C_PvP.GetActiveMatchState
		local GetActiveMatchDuration = C_PvP.GetActiveMatchDuration
		local GetTime = GetTime
		local UIWidgetTopCenterContainerFrame = UIWidgetTopCenterContainerFrame

		local mockWidgetBox = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		mockWidgetBox:Hide()
		mockWidgetBox:SetSize(240, 85)
		mockWidgetBox:SetPoint("TOP", UIWidgetTopCenterContainerFrame, "TOP", 0, 0)
		mockWidgetBox:SetFrameStrata("LOW")
		mockWidgetBox:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Buttons\\WHITE8X8",
			edgeSize = 2,
		})
		mockWidgetBox:SetBackdropColor(0, 0, 0, 0.4)
		mockWidgetBox:SetBackdropBorderColor(1, 1, 1, 0.5)

		local mockWidgetText = mockWidgetBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		mockWidgetText:SetPoint("CENTER")
		mockWidgetText:SetText(L.timeElapsedTestWidget)

		local timeElapsedFrame = CreateFrame("Frame", nil, UIParent)
		timeElapsedFrame:SetFrameStrata("LOW")
		timeElapsedFrame:SetSize(1, 1)
		timeElapsedFrame:SetPoint("TOP", UIWidgetTopCenterContainerFrame, "TOP", 0, -4)
		timeElapsedFrame:Hide()

		local timeElapsedText = timeElapsedFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		timeElapsedText:SetPoint("TOP")
		timeElapsedText:SetWordWrap(false)
		timeElapsedText:SetShadowOffset(1, -1)

		local function ApplyTimeElapsedStyle()
			local fontFlags
			if db.profile.timeElapsedMonochrome and db.profile.timeElapsedOutline ~= "NONE" then
				fontFlags = "MONOCHROME," .. db.profile.timeElapsedOutline
			elseif db.profile.timeElapsedMonochrome then
				fontFlags = "MONOCHROME"
			elseif db.profile.timeElapsedOutline ~= "NONE" then
				fontFlags = db.profile.timeElapsedOutline
			end
			if db.profile.timeElapsedSlugRendering then
				fontFlags = fontFlags and (fontFlags .. ",SLUG") or "SLUG"
			end
			local fontPath = LibSharedMedia:Fetch(FONT, db.profile.timeElapsedFont)
			timeElapsedText:SetFont(fontPath, db.profile.timeElapsedFontSize, fontFlags)
			local textColor = db.profile.timeElapsedColorText
			timeElapsedText:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4])
			local shadowColor = db.profile.timeElapsedColorTextShadow
			timeElapsedText:SetShadowColor(shadowColor[1], shadowColor[2], shadowColor[3], shadowColor[4])
		end

		local timeElapsedFormatter = C_StringUtil.CreateNumericRuleFormatter()
		timeElapsedFormatter:SetBreakpoints({
			{
				threshold = 0,
				format = "%d:%02d",
				components = {
					{ div = 60, step = 1, rounding = 2 }, -- Enum.NumericRuleFormatRounding.Down = 2
					{ mod = 60, step = 1, rounding = 2 },
				},
			},
			{
				threshold = 3600,
				format = "%d:%02d:%02d",
				components = {
					{ div = 3600, step = 1, rounding = 2 },
					{ div = 60, mod = 60, step = 1, rounding = 2 },
					{ mod = 60, step = 1, rounding = 2 },
				},
			},
		})

		local timeElapsedFormat = format(L.timeElapsed, "{}")
		local timeElapsedZeroText = format(L.timeElapsed, "0:00")

		local timeElapsedDuration = C_DurationUtil.CreateDuration()
		local timeElapsedBinding = C_DurationUtil.CreateDurationTextBinding()
		timeElapsedBinding:SetFontString(timeElapsedText)
		timeElapsedBinding:SetTextFormat(timeElapsedFormat, {
			{ property = 2, formatter = timeElapsedFormatter }, -- Enum.DurationTextBindingProperty.ElapsedDuration = 2
		})
		timeElapsedBinding:SetUpdateInterval(0.25)
		timeElapsedBinding:SetEnabled(false)

		local isTimeElapsedActive = false
		local isTimeElapsedTesting = false
		local lastTimeElapsedAnchor = nil
		local lastTimeElapsedOffsetX = nil
		local lastTimeElapsedOffsetY = nil

		local function UpdateTimeElapsedPosition()
			if isTimeElapsedTesting then
				local offsetX = db.profile.timeElapsedOffsetX
				local offsetY = db.profile.timeElapsedOffsetY
				if lastTimeElapsedAnchor ~= mockWidgetBox or offsetX ~= lastTimeElapsedOffsetX or offsetY ~= lastTimeElapsedOffsetY then
					lastTimeElapsedAnchor = mockWidgetBox
					lastTimeElapsedOffsetX = offsetX
					lastTimeElapsedOffsetY = offsetY
					timeElapsedFrame:ClearAllPoints()
					timeElapsedFrame:SetPoint("TOP", mockWidgetBox, "BOTTOM", offsetX, offsetY)
				end
				return
			end
			if not isTimeElapsedActive or UIWidgetTopCenterContainerFrame.dirtyLayout then return end
			local containerTop = UIWidgetTopCenterContainerFrame:GetTop()
			if not containerTop then return end
			local containerTopScaled = containerTop * UIWidgetTopCenterContainerFrame:GetEffectiveScale()
			local lowestBottomScaled = nil
			local widgetFrames = UIWidgetTopCenterContainerFrame.widgetFrames
			if widgetFrames then
				for _, widgetFrame in next, widgetFrames do
					if widgetFrame:IsShown() then
						local bottom = widgetFrame:GetBottom()
						if bottom then
							local bottomScaled = bottom * widgetFrame:GetEffectiveScale()
							if not lowestBottomScaled or bottomScaled < lowestBottomScaled then
								lowestBottomScaled = bottomScaled
							end
						end
					end
				end
			end
			local baseOffsetY = lowestBottomScaled and math.floor((lowestBottomScaled - containerTopScaled) / timeElapsedFrame:GetEffectiveScale() + 0.5) or 0
			local offsetX = db.profile.timeElapsedOffsetX
			local offsetY = baseOffsetY + db.profile.timeElapsedOffsetY
			if lastTimeElapsedAnchor ~= UIWidgetTopCenterContainerFrame or offsetX ~= lastTimeElapsedOffsetX or offsetY ~= lastTimeElapsedOffsetY then
				lastTimeElapsedAnchor = UIWidgetTopCenterContainerFrame
				lastTimeElapsedOffsetX = offsetX
				lastTimeElapsedOffsetY = offsetY
				timeElapsedFrame:ClearAllPoints()
				timeElapsedFrame:SetPoint("TOP", UIWidgetTopCenterContainerFrame, "TOP", offsetX, offsetY)
			end
		end
		frame.UpdateTimeElapsedPosition = UpdateTimeElapsedPosition

		hooksecurefunc(UIWidgetTopCenterContainerFrame, "ProcessWidget", UpdateTimeElapsedPosition)
		hooksecurefunc(UIWidgetTopCenterContainerFrame, "UpdateWidgetLayout", UpdateTimeElapsedPosition)

		local function FreezeTimeElapsed(duration)
			timeElapsedBinding:SetEnabled(false)
			local formatted = timeElapsedFormatter:FormatNumber(duration)
			local text = format(L.timeElapsed, formatted)
			timeElapsedText:SetText(text)
			timeElapsedFrame:Show()
		end

		local function PVP_MATCH_COMPLETE(_, duration)
			core:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
			core:UnregisterEvent("PVP_MATCH_COMPLETE")
			FreezeTimeElapsed(duration)
		end

		local function PVP_MATCH_STATE_CHANGED()
			local state = GetActiveMatchState()
			if state == 3 then -- Enum.PvPMatchState.Engaged
				if not timeElapsedBinding:IsEnabled() then
					local startTime = GetTime() - GetActiveMatchDuration()
					timeElapsedDuration:SetTimeFromStart(startTime, 604800) -- 7 days max span so elapsed never expires
					timeElapsedBinding:SetDuration(timeElapsedDuration)
					timeElapsedBinding:SetEnabled(true)
					timeElapsedBinding:UpdateFontString()
					timeElapsedFrame:Show()
				end
			elseif state == 5 then -- Enum.PvPMatchState.Complete
				core:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
				local finalDuration = GetActiveMatchDuration()
				FreezeTimeElapsed(finalDuration)
			elseif state == 1 or state == 2 then -- Waiting (1) or StartUp (2)
				timeElapsedBinding:SetEnabled(false)
				timeElapsedText:SetText(timeElapsedZeroText)
				timeElapsedFrame:Show()
			else -- Inactive (0) or PostRound (4)
				timeElapsedBinding:SetEnabled(false)
				timeElapsedText:ClearText()
				timeElapsedFrame:Hide()
			end
		end

		local function TestTimeElapsed()
			if not db.profile.timeElapsed or isTimeElapsedActive then return end
			isTimeElapsedTesting = true
			ApplyTimeElapsedStyle()
			UpdateTimeElapsedPosition()
			local startTime = GetTime()
			timeElapsedDuration:SetTimeFromStart(startTime, 604800)
			timeElapsedBinding:SetDuration(timeElapsedDuration)
			timeElapsedBinding:SetEnabled(true)
			timeElapsedBinding:UpdateFontString()
			mockWidgetBox:Show()
			timeElapsedFrame:Show()
		end
		frame.TestTimeElapsed = TestTimeElapsed

		local function StopTestTimeElapsed()
			if not isTimeElapsedTesting then return end
			isTimeElapsedTesting = false
			mockWidgetBox:Hide()
			if not isTimeElapsedActive then
				timeElapsedBinding:SetEnabled(false)
				timeElapsedText:ClearText()
				timeElapsedFrame:Hide()
			end
		end
		frame.StopTestTimeElapsed = StopTestTimeElapsed

		function UpdateTimeElapsedState()
			local shouldBeLive = prevZone and prevZone ~= "arena" and db.profile.timeElapsed
			if shouldBeLive then
				ApplyTimeElapsedStyle()
				if isTimeElapsedTesting then
					StopTestTimeElapsed()
				end
				if not isTimeElapsedActive then
					isTimeElapsedActive = true
					core:RegisterEvent("PVP_MATCH_STATE_CHANGED", PVP_MATCH_STATE_CHANGED)
					core:RegisterEvent("PVP_MATCH_COMPLETE", PVP_MATCH_COMPLETE)
					PVP_MATCH_STATE_CHANGED()
				end
				UpdateTimeElapsedPosition()
				return
			end

			if isTimeElapsedActive then
				isTimeElapsedActive = false
				core:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
				core:UnregisterEvent("PVP_MATCH_COMPLETE")
				timeElapsedBinding:SetEnabled(false)
				timeElapsedText:ClearText()
				timeElapsedFrame:Hide()
			end

			if db.profile.timeElapsed then
				ApplyTimeElapsedStyle()
				if isTimeElapsedTesting then
					UpdateTimeElapsedPosition()
				elseif core:IsTesting() then
					TestTimeElapsed()
				end
			elseif isTimeElapsedTesting then
				StopTestTimeElapsed()
			end
		end
		frame.UpdateTimeElapsedProfile = UpdateTimeElapsedState
	end

	local function EnterPendingZone()
		local zoneKey, id = pendingZone, pendingZoneID
		pendingZone, pendingZoneID = nil, nil
		if zoneKey then
			prevZone = zoneKey
			UpdateAutoReleaseState()
			if UpdateTimeElapsedState then
				UpdateTimeElapsedState()
			end
			if frame.EnterEnemiesZone then
				frame.EnterEnemiesZone()
			end
			local zoneMod = zoneIds[zoneKey]
			zoneMod:EnterZone(id)
			NotifyOptions()
			if mod.debug then
				mod.debug.Start()
			end
		end
	end

	function core:PVP_BRAWL_INFO_UPDATED()
		local _, brawlID = mod.GetActiveMode()
		if brawlID then
			self:UnregisterEvent("PVP_BRAWL_INFO_UPDATED")
			EnterPendingZone()
		end
	end

	function core:UPDATE_BATTLEFIELD_STATUS(queueId)
		if GetBattlefieldStatus(queueId) == "active" then
			self:UnregisterEvent("UPDATE_BATTLEFIELD_STATUS")
			local mode, brawlID = mod.GetActiveMode()
			if mode == "brawl" and not brawlID then
				self:RegisterEvent("PVP_BRAWL_INFO_UPDATED")
				return
			end
			EnterPendingZone()
		end
	end

	function core:PLAYER_ENTERING_WORLD()
		local _, instanceType, _, _, _, _, _, id = GetInstanceInfo()
		local zoneKey = zoneIds[id] and id or zoneIds[instanceType] and instanceType or nil
		if instanceType == "pvp" or zoneKey then
			self:StopTest()
		end
		if zoneKey then
			pendingZone, pendingZoneID = zoneKey, id
			self:RegisterEvent("PLAYER_LEAVING_WORLD")
			self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
		end
	end

	function core:PLAYER_LEAVING_WORLD()
		self:UnregisterEvent("PLAYER_LEAVING_WORLD")
		self:UnregisterEvent("UPDATE_BATTLEFIELD_STATUS")
		if mod.isRetail then
			self:UnregisterEvent("PVP_BRAWL_INFO_UPDATED")
		end
		pendingZone, pendingZoneID = nil, nil
		self:StopTest()
		self:StopAllBars()
		if prevZone then
			zoneIds[prevZone]:ExitZone()
			prevZone = nil
			UpdateAutoReleaseState()
			if UpdateTimeElapsedState then
				UpdateTimeElapsedState()
			end
			if frame.ExitEnemiesZone then
				frame.ExitEnemiesZone()
			end
			NotifyOptions()
		end
	end
end

do
	local TEST_MODE_DURATION_SECONDS = 100
	local isTesting = false
	local testTimer = nil

	local function OnTestTimerExpired()
		testTimer = nil
		core:StopTest()
	end

	function core:IsTesting()
		return isTesting
	end
	frame.IsTesting = core.IsTesting

	function core:StopTest()
		if testTimer then
			testTimer:Cancel()
			testTimer = nil
		end
		if not isTesting then
			return
		end
		isTesting = false
		core:StopBarByData("capping:test", true)
		if frame.StopTestEnemies then
			frame.StopTestEnemies()
		end
		if frame.StopTestTimeElapsed then
			frame.StopTestTimeElapsed()
		end
		NotifyOptions()
	end
	frame.StopTest = core.StopTest

	function core:Test(locale)
		local _, instanceType = GetInstanceInfo()
		if instanceType == "pvp" then return end
		if testTimer then
			testTimer:Cancel()
		end
		isTesting = true
		local bar1 = core:StartBar(locale.queueBars, TEST_MODE_DURATION_SECONDS, mod.isTBC and 136106 or 236396, "colorQueue") -- Interface/Icons/Spell_nature_timestop or Achievement_BG_winWSG
		bar1:Set("capping:test", true)
		local bar2 = core:StartBar(locale.otherBars, 75, mod.isClassic and 132333 or 1582141, "colorOther") -- Interface/Icons/Ability_warrior_battleshout or Achievement_PVP_Legion03
		bar2:Set("capping:test", true)
		local bar3 = core:StartBar(locale.allianceBars, 45, 132486, "colorAlliance") -- Interface/Icons/INV_BannerPVP_02
		bar3:Set("capping:test", true)
		local bar4 = core:StartBar(locale.hordeBars, 25, 132485, "colorHorde") -- Interface/Icons/INV_BannerPVP_01
		bar4:Set("capping:test", true)
		if frame.TestEnemies then
			frame.TestEnemies()
		end
		if frame.TestTimeElapsed then
			frame.TestTimeElapsed()
		end
		testTimer = C_Timer.NewTimer(TEST_MODE_DURATION_SECONDS, OnTestTimerExpired)
		NotifyOptions()
	end
	frame.Test = core.Test
end

--------------------------------------------------------------------------------
-- Options
--

do
	frame:SetSize(db.profile.width, db.profile.height)
	frame:SetClampedToScreen(true)
	frame:SetFrameStrata("MEDIUM")
	frame:SetFixedFrameStrata(true)
	frame:SetFrameLevel(1)
	frame:SetFixedFrameLevel(true)
	frame:Show()

	local mover = CreateFrame("Frame", nil, frame)
	mover:SetHeight(15)
	mover:SetFrameStrata("MEDIUM")
	mover:SetFixedFrameStrata(true)
	mover:SetFrameLevel(5000)
	mover:SetFixedFrameLevel(true)
	mover:EnableMouse(true)
	mover:RegisterForDrag("LeftButton")
	frame.mover = mover

	local bg = mover:CreateTexture()
	bg:SetAllPoints(mover)
	bg:SetColorTexture(0, 1, 0, 0.3)
	local header = mover:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
	header:SetAllPoints(mover)
	header:SetText(addonName)

	UpdateMover()
	RefixPosition()

	mover:SetScript("OnEnter", function(f)
		HideBarTooltip()
		tooltip:SetOwner(f, db.profile.growUp and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
		tooltip:AddLine(L.anchorTooltip, 0.2, 1, 0.2, 1)
		tooltip:AddLine(L.anchorTooltipNote, 1, 1, 1, 1)
		tooltip:Show()
	end)
	mover:SetScript("OnLeave", function(f) if tooltip:GetOwner() == f then tooltip:Hide() end end)
	mover:SetScript("OnHide", function(f) if tooltip:GetOwner() == f then tooltip:Hide() end end)
	mover:SetScript("OnDragStart", function()
		if db.profile.position[5] == defaults.profile.position[5] then
			frame:StartMoving()
		end
	end)
	mover:SetScript("OnDragStop", function()
		if db.profile.position[5] == defaults.profile.position[5] then
			frame:StopMovingOrSizing()
			local point, _, relPoint, x, y = frame:GetPoint()
			x = math.floor(x+0.5)
			y = math.floor(y+0.5)
			db.profile.position = {point, relPoint, x, y, defaults.profile.position[5]}
			RefixPosition()
			NotifyOptions()
		end
	end)
	local function openOpts(tab)
		C_AddOns.EnableAddOn("Capping_Options") -- Make sure it wasn't left disabled for whatever reason
		C_AddOns.LoadAddOn("Capping_Options")
		if frame.OpenOptions then
			frame.OpenOptions(tab)
		end
	end
	mod.OpenOptions = openOpts
	SlashCmdList.Capping = function()
		openOpts()
	end
	SLASH_Capping1 = "/capping"
	mover:SetScript("OnMouseUp", function(_, btn)
		if btn == "RightButton" then
			openOpts("bars")
		end
	end)
end
