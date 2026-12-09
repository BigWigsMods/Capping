
local mod
do
	local _, core = ...
	mod = core:NewMod()
end

do
	local colors = {
		["capPts-refinery-assaulted-alliance"] = "colorAlliance",
		["capPts-stadium-assaulted-alliance"] = "colorAlliance",
		["capPts-refinery-assaulted-horde"] = "colorHorde",
		["capPts-stadium-assaulted-horde"] = "colorHorde",
	}
	local poiEnglishNames = {
		[8380] = "The Husk",
		[8381] = "Sparring Grounds",
		[8382] = "Shenzar Refinery",
	}
	local flagConfig = {
		atlasColors = colors,
		englishNames = poiEnglishNames,
		normal = {
			baseCaptureTimeSeconds = 60,
		},
	}
	function mod:EnterZone()
		self:StartZone(flagConfig)
	end
end

function mod:ExitZone()
	self:StopZone()
end

mod:RegisterZone(2799)
