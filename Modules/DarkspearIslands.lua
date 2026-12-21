
-- WoW Forever BG only: 4-base domination + central flag capture
local mod, L, core
do
	local _, tbl = ...
	core = tbl
	mod, L = core:NewMod()
end

do
	local icon = {136441, C_Minimap.GetPOITextureCoords(45)} -- White flag
	local function OnFlagCapture()
		local bar = mod:StartBar(L.flagRespawns, 23, icon, "colorOther")
		bar:Set("capping:englishname", "Flag respawns")
	end
	local poiEnglishNames = {
		-- Darkspear Islands (map 2997)
		[8768] = "Camp",
		[8771] = "Ruins",
		[8772] = "Abandoned Tower",
		[8773] = "Shipwreck Cove",
	}
	-- Minimap POI for contested bases.
	local conflictIcons = {
		-- Camp
		[32] = "colorAlliance",
		[34] = "colorHorde",
		-- Shipwreck Cove
		[147] = "colorAlliance",
		[149] = "colorHorde",
		-- Abandoned Tower
		[152] = "colorAlliance",
		[154] = "colorHorde",
		-- Ruins
		[218] = "colorAlliance",
		[219] = "colorHorde",
	}
	-- WoW Forever (map 2997)
	local zoneConfig = {
		conflictIcons = conflictIcons,
		englishNames = poiEnglishNames,
		widgetID = 7467,
		basesWidgetID = 7860,
		totalNumberOfBases = 4,
		hasFlagCaps = true,
		onFlagCapture = OnFlagCapture,
		normal = {
			baseCaptureTimeSeconds = 60,
			tickIntervalSeconds = 2,
			pointsPerBasePerTick = { -- Points gained per tick
				2, -- 1 base: +2 every 2s
				3, -- 2 bases: +3 every 2s
				4, -- 3 bases: +4 every 2s
				50, -- 4 bases: +50 every 2s
			},
			baseAssaultFlagCastTimeSeconds = 10,
			flagCapPointsPerBase = {
				75, -- 1 base: +75
				85, -- 2 bases: +85
				100, -- 3 bases: +100
				200, -- 4 bases: +200
			},
		},
	}
	function mod:EnterZone()
		self:StartZone(zoneConfig)
		self:StartGraveyardTimer()
		self:StartFlagCarriers(zoneConfig)
		if core.SetDefaultCarrierIcon then
			core.SetDefaultCarrierIcon(icon, L.enemiesFlagCarrierTooltip)
		end
	end
end

function mod:ExitZone()
	self:StopZone()
	self:StopGraveyardTimer()
	self:StopFlagCarriers()
end

mod:RegisterZone(2997) -- Darkspear Islands
