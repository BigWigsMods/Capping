
local mod
do
	local _, core = ...
	mod = core:NewMod()
end

function mod:EnterZone()
end

function mod:ExitZone()
end

mod:RegisterZone(1803)
