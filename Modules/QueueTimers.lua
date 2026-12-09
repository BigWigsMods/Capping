
local mod, L, cap, isForever, isClassic, isMists
do
	local _, core = ...
	mod, L, cap = core:NewMod()
	isForever = core.isForever
	isClassic = core.isClassic
	isMists = core.isMists
end

--[[
Enum.StartTimerType.PvPBeginTimer = 0
Enum.StartTimerType.ChallengeModeCountdown = 1
Enum.StartTimerType.PlayerCountdown = 2
Enum.StartTimerType.PlunderstormCountdown = 3
]]
local hiddenBars = {}
function mod:START_TIMER(timerType, timeSeconds, totalTime)
	if timerType ~= 0 then return end

	for i = 1, #TimerTracker.timerList do
		local timer = TimerTracker.timerList[i]
		if timer.type == 0 then
			timer.bar:Hide() -- Hide the Blizz start timer
			hiddenBars[timer.bar] = true
		end
	end

	if timeSeconds <= 0 then
		self:StopBar(L.battleBegins)
		return
	end

	local bar = self:GetBar(L.battleBegins)
	local remaining = bar and bar:GetRemainingTime()
	if not bar or timeSeconds >= 45 or math.abs(timeSeconds - remaining) > 1 then -- Don't restart bars for subtle changes +/- 1s
		local newBar = self:StartBar(L.battleBegins, timeSeconds, isClassic and not isMists and 136106 or 618859, "colorOther", nil, totalTime) -- 136106 = Spell_nature_timestop, 618859 = achievement_challengemode_platinum
		newBar:Set("capping:englishname", "Battle Begins")
	end
end
mod:RegisterEvent("START_TIMER")

do -- estimated wait timer and port timer
	local GetBattlefieldStatus = GetBattlefieldStatus
	local GetBattlefieldPortExpiration = GetBattlefieldPortExpiration
	local GetBattlefieldEstimatedWaitTime, GetBattlefieldTimeWaited = GetBattlefieldEstimatedWaitTime, GetBattlefieldTimeWaited
	local ARENA = ARENA
	local GetPvPBattlegroundInfo = C_PvP.GetBattlegroundInfo
	local GetClassicBattlegroundInfo = GetBattlegroundInfo
	local GetNumBattlegroundTypes = GetNumBattlegroundTypes

	local backupIcons = { -- WoW Forever doesn't actually have icon data for the first 3
		[GetRealZoneText(489)] = 134420, -- Warsong Gulch (inv_misc_rune_07)
		[GetRealZoneText(529)] = 133282, -- Arathi Basin (inv_jewelry_amulet_07)
		[GetRealZoneText(30)] = 133308, -- Alterac Valley (inv_jewelry_necklace_21)
	}
	if isForever then
		backupIcons[GetRealZoneText(2997)] = 237427 -- Darkspear Islands (inv_misc_rune_14)
	end
	local function GetQueueIcon(mapName)
		if GetPvPBattlegroundInfo then
			for i = 1, GetNumBattlegroundTypes() do
				local battlegroundInfoTable = GetPvPBattlegroundInfo(i)
				if battlegroundInfoTable and battlegroundInfoTable.name == mapName then
					if battlegroundInfoTable.icon then
						return battlegroundInfoTable.icon
					end
					break
				end
			end
		elseif GetClassicBattlegroundInfo and GetNumBattlegroundTypes then
			for i = 1, GetNumBattlegroundTypes() do
				local name, _, _, _, _, _, _, _, _, bgIcon = GetClassicBattlegroundInfo(i)
				if name == mapName then
					if bgIcon then
						return bgIcon
					end
					break
				end
			end
		end
		return backupIcons[mapName] or 134400 -- Question mark icon for random battleground (134400) Interface/Icons/INV_Misc_QuestionMark
	end

	function mod:PLAYER_ENTERING_WORLD()
		if next(hiddenBars) then
			for bar in next, hiddenBars do
				bar:Show()
			end
			hiddenBars = {}
		end
		self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	end

	function mod:UPDATE_BATTLEFIELD_STATUS(queueId)
		local status, mapName, queueType, gameType
		if isClassic then
			local _
			status, mapName, _, _, _, _, _, _, _, queueType = GetBattlefieldStatus(queueId)
		else
			local _
			status, mapName, _, _, _, queueType, gameType = GetBattlefieldStatus(queueId)
		end

		if queueType == "ARENASKIRMISH" then
			mapName = string.format("%s (%d)", ARENA, queueId) -- No size or name distinction given for casual arena 2v2/3v3, separate them manually. Messy :(
		end

		if status == "confirm" then -- BG has popped, time until cancelled
			self:StopBarByData("capping:queueid", queueId)
			if not mapName then
				mapName = gameType
			end
			if mapName then
				local portExpiration = GetBattlefieldPortExpiration(queueId)
				if portExpiration and portExpiration > 0 then
					local bar = self:StartBar(mapName, portExpiration, 132327, "colorOther", true) -- 132327 = Interface/Icons/Ability_TownWatch
					bar:Set("capping:queueid", queueId)
				end
			end

			if cap.db.profile.useMasterForQueue then
				local _, id = PlaySound(8459, "Master", false) -- SOUNDKIT.PVP_THROUGH_QUEUE
				if id then
					StopSound(id-1) -- Should work most of the time to stop the blizz sound
				end
			end
			FlashClientIcon()
		elseif status == "queued" then -- Waiting for BG to pop
			if not cap.db.profile.queueBars then
				self:StopBarByData("capping:queueid", queueId)
				return
			end
			if not mapName then -- Brawl queue after a ReloadUI() is nil cuz lul
				if gameType then
					mapName = gameType
				else
					return
				end
			end

			local estimatedWaitSeconds = math.floor(GetBattlefieldEstimatedWaitTime(queueId) / 1000) -- 0 when queue is paused
			local waited = math.floor(GetBattlefieldTimeWaited(queueId) / 1000)
			local estimatedRemainingSeconds = estimatedWaitSeconds - waited
			local bar = self:GetBarByData("capping:queueid", queueId)

			if estimatedRemainingSeconds > 1 then -- Not a paused queue (0) and not a negative queue (in queue longer than estimated time).
				local remaining = bar and bar:GetRemainingTime()
				if not bar or bar.paused or bar:Get("capping:colorid") ~= "colorQueue" or math.abs(estimatedRemainingSeconds - remaining) > 10 or bar:GetLabel() ~= mapName then -- Don't restart bars for subtle changes +/- 10s
					local icon = GetQueueIcon(mapName)
					self:StopBarByData("capping:queueid", queueId)
					local newBar = self:StartBar(mapName, estimatedRemainingSeconds, icon, "colorQueue", true, estimatedWaitSeconds)
					newBar:Set("capping:queueid", queueId)
					newBar:SetPauseWhenDone(true)
				end
			else -- Negative queue (in queue longer than estimated time) or 0 queue (paused)
				if not bar or not bar.paused or bar:Get("capping:colorid") ~= "colorQueue" or bar:GetLabel() ~= mapName then
					local icon = GetQueueIcon(mapName)
					self:StopBarByData("capping:queueid", queueId)
					local newBar = self:StartBar(mapName, 1, icon, "colorQueue", true)
					self:PauseBar(newBar)
					newBar:Set("capping:queueid", queueId)
				end
			end
		elseif status == "none" then -- Leaving queue
			self:StopBarByData("capping:queueid", queueId)
		elseif status == "active" then -- Entered Zone, stop all queue bars. Intentionally stay unregistered until PLAYER_ENTERING_WORLD so queue bars don't show inside an active BG
			self:UnregisterEvent("UPDATE_BATTLEFIELD_STATUS")
			self:RegisterEvent("PLAYER_ENTERING_WORLD")
			self:StopBarByData("capping:queueid")
		end
	end
end
mod:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
