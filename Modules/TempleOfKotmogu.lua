
local mod, L, core
do
	local _, tbl = ...
	core = tbl
	mod, L = core:NewMod()
end

if not core.isRetail then
	function mod:EnterZone()
		self:StartGraveyardTimer()
	end

	function mod:ExitZone()
		self:StopGraveyardTimer()
	end

	mod:RegisterZone(998)
	return
end

do
	local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
	local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
	local UnitName = UnitName
	local Ambiguate = Ambiguate
	local GetTime = GetTime
	local format = string.format

	local ORB_BONUS_ICON = 136001 -- Interface/Icons/spell_misc_hellifrepvpcombatmorale
	local FOUR_ORB_SIGNAL_KEY = 5
	local NORMAL_ORB_TICKS = { [2] = true, [4] = true, [6] = true }
	local NORMAL_BONUS_TICKS = { [8] = true, [16] = true, [24] = true }
	local SOLO_ORB_TICKS = { [2] = true, [6] = true, [8] = true }
	local SOLO_BONUS_TICKS = { [24] = true, [32] = true } -- Omit 8 since Solo center ticks are +8
	local ALL_ORBS = { 1, 2, 3, 4 }
	local DEEP_SIX_ORBS = { 1, 4 } -- Deep Six brawl (brawlID 11) only has Green and Orange orbs
	local HORDE_FACTION = L.horde == "Horde" and "Horde" or "Horde/" .. L.horde
	local ALLIANCE_FACTION = L.alliance == "Alliance" and "Alliance" or "Alliance/" .. L.alliance

	-- Order matches Widget 1683 leftIcons (1..4)
	local ORB_NAMES = { L.greenOrb, L.purpleOrb, L.blueOrb, L.orangeOrb }
	local ORB_ENGLISH = { "Green", "Purple", "Blue", "Orange" }
	local ORB_CHAT_NAMES = {}
	local ORB_ICONS = {}
	for i = 1, 4 do
		ORB_CHAT_NAMES[i] = ORB_NAMES[i] == ORB_ENGLISH[i] and ORB_ENGLISH[i] or (ORB_ENGLISH[i] .. "/" .. ORB_NAMES[i])
		local atlasTbl = C_Texture.GetAtlasInfo("orbs-leftIcon" .. i .. "-state1")
		ORB_ICONS[i] = atlasTbl and { atlasTbl.file, atlasTbl.leftTexCoord, atlasTbl.rightTexCoord, atlasTbl.topTexCoord, atlasTbl.bottomTexCoord } or ORB_BONUS_ICON
	end

	local scoreAlliance, scoreHorde = nil, nil
	local orbsInitialized = false
	local fourOrbFaction = nil
	local fourOrbPending = false
	local orbStates = {}
	local orbBars = {}
	local activeOrbIndices = ALL_ORBS
	local orbTickPoints = NORMAL_ORB_TICKS
	local bonusTickPoints = NORMAL_BONUS_TICKS

	local function FormatOrbBarChat(bar)
		local i = bar:Get("capping:kotmoguorb")
		local colorName = ORB_CHAT_NAMES[i]
		local orb = orbStates[i]
		if not orb then return colorName end
		local faction = orb.faction == "Horde" and HORDE_FACTION or ALLIANCE_FACTION
		local label = orb.carrierNameShort and format("%s: %s (%s)", colorName, orb.carrierNameShort, faction) or format("%s (%s)", colorName, faction)
		if orb.stacks then
			return format("%s - %d%%", label, orb.stacks * 30)
		end
		return label
	end

	local signalMap

	local function StartFourOrbBonusBar(faction, duration)
		local colorid = faction == "Alliance" and "colorAlliance" or "colorHorde"
		local bar = mod:StartBar(L.orbPointsBonus, duration or 1, ORB_BONUS_ICON, colorid)
		bar:Set("capping:englishname", "Orb Points x4")
		if duration then
			signalMap:SignalAfter(FOUR_ORB_SIGNAL_KEY, duration)
		else
			signalMap:CancelSignal(FOUR_ORB_SIGNAL_KEY)
			mod:PauseBar(bar, true)
		end
	end

	signalMap = C_Timer.NewTimedSignalMap(function(key)
		if key == FOUR_ORB_SIGNAL_KEY then
			if fourOrbFaction then
				StartFourOrbBonusBar(fourOrbFaction)
			end
		else
			local orb = orbStates[key]
			local bar = orbBars[key]
			if orb and orb.stacks and bar then
				orb.stacks = orb.stacks + 1
				bar.candyBarDuration:SetFormattedText("%d%%", orb.stacks * 30)
				if orb.carrierNameFull and core.SetCarrierIcon then
					local tooltip = format("%s (%d%%)", ORB_NAMES[key], orb.stacks * 30)
					core.SetCarrierIcon(orb.carrierNameFull, ORB_ICONS[key], tooltip)
				end
				signalMap:SignalAt(key, orb.pickupTime + orb.stacks * 15)
			end
		end
	end)

	local function StartOrbBar(i, faction, pickupTime)
		signalMap:CancelSignal(i)
		mod:StopBarByData("capping:kotmoguorb", i)
		local colorid = faction == "Alliance" and "colorAlliance" or faction == "Horde" and "colorHorde" or "colorOther"
		local bar = mod:StartBar(ORB_NAMES[i], 100 + i, ORB_ICONS[i], colorid, true) -- Fixed sort order: Green, Purple, Blue, Orange
		mod:PauseBar(bar, FormatOrbBarChat)
		bar:Set("capping:kotmoguorb", i)
		orbBars[i] = bar
		local oldOrb = orbStates[i]
		if oldOrb and oldOrb.carrierNameFull and core.SetCarrierIcon then
			core.SetCarrierIcon(oldOrb.carrierNameFull, nil)
		end
		if faction then
			local orb = { faction = faction, pickupTime = pickupTime }
			orbStates[i] = orb
			if pickupTime then
				orb.stacks = 1
				bar:SetTimeVisibility(true)
				-- Orb debuff starts at +30% damage taken and gains +30% every 15s
				bar.candyBarDuration:SetText("30%")
				signalMap:SignalAt(i, pickupTime + 15)
			end
		else
			orbStates[i] = nil
		end
	end

	-- Widget 1683 tells us which orb color and faction changed, but not the carrier's name.
	-- CHAT_MSG_BG_SYSTEM_* fires right after with arg5 (playerName) always set to Name-Realm
	-- (even for same-realm players). Ambiguate(..., "none") strips only the player's own realm
	-- so it matches UnitName("arena1-4") which omits own realm.
	local function HandlePickupChat(faction, playerName)
		if not playerName or playerName == "" then return end
		playerName = Ambiguate(playerName, "none")
		local name
		for i = 1, 4 do
			local unitName, realm = UnitName("arena" .. i)
			if unitName then
				local full = (realm and realm ~= "") and (unitName .. "-" .. realm) or unitName
				if full == playerName then
					name = unitName
					break
				end
			end
		end
		if not name then return end

		local now = GetTime()
		local targetID, targetTime = nil, nil
		for i = 1, 4 do
			local orb = orbStates[i]
			if orb then
				if orb.carrierNameFull == playerName then -- Ignore drop/other chat from an already-assigned carrier
					return
				elseif orb.faction == faction and not orb.carrierNameShort and orb.pickupTime and (now - orb.pickupTime) <= 2 then
					-- Pair with the oldest unassigned orb Widget 1683 recorded for this faction within 2s
					if not targetTime or orb.pickupTime < targetTime then
						targetID, targetTime = i, orb.pickupTime
					end
				end
			end
		end
		if targetID then
			local orb = orbStates[targetID]
			orb.carrierNameShort = name
			orb.carrierNameFull = playerName
			local label = format("%s: %s", ORB_NAMES[targetID], name)
			orbBars[targetID]:SetLabel(label)
			if core.SetCarrierIcon then
				local tooltip = format("%s (%d%%)", ORB_NAMES[targetID], orb.stacks * 30)
				core.SetCarrierIcon(playerName, ORB_ICONS[targetID], tooltip)
			end
		end
	end

	local function CHAT_MSG_BG_SYSTEM_ALLIANCE(_, _, _, _, playerName)
		HandlePickupChat("Alliance", playerName)
	end

	local function CHAT_MSG_BG_SYSTEM_HORDE(_, _, _, _, playerName)
		HandlePickupChat("Horde", playerName)
	end

	-- Widget 1689 (score): each held orb fires its own separate 5s score update based on which of the
	-- 3 map zones its carrier is in (2 pts outer, 4(6 solo) pts courtyard, 6(8 solo) pts center, while kills fire a separate +10 pts).
	-- Starts the 50s x4 bonus bar on the first orb tick after a faction holds all 4 orbs,
	-- and detects active x4 ticks (8/16/24 pts normal, 24/32 pts solo) for mid-match joins.
	local function HandleScoreWidget()
		local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(1689)
		if not widgetData or not widgetData.leftBarMax or widgetData.leftBarMax == 0 then return end

		local newAlliance, newHorde = widgetData.leftBarValue, widgetData.rightBarValue
		if newAlliance >= widgetData.leftBarMax or newHorde >= widgetData.leftBarMax then
			fourOrbPending = false
			signalMap:CancelAllSignals()
			mod:StopBar(L.orbPointsBonus)
			scoreAlliance, scoreHorde = newAlliance, newHorde
			return
		end
		if scoreAlliance and fourOrbFaction then
			local scoreIncrease = fourOrbFaction == "Alliance" and (newAlliance - scoreAlliance) or (newHorde - scoreHorde)
			if fourOrbPending and orbTickPoints[scoreIncrease] then -- Normal single-orb tick (outer/courtyard/center)
				fourOrbPending = false
				StartFourOrbBonusBar(fourOrbFaction, 50)
			elseif not fourOrbPending and bonusTickPoints[scoreIncrease] then -- x4 orb tick (mid-match join)
				if not mod:GetBar(L.orbPointsBonus) then
					StartFourOrbBonusBar(fourOrbFaction)
				end
			end
		end
		scoreAlliance, scoreHorde = newAlliance, newHorde
	end

	-- Widget 1683 (orbs): leftIcons (Alliance, 1..4) and rightIcons (Horde, mirrored 4..1), iconState 1 = held, 0 = returned
	local function HandleOrbsWidget()
		local info = GetDoubleStateIconRowVisualizationInfo(1683)
		if not info or info.shownState ~= 1 or not info.leftIcons or not info.rightIcons then return end

		local isInitial = not orbsInitialized
		orbsInitialized = true
		local now = GetTime()
		local newAllianceCount, newHordeCount = 0, 0

		for index = 1, #activeOrbIndices do
			local i = activeOrbIndices[index]
			local leftIcon = info.leftIcons[i]
			local rightIcon = info.rightIcons[5 - i] -- Horde icons are mirrored (4..1)
			local newFaction = nil
			if leftIcon and leftIcon.iconState == 1 then
				newFaction = "Alliance"
				newAllianceCount = newAllianceCount + 1
			elseif rightIcon and rightIcon.iconState == 1 then
				newFaction = "Horde"
				newHordeCount = newHordeCount + 1
			end

			local orb = orbStates[i]
			if newFaction ~= (orb and orb.faction) or not orbBars[i] then
				StartOrbBar(i, newFaction, newFaction and not isInitial and now or nil) -- Only track stacks for fresh pickups, skip anyone already holding an orb when joining mid-match
			end
		end

		local newFourOrbFaction = newAllianceCount == 4 and "Alliance" or newHordeCount == 4 and "Horde" or nil
		if newFourOrbFaction ~= fourOrbFaction then
			fourOrbFaction = newFourOrbFaction
			fourOrbPending = newFourOrbFaction ~= nil and not isInitial -- Prepare 50s countdown for the next score tick (but not on mid-match join)
			signalMap:CancelSignal(FOUR_ORB_SIGNAL_KEY)
			mod:StopBar(L.orbPointsBonus)
		end
	end

	local function UPDATE_UI_WIDGET(widgetInfo)
		if widgetInfo then
			if widgetInfo.widgetID == 1689 then
				HandleScoreWidget()
			elseif widgetInfo.widgetID == 1683 then
				HandleOrbsWidget()
			end
		end
	end

	function mod:EnterZone()
		local mode, brawlID = self:GetActiveMode()
		local isSolo = mode == "solo"
		activeOrbIndices = brawlID == 11 and DEEP_SIX_ORBS or ALL_ORBS
		orbTickPoints = isSolo and SOLO_ORB_TICKS or NORMAL_ORB_TICKS
		bonusTickPoints = isSolo and SOLO_BONUS_TICKS or NORMAL_BONUS_TICKS
		self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
		self:RegisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE", CHAT_MSG_BG_SYSTEM_ALLIANCE)
		self:RegisterEvent("CHAT_MSG_BG_SYSTEM_HORDE", CHAT_MSG_BG_SYSTEM_HORDE)
		if core.SetDefaultCarrierIcon then
			core.SetDefaultCarrierIcon(ORB_BONUS_ICON, L.enemiesOrbCarrierTooltip)
		end
		HandleScoreWidget()
		HandleOrbsWidget()
	end

	function mod:ExitZone()
		self:UnregisterEvent("UPDATE_UI_WIDGET")
		self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE")
		self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_HORDE")
		signalMap:CancelAllSignals()
		scoreAlliance, scoreHorde = nil, nil
		orbsInitialized = false
		fourOrbFaction = nil
		fourOrbPending = false
		orbStates = {}
		orbBars = {}
	end
end

mod:RegisterZone(998)
