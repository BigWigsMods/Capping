
-- Retired Classic-only battleground
local mod
do
	local _, core = ...
	mod = core:NewMod()
end

function mod:EnterZone()
	self:StartGraveyardTimer()
end

function mod:ExitZone()
	self:StopGraveyardTimer()
end

mod:RegisterZone(607)
