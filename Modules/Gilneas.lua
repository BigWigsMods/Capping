
local mod, isRetail
do
	local _, core = ...
	mod = core:NewMod()
	isRetail = core.isRetail
end

do
	local poiEnglishNames = {
		[2400] = "Mines", -- Horde conflict (Classic)
		[2403] = "Mines", -- Alliance conflict (Classic)
		[2404] = "Mines",
		[2405] = "Waterworks",
		[2406] = "Waterworks", -- Horde conflict (Classic)
		[2407] = "Waterworks", -- Alliance conflict (Classic)
		[2410] = "Lighthouse", -- Alliance conflict (Classic)
		[2411] = "Lighthouse", -- Horde conflict (Classic)
		[2412] = "Lighthouse",
	}
	local conflictIcons = {
		-- Lighthouse
		[9] = "colorAlliance",
		[12] = "colorHorde",
		-- Mines
		[17] = "colorAlliance",
		[19] = "colorHorde",
		-- Waterworks
		[27] = "colorAlliance",
		[29] = "colorHorde",
	}
	local zoneConfig = isRetail and {
		conflictIcons = conflictIcons,
		englishNames = poiEnglishNames,
		widgetID = 1671,
		basesWidgetID = 1670,
		totalNumberOfBases = 3,
		normal = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 1,
			pointsPerBasePerTick = {
				1, -- 1 base: +1 every 1s
				3, -- 2 bases: +3 every 1s
				30, -- 3 bases: +30 every 1s
			},
			baseAssaultFlagCastTimeSeconds = 6,
		},
		solo = {
			baseCaptureTimeSeconds = 30,
			tickIntervalSeconds = 1,
			pointsPerBasePerTick = {
				2, -- 1 base: +2 every 1s
				5, -- 2 bases: +5 every 1s
				30, -- 3 bases: +30 every 1s
			},
			baseAssaultFlagCastTimeSeconds = 4,
		},
		rated = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 1,
			pointsPerBasePerTick = {
				1, -- 1 base: +1 every 1s
				3, -- 2 bases: +3 every 1s
				30, -- 3 bases: +30 every 1s (unverified)
			},
			baseAssaultFlagCastTimeSeconds = 6,
		},
	} or {
		conflictIcons = conflictIcons,
		englishNames = poiEnglishNames,
		allianceWidgetID = 5406,
		hordeWidgetID = 5444,
		totalNumberOfBases = 3,
		normal = {
			baseCaptureTimeSeconds = 60,
		},
	}

	function mod:EnterZone()
		self:StartZone(zoneConfig)
		if not isRetail then
			self:StartGraveyardTimer()
		end
	end
end

function mod:ExitZone()
	self:StopZone()
	if not isRetail then
		self:StopGraveyardTimer()
	end
end

mod:RegisterZone(761)
