
local mod, isRetail
do
	local _, core = ...
	mod = core:NewMod()
	isRetail = core.isRetail
end

function mod:EnterZone()
	if not isRetail then
		self:StartGraveyardTimer()
	end
end

function mod:ExitZone()
	if not isRetail then
		self:StopGraveyardTimer()
	end
end

mod:RegisterZone(727)
