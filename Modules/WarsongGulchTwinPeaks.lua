
local mod, L, core, isRetail, isVanilla
do
	local _, tbl = ...
	core = tbl
	mod, L = core:NewMod()
	isRetail = core.isRetail
	isVanilla = core.isVanilla
end

do
	local FLAG_RESPAWN_ICON = {136441, C_Minimap.GetPOITextureCoords(isVanilla and 6 or 45)} -- White flag, or red exclamation flag on Vanilla where white flag doesn't exist
	local ALLIANCE_FLAG_ICON = 132486 -- Interface/Icons/INV_BannerPVP_02
	local HORDE_FLAG_ICON = 132485 -- Interface/Icons/INV_BannerPVP_01
	local TIME_REMAINING_ICON = 134420 -- Interface/Icons/INV_Misc_Rune_07

	local prevScoreAlliance, prevScoreHorde = nil, nil
	local flagStates = {
		Horde = "base", -- "base", "held", "dropping", "dropped"
		Alliance = "base",
	}
	local GetIconAndTextWidgetVisualizationInfo = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo
	local format, strmatch, tonumber = string.format, string.match, tonumber

	local function StartFlagResetBar(faction)
		local isAlliance = faction == "Alliance"
		local label = format(L.nodeReset, isAlliance and L.allianceFlag or L.hordeFlag)
		local bar = mod:StartBar(label, 12, isAlliance and ALLIANCE_FLAG_ICON or HORDE_FLAG_ICON, isAlliance and "colorAlliance" or "colorHorde") -- Reset varies ~10-14s
		bar:Set("capping:flagreset", faction)
		bar:Set("capping:englishname", isAlliance and "Alliance Flag (Reset)" or "Horde Flag (Reset)")
	end
	if isRetail then
		local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
		local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
		local GetActiveMatchState = C_PvP.GetActiveMatchState

		local FOCUSED_ASSAULT_NAME = C_Spell.GetSpellName(46392) -- Focused Assault
		local FOCUSED_ASSAULT_ICON = 136004
		local BRUTAL_ASSAULT_NAME = C_Spell.GetSpellName(46393) -- Brutal Assault
		local BRUTAL_ASSAULT_ICON = 136005
		local BRUTAL_ASSAULT_START_STACK = 6
		local MAX_ASSAULT_STACKS = 20
		local ASSAULT_INTERVAL_NORMAL_SECONDS = 30
		local ASSAULT_INTERVAL_SOLO_SECONDS = 15
		local ASSAULT_INTERVAL_DEEP_SIX_SECONDS = 20

		local assaultTimer = nil
		local assaultResetTimer = nil
		local assaultNextStack = 0
		local assaultIntervalSeconds = ASSAULT_INTERVAL_NORMAL_SECONDS

		local function NotifyAssaultCount(stackCount)
			if core.SetCurrentAssaultCount then
				local spellName = stackCount > 0 and (stackCount >= BRUTAL_ASSAULT_START_STACK and BRUTAL_ASSAULT_NAME or FOCUSED_ASSAULT_NAME) or nil
				core.SetCurrentAssaultCount(stackCount, spellName)
			end
		end

		-- Cancel the active assault stack timer and clear its bar.
		local function StopAssaultTimer()
			assaultTimer = mod:CancelTimer(assaultTimer)
			assaultResetTimer = mod:CancelTimer(assaultResetTimer)
			if assaultNextStack > 0 then
				assaultNextStack = 0
				NotifyAssaultCount(0)
			end
			mod:StopBarByData("capping:flagassault", true)
		end

		-- Start an assault bar (paused when duration is nil, used at max stacks and mid-match joins).
		local function StartAssaultBar(stackCount, duration)
			local isBrutal = stackCount >= BRUTAL_ASSAULT_START_STACK
			local englishBaseName = isBrutal and "Brutal Assault" or "Focused Assault"
			local iconID = isBrutal and BRUTAL_ASSAULT_ICON or FOCUSED_ASSAULT_ICON
			local spellName = isBrutal and BRUTAL_ASSAULT_NAME or FOCUSED_ASSAULT_NAME
			local label = format("%s (%d)", spellName, stackCount)
			local englishLabel = format("%s (%d)", englishBaseName, stackCount)
			mod:StopBarByData("capping:flagassault", true)
			local bar = mod:StartBar(label, duration or 1, iconID, "colorOther")
			if not duration then
				mod:PauseBar(bar)
			end
			bar:Set("capping:flagassault", true)
			bar:Set("capping:englishname", englishLabel)
		end

		-- Start the countdown bar for the next Focused/Brutal Assault stack (1..20).
		local function StartNextAssaultBar()
			assaultTimer = nil
			assaultNextStack = assaultNextStack + 1
			if assaultNextStack > MAX_ASSAULT_STACKS then
				assaultNextStack = MAX_ASSAULT_STACKS
				StartAssaultBar(MAX_ASSAULT_STACKS)
				NotifyAssaultCount(MAX_ASSAULT_STACKS)
				return
			end
			if assaultNextStack > 1 then
				NotifyAssaultCount(assaultNextStack - 1)
			end
			StartAssaultBar(assaultNextStack, assaultIntervalSeconds)
			assaultTimer = mod:Timer(assaultIntervalSeconds, StartNextAssaultBar)
		end

		-- Track per-flag drop/return transitions from Widget 1640 icons.
		local function UpdateFlagStateFromIcon(faction, iconData)
			if iconData and iconData.iconState == 1 then
				if flagStates[faction] == "dropped" then
					mod:StopBarByData("capping:flagreset", faction)
				end
				flagStates[faction] = "held"
				assaultResetTimer = mod:CancelTimer(assaultResetTimer)
			elseif flagStates[faction] == "held" then
				flagStates[faction] = "dropping"
			end
		end

		-- Distinguish ground drops from base returns without reading chat text (Widget 1640 fires before chat).
		local function HandleFlagChat(faction)
			local flagState = flagStates[faction]
			if flagState == "dropping" then
				flagStates[faction] = "dropped"
				StartFlagResetBar(faction)
			elseif flagState == "dropped" then
				flagStates[faction] = "base"
				mod:StopBarByData("capping:flagreset", faction)
				if flagStates.Horde == "base" and flagStates.Alliance == "base" and assaultNextStack > 0 then
					assaultResetTimer = mod:Timer(1, StopAssaultTimer) -- Delay reset so brief both-at-base transitions don't clear stacks
				end
			end
		end

		local function CHAT_MSG_BG_SYSTEM_ALLIANCE()
			HandleFlagChat("Alliance")
		end

		local function CHAT_MSG_BG_SYSTEM_HORDE()
			HandleFlagChat("Horde")
		end

		-- Widget 6 (IconAndText): match time remaining (15min on normal, 12min on solo)
		local function GetTimeRemaining()
			local tbl = GetIconAndTextWidgetVisualizationInfo(6) -- 6: WSG & TP
			if tbl and tbl.state == 1 and tbl.text then
				local minutes, seconds = strmatch(tbl.text, "(%d+)[^%d]+(%d+)") -- Time Remaining: 15:00
				minutes = tonumber(minutes)
				seconds = tonumber(seconds)
				if minutes and seconds then
					local remainingSeconds = seconds + (minutes*60) + 1
					if remainingSeconds > 3 then -- Safety
						local bar = mod:StartBar(L.timeRemaining, remainingSeconds, TIME_REMAINING_ICON, "colorOther")
						bar:Set("capping:englishname", "Time Remaining")
					end
				end
			end
		end

		local function UPDATE_UI_WIDGET(widgetInfo)
			if not widgetInfo then return end
			local widgetID = widgetInfo.widgetID
			if widgetID == 6 then -- 6: WSG & TP time remaining
				GetTimeRemaining()
				return
			elseif widgetID == 1640 then -- 1640: WSG & TP flag carrier status (left = Horde flag, right = Alliance flag)
				local rowInfo = GetDoubleStateIconRowVisualizationInfo(1640)
				if rowInfo and rowInfo.shownState == 1 then
					UpdateFlagStateFromIcon("Horde", rowInfo.leftIcons and rowInfo.leftIcons[1])
					UpdateFlagStateFromIcon("Alliance", rowInfo.rightIcons and rowInfo.rightIcons[1])
					if flagStates.Horde ~= "base" and flagStates.Alliance ~= "base" and assaultNextStack == 0 then
						StartNextAssaultBar()
					end
				end
				return
			elseif widgetID ~= 2 then -- 2: WSG & TP flag score
				return
			end
			local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(2)
			if not widgetData or not widgetData.leftBarMax or widgetData.leftBarMax == 0 then return end

			local newAlliance, newHorde = widgetData.leftBarValue, widgetData.rightBarValue
			if prevScoreAlliance == nil then -- Mid-match join before widget 2 populated, record score without starting a respawn bar
				prevScoreAlliance, prevScoreHorde = newAlliance, newHorde
				if flagStates.Horde == "dropping" then
					flagStates.Horde = "base"
				end
				if flagStates.Alliance == "dropping" then
					flagStates.Alliance = "base"
				end
				return
			end

			local isCaptured = newAlliance > prevScoreAlliance or newHorde > prevScoreHorde
			prevScoreAlliance, prevScoreHorde = newAlliance, newHorde
			if isCaptured then
				flagStates = {
					Horde = "base",
					Alliance = "base",
				}
				StopAssaultTimer()
				mod:StopBarByData("capping:flagreset")
				local bar = mod:StartBar(L.flagRespawns, 11, FLAG_RESPAWN_ICON, "colorOther") -- Respawn varies ~10-14s
				bar:Set("capping:englishname", "Flag respawns")
			end
		end

		local retailCarrierConfig = { widgetID = 2 }

		function mod:EnterZone()
			local mode, brawlID = self:GetActiveMode()
			if mode == "solo" then
				assaultIntervalSeconds = ASSAULT_INTERVAL_SOLO_SECONDS
			elseif brawlID == 11 then -- Brawl: Deep Six
				assaultIntervalSeconds = ASSAULT_INTERVAL_DEEP_SIX_SECONDS
			else
				assaultIntervalSeconds = ASSAULT_INTERVAL_NORMAL_SECONDS
			end
			local state = GetActiveMatchState()
			if state == 1 or state == 2 then -- Enum.PvPMatchState: 1 = Waiting, 2 = StartUp (gates closed, score is 0-0)
				prevScoreAlliance, prevScoreHorde = 0, 0
			else -- Mid-match join: save current score (or leave nil until first widget update)
				local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(2)
				if widgetData and widgetData.leftBarMax and widgetData.leftBarMax > 0 then
					prevScoreAlliance, prevScoreHorde = widgetData.leftBarValue, widgetData.rightBarValue
				end
				local rowInfo = GetDoubleStateIconRowVisualizationInfo(1640)
				if rowInfo and rowInfo.shownState == 1 then
					UpdateFlagStateFromIcon("Horde", rowInfo.leftIcons and rowInfo.leftIcons[1])
					UpdateFlagStateFromIcon("Alliance", rowInfo.rightIcons and rowInfo.rightIcons[1])
					if flagStates.Horde == "held" and flagStates.Alliance == "held" then
						assaultNextStack = MAX_ASSAULT_STACKS -- Skip stack 1 bar on mid-match join when stacks are already unknown
						StartAssaultBar(0)
					end
				end
			end
			GetTimeRemaining()
			self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
			self:RegisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE", CHAT_MSG_BG_SYSTEM_ALLIANCE)
			self:RegisterEvent("CHAT_MSG_BG_SYSTEM_HORDE", CHAT_MSG_BG_SYSTEM_HORDE)
			self:StartFlagCarriers(retailCarrierConfig)
			if core.SetDefaultCarrierIcon then
				core.SetDefaultCarrierIcon(core.GetPlayerFaction() == "Horde" and HORDE_FLAG_ICON or ALLIANCE_FLAG_ICON, L.enemiesFlagCarrierTooltip)
			end
		end

		function mod:ExitZone()
			prevScoreAlliance, prevScoreHorde = nil, nil
			flagStates = {
				Horde = "base",
				Alliance = "base",
			}
			StopAssaultTimer()
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_HORDE")
			self:StopFlagCarriers()
		end
	else -- Classic & WoW Forever (separate IconAndText widgets per faction instead of Retail's DoubleStatusBar)
		local prevMinutes = nil
		local allianceWidgetID, hordeWidgetID, timeWidgetID = nil, nil, nil
		local pendingReturnCounts = {
			Horde = 0,
			Alliance = 0,
		}
		local pendingFlagTimers = {
			Horde = nil,
			Alliance = nil,
		}

		local function ClearPendingFlagChecks()
			pendingFlagTimers.Horde = mod:CancelTimer(pendingFlagTimers.Horde)
			pendingFlagTimers.Alliance = mod:CancelTimer(pendingFlagTimers.Alliance)
			pendingReturnCounts = {
				Horde = 0,
				Alliance = 0,
			}
		end

		local function ResolvePendingFlagState(faction)
			pendingFlagTimers[faction] = nil
			local count = pendingReturnCounts[faction]
			pendingReturnCounts[faction] = 0
			if flagStates[faction] == "dropping" then
				flagStates[faction] = "base"
			elseif count > 0 and flagStates[faction] == "dropped" then
				flagStates[faction] = "base"
				mod:StopBarByData("capping:flagreset", faction)
			end
		end

		local pendingFlagCallbacks = {
			Alliance = function() ResolvePendingFlagState("Alliance") end,
			Horde = function() ResolvePendingFlagState("Horde") end,
		}

		local function HandleClassicFlagChat(faction)
			local flagState = flagStates[faction]
			if flagState == "dropping" then
				flagStates[faction] = "dropped"
				StartFlagResetBar(faction)
			elseif flagState == "dropped" then
				-- Classic/Forever uses the same faction channel for returning own flag and picking up enemy flag,
				-- so defer 1 frame to let a same-tick enemy pickup (widget state == 2) consume this message.
				pendingReturnCounts[faction] = pendingReturnCounts[faction] + 1
				if not pendingFlagTimers[faction] then
					pendingFlagTimers[faction] = mod:Timer(0, pendingFlagCallbacks[faction])
				end
			end
		end

		local function CHAT_MSG_BG_SYSTEM_ALLIANCE()
			HandleClassicFlagChat("Alliance")
		end

		local function CHAT_MSG_BG_SYSTEM_HORDE()
			HandleClassicFlagChat("Horde")
		end

		-- Parse Classic/Forever flag score text (e.g. "1/3") and widget state (1 = at base/dropped, 2 = carried).
		local function ParseClassicFlagWidget(widgetID)
			local tbl = GetIconAndTextWidgetVisualizationInfo(widgetID)
			if tbl and tbl.state > 0 and tbl.text then
				local score, maxScore = strmatch(tbl.text, "(%d+)[^%d]+(%d+)") -- e.g. "1/3"
				score = tonumber(score)
				maxScore = tonumber(maxScore)
				if score and maxScore and maxScore > 0 then
					return score, tbl.state
				end
			end
			return nil, nil
		end

		-- Start a flag respawn bar when a faction's score increases, and track flag carrier/drop transitions.
		local function CheckClassicFlagWidget(widgetID, prevScore, flagFaction, carrierFaction)
			local score, state = ParseClassicFlagWidget(widgetID)
			if score then
				if prevScore ~= nil and score > prevScore then
					flagStates = {
						Horde = "base",
						Alliance = "base",
					}
					ClearPendingFlagChecks()
					mod:StopBarByData("capping:flagreset")
					local bar = mod:StartBar(L.flagRespawns, 11, FLAG_RESPAWN_ICON, "colorOther") -- Respawn varies ~10-14s
					bar:Set("capping:englishname", "Flag respawns")
				elseif state == 2 then
					if flagStates[flagFaction] ~= "held" then
						if flagStates[flagFaction] == "dropped" then
							mod:StopBarByData("capping:flagreset", flagFaction)
						end
						flagStates[flagFaction] = "held"
						if pendingReturnCounts[carrierFaction] > 0 then
							pendingReturnCounts[carrierFaction] = pendingReturnCounts[carrierFaction] - 1
						end
					end
				elseif flagStates[flagFaction] == "held" then
					flagStates[flagFaction] = "dropping"
					if not pendingFlagTimers[flagFaction] then
						pendingFlagTimers[flagFaction] = mod:Timer(0, pendingFlagCallbacks[flagFaction])
					end
				end
				return score
			end
			return prevScore
		end

		-- Wrath/Cata/Mists match timer, whole minutes only, widget does not exist on Vanilla/TBC/Forever
		local function GetTimeRemaining()
			local tbl = GetIconAndTextWidgetVisualizationInfo(timeWidgetID)
			if tbl and tbl.state == 1 and tbl.text then
				local minutes = strmatch(tbl.text, "(%d+)")
				minutes = tonumber(minutes)
				if minutes and minutes > 0 and minutes < 16 and minutes ~= prevMinutes then -- Starts at 25min, wait until 15min is left
					prevMinutes = minutes
					local remainingSeconds = minutes * 60
					local bar = mod:StartBar(L.timeRemaining, remainingSeconds, TIME_REMAINING_ICON, "colorOther", nil, minutes > 5 and 900 or 300)
					bar:Set("capping:englishname", "Time Remaining")
				end
			end
		end

		local function UPDATE_UI_WIDGET(widgetInfo)
			if not widgetInfo then return end
			local widgetID = widgetInfo.widgetID
			if widgetID == allianceWidgetID then
				prevScoreAlliance = CheckClassicFlagWidget(widgetID, prevScoreAlliance, "Horde", "Alliance")
			elseif widgetID == hordeWidgetID then
				prevScoreHorde = CheckClassicFlagWidget(widgetID, prevScoreHorde, "Alliance", "Horde")
			elseif widgetID == timeWidgetID then
				GetTimeRemaining()
			end
		end

		local wsgConfig = { allianceWidgetID = 1891, hordeWidgetID = 1892, timeWidgetID = 4330 }
		local tpConfig = { allianceWidgetID = 5434, hordeWidgetID = 5412, timeWidgetID = 5459 }

		function mod:EnterZone(id)
			local config = id == 726 and tpConfig or wsgConfig
			allianceWidgetID, hordeWidgetID, timeWidgetID = config.allianceWidgetID, config.hordeWidgetID, config.timeWidgetID
			local scoreAlliance, stateAlliance = ParseClassicFlagWidget(allianceWidgetID)
			local scoreHorde, stateHorde = ParseClassicFlagWidget(hordeWidgetID)
			prevScoreAlliance, prevScoreHorde = scoreAlliance, scoreHorde
			flagStates = {
				Horde = stateAlliance == 2 and "held" or "base",
				Alliance = stateHorde == 2 and "held" or "base",
			}
			GetTimeRemaining()
			self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
			self:RegisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE", CHAT_MSG_BG_SYSTEM_ALLIANCE)
			self:RegisterEvent("CHAT_MSG_BG_SYSTEM_HORDE", CHAT_MSG_BG_SYSTEM_HORDE)
			self:StartGraveyardTimer()
			self:StartFlagCarriers(config)
			if core.SetDefaultCarrierIcon then
				core.SetDefaultCarrierIcon(core.GetPlayerFaction() == "Horde" and HORDE_FLAG_ICON or ALLIANCE_FLAG_ICON, L.enemiesFlagCarrierTooltip)
			end
		end

		function mod:ExitZone()
			prevMinutes = nil
			prevScoreAlliance, prevScoreHorde = nil, nil
			allianceWidgetID, hordeWidgetID, timeWidgetID = nil, nil, nil
			flagStates = {
				Horde = "base",
				Alliance = "base",
			}
			ClearPendingFlagChecks()
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_HORDE")
			self:StopGraveyardTimer()
			self:StopFlagCarriers()
		end
	end
end

mod:RegisterZone(2106) -- Warsong Gulch
mod:RegisterZone(489) -- Warsong Gulch classic
mod:RegisterZone(726) -- Twin Peaks
