
local mod, L, core, objectiveMod
do
	local _, tbl = ...
	core = tbl
	mod, L = core:NewMod()
	objectiveMod = core:NewMod()
end

local zoneConfig = {
	widgetID = 5153,
	basesWidgetID = 5385,
	basesIconState = 1,
	hasFlagCaps = true,
	normal = {
		tickIntervalSeconds = 2,
		pointsPerBasePerTick = { -- Points gained per tick (carts)
			3, -- 1 cart: +3 every 2s
			6, -- 2 carts: +6 every 2s
		},
		flagCapPointsPerBase = { -- Crystal/Cart capture +100 (103/106 are +100 batched with a +3/+6 tick)
			100, -- 1 cart: +100 (crystal also +100)
			200, -- 2 carts: +200
		},
	},
	solo = {
		tickIntervalSeconds = 2,
		pointsPerBasePerTick = { -- Points gained per tick (carts)
			4, -- 1 cart: +4 every 2s
			9, -- 2 carts: +9 every 2s
		},
		flagCapPointsPerBase = { -- Crystal capture +200 (204/209 are +200 batched with a +4/+9 tick)
			100, -- 1 cart: +100
			200, -- 2 carts: +200 (crystal also +200)
		},
	},
	rated = {
		tickIntervalSeconds = 2,
		pointsPerBasePerTick = { -- Points gained per tick (carts)
			3, -- 1 cart: +3 every 2s
			6, -- 2 carts: +6 every 2s
		},
		flagCapPointsPerBase = { -- Crystal/Cart capture +100 (103/106 are +100 batched with a +3/+6 tick)
			100, -- 1 cart: +100 (crystal also +100)
			200, -- 2 carts: +200
		},
	},
}

do
	local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
	local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
	local GetActiveMatchState = C_PvP.GetActiveMatchState
	local GetTime = GetTime

	local SCORE_WIDGET_ID = zoneConfig.widgetID
	local CRYSTAL_WIDGET_ID = 6154
	local CART_WIDGET_ID = zoneConfig.basesWidgetID
	local CRYSTAL_RESPAWN_SECONDS = 31
	local CART_RESPAWN_SECONDS = 15.8 -- ~15.8s from both carts clearing to next spawn
	local FLAG_ICON = {136441, C_Minimap.GetPOITextureCoords(45)}
	local CART_ICON = 651946 -- Interface/Minimap/Vehicle-SilvershardMines-MineCart

	local crystalCarrier = nil
	local pendingCrystalFaction = nil
	local pendingCrystalTime = 0
	local prevScoreAlliance, prevScoreHorde = nil, nil
	local cartCountBeforeBurst = 0
	local scoreBurstTimer = nil

	local function StartCrystalRespawnBar(remaining)
		if remaining > 0 then
			local bar = mod:StartBar(L.flagRespawns, remaining, FLAG_ICON, "colorOther", nil, CRYSTAL_RESPAWN_SECONDS)
			bar:Set("capping:englishname", "Flag respawns")
		end
	end

	local function GetCrystalCarrierFactionName()
		local info = GetDoubleStateIconRowVisualizationInfo(CRYSTAL_WIDGET_ID)
		if info and info.shownState == 1 then
			if info.leftIcons and info.leftIcons[1] and info.leftIcons[1].iconState > 0 then
				return "Alliance"
			elseif info.rightIcons and info.rightIcons[1] and info.rightIcons[1].iconState > 0 then
				return "Horde"
			end
		end
		return nil
	end

	local function GetCartCount()
		local info = GetDoubleStateIconRowVisualizationInfo(CART_WIDGET_ID)
		if not info or info.shownState ~= 1 then
			return 0
		end
		local count = 0
		if info.leftIcons then
			for i = 1, #info.leftIcons do
				if info.leftIcons[i].iconState > 0 then
					count = count + 1
				end
			end
		end
		if info.rightIcons then
			for i = 1, #info.rightIcons do
				if info.rightIcons[i].iconState > 0 then
					count = count + 1
				end
			end
		end
		return count
	end

	-- Validating the crystal respawn timer against potential false positives from cart captures
	-- Runs 0.05s after a >=100 score burst, if `pendingCrystalFaction` has been flagged:
	-- Cart captures fire SCORE_WIDGET_ID (+100/+200) right before CART_WIDGET_ID decrements cart count.
	-- If the cart count dropped below cartCountBeforeBurst during the 0.05s window, the burst came from a cart capture (not the crystal) and is ignored.
	local function CheckIfScoreBurstWasCrystalOrCart()
		scoreBurstTimer = nil
		if GetCartCount() < cartCountBeforeBurst then return end -- Burst was a cart capture, not the crystal
		local crystalDropTime = pendingCrystalTime
		pendingCrystalFaction, pendingCrystalTime = nil, 0
		local now = GetTime()
		local remaining = CRYSTAL_RESPAWN_SECONDS - (now - crystalDropTime)
		StartCrystalRespawnBar(remaining)
	end

	local function PVP_MATCH_STATE_CHANGED()
		if GetActiveMatchState() == 3 then
			objectiveMod:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
			StartCrystalRespawnBar(CRYSTAL_RESPAWN_SECONDS)
		end
	end

	local function UPDATE_UI_WIDGET(widgetInfo)
		if not widgetInfo then return end
		if widgetInfo.widgetID == CRYSTAL_WIDGET_ID then
			local newCarrier = GetCrystalCarrierFactionName()
			if newCarrier ~= crystalCarrier then
				if newCarrier then
					-- Crystal picked up: clear everything
					pendingCrystalFaction, pendingCrystalTime = nil, 0
					scoreBurstTimer = mod:CancelTimer(scoreBurstTimer)
				else
					-- Crystal dropped or captured (widget clears identically for both)
					-- Wait up to 2.5s for a matching >=100 score tick to confirm it was captured and not just dropped (e.g. from a player death)
					pendingCrystalFaction, pendingCrystalTime = crystalCarrier, GetTime()
				end
				crystalCarrier = newCarrier
			end
		elseif widgetInfo.widgetID == CART_WIDGET_ID then
			-- Both carts finish together
			if GetCartCount() == 0 then
				local bar = mod:StartBar(L.cartsRespawn, CART_RESPAWN_SECONDS, CART_ICON, "colorOther")
				bar:Set("capping:englishname", "Carts respawn")
			end
		elseif widgetInfo.widgetID == SCORE_WIDGET_ID then
			local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(SCORE_WIDGET_ID)
			if not widgetData or not widgetData.leftBarMax or widgetData.leftBarMax == 0 then return end

			local newAlliance, newHorde = widgetData.leftBarValue, widgetData.rightBarValue
			if prevScoreAlliance == nil then
				-- Store current score if we don't have data (mid-match join) so existing points aren't treated as a burst
				prevScoreAlliance, prevScoreHorde = newAlliance, newHorde
				return
			end

			local scoreIncreaseAlliance = newAlliance - prevScoreAlliance
			local scoreIncreaseHorde = newHorde - prevScoreHorde
			prevScoreAlliance, prevScoreHorde = newAlliance, newHorde

			if pendingCrystalFaction then
				if GetTime() - pendingCrystalTime > 2.5 then
					if not scoreBurstTimer then
						pendingCrystalFaction, pendingCrystalTime = nil, 0
					end
				elseif (pendingCrystalFaction == "Alliance" and scoreIncreaseAlliance >= 100) or (pendingCrystalFaction == "Horde" and scoreIncreaseHorde >= 100) then
					-- Normal cart ticks are low scores but >=100 indicates a cart capture (immediate) or crystal capture (within the next 2s tick).
					-- Save the cart count now (before UPDATE_UI_WIDGET triggers again and decrements CART_WIDGET_ID) and validate 0.05s later.
					mod:CancelTimer(scoreBurstTimer)
					cartCountBeforeBurst = GetCartCount()
					scoreBurstTimer = mod:Timer(0.05, CheckIfScoreBurstWasCrystalOrCart)
				end
			end
		end
	end

	function mod:EnterZone()
		self:StartZone(zoneConfig)
		if core.SetDefaultCarrierIcon then
			core.SetDefaultCarrierIcon(FLAG_ICON, L.enemiesFlagCarrierTooltip)
		end
		local state = GetActiveMatchState()
		crystalCarrier = GetCrystalCarrierFactionName()
		if state == 1 or state == 2 then
			prevScoreAlliance, prevScoreHorde = 0, 0
			objectiveMod:RegisterEvent("PVP_MATCH_STATE_CHANGED", PVP_MATCH_STATE_CHANGED) -- Prep to show initial crystal spawn timer
		else
			local widgetData = GetDoubleStatusBarWidgetVisualizationInfo(SCORE_WIDGET_ID)
			if widgetData and widgetData.leftBarMax and widgetData.leftBarMax > 0 then
				prevScoreAlliance, prevScoreHorde = widgetData.leftBarValue, widgetData.rightBarValue
			end
		end
		-- Register via `objectiveMod` so UPDATE_UI_WIDGET doesn't overwrite StartScorePredictor's handler on `mod`
		objectiveMod:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
	end

	function mod:ExitZone()
		objectiveMod:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
		objectiveMod:UnregisterEvent("UPDATE_UI_WIDGET")
		scoreBurstTimer = self:CancelTimer(scoreBurstTimer)
		crystalCarrier = nil
		pendingCrystalFaction, pendingCrystalTime = nil, 0
		prevScoreAlliance, prevScoreHorde = nil, nil
		cartCountBeforeBurst = 0
		self:StopZone()
	end
end

mod:RegisterZone(2656)
