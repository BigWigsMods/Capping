local _, mod = ...

local math_floor = math.floor
local next = next
local pcall = pcall
local print = print
local type = type

local GetBattlefieldWinner = GetBattlefieldWinner
local GetBuildInfo = GetBuildInfo
local GetInstanceInfo = GetInstanceInfo
local GetLocale = GetLocale
local GetTime = GetTime
local UnitCastingInfo = UnitCastingInfo

local C_Map_GetBestMapForUnit = C_Map.GetBestMapForUnit
local C_AreaPoiInfo_GetAreaPOIForMap = C_AreaPoiInfo.GetAreaPOIForMap
local C_AreaPoiInfo_GetAreaPOIInfo = C_AreaPoiInfo.GetAreaPOIInfo
local C_UIWidgetManager_GetTopCenterWidgetSetID = C_UIWidgetManager.GetTopCenterWidgetSetID
local C_UIWidgetManager_GetBelowMinimapWidgetSetID = C_UIWidgetManager.GetBelowMinimapWidgetSetID
local C_UIWidgetManager_GetObjectiveTrackerWidgetSetID = C_UIWidgetManager.GetObjectiveTrackerWidgetSetID
local C_UIWidgetManager_GetPowerBarWidgetSetID = C_UIWidgetManager.GetPowerBarWidgetSetID
local C_UIWidgetManager_GetAllWidgetsBySetID = C_UIWidgetManager.GetAllWidgetsBySetID
local C_PvP_GetActiveMatchState = not mod.isClassic and C_PvP.GetActiveMatchState or nil
local C_PvP_GetActiveBrawlInfo = mod.isRetail and C_PvP.GetActiveBrawlInfo or nil
local C_EncodingUtil_SerializeCBOR = C_EncodingUtil.SerializeCBOR
local C_EncodingUtil_CompressString = C_EncodingUtil.CompressString
local C_EncodingUtil_EncodeBase64 = C_EncodingUtil.EncodeBase64

local requiredLogs = mod.isRetail and {
	--[0] = true, -- Log all

	[968] = { -- Eye of the Storm (Rated)
		rated = { widgetID = 1671, verifiedDeltas = { [2] = true, [3] = true, [4] = true, [12] = true, [75] = true, [85] = true } }, -- 3/4-base flag caps unverified
	},
	[2107] = { -- Arathi Basin
		solo = { widgetID = 1671, verifiedDeltas = { [7] = true, [10] = true, [15] = true, [50] = true } }, -- 5 bases unverified
		rated = { widgetID = 1671, verifiedDeltas = { [2] = true, [3] = true, [4] = true } }, -- 4/5 bases unverified
	},
	[2245] = { -- Deepwind Gorge
		solo = { widgetID = 2074, verifiedDeltas = { [7] = true, [10] = true, [15] = true, [50] = true } }, -- 5 bases unverified
		rated = { widgetID = 2074, verifiedDeltas = { [2] = true, [3] = true, [4] = true } }, -- 4/5 bases unverified
	},
} or mod.isClassic and {
	[30] = not mod.isVanilla and { normal = true } or nil, -- Alterac Valley
	[489] = not mod.isVanilla and { normal = true } or nil, -- Warsong Gulch
	[529] = not mod.isVanilla and { normal = true } or nil, -- Arathi Basin
	[566] = { normal = true }, -- Eye of the Storm
	[628] = { normal = true }, -- Isle of Conquest
	[726] = { normal = true }, -- Twin Peaks
	[761] = { normal = true }, -- The Battle for Gilneas
	[998] = { normal = true }, -- Temple of Kotmogu
	[1105] = { normal = true }, -- Deepwind Gorge
} or {}

local verifiedBrawls = mod.isRetail and {
	[566] = { -- Eye of the Storm
		[4] = { widgetID = 1671, verifiedDeltas = { [2] = true, [3] = true, [4] = true, [12] = true, [75] = true, [85] = true, [100] = true } }, -- Gravity Lapse (4-base flag cap unverified)
	},
	[998] = { -- Temple of Kotmogu
		[11] = true, -- Deep Six
	},
	[1681] = { -- Arathi Basin Winter
		[5] = true, -- Arathi Blizzard
	},
	[2106] = { -- Warsong Gulch
		[11] = true, -- Deep Six
	},
} or {}

local startTime = 0
local sessionLog = nil
local events = nil
local lastMapID = nil
local previousPOIs = nil
local activeWidgetSetIDs = nil
local activeLogRule = nil
local hasRequiredData = false
local previousLeftBarValue = nil
local previousRightBarValue = nil

local function AddEvent(eventName, eventData)
	local timestampMs = math_floor((GetTime() - startTime) * 1000 + 0.5)
	events[#events + 1] = {
		timestampMs = timestampMs,
		event = eventName,
		data = eventData,
	}
end

local widgetTypeGetters = {
	[0] = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo,
	[1] = C_UIWidgetManager.GetCaptureBarWidgetVisualizationInfo,
	[2] = C_UIWidgetManager.GetStatusBarWidgetVisualizationInfo,
	[3] = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo,
	[4] = C_UIWidgetManager.GetIconTextAndBackgroundWidgetVisualizationInfo,
	[5] = C_UIWidgetManager.GetDoubleIconAndTextWidgetVisualizationInfo,
	[6] = C_UIWidgetManager.GetStackedResourceTrackerWidgetVisualizationInfo,
	[7] = C_UIWidgetManager.GetIconTextAndCurrenciesWidgetVisualizationInfo,
	[8] = C_UIWidgetManager.GetTextWithStateWidgetVisualizationInfo,
	[9] = C_UIWidgetManager.GetHorizontalCurrenciesWidgetVisualizationInfo,
	[10] = C_UIWidgetManager.GetBulletTextListWidgetVisualizationInfo,
	[11] = C_UIWidgetManager.GetScenarioHeaderCurrenciesAndBackgroundWidgetVisualizationInfo,
	[12] = C_UIWidgetManager.GetTextureAndTextVisualizationInfo,
	[13] = C_UIWidgetManager.GetSpellDisplayVisualizationInfo,
	[14] = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo,
	[15] = C_UIWidgetManager.GetTextureAndTextRowVisualizationInfo,
	[16] = C_UIWidgetManager.GetZoneControlVisualizationInfo,
	[17] = C_UIWidgetManager.GetCaptureZoneVisualizationInfo,
	[18] = C_UIWidgetManager.GetTextureWithAnimationVisualizationInfo,
	[19] = C_UIWidgetManager.GetDiscreteProgressStepsVisualizationInfo,
	[20] = C_UIWidgetManager.GetScenarioHeaderTimerWidgetVisualizationInfo,
	[21] = C_UIWidgetManager.GetTextColumnRowVisualizationInfo,
	[22] = C_UIWidgetManager.GetSpacerVisualizationInfo,
	[23] = C_UIWidgetManager.GetUnitPowerBarWidgetVisualizationInfo,
	[24] = C_UIWidgetManager.GetFillUpFramesWidgetVisualizationInfo,
	[25] = C_UIWidgetManager.GetTextWithSubtextWidgetVisualizationInfo,
	[26] = C_UIWidgetManager.GetMapPinAnimationWidgetVisualizationInfo,
	[27] = C_UIWidgetManager.GetItemDisplayVisualizationInfo,
	[28] = C_UIWidgetManager.GetTugOfWarWidgetVisualizationInfo,
	[29] = C_UIWidgetManager.GetScenarioHeaderDelvesWidgetVisualizationInfo,
	[30] = C_UIWidgetManager.GetButtonHeaderWidgetVisualizationInfo,
	[31] = C_UIWidgetManager.GetPreyHuntProgressWidgetVisualizationInfo,
}

local ignoredWidgetFields = {
	tooltipLoc = true,
	leftBarTooltipLoc = true,
	rightBarTooltipLoc = true,
	widgetSizeSetting = true,
	frameTextureKit = true,
	orderIndex = true,
	inAnimType = true,
	outAnimType = true,
	widgetScale = true,
	layoutDirection = true,
	modelSceneLayer = true,
	scriptedAnimationEffectID = true,
	fillMotionType = true,
	barValueTextType = true,
	barTextEnabledState = true,
	barTextFontType = true,
	barTextSizeType = true,
	textEnabledState = true,
	textFontType = true,
	textSizeType = true,
	fontType = true,
	hAlign = true,
	bottomPadding = true,
	shiftTextType = true,
	overrideBarTextShownType = true,
}

local function StripIgnoredWidgetFields(value)
	if type(value) == "table" then
		local filtered = {}
		for key, fieldValue in next, value do
			if not ignoredWidgetFields[key] then
				filtered[key] = StripIgnoredWidgetFields(fieldValue)
			end
		end
		return filtered
	end
	return value
end

local function GetWidgetData(widgetID, widgetType)
	local getter = widgetTypeGetters[widgetType]
	if not getter then
		return nil
	end
	local widgetInfo = getter(widgetID)
	if not widgetInfo then
		return nil
	end
	return StripIgnoredWidgetFields(widgetInfo)
end

local function GetInitialWidgets(setIDLookup)
	local stored = {}
	for setID in next, setIDLookup do
		local widgets = C_UIWidgetManager_GetAllWidgetsBySetID(setID)
		if widgets then
			for index = 1, #widgets do
				local widget = widgets[index]
				if widget.widgetID then
					local widgetData = GetWidgetData(widget.widgetID, widget.widgetType)
					if widgetData then
						local shownState = widgetData.shownState
						if shownState == nil then -- Fallback only when shownState is absent (e.g. TextWithState defines both)
							if widgetData.spellInfo then -- SpellDisplay (type 13) stores visibility on spellInfo.shownState
								shownState = widgetData.spellInfo.shownState
							else -- IconAndText (type 0) stores visibility on state
								shownState = widgetData.state
							end
						end
						if shownState ~= 0 then
							stored[#stored + 1] = {
								widgetSetID = setID,
								widgetID = widget.widgetID,
								widgetType = widget.widgetType,
								data = widgetData,
							}
						end
					end
				end
			end
		end
	end
	if #stored == 0 then
		return nil
	end
	return stored
end

local function GetMapPOIs(mapID)
	if not mapID then
		return nil
	end
	local poiIDs = C_AreaPoiInfo_GetAreaPOIForMap(mapID)
	if not poiIDs or #poiIDs == 0 then
		return nil
	end
	lastMapID = mapID
	local savedPOIs = {}
	for index = 1, #poiIDs do
		local poiInfo = C_AreaPoiInfo_GetAreaPOIInfo(mapID, poiIDs[index])
		if poiInfo and poiInfo.areaPoiID then
			local areaPoiID = poiInfo.areaPoiID
			local name = poiInfo.name
			local description = poiInfo.description
			local textureIndex = poiInfo.textureIndex
			local atlasName = poiInfo.atlasName
			savedPOIs[#savedPOIs + 1] = {
				areaPoiID = areaPoiID,
				name = name,
				description = description,
				textureIndex = textureIndex,
				atlasName = atlasName,
			}
			previousPOIs[areaPoiID] = {
				name = name,
				description = description,
				textureIndex = textureIndex,
				atlasName = atlasName,
			}
		end
	end
	return savedPOIs
end

local logPopup = CreateFrame("Frame", "CappingDebugPopup", UIParent)
logPopup:Hide()
logPopup:SetSize(420, 180)
logPopup:SetPoint("CENTER", UIParent, "CENTER")
logPopup:EnableMouse(true)
logPopup:SetFrameStrata("DIALOG")
logPopup:SetFrameLevel(110)
logPopup:SetFixedFrameStrata(true)
logPopup:SetFixedFrameLevel(true)

do
	local border = CreateFrame("Frame", nil, logPopup, "DialogBorderOpaqueTemplate")
	border:SetAllPoints(logPopup)

	local messageText = logPopup:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	messageText:SetSize(380, 0)
	messageText:SetPoint("TOP", 0, -20)
	messageText:SetText("Please help improve Capping by giving us this text:")

	local function OnReadOnlyTextChanged(self, isUserInput)
		if isUserInput then
			self:SetText(self.readOnlyText)
			self:HighlightText()
		end
	end
	local function HighlightAllText(self)
		self:HighlightText()
	end
	local function CreateReadOnlyEditBox(anchorFrame, initialText)
		local editBox = CreateFrame("EditBox", nil, logPopup, "InputBoxTemplate")
		editBox:SetSize(360, 20)
		editBox:SetPoint("TOP", anchorFrame, "BOTTOM", 0, -10)
		editBox:SetAutoFocus(false)
		editBox.readOnlyText = initialText
		editBox:SetText(initialText)
		editBox:SetScript("OnTextChanged", OnReadOnlyTextChanged)
		editBox:SetScript("OnMouseUp", HighlightAllText)
		return editBox
	end

	local logEditBox = CreateReadOnlyEditBox(messageText, "")

	local discordText = logPopup:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	discordText:SetSize(380, 0)
	discordText:SetPoint("TOP", logEditBox, "BOTTOM", 0, -16)
	discordText:SetText("Post it on our Discord:")

	local discordEditBox = CreateReadOnlyEditBox(discordText, "discord.gg/gtDxWKvXE8")

	local closeButton = CreateFrame("Button", nil, logPopup, "UIPanelButtonTemplate")
	closeButton:SetSize(100, 22)
	closeButton:SetPoint("BOTTOM", 0, 16)
	closeButton:SetText("Close")
	closeButton:SetScript("OnClick", function()
		logPopup:Hide()
	end)

	function logPopup:ShowLog(encodedLog)
		logEditBox.readOnlyText = encodedLog
		logEditBox:SetText(encodedLog)
		logEditBox:SetCursorPosition(0)
		discordEditBox:SetCursorPosition(0)
		self:Show()
	end
end

local function CheckRequiredWidgetData(widgetID, widgetData)
	if hasRequiredData or not activeLogRule or not widgetData then return end
	if activeLogRule.widgetID and widgetID == activeLogRule.widgetID then
		if not widgetData.leftBarMax or widgetData.leftBarMax == 0 then return end
		local leftBarValue = widgetData.leftBarValue
		local rightBarValue = widgetData.rightBarValue
		if not leftBarValue or not rightBarValue then return end
		if previousLeftBarValue == nil then
			previousLeftBarValue = leftBarValue
			previousRightBarValue = rightBarValue
			return
		end
		local leftDelta = leftBarValue - previousLeftBarValue
		local rightDelta = rightBarValue - previousRightBarValue
		previousLeftBarValue = leftBarValue
		previousRightBarValue = rightBarValue
		local verifiedDeltas = activeLogRule.verifiedDeltas
		if (leftDelta > 0 and leftBarValue < widgetData.leftBarMax and not verifiedDeltas[leftDelta])
			or (rightDelta > 0 and rightBarValue < (widgetData.rightBarMax or widgetData.leftBarMax) and not verifiedDeltas[rightDelta]) then
			hasRequiredData = true
		end
	elseif activeLogRule.basesWidgetID and widgetID == activeLogRule.basesWidgetID then
		local minBases = activeLogRule.minBases
		if not minBases or widgetData.shownState ~= 1 or not widgetData.leftIcons or not widgetData.rightIcons then return end
		local leftCapturedBases = 0
		for index = 1, #widgetData.leftIcons do
			if widgetData.leftIcons[index].iconState == 2 then
				leftCapturedBases = leftCapturedBases + 1
			end
		end
		local rightCapturedBases = 0
		for index = 1, #widgetData.rightIcons do
			if widgetData.rightIcons[index].iconState == 2 then
				rightCapturedBases = rightCapturedBases + 1
			end
		end
		if leftCapturedBases >= minBases or rightCapturedBases >= minBases then
			hasRequiredData = true
		end
	end
end

local function PLAYER_LEAVING_WORLD()
	logPopup:UnregisterAllEvents()
	if hasRequiredData and #events > 0 then
		local ok1, serialized = pcall(C_EncodingUtil_SerializeCBOR, sessionLog)
		local ok2, compressed
		if ok1 and serialized then
			ok2, compressed = pcall(C_EncodingUtil_CompressString, serialized, 0) -- Enum.CompressionMethod.Deflate = 0
		end
		local ok3, encoded
		if ok2 and compressed then
			ok3, encoded = pcall(C_EncodingUtil_EncodeBase64, compressed)
		end
		if ok3 and encoded then
			local encodedLog = "```CAPLOG1:" .. encoded .. "```"
			logPopup:ShowLog(encodedLog)
		else
			print("CappingDebug encode failed:", ok1, ok2, ok3, not ok1 and serialized or not ok2 and compressed or encoded)
		end
	end
	sessionLog = nil
	events = nil
	previousPOIs = nil
	activeWidgetSetIDs = nil
	activeLogRule = nil
	hasRequiredData = false
	previousLeftBarValue = nil
	previousRightBarValue = nil
	lastMapID = nil
	startTime = 0
end

local function UPDATE_UI_WIDGET(eventName, widgetInfo)
	if not widgetInfo or not widgetInfo.widgetID or not activeWidgetSetIDs[widgetInfo.widgetSetID] then return end
	local widgetData = GetWidgetData(widgetInfo.widgetID, widgetInfo.widgetType)
	CheckRequiredWidgetData(widgetInfo.widgetID, widgetData)
	AddEvent(eventName, {
		widgetSetID = widgetInfo.widgetSetID,
		widgetID = widgetInfo.widgetID,
		widgetType = widgetInfo.widgetType,
		data = widgetData,
	})
end

local function AREA_POIS_UPDATED(eventName)
	local currentMapID = C_Map_GetBestMapForUnit("player")
	if not currentMapID then return end
	if not sessionLog.uiMapID then
		sessionLog.uiMapID = currentMapID
	end
	if lastMapID and currentMapID ~= lastMapID then
		previousPOIs = {}
	end
	lastMapID = currentMapID

	local poiIDs = C_AreaPoiInfo_GetAreaPOIForMap(currentMapID)
	local poiCount = poiIDs and #poiIDs or 0
	if poiCount == 0 and not next(previousPOIs) then return end

	local currentPOIs = {}
	local changes = {}
	for index = 1, poiCount do
		local poiInfo = C_AreaPoiInfo_GetAreaPOIInfo(currentMapID, poiIDs[index])
		if poiInfo and poiInfo.areaPoiID then
			local areaPoiID = poiInfo.areaPoiID
			local name = poiInfo.name
			local description = poiInfo.description
			local textureIndex = poiInfo.textureIndex
			local atlasName = poiInfo.atlasName
			currentPOIs[areaPoiID] = {
				name = name,
				description = description,
				textureIndex = textureIndex,
				atlasName = atlasName,
			}
			local previous = previousPOIs[areaPoiID]
			if not previous then
				changes[#changes + 1] = {
					action = "added",
					areaPoiID = areaPoiID,
					name = name,
					description = description,
					textureIndex = textureIndex,
					atlasName = atlasName,
				}
			elseif previous.textureIndex ~= textureIndex or previous.atlasName ~= atlasName or previous.name ~= name or previous.description ~= description then
				changes[#changes + 1] = {
					action = "changed",
					areaPoiID = areaPoiID,
					name = name,
					description = description,
					textureIndex = textureIndex,
					atlasName = atlasName,
					previousTextureIndex = previous.textureIndex,
					previousAtlasName = previous.atlasName,
					previousName = previous.name ~= name and previous.name or nil,
					previousDescription = previous.description ~= description and previous.description or nil,
				}
			end
		end
	end

	for areaPoiID, previous in next, previousPOIs do
		if not currentPOIs[areaPoiID] then
			changes[#changes + 1] = {
				action = "removed",
				areaPoiID = areaPoiID,
				name = previous.name,
				description = previous.description,
				textureIndex = previous.textureIndex,
				atlasName = previous.atlasName,
			}
		end
	end

	previousPOIs = currentPOIs
	if #changes > 0 then
		AddEvent(eventName, {
			mapID = currentMapID,
			changes = changes,
		})
	end
end

local desiredCastNames = {
	Capturing = true,
	Opening = true,
}

local function UNIT_SPELLCAST_START(eventName)
	local spellName, displayName, _, startTimeMs, endTimeMs, _, _, _, spellID = UnitCastingInfo("player")
	if not spellName or not startTimeMs or not endTimeMs or endTimeMs <= startTimeMs then return end
	if not desiredCastNames[spellName] and not desiredCastNames[displayName] then
		return
	end
	if not hasRequiredData and activeLogRule and activeLogRule.requireCast then
		hasRequiredData = true
	end
	local castSeconds = math_floor(((endTimeMs - startTimeMs) / 1000) * 10 + 0.5) / 10
	AddEvent(eventName, {
		spellID = spellID,
		spellName = spellName,
		displayName = displayName,
		castSeconds = castSeconds,
	})
end

local function OnChatOrBossMessage(eventName, message, senderName, _, _, playerName)
	AddEvent(eventName, {
		message = message,
		senderName = senderName,
		playerName = playerName,
	})
end

local function PVP_MATCH_STATE_CHANGED(eventName)
	local matchState = C_PvP_GetActiveMatchState()
	AddEvent(eventName, {
		matchState = matchState,
	})
end

local function PVP_MATCH_COMPLETE(eventName, winner, duration)
	AddEvent(eventName, {
		winner = winner,
		duration = duration,
	})
end

local function UPDATE_BATTLEFIELD_SCORE(eventName)
	local winner = GetBattlefieldWinner()
	if winner ~= nil then
		logPopup:UnregisterEvent("UPDATE_BATTLEFIELD_SCORE")
		AddEvent(eventName, {
			winner = winner,
		})
	end
end

local eventHandlers = {
	UPDATE_UI_WIDGET = UPDATE_UI_WIDGET,
	AREA_POIS_UPDATED = AREA_POIS_UPDATED,
	UNIT_SPELLCAST_START = UNIT_SPELLCAST_START,
	CHAT_MSG_BG_SYSTEM_ALLIANCE = OnChatOrBossMessage,
	CHAT_MSG_BG_SYSTEM_HORDE = OnChatOrBossMessage,
	CHAT_MSG_BG_SYSTEM_NEUTRAL = OnChatOrBossMessage,
	RAID_BOSS_EMOTE = OnChatOrBossMessage,
	RAID_BOSS_WHISPER = OnChatOrBossMessage,
	PVP_MATCH_STATE_CHANGED = PVP_MATCH_STATE_CHANGED,
	PVP_MATCH_COMPLETE = PVP_MATCH_COMPLETE,
	UPDATE_BATTLEFIELD_SCORE = UPDATE_BATTLEFIELD_SCORE,
	PLAYER_LEAVING_WORLD = PLAYER_LEAVING_WORLD,
}

logPopup:SetScript("OnEvent", function(_, eventName, ...)
	eventHandlers[eventName](eventName, ...)
end)

local function StartLogging()
	if sessionLog then return end
	local instanceName, _, _, _, maxPlayers, _, _, instanceID = GetInstanceInfo()
	local activeMode, brawlID = mod.GetActiveMode()
	local logRule = requiredLogs[0]
	if not logRule then
		if activeMode == "brawl" then
			local verified = instanceID and verifiedBrawls[instanceID]
			local brawlRule = verified and brawlID and verified[brawlID]
			if brawlRule == nil then
				logRule = true
			elseif type(brawlRule) == "table" then
				logRule = brawlRule
			end
		else
			local requiredModes = instanceID and requiredLogs[instanceID]
			logRule = requiredModes and requiredModes[activeMode]
		end
	end
	if not logRule then return end

	startTime = GetTime()
	lastMapID = nil
	previousPOIs = {}
	events = {}
	activeLogRule = type(logRule) == "table" and logRule or nil
	hasRequiredData = logRule == true
	previousLeftBarValue = nil
	previousRightBarValue = nil

	local buildVersion, buildNumber = GetBuildInfo()
	local currentMapID = C_Map_GetBestMapForUnit("player")
	local locale = GetLocale()
	local playerFaction = mod.GetPlayerFaction()
	local initialMatchState = C_PvP_GetActiveMatchState and C_PvP_GetActiveMatchState() or nil
	local brawlInfo = activeMode == "brawl" and C_PvP_GetActiveBrawlInfo and C_PvP_GetActiveBrawlInfo() or nil
	local topCenterWidgetSetID = C_UIWidgetManager_GetTopCenterWidgetSetID()
	local belowMinimapWidgetSetID = C_UIWidgetManager_GetBelowMinimapWidgetSetID()
	local objectiveTrackerWidgetSetID = C_UIWidgetManager_GetObjectiveTrackerWidgetSetID()
	local powerBarWidgetSetID = C_UIWidgetManager_GetPowerBarWidgetSetID()
	local widgetSetIDs = {
		topCenter = topCenterWidgetSetID,
		belowMinimap = belowMinimapWidgetSetID,
		objectiveTracker = objectiveTrackerWidgetSetID,
		powerBar = powerBarWidgetSetID,
	}
	activeWidgetSetIDs = {}
	for _, setID in next, widgetSetIDs do
		activeWidgetSetIDs[setID] = true
	end
	local initialWidgets = GetInitialWidgets(activeWidgetSetIDs)
	if activeLogRule and initialWidgets then
		for index = 1, #initialWidgets do
			local widget = initialWidgets[index]
			CheckRequiredWidgetData(widget.widgetID, widget.data)
		end
	end
	local initialPOIs = GetMapPOIs(currentMapID)

	sessionLog = {
		version = buildVersion,
		build = buildNumber,
		flavor = mod.flavor,
		instanceID = instanceID,
		instanceName = instanceName,
		maxPlayers = maxPlayers,
		uiMapID = currentMapID,
		mode = activeMode,
		brawlInfo = brawlInfo,
		locale = locale,
		playerFaction = playerFaction,
		matchState = initialMatchState,
		widgetSetIDs = widgetSetIDs,
		initialWidgets = initialWidgets,
		initialPOIs = initialPOIs,
		events = events,
	}

	logPopup:RegisterEvent("UPDATE_UI_WIDGET")
	logPopup:RegisterEvent("AREA_POIS_UPDATED")
	logPopup:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
	logPopup:RegisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE")
	logPopup:RegisterEvent("CHAT_MSG_BG_SYSTEM_HORDE")
	logPopup:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
	logPopup:RegisterEvent("RAID_BOSS_EMOTE")
	logPopup:RegisterEvent("RAID_BOSS_WHISPER")
	if mod.isClassic then
		logPopup:RegisterEvent("UPDATE_BATTLEFIELD_SCORE")
	else
		logPopup:RegisterEvent("PVP_MATCH_STATE_CHANGED")
		logPopup:RegisterEvent("PVP_MATCH_COMPLETE")
	end
	logPopup:RegisterEvent("PLAYER_LEAVING_WORLD")
end

mod.debug = {
	Start = StartLogging,
}
