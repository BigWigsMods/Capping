
local mod, L, core, isClassic
do
	local _, tbl = ...
	core = tbl
	mod, L = core:NewMod()
	isClassic = core.isClassic
end

local icon = {136441, C_Minimap.GetPOITextureCoords(45)}
local function OnFlagCapture()
	local bar = mod:StartBar(L.flagRespawns, 21, icon, "colorOther") -- White flag (respawn varies ~20-25s)
	bar:Set("capping:englishname", "Flag respawns")
end

if isClassic then
	local classicConfig = {
		-- Classic (map 566)
		allianceWidgetID = 3116,
		hordeWidgetID = 3117,
		totalNumberOfBases = 4,
		hasFlagCaps = true,
		onFlagCapture = OnFlagCapture,
		normal = {},
	}

	function mod:EnterZone()
		self:StartZone(classicConfig)
		self:StartGraveyardTimer()
		self:StartFlagCarriers(classicConfig)
	end

	function mod:ExitZone()
		self:StopZone()
		self:StopGraveyardTimer()
		self:StopFlagCarriers()
	end

	mod:RegisterZone(566)
else
	local extraMsg = nil
	local gravSignals
	do
		-- EotS PvP Brawl: Gravity Lapse
		local GRAV_SIGNAL_KEY = 1
		local WARN_SIGNAL_KEY = 2
		local WARN_COLOR = {r=0,g=1,b=0}
		local GetSpellName = C_Spell.GetSpellName
		local GetSpellTexture = C_Spell.GetSpellTexture
		local function StartGravityLapseBar(duration)
			local name = GetSpellName(44224) -- Gravity Lapse
			local iconTex = GetSpellTexture(44224) -- Gravity Lapse
			local bar = mod:StartBar(name, duration, iconTex, "colorOther")
			bar:Set("capping:englishname", "Gravity Lapse")
			gravSignals:SignalAfter(GRAV_SIGNAL_KEY, duration) -- Compensate for being dead (you don't get the message)
			gravSignals:SignalAfter(WARN_SIGNAL_KEY, duration - 5)
		end
		gravSignals = C_Timer.NewTimedSignalMap(function(key)
			if key == GRAV_SIGNAL_KEY then
				StartGravityLapseBar(55)
			elseif key == WARN_SIGNAL_KEY and extraMsg then
				RaidWarningUtil.AddMessage(extraMsg, WARN_COLOR, 3)
			end
		end)
		function mod:RAID_BOSS_WHISPER(msg)
			if msg:find("15", nil, true) then
				if not extraMsg then
					extraMsg = msg:gsub("15", "5", 1)
				end
				StartGravityLapseBar(15)
			end
		end
	end

	local colors = {
		["eots_capPts-leftIcon2-state1"] = "colorAlliance",
		["eots_capPts-leftIcon3-state1"] = "colorAlliance",
		["eots_capPts-leftIcon4-state1"] = "colorAlliance",
		["eots_capPts-leftIcon5-state1"] = "colorAlliance",
		["eots_capPts-rightIcon2-state1"] = "colorHorde",
		["eots_capPts-rightIcon3-state1"] = "colorHorde",
		["eots_capPts-rightIcon4-state1"] = "colorHorde",
		["eots_capPts-rightIcon5-state1"] = "colorHorde",
	}
	local poiEnglishNames = {
		-- Eye of the Storm Rated (map 968)
		[2693] = "Blood Elf Tower",
		[2694] = "Fel Reaver Ruins",
		[2695] = "Mage Tower",
		[2696] = "Draenei Ruins",
	}
	local normalConfig = {
		-- Normal (map 566)
		widgetID = 1671,
		basesWidgetID = 1672,
		totalNumberOfBases = 4,
		hasFlagCaps = true,
		onFlagCapture = OnFlagCapture,
		normal = {
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				12, -- 4 bases: +12 every 2s
			},
			flagCapPointsPerBase = {
				75, -- 1 base: +75
				85, -- 2 bases: +85
				100, -- 3 bases: +100
				500, -- 4 bases: +500
			},
		},
		brawl = {
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				12, -- 4 bases: +12 every 2s
			},
			flagCapPointsPerBase = {
				[1] = 75, -- 1 base: +75
				[2] = 85, -- 2 bases: +85
				[3] = 100, -- 3 bases: +100
				-- 4 bases: unverified
			},
		},
	}
	local ratedConfig = {
		-- Rated (map 968)
		atlasColors = colors,
		englishNames = poiEnglishNames,
		widgetID = 1671,
		basesWidgetID = 1672,
		totalNumberOfBases = 4,
		hasFlagCaps = true,
		onFlagCapture = OnFlagCapture,
		solo = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick
				3, -- 1 base: +3 every 2s
				6, -- 2 bases: +6 every 2s
				10, -- 3 bases: +10 every 2s
				20, -- 4 bases: +20 every 2s
			},
			baseAssaultFlagCastTimeSeconds = 4,
			flagCapPointsPerBase = {
				100, -- 1 base: +100
				125, -- 2 bases: +125
				150, -- 3 bases: +150
				200, -- 4 bases: +200
			},
		},
		rated = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				12, -- 4 bases: +12 every 2s
			},
			baseAssaultFlagCastTimeSeconds = 6,
			flagCapPointsPerBase = {
				[1] = 75, -- 1 base: +75
				[2] = 85, -- 2 bases: +85
				-- 3 bases: unverified
				-- 4 bases: unverified
			},
		},
	}

	function mod:EnterZone(id)
		local config = id == 566 and normalConfig or ratedConfig
		self:StartZone(config)
		self:StartFlagCarriers(config)
		if core.SetDefaultCarrierIcon then
			core.SetDefaultCarrierIcon(icon, L.enemiesFlagCarrierTooltip)
		end
		local _, brawlID = self:GetActiveMode()
		if id == 566 and brawlID == 4 then -- Gravity Lapse brawl
			self:RegisterEvent("RAID_BOSS_WHISPER")
		end
	end

	function mod:ExitZone()
		gravSignals:CancelAllSignals()
		extraMsg = nil
		self:UnregisterEvent("RAID_BOSS_WHISPER")
		self:StopFlagCarriers()
		self:StopZone()
	end

	mod:RegisterZone(566)
	mod:RegisterZone(968) -- In RBG the four points have flags that need to be assaulted, like AB
end
