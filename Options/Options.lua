
--------------------------------------------------------------------------------
-- Locals
--

local acr = LibStub("AceConfigRegistry-3.0")
local acd = LibStub("AceConfigDialog-3.0")
local AceGUI = LibStub("AceGUI-3.0")
local LibSharedMedia = LibStub("LibSharedMedia-3.0")
local FONT = LibSharedMedia.MediaType and LibSharedMedia.MediaType.FONT or "font"
local STATUSBAR = LibSharedMedia.MediaType and LibSharedMedia.MediaType.STATUSBAR or "statusbar"
local BORDER = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BORDER or "border"
local BACKGROUND = LibSharedMedia.MediaType and LibSharedMedia.MediaType.BACKGROUND or "background"
local cap = CappingFrame
local defaultProfile = cap.defaultProfile
local L
do
	local _, mod = ...
	L = mod.L
end

local ClearImportState

--------------------------------------------------------------------------------
-- Options
--

do
	local ICON_COORDS = { 0.07, 0.93, 0.07, 0.93 }
	local function IsBorderSetToNone() return cap.db.profile.borderName == "None" end
	local function IsBackgroundSetToNone() return cap.db.profile.backgroundName == "None" end
	local function IsTextDisabled() return not cap.db.profile.text end
	local function IsTimeDisabled() return not cap.db.profile.timeText end
	local function IsIconDisabled() return not cap.db.profile.icon end
	local function IsDetachedIconDisabled() return not cap.db.profile.icon or not cap.db.profile.detachedIcon end
	local function IsAnchorPointDefault() return cap.db.profile.position[5] == defaultProfile.position[5] end
	local function IsCopyCustomAnchorWidthEnabled() return cap.db.profile.copyCustomAnchorWidth end
	local function IsFlagCarriersDisabled() return not cap.db.profile.flagCarriers end
	local function IsEnemiesDisabled() return not cap.db.profile.enemiesEnabled end
	local function IsEnemiesBorderNone() return not cap.db.profile.enemiesEnabled or cap.db.profile.enemiesBorderName == "None" end
	local function IsEnemiesBackgroundNone() return not cap.db.profile.enemiesEnabled or cap.db.profile.enemiesBackgroundName == "None" end
	local function IsEnemiesTargetCountDisabled() return not cap.db.profile.enemiesEnabled or not cap.db.profile.enemiesShowTargetCount end
	local function IsEnemiesCarrierIconDisabled() return not cap.db.profile.enemiesEnabled or not cap.db.profile.enemiesShowCarrierIcon end
	local function IsTimeElapsedDisabled() return not cap.db.profile.timeElapsed end
	local function IsInBattleground()
		local _, instanceType = GetInstanceInfo()
		return instanceType == "pvp"
	end

	local function GetColor(info)
		local color = cap.db.profile[info[#info]]
		return color[1], color[2], color[3], color[4]
	end
	local function SetColor(info, r, g, b, a)
		cap.db.profile[info[#info]] = {r, g, b, a}
		cap.UpdateProfile()
	end
	local function GetMedia(info)
		local current = cap.db.profile[info[#info]]
		for i, v in next, LibSharedMedia:List(info.arg) do
			if v == current then return i end
		end
	end
	local function SetMedia(info, value)
		local list = LibSharedMedia:List(info.arg)
		cap.db.profile[info[#info]] = list[value]
		cap.UpdateProfile()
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
	local function ResetSettings(info)
		for i = 1, #info.arg do
			local key = info.arg[i]
			local defaultValue = defaultProfile[key]
			cap.db.profile[key] = type(defaultValue) == "table" and CopyTable(defaultValue) or defaultValue
		end
		cap.UpdateProfile()
	end
	local function SetTextAlign(info, value)
		cap.db.profile[info[#info]] = value
		cap.db.profile[info.arg] = defaultProfile[info.arg]
		cap.UpdateProfile()
	end
	local function GetPosition(info)
		return cap.db.profile.position[info.arg]
	end
	local function SetPosition(info, value)
		local idx = info.arg
		if idx <= 2 and not cap.IsValidFramePoint(value) then
			return
		end
		cap.db.profile.position[idx] = value
		cap.RefixPosition()
	end
	local function GetEnemiesPosition(info)
		return cap.db.profile.enemiesPosition[info.arg]
	end
	local function SetEnemiesPosition(info, value)
		cap.db.profile.enemiesPosition[info.arg] = value
		cap.RefixEnemiesPosition()
	end
	local function SetEnemiesOption(info, value)
		cap.db.profile[info[#info]] = value
		cap.UpdateEnemiesProfile()
	end
	local function SetEnemiesColor(info, r, g, b, a)
		local minAlpha = info.arg
		if minAlpha and a < minAlpha then
			a = minAlpha
		end
		cap.db.profile[info[#info]] = {r, g, b, a}
		cap.UpdateEnemiesProfile()
	end
	local function SetEnemiesMedia(info, value)
		local list = LibSharedMedia:List(info.arg)
		cap.db.profile[info[#info]] = list[value]
		cap.UpdateEnemiesProfile()
	end
	local function SetTimeElapsedOption(info, value)
		cap.db.profile[info[#info]] = value
		cap.UpdateTimeElapsedProfile()
	end
	local function SetTimeElapsedColor(info, r, g, b, a)
		local minAlpha = info.arg
		if minAlpha and a < minAlpha then
			a = minAlpha
		end
		cap.db.profile[info[#info]] = {r, g, b, a}
		cap.UpdateTimeElapsedProfile()
	end
	local function SetTimeElapsedMedia(info, value)
		local list = LibSharedMedia:List(info.arg)
		cap.db.profile[info[#info]] = list[value]
		cap.UpdateTimeElapsedProfile()
	end
	local function SetTimeElapsedPosition(info, value)
		cap.db.profile[info[#info]] = value
		cap.UpdateTimeElapsedPosition()
	end

	local sharingVersion = "CAP1"
	local excludedFromExport = {
		targetFriendlyCarrierKeybind = true,
		targetEnemyCarrierKeybind = true,
		enemiesFocusClick = true,
		enemiesPingClick = true,
	}
	local importString = ""
	local importedProfile = nil
	local importTargetProfile = nil

	function ClearImportState()
		importString = ""
		importedProfile = nil
		importTargetProfile = nil
	end

	local function GetExportString()
		local exportData = {
			version = sharingVersion,
			profile = {},
		}
		for k in next, defaultProfile do
			if not excludedFromExport[k] then
				exportData.profile[k] = cap.db.profile[k]
			end
		end
		local serialized = C_EncodingUtil.SerializeCBOR(exportData)
		local compressed = C_EncodingUtil.CompressString(serialized, 0) -- Enum.CompressionMethod.Deflate = 0
		local encoded = C_EncodingUtil.EncodeBase64(compressed)
		return sharingVersion .. ":" .. encoded
	end

	local function DecodeImportString(str)
		importedProfile = nil
		importTargetProfile = nil
		if type(str) ~= "string" then return end
		str = str:match("^%s*(.-)%s*$")
		if str == "" then return end

		local versionPlain, importData = str:match("^(%w+):(%S+)$")
		if versionPlain ~= sharingVersion then return end

		local okDecode, decoded = pcall(C_EncodingUtil.DecodeBase64, importData)
		if not okDecode or not decoded then return end

		local okDecompress, decompressed = pcall(C_EncodingUtil.DecompressString, decoded, 0) -- Enum.CompressionMethod.Deflate = 0
		if not okDecompress or not decompressed then return end

		local okDeserialize, data = pcall(C_EncodingUtil.DeserializeCBOR, decompressed)
		if not okDeserialize or type(data) ~= "table" then return end
		if data.version ~= sharingVersion or type(data.profile) ~= "table" then return end

		for k in next, defaultProfile do
			if not excludedFromExport[k] and type(data.profile[k]) ~= "nil" then
				importedProfile = data.profile
				return
			end
		end
	end

	local function ImportProfile()
		local profileName = cap.db:GetCurrentProfile()
		if not importTargetProfile then
			return
		end
		if not importedProfile or importTargetProfile ~= profileName then
			ClearImportState()
			return
		end
		for k, defaultValue in next, defaultProfile do
			if not excludedFromExport[k] then
				local value = importedProfile[k]
				if type(value) ~= "nil" then
					cap.db.profile[k] = type(value) == "table" and CopyTable(value) or value
				elseif type(defaultValue) == "table" then
					cap.db.profile[k] = CopyTable(defaultValue)
				else
					cap.db.profile[k] = defaultValue
				end
			end
		end
		ClearImportState()
		cap.UpdateProfile()
		print("|cFF33FF99Capping|r: " .. L.importSuccess:format(profileName))
	end

	local profileOptions = LibStub("AceDBOptions-3.0"):GetOptionsTable(cap.db)
	local profilesName = profileOptions.name
	local profilesDesc = profileOptions.desc
	profileOptions.name = L.general
	profileOptions.order = 1

	local anchorPointValues = {
		TOPLEFT = L.TOPLEFT,
		TOP = L.TOP,
		TOPRIGHT = L.TOPRIGHT,
		LEFT = L.left,
		CENTER = L.center,
		RIGHT = L.right,
		BOTTOMLEFT = L.BOTTOMLEFT,
		BOTTOM = L.BOTTOM,
		BOTTOMRIGHT = L.BOTTOMRIGHT,
	}
	local horizontalAlignValues = {
		LEFT = L.left,
		CENTER = L.center,
		RIGHT = L.right,
	}
	local sidePositionValues = {
		LEFT = L.left,
		RIGHT = L.right,
	}

	local barClickOptions = {
		NONE = L.none,
		SAY = L.sayChat,
		INSTANCE_CHAT = L.raidChat,
	}
	local function SetBarClickOption(info, value)
		cap.db.profile[info[#info]] = value
		cap.UpdateBarClickState()
	end
	local function SetSimpleOption(info, value)
		cap.db.profile[info[#info]] = value
	end
	local function SetFlagCarrierKeybind(info, key)
		local optionKey = info[#info]
		key = key:upper()
		cap.db.profile[optionKey] = key
		if key ~= "" then
			local otherKey = optionKey == "targetFriendlyCarrierKeybind" and "targetEnemyCarrierKeybind" or "targetFriendlyCarrierKeybind"
			if cap.db.profile[otherKey] == key then
				cap.db.profile[otherKey] = ""
			end
		end
		cap.UpdateProfile()
	end

	local enemiesClickSorting = {
		"NONE",
		"RIGHT", "MIDDLE", "BUTTON4", "BUTTON5",
		"SHIFT-LEFT", "SHIFT-RIGHT", "SHIFT-MIDDLE", "SHIFT-BUTTON4", "SHIFT-BUTTON5",
		"CTRL-LEFT", "CTRL-RIGHT", "CTRL-MIDDLE", "CTRL-BUTTON4", "CTRL-BUTTON5",
		"ALT-LEFT", "ALT-RIGHT", "ALT-MIDDLE", "ALT-BUTTON4", "ALT-BUTTON5",
	}
	local enemiesClickOptions = { NONE = L.none }
	if cap.enemiesClickLabels then
		for k, v in next, cap.enemiesClickLabels do
			enemiesClickOptions[k] = v
		end
	end
	local function SetEnemiesClickOption(info, value)
		local optionKey = info[#info]
		local previousValue = cap.db.profile[optionKey]
		if value == previousValue then return end
		if value ~= "NONE" then
			local otherKey = optionKey == "enemiesFocusClick" and "enemiesPingClick" or "enemiesFocusClick"
			if cap.db.profile[otherKey] == value then
				cap.db.profile[otherKey] = previousValue
			end
		end
		cap.db.profile[optionKey] = value
		cap.UpdateEnemiesProfile()
	end

	local acOptions = {
		name = "Capping",
		type = "group",
		childGroups = "tree",
		get = function(info)
			return cap.db.profile[info[#info]]
		end,
		set = function(info, value)
			cap.db.profile[info[#info]] = value
			cap.UpdateProfile()
		end,
		args = {
			introduction = {
				type = "description",
				name = L.introduction,
				order = 0,
				fontSize = "small",
				width = "full",
			},
			test = {
				type = "execute",
				name = function()
					if cap:IsTesting() then
						return L.stopTest
					else
						return L.startTest
					end
				end,
				order = 0.2,
				width = 1.5,
				disabled = IsInBattleground,
				func = function()
					if cap:IsTesting() then
						cap:StopTest()
					else
						cap:Test(L)
					end
				end,
			},
			discord = {
				type = "input",
				get = function() return "discord.gg/gtDxWKvXE8" end,
				set = false,
				name = "Discord",
				order = 0.4,
				width = 1.5,
			},
			bars = {
				name = L.bars,
				icon = 134376,
				iconCoords = ICON_COORDS,
				order = 1,
				type = "group",
				childGroups = "tab",
				args = {
					lock = {
						type = "toggle",
						name = L.lock,
						desc = L.lockDesc,
						order = 0.2,
						width = "full",
					},
					general = {
						name = L.general,
						order = 1,
						type = "group",
						args = {
							spacing = {
								type = "range",
								name = L.spacing,
								desc = L.spacingDesc,
								order = 1,
								min = 0,
								max = 20,
								step = 1,
								width = 1,
							},
							fill = {
								type = "toggle",
								name = L.fill,
								desc = L.fillDesc,
								order = 2,
								width = 1,
							},
							growUp = {
								type = "toggle",
								name = L.growUpwards,
								desc = L.growingUpwardsDesc,
								order = 3,
								width = 1,
							},
							barTexture = {
								type = "select",
								name = L.texture,
								order = 4,
								width = 2,
								values = LibSharedMedia:List(STATUSBAR),
								itemControl = "DDI-Statusbar",
								arg = STATUSBAR,
								get = GetMedia,
								set = SetMedia,
							},
							borderSpacer = {
								type = "description",
								name = "\n\n",
								order = 5,
								width = "full",
							},
							borderHeader = {
								type = "header",
								name = L.border,
								order = 6,
							},
							borderName = {
								type = "select",
								name = L.borderName,
								order = 7,
								width = 1.5,
								values = LibSharedMedia:List(BORDER),
								arg = BORDER,
								get = GetMedia,
								set = SetMedia,
							},
							borderColor = {
								type = "color",
								name = L.borderColor,
								order = 8,
								hasAlpha = true,
								width = 1.5,
								get = GetColor,
								set = SetColor,
								disabled = IsBorderSetToNone,
							},
							borderSize = {
								type = "range",
								name = L.borderSize,
								order = 9,
								min = 1,
								max = 32,
								step = 1,
								width = 1.5,
								disabled = IsBorderSetToNone,
							},
							borderOffset = {
								type = "range",
								name = L.borderOffset,
								order = 10,
								min = 0,
								max = 32,
								step = 1,
								width = 1.5,
								disabled = IsBorderSetToNone,
							},
							backgroundSpacer = {
								type = "description",
								name = "\n\n",
								order = 11,
								width = "full",
							},
							backgroundHeader = {
								type = "header",
								name = L.background,
								order = 12,
							},
							backgroundName = {
								type = "select",
								name = L.background,
								order = 13,
								width = 1.5,
								values = LibSharedMedia:List(BACKGROUND),
								arg = BACKGROUND,
								get = GetMedia,
								set = SetMedia,
							},
							backgroundColor = {
								type = "color",
								name = L.backgroundColor,
								order = 14,
								hasAlpha = true,
								width = 1.5,
								get = GetColor,
								set = SetColor,
								disabled = IsBackgroundSetToNone,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 15,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 16,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 17,
								arg = {"spacing", "fill", "growUp", "barTexture", "borderName", "borderColor", "borderSize", "borderOffset", "backgroundName", "backgroundColor"},
								func = ResetSettings,
							},
						},
					},
					text = {
						name = L.text,
						order = 2,
						type = "group",
						args = {
							font = {
								type = "select",
								name = L.font,
								order = 1,
								width = 1.5,
								values = LibSharedMedia:List(FONT),
								itemControl = "DDI-Font",
								arg = FONT,
								get = GetMedia,
								set = SetMedia,
							},
							fontSize = {
								type = "range",
								name = L.fontSize,
								desc = L.fontSizeDesc,
								order = 2,
								width = 1.5,
								softMax = 100,
								max = 200,
								min = 10,
								step = 1,
							},
							outline = {
								type = "select",
								name = L.outline,
								order = 3,
								width = 1,
								values = {
									NONE = L.none,
									OUTLINE = L.thin,
									THICKOUTLINE = L.thick,
								},
							},
							monochrome = {
								type = "toggle",
								name = L.monochrome,
								desc = L.monochromeDesc,
								order = 4,
								width = 1,
							},
							slugRendering = {
								type = "toggle",
								name = L.slugRendering,
								desc = L.slugRenderingDesc,
								order = 5,
								width = 1,
							},
							textSpacer = {
								type = "description",
								name = "\n\n",
								order = 6,
								width = "full",
							},
							textHeader = {
								type = "header",
								name = L.text,
								order = 7,
							},
							text = {
								type = "toggle",
								name = L.text,
								desc = L.textDesc,
								order = 8,
								width = 1.5,
							},
							alignText = {
								type = "select",
								name = L.alignText,
								order = 9,
								width = 1.5,
								values = horizontalAlignValues,
								arg = "textOffsetX",
								set = SetTextAlign,
								disabled = IsTextDisabled,
							},
							textOffsetX = {
								type = "range",
								name = L.positionX,
								desc = L.positionDesc,
								order = 10,
								width = 1.5,
								min = -100,
								max = 100,
								step = 1,
								disabled = IsTextDisabled,
							},
							textOffsetY = {
								type = "range",
								name = L.positionY,
								desc = L.positionDesc,
								order = 11,
								width = 1.5,
								min = -100,
								max = 100,
								step = 1,
								disabled = IsTextDisabled,
							},
							timeSpacer = {
								type = "description",
								name = "\n\n",
								order = 12,
								width = "full",
							},
							timeHeader = {
								type = "header",
								name = L.time,
								order = 13,
							},
							timeText = {
								type = "toggle",
								name = L.time,
								desc = L.timeDesc,
								order = 14,
								width = 1.5,
							},
							alignTime = {
								type = "select",
								name = L.alignTime,
								order = 15,
								width = 1.5,
								values = horizontalAlignValues,
								arg = "timeOffsetX",
								set = SetTextAlign,
								disabled = IsTimeDisabled,
							},
							timeOffsetX = {
								type = "range",
								name = L.positionX,
								desc = L.positionDesc,
								order = 16,
								width = 1.5,
								min = -100,
								max = 100,
								step = 1,
								disabled = IsTimeDisabled,
							},
							timeOffsetY = {
								type = "range",
								name = L.positionY,
								desc = L.positionDesc,
								order = 17,
								width = 1.5,
								min = -100,
								max = 100,
								step = 1,
								disabled = IsTimeDisabled,
							},
							timeDecimals = {
								type = "range",
								name = L.cooldownDecimalsThreshold,
								desc = L.cooldownDecimalsThresholdDesc,
								order = 18,
								width = 3,
								min = 0,
								max = 60,
								step = 1,
								disabled = IsTimeDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 19,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 20,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 21,
								arg = {"font", "fontSize", "outline", "monochrome", "slugRendering", "text", "alignText", "textOffsetX", "textOffsetY", "timeText", "alignTime", "timeOffsetX", "timeOffsetY", "timeDecimals"},
								func = ResetSettings,
							},
						},
					},
					icon = {
						name = L.icon,
						order = 3,
						type = "group",
						args = {
							icon = {
								type = "toggle",
								name = L.icon,
								desc = L.iconDesc,
								order = 1,
								width = 1,
							},
							iconKeepAspectRatio = {
								type = "toggle",
								name = L.keepAspectRatio,
								desc = L.keepAspectRatioDesc,
								order = 2,
								width = 1,
								disabled = IsIconDisabled,
							},
							alignIcon = {
								type = "select",
								name = L.iconPosition,
								desc = L.iconPositionDesc,
								order = 3,
								width = 1,
								values = {
									LEFT = L.left,
									RIGHT = L.right,
								},
								disabled = IsIconDisabled,
							},
							iconWidthOffset = {
								type = "range",
								name = L.iconWidthOffset,
								order = 4,
								width = 1.5,
								min = -50,
								max = 50,
								step = 1,
								disabled = IsIconDisabled,
							},
							iconZoom = {
								type = "range",
								name = L.zoom,
								desc = L.zoomDesc,
								order = 5,
								width = 1.5,
								min = 0,
								max = 0.5,
								step = 0.01,
								isPercent = true,
								disabled = IsIconDisabled,
							},
							detachedIcon = {
								type = "toggle",
								name = L.detachedIcon,
								order = 6,
								width = 1.5,
								disabled = IsIconDisabled,
							},
							iconOffset = {
								type = "range",
								name = L.iconOffset,
								desc = L.positionDesc,
								order = 7,
								width = 1.5,
								min = 1,
								max = 100,
								step = 1,
								disabled = IsDetachedIconDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 8,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 9,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 10,
								arg = {"icon", "iconKeepAspectRatio", "alignIcon", "iconWidthOffset", "iconZoom", "detachedIcon", "iconOffset"},
								func = ResetSettings,
							},
						},
					},
					colors = {
						name = L.colors,
						order = 4,
						type = "group",
						args = {
							colorText = {
								name = L.textColor,
								type = "color",
								hasAlpha = true,
								order = 1,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							colorTextShadow = {
								name = L.textShadow,
								type = "color",
								hasAlpha = true,
								order = 2,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							colorAlliance = {
								name = L.allianceBars,
								type = "color",
								hasAlpha = true,
								order = 3,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							colorHorde = {
								name = L.hordeBars,
								type = "color",
								hasAlpha = true,
								order = 4,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							colorQueue = {
								name = L.queueBars,
								type = "color",
								hasAlpha = true,
								order = 5,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							colorOther = {
								name = L.otherBars,
								type = "color",
								hasAlpha = true,
								order = 6,
								width = 1.5,
								get = GetColor,
								set = SetColor,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 7,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 8,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 9,
								arg = {"colorText", "colorTextShadow", "colorAlliance", "colorHorde", "colorQueue", "colorOther"},
								func = ResetSettings,
							},
						},
					},
					size = {
						name = L.size,
						order = 5,
						type = "group",
						args = {
							width = {
								type = "range",
								name = L.width,
								min = cap.minBarWidth,
								max = cap.maxBarWidth,
								step = 1,
								order = 1,
								width = 1,
								disabled = IsCopyCustomAnchorWidthEnabled,
							},
							height = {
								type = "range",
								name = L.height,
								min = cap.minBarHeight,
								max = cap.maxBarHeight,
								step = 1,
								order = 2,
								width = 1,
							},
							barHeightOffset = {
								type = "range",
								name = L.barHeightOffset,
								min = -100,
								max = 0,
								step = 1,
								order = 3,
								width = 1,
								disabled = IsDetachedIconDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 4,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 5,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 6,
								arg = {"width", "height", "barHeightOffset"},
								func = ResetSettings,
							},
						},
					},
					clickableBars = {
						name = L.clickableBars,
						order = 6,
						type = "group",
						args = {
							barOnShift = {
								type = "select",
								name = L.shiftClick,
								desc = L.barClickDesc,
								order = 1,
								width = 1,
								values = barClickOptions,
								set = SetBarClickOption,
							},
							barOnControl = {
								type = "select",
								name = L.controlClick,
								desc = L.barClickDesc,
								order = 2,
								width = 1,
								values = barClickOptions,
								set = SetBarClickOption,
							},
							barOnAlt = {
								type = "select",
								name = L.altClick,
								desc = L.barClickDesc,
								order = 3,
								width = 1,
								values = barClickOptions,
								set = SetBarClickOption,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 4,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 5,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 6,
								arg = {"barOnShift", "barOnControl", "barOnAlt"},
								func = ResetSettings,
							},
						},
					},
					position = {
						name = L.positionExact,
						order = 7,
						type = "group",
						args = {
							posx = {
								type = "range",
								name = L.positionX,
								desc = L.positionDesc,
								min = -10000,
								max = 10000,
								softMin = -2048,
								softMax = 2048,
								step = 1,
								order = 1,
								width = 1.5,
								arg = 3,
								get = GetPosition,
								set = SetPosition,
							},
							posy = {
								type = "range",
								name = L.positionY,
								desc = L.positionDesc,
								min = -10000,
								max = 10000,
								softMin = -2048,
								softMax = 2048,
								step = 1,
								order = 2,
								width = 1.5,
								arg = 4,
								get = GetPosition,
								set = SetPosition,
							},
							customAnchorPoint = {
								type = "input",
								arg = 5,
								get = GetPosition,
								set = function(_, value)
									if value == cap.db.profile.position[5] then return end
									if value ~= defaultProfile.position[5] then
										cap.db.profile.position[1] = "CENTER"
										cap.db.profile.position[2] = "CENTER"
										cap.db.profile.position[3] = 0
										cap.db.profile.position[4] = 0
										cap.db.profile.position[5] = value
									else
										cap.db.profile.position = CopyTable(defaultProfile.position)
										cap.db.profile.copyCustomAnchorWidth = defaultProfile.copyCustomAnchorWidth
										cap.db.profile.width = defaultProfile.width
									end
									cap.UpdateProfile()
								end,
								validate = function(_, frameName)
									return cap.IsValidFrame(frameName)
								end,
								name = L.customAnchorPoint,
								order = 3,
								width = 1,
							},
							customAnchorPointSource = {
								type = "select",
								arg = 1,
								get = GetPosition,
								set = SetPosition,
								values = anchorPointValues,
								name = L.sourcePoint,
								order = 4,
								width = 1,
								disabled = IsAnchorPointDefault,
							},
							customAnchorPointDestination = {
								type = "select",
								arg = 2,
								get = GetPosition,
								set = SetPosition,
								values = anchorPointValues,
								name = L.destinationPoint,
								order = 5,
								width = 1,
								disabled = IsAnchorPointDefault,
							},
							copyCustomAnchorWidth = {
								type = "toggle",
								name = L.copyCustomAnchorWidth,
								desc = L.copyCustomAnchorWidthDesc,
								order = 6,
								width = "full",
								set = function(_, value)
									if not value then
										cap.db.profile.width = defaultProfile.width
									end
									cap.db.profile.copyCustomAnchorWidth = value
									cap.UpdateProfile()
								end,
								disabled = IsAnchorPointDefault,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 7,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 8,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 9,
								arg = {"position", "copyCustomAnchorWidth"},
								func = function(info)
									if cap.db.profile.copyCustomAnchorWidth then
										cap.db.profile.width = defaultProfile.width
									end
									ResetSettings(info)
								end,
							},
						},
					},
				},
			},
			features = {
				name = L.features,
				icon = 136243,
				iconCoords = ICON_COORDS,
				order = 2,
				type = "group",
				args = {
					queueBars = {
						type = "toggle",
						name = L.queueBars,
						desc = L.queueBarsDesc,
						order = 1,
					},
					useMasterForQueue = {
						type = "toggle",
						name = L.loudQueue,
						desc = L.loudQueueDesc,
						order = 2,
						set = SetSimpleOption,
					},
					autoTurnIn = {
						type = "toggle",
						name = L.autoTurnIn,
						desc = L.autoTurnInDesc,
						order = 3,
						width = "full",
						set = SetSimpleOption,
					},
					autoRelease = {
						type = "toggle",
						name = L.autoRelease,
						desc = L.autoReleaseDesc,
						order = 4,
						width = "full",
					},
					graveyardTimer = {
						type = "toggle",
						name = L.graveyardTimer,
						desc = L.graveyardTimerDesc,
						order = 5,
						width = "full",
						hidden = cap.isRetail,
					},
					flagCarriers = {
						type = "toggle",
						name = L.flagCarriers,
						desc = L.flagCarriersDesc,
						order = 6,
						width = "full",
					},
					targetFriendlyCarrierKeybind = {
						type = "keybinding",
						name = L.targetFriendlyCarrier,
						desc = L.targetFriendlyCarrierDesc,
						order = 7,
						width = 1.5,
						disabled = IsFlagCarriersDisabled,
						set = SetFlagCarrierKeybind,
					},
					targetEnemyCarrierKeybind = {
						type = "keybinding",
						name = L.targetEnemyCarrier,
						desc = L.targetEnemyCarrierDesc,
						order = 8,
						width = 1.5,
						disabled = IsFlagCarriersDisabled,
						set = SetFlagCarrierKeybind,
					},
					resetSpacer = {
						type = "description",
						name = "\n\n",
						order = 9,
						width = "full",
					},
					resetHeader = {
						type = "header",
						name = "",
						order = 10,
					},
					reset = {
						type = "execute",
						name = L.reset,
						desc = L.resetDesc,
						order = 11,
						arg = {"queueBars", "useMasterForQueue", "autoTurnIn", "autoRelease", "graveyardTimer", "flagCarriers", "targetFriendlyCarrierKeybind", "targetEnemyCarrierKeybind"},
						func = ResetSettings,
					},
				},
			},
			enemies = {
				name = L.enemies,
				icon = 132147,
				iconCoords = ICON_COORDS,
				order = 3,
				type = "group",
				childGroups = "tab",
				hidden = not cap.UpdateEnemiesProfile,
				set = SetEnemiesOption,
				args = {
					enemiesEnabled = {
						type = "toggle",
						name = L.enabled,
						desc = L.enemiesEnabledDesc,
						order = 0.2,
						width = 1.5,
					},
					enemiesLock = {
						type = "toggle",
						name = L.lock,
						desc = L.enemiesLockDesc,
						order = 0.4,
						width = 1.5,
						disabled = IsEnemiesDisabled,
					},
					general = {
						name = L.general,
						order = 1,
						type = "group",
						args = {
							enemiesSpacing = {
								type = "range",
								name = L.spacing,
								desc = L.spacingDesc,
								order = 1,
								min = 0,
								max = 20,
								step = 1,
								width = 1,
								disabled = IsEnemiesDisabled,
							},
							enemiesPowerHeight = {
								type = "range",
								name = L.enemiesPowerHeight,
								desc = L.enemiesPowerHeightDesc,
								order = 2,
								min = 0,
								max = 12,
								step = 1,
								width = 1,
								disabled = IsEnemiesDisabled,
							},
							enemiesGrowUp = {
								type = "toggle",
								name = L.growUpwards,
								desc = L.growingUpwardsDesc,
								order = 3,
								width = 1,
								disabled = IsEnemiesDisabled,
							},
							enemiesBarTexture = {
								type = "select",
								name = L.texture,
								order = 4,
								width = 2,
								values = LibSharedMedia:List(STATUSBAR),
								itemControl = "DDI-Statusbar",
								arg = STATUSBAR,
								get = GetMedia,
								set = SetEnemiesMedia,
								disabled = IsEnemiesDisabled,
							},
							borderSpacer = {
								type = "description",
								name = "\n\n",
								order = 5,
								width = "full",
							},
							borderHeader = {
								type = "header",
								name = L.border,
								order = 6,
							},
							enemiesBorderName = {
								type = "select",
								name = L.borderName,
								order = 7,
								width = 1.5,
								values = LibSharedMedia:List(BORDER),
								arg = BORDER,
								get = GetMedia,
								set = SetEnemiesMedia,
								disabled = IsEnemiesDisabled,
							},
							enemiesBorderColor = {
								type = "color",
								name = L.borderColor,
								order = 8,
								hasAlpha = true,
								width = 1.5,
								arg = 0.3,
								get = GetColor,
								set = SetEnemiesColor,
								disabled = IsEnemiesBorderNone,
							},
							enemiesBorderSize = {
								type = "range",
								name = L.borderSize,
								order = 9,
								min = 1,
								max = 32,
								step = 1,
								width = 1.5,
								disabled = IsEnemiesBorderNone,
							},
							enemiesBorderOffset = {
								type = "range",
								name = L.borderOffset,
								order = 10,
								min = 0,
								max = 32,
								step = 1,
								width = 1.5,
								disabled = IsEnemiesBorderNone,
							},
							backgroundSpacer = {
								type = "description",
								name = "\n\n",
								order = 11,
								width = "full",
							},
							backgroundHeader = {
								type = "header",
								name = L.background,
								order = 12,
							},
							enemiesBackgroundName = {
								type = "select",
								name = L.background,
								order = 13,
								width = 1.5,
								values = LibSharedMedia:List(BACKGROUND),
								arg = BACKGROUND,
								get = GetMedia,
								set = SetEnemiesMedia,
								disabled = IsEnemiesDisabled,
							},
							enemiesBackgroundColor = {
								type = "color",
								name = L.backgroundColor,
								order = 14,
								hasAlpha = true,
								width = 1.5,
								arg = 0.3,
								get = GetColor,
								set = SetEnemiesColor,
								disabled = IsEnemiesBackgroundNone,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 15,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 16,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 17,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesSpacing", "enemiesPowerHeight", "enemiesGrowUp", "enemiesBarTexture", "enemiesBorderName", "enemiesBorderColor", "enemiesBorderSize", "enemiesBorderOffset", "enemiesBackgroundName", "enemiesBackgroundColor"},
								func = ResetSettings,
							},
						},
					},
					text = {
						name = L.text,
						order = 2,
						type = "group",
						args = {
							enemiesFont = {
								type = "select",
								name = L.font,
								order = 1,
								width = 1.5,
								values = LibSharedMedia:List(FONT),
								itemControl = "DDI-Font",
								arg = FONT,
								get = GetMedia,
								set = SetEnemiesMedia,
								disabled = IsEnemiesDisabled,
							},
							enemiesFontSize = {
								type = "range",
								name = L.fontSize,
								order = 2,
								min = 8,
								max = 32,
								step = 1,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesOutline = {
								type = "select",
								name = L.outline,
								order = 3,
								width = 1,
								values = {
									NONE = L.none,
									OUTLINE = L.thin,
									THICKOUTLINE = L.thick,
								},
								disabled = IsEnemiesDisabled,
							},
							enemiesMonochrome = {
								type = "toggle",
								name = L.monochrome,
								desc = L.monochromeDesc,
								order = 4,
								width = 1,
								disabled = IsEnemiesDisabled,
							},
							enemiesSlugRendering = {
								type = "toggle",
								name = L.slugRendering,
								desc = L.slugRenderingDesc,
								order = 5,
								width = 1,
								disabled = IsEnemiesDisabled,
							},
							colorsSpacer = {
								type = "description",
								name = "\n\n",
								order = 6,
								width = "full",
							},
							colorsHeader = {
								type = "header",
								name = L.colors,
								order = 7,
							},
							enemiesColorText = {
								type = "color",
								name = L.textColor,
								order = 8,
								hasAlpha = true,
								width = 1.5,
								arg = 0.3,
								get = GetColor,
								set = SetEnemiesColor,
								disabled = IsEnemiesDisabled,
							},
							enemiesColorTextShadow = {
								type = "color",
								name = L.textShadow,
								order = 9,
								hasAlpha = true,
								width = 1.5,
								get = GetColor,
								set = SetEnemiesColor,
								disabled = IsEnemiesDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 10,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 11,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 12,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesFont", "enemiesFontSize", "enemiesOutline", "enemiesMonochrome", "enemiesSlugRendering", "enemiesColorText", "enemiesColorTextShadow"},
								func = ResetSettings,
							},
						},
					},
					indicators = {
						name = L.enemiesIndicators,
						order = 3,
						type = "group",
						args = {
							enemiesShowClassIcon = {
								type = "toggle",
								name = L.enemiesShowClassIcon,
								order = 1,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesShowHealthText = {
								type = "toggle",
								name = L.enemiesShowHealthText,
								desc = L.enemiesShowHealthTextDesc,
								order = 2,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesShowCarrierIcon = {
								type = "toggle",
								name = L.enemiesShowCarrierIcon,
								desc = L.enemiesShowCarrierIconDesc,
								order = 3,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesCarrierIconPosition = {
								type = "select",
								name = L.enemiesCarrierIconPosition,
								order = 4,
								width = 1.5,
								values = sidePositionValues,
								disabled = IsEnemiesCarrierIconDisabled,
							},
							enemiesShowTargetCount = {
								type = "toggle",
								name = L.enemiesShowTargetCount,
								desc = L.enemiesShowTargetCountDesc,
								order = 5,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesTargetCountPosition = {
								type = "select",
								name = L.enemiesTargetCountPosition,
								order = 6,
								width = 1.5,
								values = sidePositionValues,
								disabled = IsEnemiesTargetCountDisabled,
							},
							enemiesColorTargetCount = {
								type = "color",
								name = L.enemiesTargetCountColor,
								order = 7,
								hasAlpha = true,
								width = 1.5,
								arg = 0.3,
								get = GetColor,
								set = SetEnemiesColor,
								disabled = IsEnemiesTargetCountDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 8,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 9,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 10,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesShowClassIcon", "enemiesShowHealthText", "enemiesShowCarrierIcon", "enemiesCarrierIconPosition", "enemiesShowTargetCount", "enemiesTargetCountPosition", "enemiesColorTargetCount"},
								func = ResetSettings,
							},
						},
					},
					size = {
						name = L.size,
						order = 4,
						type = "group",
						args = {
							enemiesWidth = {
								type = "range",
								name = L.width,
								order = 1,
								min = 100,
								max = 400,
								step = 1,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							enemiesHeight = {
								type = "range",
								name = L.height,
								order = 2,
								min = 14,
								max = 60,
								step = 1,
								width = 1.5,
								disabled = IsEnemiesDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 3,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 4,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 5,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesWidth", "enemiesHeight"},
								func = ResetSettings,
							},
						},
					},
					clickableBars = {
						name = L.clickableBars,
						order = 5,
						type = "group",
						args = {
							enemiesFocusClick = {
								type = "select",
								name = L.enemiesFocusClick,
								desc = L.enemiesFocusClickDesc,
								order = 1,
								width = 1.5,
								values = enemiesClickOptions,
								sorting = enemiesClickSorting,
								set = SetEnemiesClickOption,
								disabled = IsEnemiesDisabled,
							},
							enemiesPingClick = {
								type = "select",
								name = L.enemiesPingClick,
								desc = L.enemiesPingClickDesc,
								order = 2,
								width = 1.5,
								values = enemiesClickOptions,
								sorting = enemiesClickSorting,
								set = SetEnemiesClickOption,
								disabled = IsEnemiesDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 3,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 4,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 5,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesFocusClick", "enemiesPingClick"},
								func = ResetSettings,
							},
						},
					},
					position = {
						name = L.positionExact,
						order = 6,
						type = "group",
						args = {
							enemiesPosX = {
								type = "range",
								name = L.positionX,
								desc = L.positionDesc,
								order = 1,
								min = -10000,
								max = 10000,
								softMin = -1000,
								softMax = 1000,
								step = 1,
								width = 1.5,
								arg = 3,
								get = GetEnemiesPosition,
								set = SetEnemiesPosition,
								disabled = IsEnemiesDisabled,
							},
							enemiesPosY = {
								type = "range",
								name = L.positionY,
								desc = L.positionDesc,
								order = 2,
								min = -10000,
								max = 10000,
								softMin = -1000,
								softMax = 1000,
								step = 1,
								width = 1.5,
								arg = 4,
								get = GetEnemiesPosition,
								set = SetEnemiesPosition,
								disabled = IsEnemiesDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 3,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 4,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 5,
								disabled = IsEnemiesDisabled,
								arg = {"enemiesPosition"},
								func = ResetSettings,
							},
						},
					},
				},
			},
			timeElapsed = {
				name = L.timeElapsed,
				icon = 237538,
				iconCoords = ICON_COORDS,
				order = 4,
				type = "group",
				childGroups = "tab",
				hidden = not cap.UpdateTimeElapsedProfile,
				set = SetTimeElapsedOption,
				args = {
					timeElapsed = {
						type = "toggle",
						name = L.enabled,
						desc = L.timeElapsedDesc,
						order = 0.2,
						width = "full",
					},
					text = {
						name = L.text,
						order = 1,
						type = "group",
						args = {
							timeElapsedFont = {
								type = "select",
								name = L.font,
								order = 1,
								width = 1.5,
								values = LibSharedMedia:List(FONT),
								itemControl = "DDI-Font",
								arg = FONT,
								get = GetMedia,
								set = SetTimeElapsedMedia,
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedFontSize = {
								type = "range",
								name = L.fontSize,
								desc = L.fontSizeDesc,
								order = 2,
								min = 8,
								softMax = 100,
								max = 200,
								step = 1,
								width = 1.5,
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedOutline = {
								type = "select",
								name = L.outline,
								order = 3,
								width = 1,
								values = {
									NONE = L.none,
									OUTLINE = L.thin,
									THICKOUTLINE = L.thick,
								},
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedMonochrome = {
								type = "toggle",
								name = L.monochrome,
								desc = L.monochromeDesc,
								order = 4,
								width = 1,
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedSlugRendering = {
								type = "toggle",
								name = L.slugRendering,
								desc = L.slugRenderingDesc,
								order = 5,
								width = 1,
								disabled = IsTimeElapsedDisabled,
							},
							colorsSpacer = {
								type = "description",
								name = "\n\n",
								order = 6,
								width = "full",
							},
							colorsHeader = {
								type = "header",
								name = L.colors,
								order = 7,
							},
							timeElapsedColorText = {
								type = "color",
								name = L.textColor,
								order = 8,
								hasAlpha = true,
								width = 1.5,
								arg = 0.3,
								get = GetColor,
								set = SetTimeElapsedColor,
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedColorTextShadow = {
								type = "color",
								name = L.textShadow,
								order = 9,
								hasAlpha = true,
								width = 1.5,
								get = GetColor,
								set = SetTimeElapsedColor,
								disabled = IsTimeElapsedDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 10,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 11,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 12,
								disabled = IsTimeElapsedDisabled,
								arg = {"timeElapsedFont", "timeElapsedFontSize", "timeElapsedOutline", "timeElapsedMonochrome", "timeElapsedSlugRendering", "timeElapsedColorText", "timeElapsedColorTextShadow"},
								func = ResetSettings,
							},
						},
					},
					position = {
						name = L.positionExact,
						order = 2,
						type = "group",
						args = {
							timeElapsedOffsetX = {
								type = "range",
								name = L.positionX,
								desc = L.positionDesc,
								order = 1,
								min = -10000,
								max = 10000,
								softMin = -500,
								softMax = 500,
								step = 1,
								width = 1.5,
								set = SetTimeElapsedPosition,
								disabled = IsTimeElapsedDisabled,
							},
							timeElapsedOffsetY = {
								type = "range",
								name = L.positionY,
								desc = L.positionDesc,
								order = 2,
								min = -10000,
								max = 0,
								softMin = -500,
								step = 1,
								width = 1.5,
								set = SetTimeElapsedPosition,
								disabled = IsTimeElapsedDisabled,
							},
							resetSpacer = {
								type = "description",
								name = "\n\n",
								order = 3,
								width = "full",
							},
							resetHeader = {
								type = "header",
								name = "",
								order = 4,
							},
							reset = {
								type = "execute",
								name = L.reset,
								desc = L.resetDesc,
								order = 5,
								disabled = IsTimeElapsedDisabled,
								arg = {"timeElapsedOffsetX", "timeElapsedOffsetY"},
								func = ResetSettings,
							},
						},
					},
				},
			},
			profiles = {
				name = profilesName,
				desc = profilesDesc,
				icon = 133741,
				iconCoords = ICON_COORDS,
				type = "group",
				childGroups = "tab",
				order = 5,
				args = {
					general = profileOptions,
					import = {
						type = "group",
						name = L.import,
						order = 2,
						args = {
							importInfo = {
								type = "description",
								name = L.importStringDesc,
								order = 1,
								width = "full",
							},
							importString = {
								type = "input",
								multiline = 10,
								name = L.importString,
								desc = L.importStringDesc,
								order = 2,
								width = "full",
								setOnChange = true,
								get = function()
									return importString
								end,
								set = function(_, value)
									importString = value
									DecodeImportString(value)
								end,
							},
							importInvalid = {
								type = "description",
								name = L.importInfoInvalid,
								order = 3,
								width = "full",
								hidden = function()
									return importedProfile ~= nil or not importString:find("%S")
								end,
							},
							acceptImport = {
								type = "execute",
								name = L.import,
								order = 4,
								width = "full",
								disabled = function()
									return not importedProfile
								end,
								confirm = function()
									local profileName = cap.db:GetCurrentProfile()
									importTargetProfile = profileName
									return L.confirmImport:format(profileName)
								end,
								func = ImportProfile,
							},
						},
					},
					export = {
						type = "group",
						name = L.export,
						order = 3,
						args = {
							exportInfo = {
								type = "description",
								name = L.exportStringDesc,
								order = 1,
								width = "full",
							},
							exportString = {
								type = "input",
								multiline = 10,
								name = L.exportString,
								desc = L.exportStringDesc,
								order = 2,
								width = "full",
								get = GetExportString,
								set = false,
							},
						},
					},
				},
			},
		},
	}
	acr:RegisterOptionsTable("Capping", acOptions, true)
end

--------------------------------------------------------------------------------
-- GUI
--

do
	local configFrame, currentlyOpenContainer = nil, nil
	local version = C_AddOns.GetAddOnMetadata("Capping", "Version")

	do
		local pendingRefresh = nil
		local function refreshConfig()
			pendingRefresh = nil
			if currentlyOpenContainer then
				acd:Open("Capping", currentlyOpenContainer)
			end
		end
		local tbl = {}
		acr.RegisterCallback(tbl, "ConfigTableChange", function(_, appName)
			if appName == "Capping" and currentlyOpenContainer then
				if not pendingRefresh then
					pendingRefresh = true
					C_Timer.After(0, refreshConfig)
				end
			end
		end)
	end

	function cap.OpenOptions(tab)
		if not configFrame then
			local f = AceGUI:Create("Frame")
			configFrame = f
			f:SetTitle("Capping")
			if version then
				f:SetStatusText(" " .. version)
			end
			f:SetWidth(858)
			f:SetHeight(760)
			f:EnableResize(false)
			f:SetLayout("Fill")
			f:SetCallback("OnClose", function(widget)
				if acd.popup and acd.popup:IsShown() then
					if acd.popup.cancel:IsShown() then
						acd.popup.cancel:Click()
					else
						acd.popup:Hide()
					end
				end
				ClearImportState()
				currentlyOpenContainer = nil
				configFrame = nil
				AceGUI:Release(widget)
			end)

			local container = AceGUI:Create("SimpleGroup")
			container:SetFullWidth(true)
			container:SetFullHeight(true)
			container:SetAutoAdjustHeight(false)
			f:AddChild(container)

			if tab then
				acd:SelectGroup("Capping", tab)
			end
			currentlyOpenContainer = container
			acd:Open("Capping", container)
		elseif tab then
			acd:SelectGroup("Capping", tab)
		end
	end
end

