
local mod, L, isRetail, isVanilla
do
	local _, core = ...
	mod, L = core:NewMod()
	isRetail = core.isRetail
	isVanilla = core.isVanilla
end

do
	local icon = {136441, C_Minimap.GetPOITextureCoords(isVanilla and 6 or 45)} -- White flag, or red exclamation flag on Vanilla where white flag doesn't exist
	local prevScoreAlliance, prevScoreHorde = nil, nil
	local GetIconAndTextWidgetVisualizationInfo = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo
	local strmatch, tonumber = string.match, tonumber
	if isRetail then
		local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
		local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
		local GetActiveMatchState = C_PvP.GetActiveMatchState
		local GetSpellName = C_Spell.GetSpellName
		local format = string.format

		local FOCUSED_ASSAULT_SPELL_ID = 46392
		local FOCUSED_ASSAULT_ICON = 136004
		local BRUTAL_ASSAULT_SPELL_ID = 46393
		local BRUTAL_ASSAULT_ICON = 136005
		local BRUTAL_ASSAULT_START_STACK = 6
		local MAX_ASSAULT_STACKS = 20
		local ASSAULT_INTERVAL_NORMAL_SECONDS = 30
		local ASSAULT_INTERVAL_SOLO_SECONDS = 15

		local assaultTimer = nil
		local assaultNextStack = 0
		local assaultIntervalSeconds = ASSAULT_INTERVAL_NORMAL_SECONDS
		local flagStates = {
			Horde = "base", -- "base", "held", "dropping", "dropped"
			Alliance = "base",
		}

		-- Cancel the active assault stack timer and clear its bar.
		local function StopAssaultTimer()
			assaultTimer = mod:CancelTimer(assaultTimer)
			assaultNextStack = 0
			mod:StopBarByData("capping:flagassault", true)
		end

		-- Start an assault bar (paused when duration is nil, used at max stacks and mid-match joins).
		local function StartAssaultBar(stackCount, duration)
			local isBrutal = stackCount >= BRUTAL_ASSAULT_START_STACK
			local spellID = isBrutal and BRUTAL_ASSAULT_SPELL_ID or FOCUSED_ASSAULT_SPELL_ID
			local englishBaseName = isBrutal and "Brutal Assault" or "Focused Assault"
			local iconID = isBrutal and BRUTAL_ASSAULT_ICON or FOCUSED_ASSAULT_ICON
			local spellName = GetSpellName(spellID) or englishBaseName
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
				return
			end
			StartAssaultBar(assaultNextStack, assaultIntervalSeconds)
			assaultTimer = mod:Timer(assaultIntervalSeconds, StartNextAssaultBar)
		end

		-- Track per-flag drop/return transitions from Widget 1640 icons.
		local function UpdateFlagStateFromIcon(faction, iconData)
			if iconData and iconData.iconState == 1 then
				flagStates[faction] = "held"
			elseif flagStates[faction] == "held" then
				flagStates[faction] = "dropping"
			end
		end

		-- Distinguish ground drops from base returns without reading chat text (Widget 1640 fires before chat).
		local function HandleFlagChat(faction)
			local flagState = flagStates[faction]
			if flagState == "dropping" then
				flagStates[faction] = "dropped"
			elseif flagState == "dropped" then
				flagStates[faction] = "base"
				if flagStates.Horde == "base" and flagStates.Alliance == "base" then
					StopAssaultTimer()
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
						local newBar = mod:StartBar(L.timeRemaining, remainingSeconds, 134420, "colorOther") -- Interface/Icons/INV_Misc_Rune_07
						newBar:Set("capping:englishname", "Time Remaining")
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
				return
			end

			local captured = newAlliance > prevScoreAlliance or newHorde > prevScoreHorde
			prevScoreAlliance, prevScoreHorde = newAlliance, newHorde
			if captured then
				flagStates.Horde = "base"
				flagStates.Alliance = "base"
				StopAssaultTimer()
				local bar = mod:StartBar(L.flagRespawns, 11, icon, "colorOther") -- Respawn varies ~10-14s
				bar:Set("capping:englishname", "Flag respawns")
			end
		end

		local retailCarrierConfig = { widgetID = 2 }

		function mod:EnterZone()
			assaultIntervalSeconds = self:GetActiveMode() == "solo" and ASSAULT_INTERVAL_SOLO_SECONDS or ASSAULT_INTERVAL_NORMAL_SECONDS
			StopAssaultTimer()
			flagStates.Horde = "base"
			flagStates.Alliance = "base"
			local state = GetActiveMatchState()
			if state == 1 or state == 2 then -- Enum.PvPMatchState: 1 = Waiting, 2 = StartUp (gates closed, score is 0-0)
				prevScoreAlliance, prevScoreHorde = 0, 0
			else -- Mid-match join: save current score (or leave nil until first widget update)
				local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(2)
				if widgetData and widgetData.leftBarMax and widgetData.leftBarMax > 0 then
					prevScoreAlliance, prevScoreHorde = widgetData.leftBarValue, widgetData.rightBarValue
				else
					prevScoreAlliance, prevScoreHorde = nil, nil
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
		end

		function mod:ExitZone()
			prevScoreAlliance, prevScoreHorde = nil, nil
			flagStates.Horde = "base"
			flagStates.Alliance = "base"
			StopAssaultTimer()
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE")
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_HORDE")
			self:StopFlagCarriers()
		end
	else -- Classic & WoW Forever (separate IconAndText widgets per faction instead of Retail's DoubleStatusBar)
		local prevMinutes = nil
		local allianceWidgetID, hordeWidgetID, timeWidgetID = nil, nil, nil

		-- Parse Classic/Forever flag score text (e.g. "1/3")
		local function ParseClassicFlagWidget(widgetID)
			local tbl = GetIconAndTextWidgetVisualizationInfo(widgetID)
			if tbl and tbl.state > 0 and tbl.text then
				local score, maxScore = strmatch(tbl.text, "(%d+)[^%d]+(%d+)") -- e.g. "1/3"
				score = tonumber(score)
				maxScore = tonumber(maxScore)
				if score and maxScore and maxScore > 0 then
					return score
				end
			end
			return nil
		end

		-- Start a flag respawn bar when a faction's score increases.
		local function CheckClassicFlagScore(widgetID, prevScore)
			local score = ParseClassicFlagWidget(widgetID)
			if score then
				if prevScore ~= nil and score > prevScore then
					local bar = mod:StartBar(L.flagRespawns, 11, icon, "colorOther") -- Respawn varies ~10-14s
					bar:Set("capping:englishname", "Flag respawns")
				end
				return score
			end
			return prevScore
		end

		local function UPDATE_UI_WIDGET(widgetInfo)
			if not widgetInfo then return end
			local widgetID = widgetInfo.widgetID
			if widgetID == allianceWidgetID then
				prevScoreAlliance = CheckClassicFlagScore(widgetID, prevScoreAlliance)
			elseif widgetID == hordeWidgetID then
				prevScoreHorde = CheckClassicFlagScore(widgetID, prevScoreHorde)
			elseif widgetID == timeWidgetID then -- Wrath/Cata/Mists match timer, whole minutes only, widget does not exist on Vanilla/TBC/Forever
				local tbl = GetIconAndTextWidgetVisualizationInfo(widgetID)
				if tbl and tbl.state == 1 and tbl.text then
					local minutes = strmatch(tbl.text, "(%d+)")
					minutes = tonumber(minutes)
					if minutes and minutes > 0 and minutes < 16 and minutes ~= prevMinutes then -- Starts at 25min, wait until 15min is left
						prevMinutes = minutes
						local remaining = minutes * 60
						local bar = mod:StartBar(L.timeRemaining, remaining, 134420, "colorOther", nil, minutes > 5 and 900 or 300) -- Interface/Icons/INV_Misc_Rune_07
						bar:Set("capping:englishname", "Time Remaining")
					end
				end
			end
		end

		function mod:EnterZone(id)
			if id == 726 then -- Twin Peaks (Cata/Mists): alliance, horde, time widget IDs
				allianceWidgetID, hordeWidgetID, timeWidgetID = 5434, 5412, 5459
			else -- Warsong Gulch (489): alliance, horde, time widget IDs (4330 is Wrath/Cata/Mists, there's no time widget on Vanilla/TBC/Forever)
				allianceWidgetID, hordeWidgetID, timeWidgetID = 1891, 1892, 4330
			end
			local aScore = ParseClassicFlagWidget(allianceWidgetID)
			local hScore = ParseClassicFlagWidget(hordeWidgetID)
			prevScoreAlliance, prevScoreHorde = aScore, hScore
			self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
			self:StartGraveyardTimer()
			self:StartFlagCarriers({ allianceWidgetID = allianceWidgetID, hordeWidgetID = hordeWidgetID })
		end

		function mod:ExitZone()
			prevMinutes = nil
			prevScoreAlliance, prevScoreHorde = nil, nil
			allianceWidgetID, hordeWidgetID, timeWidgetID = nil, nil, nil
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:StopGraveyardTimer()
			self:StopFlagCarriers()
		end
	end
end

mod:RegisterZone(2106) -- Warsong Gulch
mod:RegisterZone(489) -- Warsong Gulch classic
mod:RegisterZone(726) -- Twin Peaks
