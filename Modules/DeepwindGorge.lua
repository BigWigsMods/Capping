
local mod, isRetail
do
	local _, core = ...
	mod = core:NewMod()
	isRetail = core.isRetail
end

local classicConflictPOIs = {
	-- Pandaren Mine
	[2960] = {"colorAlliance", "Pandaren Mine"},
	[2961] = {"colorHorde", "Pandaren Mine"},
	-- Goblin Mine
	[2969] = {"colorAlliance", "Goblin Mine"},
	[2967] = {"colorHorde", "Goblin Mine"},
	-- Center Mine
	[2973] = {"colorAlliance", "Center Mine"},
	[2972] = {"colorHorde", "Center Mine"},
}
local classicConflictIcons = { -- Fallback if any map 1105 POI ID differs from classicConflictPOIs
	-- Mine
	[17] = "colorAlliance",
	[19] = "colorHorde",
}

if isRetail then
	local poiEnglishNames = {
		-- Deepwind Gorge (map 2245)
		[6543] = "Quarry",
		[6544] = "Market",
		[6545] = "Shrine",
		[6546] = "Farm",
		[6547] = "Ruins",
	}
	local blitzResetIcons = {
		-- Quarry (Mine)
		[18] = "colorAlliance",
		[20] = "colorHorde",
		-- Farm
		[33] = "colorAlliance",
		[35] = "colorHorde",
		-- Market
		[205] = "colorAlliance",
		[206] = "colorHorde",
		-- Ruins
		[210] = "colorAlliance",
		[211] = "colorHorde",
		-- Shrine
		[215] = "colorAlliance",
		[216] = "colorHorde",
	}
	local blitzResetWidgets = {
		[6543] = { colorAlliance = 5307, colorHorde = 5311 }, -- Quarry
		[6544] = { colorAlliance = 5305, colorHorde = 5313 }, -- Market
		[6545] = { colorAlliance = 5308, colorHorde = 5310 }, -- Shrine
		[6546] = { colorAlliance = 5306, colorHorde = 5314 }, -- Farm
		[6547] = { colorAlliance = 5309, colorHorde = 5312 }, -- Ruins
	}
	local conflictIcons = {
		-- Quarry (Mine)
		[17] = "colorAlliance",
		[19] = "colorHorde",
		-- Farm
		[32] = "colorAlliance",
		[34] = "colorHorde",
		-- Market
		[208] = "colorAlliance",
		[209] = "colorHorde",
		-- Ruins
		[213] = "colorAlliance",
		[214] = "colorHorde",
		-- Shrine
		[218] = "colorAlliance",
		[219] = "colorHorde",
	}
	local retailConfig = {
		-- Retail (map 2245)
		conflictIcons = conflictIcons,
		englishNames = poiEnglishNames,
		widgetID = 2074,
		basesWidgetID = 2339,
		totalNumberOfBases = 5,
		normal = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick (divided by tickIntervalSeconds for win condition)
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				7, -- 4 bases: +7 every 2s
				60, -- 5 bases: +60 every 2s
			},
			baseAssaultFlagCastTimeSeconds = 6,
		},
		solo = {
			-- Rated Solo (Blitz) (map 2245): bases score for 45s and reset to neutral 50s after capture
			baseCaptureTimeSeconds = 30,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick (used by Blitz reset simulator)
				7, -- 1 base: +7 every 2s
				10, -- 2 bases: +10 every 2s
				15, -- 3 bases: +15 every 2s
				50, -- 4 bases: +50 every 2s
				65, -- 5 bases: +65 every 2s (unverified)
			},
			baseAssaultFlagCastTimeSeconds = 4,
			baseScoreTimeSeconds = 45,
			baseResetTimeSeconds = 50,
			baseResetIcons = blitzResetIcons,
			baseResetWidgets = blitzResetWidgets,
		},
		rated = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick (divided by tickIntervalSeconds for win condition)
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				7, -- 4 bases: +7 every 2s (unverified)
				60, -- 5 bases: +60 every 2s (unverified)
			},
			baseAssaultFlagCastTimeSeconds = 6,
		},
	}
	local dunkConfig = {
		-- Brawl: Deepwind Dunk (map 1105): XXX unverified
		conflictPOIs = classicConflictPOIs,
		conflictIcons = classicConflictIcons,
		widgetIDs = {
			[1671] = true,
			[2074] = true,
		},
		totalNumberOfBases = 3,
		hasFlagCaps = true,
		brawl = {
			baseCaptureTimeSeconds = 60,
		},
	}

	function mod:EnterZone(id)
		self:StartZone(id == 2245 and retailConfig or dunkConfig)
	end

	mod:RegisterZone(2245)
	mod:RegisterZone(1105) -- Brawl: Deepwind Dunk
else
	local classicConfig = {
		conflictPOIs = classicConflictPOIs,
		conflictIcons = classicConflictIcons,
		allianceWidgetID = 6508,
		hordeWidgetID = 6519,
		totalNumberOfBases = 3,
		hasFlagCaps = true,
		normal = {
			baseCaptureTimeSeconds = 60,
		},
	}

	function mod:EnterZone()
		self:StartZone(classicConfig)
		self:StartGraveyardTimer()
	end

	mod:RegisterZone(1105)
end

function mod:ExitZone()
	self:StopZone()
	if not isRetail then
		self:StopGraveyardTimer()
	end
end
