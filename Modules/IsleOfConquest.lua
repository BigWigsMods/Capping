
local mod, L, isClassic
do
	local _, core = ...
	mod, L = core:NewMod()
	isClassic = core.isClassic
end

local GetSpellName = C_Spell.GetSpellName
local StartClassicIoC, StopClassicIoC
if isClassic then
	local SendAddonMessage = C_ChatInfo.SendAddonMessage
	local RequestBattlefieldScoreData = RequestBattlefieldScoreData
	local GetAreaPOIForMap = C_AreaPoiInfo.GetAreaPOIForMap
	local GetAreaPOIInfo = C_AreaPoiInfo.GetAreaPOIInfo
	local baseGateHealth = 600000
	local function GetWorkshopIcon()
		local pois = GetAreaPOIForMap(169)
		for i = 1, #pois do
			local tbl = GetAreaPOIInfo(169, pois[i])
			if tbl and (tbl.textureIndex == 136 or tbl.textureIndex == 138) then -- Workshop in IoC (136 = Alliance, 138 = Horde)
				return tbl.textureIndex
			end
		end
	end
	local gateIcon = 132362 -- Interface/Icons/ability_warrior_shieldwall
	local lowestAllianceHp, lowestHordeHp = baseGateHealth, baseGateHealth
	local hordeGates, allianceGates = {}, {}
	local hordeGateBar, allianceGateBar = nil, nil
	local englishNames = {
		["195494"] = "Horde Gate (Front)",
		["195495"] = "Horde Gate (West)",
		["195496"] = "Horde Gate (East)",
		["195698"] = "Alliance Gate (Front)",
		["195699"] = "Alliance Gate (West)",
		["195700"] = "Alliance Gate (East)",
	}
	local gatePositions = {
		["195494"] = L.front,
		["195495"] = L.west,
		["195496"] = L.east,
		["195698"] = L.front,
		["195699"] = L.west,
		["195700"] = L.east,
	}
	local function UpdateGateBar(bar, gateHp, factionGateLabel, gateId)
		if not bar then return nil end
		local hp = gateHp / baseGateHealth * 100
		if hp < 0.5 then
			bar:Stop()
			return nil
		end
		bar.candyBarBar:SetValue(hp)
		bar.candyBarDuration:SetFormattedText("%.1f%%", hp)
		if gateId then
			bar.candyBarLabel:SetFormattedText(L.gatePosition, factionGateLabel, gatePositions[gateId])
			bar:Set("capping:englishname", englishNames[gateId])
		end
		return bar
	end

	do
		local CombatLogGetCurrentEventInfo = CombatLogGetCurrentEventInfo
		function mod:COMBAT_LOG_EVENT_UNFILTERED()
			local _, event, _, _, _, _, _, destGUID, _, _, _, _, _, _, amount = CombatLogGetCurrentEventInfo()
			if event == "SPELL_BUILDING_DAMAGE" then
				local _, _, _, _, _, strid = strsplit("-", destGUID)
				if hordeGates[strid] then
					local newHp = math.max(0, hordeGates[strid] - amount)
					hordeGates[strid] = newHp
					if newHp < lowestHordeHp then
						lowestHordeHp = newHp
						hordeGateBar = UpdateGateBar(hordeGateBar, newHp, L.hordeGate, strid)
					end
				elseif allianceGates[strid] then
					local newHp = math.max(0, allianceGates[strid] - amount)
					allianceGates[strid] = newHp
					if newHp < lowestAllianceHp then
						lowestAllianceHp = newHp
						allianceGateBar = UpdateGateBar(allianceGateBar, newHp, L.allianceGate, strid)
					end
				end
			elseif event == "UNIT_DIED" then
				local _, _, _, _, _, strid = strsplit("-", destGUID)
				if strid == "34776" or strid == "35069" then -- Alliance Siege, Horde Siege
					local workshopIcon = GetWorkshopIcon()
					if (strid == "34776" and workshopIcon == 136) or (strid == "35069" and workshopIcon == 138) then
						SendAddonMessage("Capping", "rb", "INSTANCE_CHAT")
					end
				end
			end
		end
	end

	local function FormatGateBarChat(bar)
		local label = bar.candyBarLabel:GetText()
		local english = bar:Get("capping:englishname")
		local pct = bar.candyBarDuration:GetText()
		if english and english ~= label then
			return string.format("%s/%s - %s", english, label, pct)
		end
		return string.format("%s - %s", label, pct)
	end

	local function initGateBars()
		mod:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
		local aBar = mod:StartBar(L.allianceGate, 100, gateIcon, "colorHorde", true)
		aBar:Pause()
		aBar:SetTimeVisibility(true)
		aBar.candyBarBar:SetValue(100)
		aBar.candyBarDuration:SetText("100%")
		aBar:Set("capping:englishname", "Alliance Gate")
		aBar:Set("capping:customchat", FormatGateBarChat)
		local hBar = mod:StartBar(L.hordeGate, 100, gateIcon, "colorAlliance", true)
		hBar:Pause()
		hBar:SetTimeVisibility(true)
		hBar.candyBarBar:SetValue(100)
		hBar.candyBarDuration:SetText("100%")
		hBar:Set("capping:englishname", "Horde Gate")
		hBar:Set("capping:customchat", FormatGateBarChat)
		allianceGateBar, hordeGateBar = aBar, hBar
	end

	local IoCSyncRequest, OnScoreRequestTimer
	local hereFromTheStart, hasData = true, false
	local timer, stopTimer, scoreTimer, syncTimer, allowTimer = nil, nil, nil, nil, nil
	do
		local function SendIoCGates()
			timer = nil
			if IsInGroup(2) then -- We've not just ragequit
				local msg = string.format(
					"195494:%d:195495:%d:195496:%d:195698:%d:195699:%d:195700:%d",
					hordeGates["195494"], hordeGates["195495"], hordeGates["195496"],
					allianceGates["195698"], allianceGates["195699"], allianceGates["195700"]
				)
				SendAddonMessage("Capping", msg, "INSTANCE_CHAT")
			end
		end

		local function allow()
			allowTimer = nil
			hereFromTheStart = false
		end
		local function stop()
			stopTimer = nil
			hereFromTheStart = true
		end
		function OnScoreRequestTimer()
			scoreTimer = nil
			RequestBattlefieldScoreData()
		end
		function IoCSyncRequest()
			syncTimer = nil
			for i = 1, 80 do
				local _, _, _, _, _, _, _, _, _, _, damageDone = GetBattlefieldScore(i)
				if damageDone and damageDone ~= 0 then
					hereFromTheStart = true
					hasData = false
					mod:CancelTimer(allowTimer)
					mod:CancelTimer(stopTimer)
					allowTimer = mod:Timer(0.5, allow)
					stopTimer = mod:Timer(3, stop)
					SendAddonMessage("Capping", "gr", "INSTANCE_CHAT")
					return
				end
			end

			hereFromTheStart = true
			hasData = true
			initGateBars()
		end

		local function IsValidGateHP(hp)
			return hp and hp >= 0 and hp <= baseGateHealth and not (hp < 0 or hp > baseGateHealth)
		end

		local me = UnitName("player")
		local Ambiguate = Ambiguate
		function mod:CHAT_MSG_ADDON(prefix, msg, channel, sender)
			if prefix == "Capping" and channel == "INSTANCE_CHAT" then
				sender = Ambiguate(sender, "none")
				if msg == "gr" and sender ~= me then -- gate request
					if hasData then -- Joined a late game, don't send data
						self:CancelTimer(timer)
						timer = self:Timer(1, SendIoCGates)
					elseif stopTimer then
						self:CancelTimer(stopTimer)
						stopTimer = self:Timer(3, stop)
					end
				elseif msg == "rb" or msg == "rbh" then -- Re-Build / Re-Build Halfway
					local icon = GetWorkshopIcon()
					if icon then
						local text = GetSpellName(56661) -- Build Siege Engine
						local bar = self:GetBar(text)
						if not bar then
							local newBar = self:StartBar(text, msg == "rb" and 181 or 90.5, 252187, icon == 136 and "colorAlliance" or "colorHorde", nil, 181) -- 252187 = ability_vehicle_siegeengineram
							newBar:Set("capping:englishname", "Build Siege Engine")
						end
					end
				elseif not hereFromTheStart and sender ~= me then
					local h1, h1hp, h2, h2hp, h3, h3hp, a1, a1hp, a2, a2hp, a3, a3hp = strsplit(":", msg)
					local hGate1, hGate2, hGate3, aGate1, aGate2, aGate3 = tonumber(h1hp), tonumber(h2hp), tonumber(h3hp), tonumber(a1hp), tonumber(a2hp), tonumber(a3hp)
					if IsValidGateHP(hGate1) and IsValidGateHP(hGate2) and IsValidGateHP(hGate3) and IsValidGateHP(aGate1) and IsValidGateHP(aGate2) and IsValidGateHP(aGate3) and
					h1 == "195494" and h2 == "195495" and h3 == "195496" and a1 == "195698" and a2 == "195699" and a3 == "195700" then
						hereFromTheStart = true
						hasData = true
						stopTimer = self:CancelTimer(stopTimer)
						initGateBars()
						lowestHordeHp = math.min(hGate1, hGate2, hGate3)
						lowestAllianceHp = math.min(aGate1, aGate2, aGate3)
						hordeGates["195494"] = hGate1
						hordeGates["195495"] = hGate2
						hordeGates["195496"] = hGate3
						allianceGates["195698"] = aGate1
						allianceGates["195699"] = aGate2
						allianceGates["195700"] = aGate3

						local hordeGate = lowestHordeHp ~= baseGateHealth and (lowestHordeHp == hGate1 and h1 or lowestHordeHp == hGate2 and h2 or h3) or nil
						hordeGateBar = UpdateGateBar(hordeGateBar, lowestHordeHp, L.hordeGate, hordeGate)
						local allianceGate = lowestAllianceHp ~= baseGateHealth and (lowestAllianceHp == aGate1 and a1 or lowestAllianceHp == aGate2 and a2 or a3) or nil
						allianceGateBar = UpdateGateBar(allianceGateBar, lowestAllianceHp, L.allianceGate, allianceGate)
					end
				end
			end
		end
	end

	function mod:CHAT_MSG_MONSTER_YELL(msg)
		if msg:find(L.broken, nil, true) then
			SendAddonMessage("Capping", "rb", "INSTANCE_CHAT")
		elseif msg:find(L.halfway) then -- Need pattern matching for ptBR and ruRU
			SendAddonMessage("Capping", "rbh", "INSTANCE_CHAT")
		end
	end

	function StartClassicIoC(self)
		lowestAllianceHp, lowestHordeHp = baseGateHealth, baseGateHealth
		hordeGates = {
			["195494"] = baseGateHealth,
			["195495"] = baseGateHealth,
			["195496"] = baseGateHealth,
		}
		allianceGates = {
			["195698"] = baseGateHealth,
			["195699"] = baseGateHealth,
			["195700"] = baseGateHealth,
		}
		hereFromTheStart, hasData = true, false
		self:SetupHealthCheck("34922", L.hordeBoss, "Horde Boss", 236452, "colorAlliance") -- Overlord Agmar -- Interface/Icons/Achievement_Character_Orc_Male
		self:SetupHealthCheck("34924", L.allianceBoss, "Alliance Boss", 236448, "colorHorde") -- Halford Wyrmbane -- Interface/Icons/Achievement_Character_Human_Male
		self:RegisterEvent("CHAT_MSG_ADDON")
		self:RegisterEvent("CHAT_MSG_MONSTER_YELL")
		RequestBattlefieldScoreData()
		scoreTimer = self:Timer(1, OnScoreRequestTimer)
		syncTimer = self:Timer(2, IoCSyncRequest)
	end

	function StopClassicIoC(self)
		timer = self:CancelTimer(timer)
		stopTimer = self:CancelTimer(stopTimer)
		scoreTimer = self:CancelTimer(scoreTimer)
		syncTimer = self:CancelTimer(syncTimer)
		allowTimer = self:CancelTimer(allowTimer)
		self:UnregisterEvent("CHAT_MSG_ADDON")
		self:UnregisterEvent("CHAT_MSG_MONSTER_YELL")
		self:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
		self:StopHealthCheck()
		hordeGateBar, allianceGateBar = nil, nil
		hordeGates, allianceGates = {}, {}
	end
end

do
	local conflictPOIs = {
		[2347] = {"colorAlliance", "Workshop"},
		[2348] = {"colorHorde", "Workshop"},
		[2353] = {"colorAlliance", "Hangar"},
		[2354] = {"colorHorde", "Hangar"},
		[2356] = {"colorAlliance", "Docks"},
		[2359] = {"colorHorde", "Docks"},
		[2364] = {"colorAlliance", "Quarry"},
		[2365] = {"colorHorde", "Quarry"},
		[2369] = {"colorAlliance", "Refinery"},
		[2368] = {"colorHorde", "Refinery"},
		[2385] = {"colorAlliance", "Alliance Keep"},
		[2386] = {"colorHorde", "Alliance Keep"},
		[2390] = {"colorAlliance", "Horde Keep"},
		[2391] = {"colorHorde", "Horde Keep"},
	}
	local statusPOIs = {
		[2367] = "colorAlliance", -- Alliance Refinery
		[2366] = "colorHorde", -- Horde Refinery
		[2362] = "colorAlliance", -- Alliance Quarry
		[2363] = "colorHorde", -- Horde Quarry
	}
	local function OnPOIChange(areaPoiID, prevConflictColor)
		if areaPoiID == 2347 or areaPoiID == 2348 then -- Workshop contested
			local spellName = GetSpellName(56661) -- Build Siege Engine
			mod:StopBar(spellName)
		elseif (areaPoiID == 2345 or areaPoiID == 2346) and prevConflictColor then -- Workshop captured
			local spellName = GetSpellName(56661) -- Build Siege Engine
			local bar = mod:StartBar(spellName, 181, 252187, areaPoiID == 2345 and "colorAlliance" or "colorHorde") -- 252187 = ability_vehicle_siegeengineram
			bar:Set("capping:englishname", "Build Siege Engine")
		end
	end
	local flagConfig = {
		conflictPOIs = conflictPOIs,
		statusPOIs = statusPOIs,
		onPOIChange = OnPOIChange,
		normal = {
			baseCaptureTimeSeconds = 61,
		},
	}
	function mod:EnterZone()
		self:StartZone(flagConfig)
		if isClassic then
			self:StartGraveyardTimer()
			StartClassicIoC(self)
		end
	end
end

function mod:ExitZone()
	if isClassic then
		self:StopGraveyardTimer()
		StopClassicIoC(self)
	end
	self:StopZone()
end

mod:RegisterZone(628)
