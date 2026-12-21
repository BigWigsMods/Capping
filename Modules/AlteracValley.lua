
local mod, L, cap, isRetail, isForever, isClassic, isVanilla, isTBC, flavor, buffMod
do
	local _, core = ...
	mod, L, cap = core:NewMod()
	isRetail = core.isRetail
	isForever = core.isForever
	isClassic = core.isClassic
	isVanilla = core.isVanilla
	isTBC = core.isTBC
	flavor = core.flavor
	if isForever then
		buffMod = core:NewMod()
	end
end

do
	local GetNumGossipActiveQuests = C_GossipInfo.GetNumActiveQuests
	local GetGossipActiveQuests = C_GossipInfo.GetActiveQuests
	local GetNumGossipAvailableQuests = C_GossipInfo.GetNumAvailableQuests
	local GetGossipAvailableQuests = C_GossipInfo.GetAvailableQuests
	local GetGossipOptions = C_GossipInfo.GetOptions
	local SelectGossipOption = C_GossipInfo.SelectOption
	local SelectGossipAvailableQuest = C_GossipInfo.SelectAvailableQuest
	local SelectGossipActiveQuest = C_GossipInfo.SelectActiveQuest
	local GetItemCount = C_Item.GetItemCount
	local IsQuestComplete = C_QuestLog.IsComplete or IsQuestComplete
	local UnitFactionGroup = UnitFactionGroup
	local UnitIsMercenary = UnitIsMercenary

	local knownBadGossipIDs = {
		-- Open Quest to Smith or Murgot
		[30907] = true, -- [Alliance]
		[30908] = true, -- [Alliance]
		[30909] = true, -- [Alliance]
		[97828] = true, -- How many more supplies are needed for the next upgrade? [Murgot Deepforge (13257) - Alliance] (WoW Forever)
		[97829] = true, -- How many more supplies are needed for the next upgrade? [Murgot Deepforge (13257) - Alliance] (WoW Forever)
		[97830] = true, -- How many more supplies are needed for the next upgrade? [Murgot Deepforge (13257) - Alliance] (WoW Forever)
		[97507] = true, -- How many more supplies are needed for the next upgrade? [Smith Regzar (13176) - Horde] (WoW Forever / Classic Era)
		[97508] = true, -- How many more supplies are needed for the next upgrade? [Smith Regzar (13176) - Horde] (WoW Forever / Classic Era)
		[97509] = true, -- How many more supplies are needed for the next upgrade? [Smith Regzar (13176) - Horde] (WoW Forever / Classic Era)
		[116948] = true, -- [Alliance] (TBC)
		[116949] = true, -- [Alliance] (TBC)
		[35739] = true, -- [Horde]
		[35740] = true, -- [Horde]
		[35741] = true, -- [Horde]
		[116628] = true, -- [Horde] (TBC)

		[29176] = true, -- How many more supplies are needed to send ground assaults? [Stormpike Quartermaster (12096) - Alliance]
		[97018] = true, -- How many more supplies are needed to send ground assaults? [Stormpike Quartermaster (12096) - Alliance] (WoW Forever)
		[29178] = true, -- I want to browse your goods. [Stormpike Quartermaster (12096) - Alliance]
		[97016] = true, -- I want to browse your goods. [Stormpike Quartermaster (12096) - Alliance] (WoW Forever)
		[32488] = true, -- How many more supplies are needed to send a ground assault? [Frostwolf Quartermaster (12097) - Horde]
		[97245] = true, -- How many more supplies are needed to send a ground assault? [Frostwolf Quartermaster (12097) - Horde] (WoW Forever)
		[32490] = true, -- I want to browse your goods. [Frostwolf Quartermaster (12097) - Horde]
		[97243] = true, -- I want to browse your goods. [Frostwolf Quartermaster (12097) - Horde] (WoW Forever)

		[31070] = true, -- Where is the Stormpike Quartermaster? [Corporal Noreg Stormpike (13447) - Alliance]
		[31071] = true, -- Where is the Stormpike Quartermaster? [Corporal Noreg Stormpike (13447) - Alliance]
		[34597] = true, -- Where is the Frostwolf Quartermaster? [Sergeant Yazra Bloodsnarl (13448) - Horde]
		[34598] = true, -- Where is the Frostwolf Quartermaster? [Sergeant Yazra Bloodsnarl (13448) - Horde]

		[33622] = true, -- Tell me about Alterac Valley. [Stormpike Herald (11997) - Alliance]
		[97630] = true, -- Tell me about Alterac Valley. [Stormpike Herald (11997) - Alliance] (WoW Forever)
		[32739] = true, -- Tell me of Captain Galvangar. [Stormpike Herald (11997) - Alliance]
		[32740] = true, -- Tell me of Drek'Thar. [Stormpike Herald (11997) - Alliance]
		[32741] = true, -- Tell me of Frostwolf Keep. [Stormpike Herald (11997) - Alliance]
		[32742] = true, -- Tell me of Captain Balinda Stonehearth. [Stormpike Herald (11997) - Alliance]
		[32743] = true, -- Tell me of Vanndar Stormpike. [Stormpike Herald (11997) - Alliance]
		[32744] = true, -- Tell me of Dun Baldar. [Stormpike Herald (11997) - Alliance]
		[31612] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[31613] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33366] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[33367] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[32745] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[32746] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[31616] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[31617] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[32228] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[32229] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[32721] = true, -- Tell me again about Alterac Valley... [Stormpike Herald (11997) - Alliance]
		[32722] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33623] = true, -- Tell me about graveyards. [Stormpike Herald (11997) - Alliance]
		[97629] = true, -- Tell me about graveyards. [Stormpike Herald (11997) - Alliance] (WoW Forever)
		[33855] = true, -- Who controls the Stormpike Aid Station? [Stormpike Herald (11997) - Alliance]
		[33856] = true, -- Who controls the Stormpike Graveyard? [Stormpike Herald (11997) - Alliance]
		[33857] = true, -- Who controls the Stonehearth Graveyard? [Stormpike Herald (11997) - Alliance]
		[33858] = true, -- Who controls the Snowfall Graveyard? [Stormpike Herald (11997) - Alliance]
		[33859] = true, -- Who controls the Iceblood Graveyard? [Stormpike Herald (11997) - Alliance]
		[33860] = true, -- Who controls the Frostwolf Graveyard? [Stormpike Herald (11997) - Alliance]
		[33861] = true, -- Who controls the Frostwolf Relief Hut? [Stormpike Herald (11997) - Alliance]
		[33098] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[33100] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29436] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[29438] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29162] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[29164] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29495] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[29497] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29925] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[29927] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29282] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[29284] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[34084] = true, -- Tell me again about graveyards... [Stormpike Herald (11997) - Alliance]
		[34086] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33624] = true, -- Tell me about mines. [Stormpike Herald (11997) - Alliance]
		[97628] = true, -- Tell me about mines. [Stormpike Herald (11997) - Alliance] (WoW Forever)
		[29166] = true, -- Who controls the Irondeep Mine? [Stormpike Herald (11997) - Alliance]
		[29167] = true, -- Who controls the Coldtooth Mine? [Stormpike Herald (11997) - Alliance]
		[30388] = true, -- Tell me again about the mines... [Stormpike Herald (11997) - Alliance]
		[30390] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[30384] = true, -- Tell me again about the mines... [Stormpike Herald (11997) - Alliance]
		[30386] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33625] = true, -- Tell me about towers. [Stormpike Herald (11997) - Alliance]
		[97627] = true, -- Tell me about towers. [Stormpike Herald (11997) - Alliance] (WoW Forever)
		[33898] = true, -- Who controls the Dun Baldar South Bunker? [Stormpike Herald (11997) - Alliance]
		[33899] = true, -- Who controls the Dun Baldar North Bunker? [Stormpike Herald (11997) - Alliance]
		[33900] = true, -- Who controls the Icewing Bunker? [Stormpike Herald (11997) - Alliance]
		[33901] = true, -- Who controls the Stonehearth Bunker? [Stormpike Herald (11997) - Alliance]
		[33902] = true, -- Who controls the West Frostwolf Tower? [Stormpike Herald (11997) - Alliance]
		[33903] = true, -- Who controls East Frostwolf Tower? [Stormpike Herald (11997) - Alliance]
		[33904] = true, -- Who controls Tower Point? [Stormpike Herald (11997) - Alliance]
		[33905] = true, -- Who controls the Iceblood Tower? [Stormpike Herald (11997) - Alliance]
		[33906] = true, -- Who controls the West Frostwolf Tower? [Stormpike Herald (11997) - Alliance]
		[31677] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[31679] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33017] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[33019] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29168] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[29170] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33013] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[33015] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[31061] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[31063] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[33478] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[33480] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[31057] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[31059] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29758] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[29760] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[30269] = true, -- Tell me again about towers... [Stormpike Herald (11997) - Alliance]
		[30271] = true, -- Tell me about something else... [Stormpike Herald (11997) - Alliance]
		[29172] = true, -- Tell me about Alterac Valley. [Frostwolf Herald (11998) - Horde]
		[29173] = true, -- Tell me about graveyards. [Frostwolf Herald (11998) - Horde]
		[29174] = true, -- Tell me about mines. [Frostwolf Herald (11998) - Horde]
		[29175] = true, -- Tell me about towers. [Frostwolf Herald (11998) - Horde]

		-- Archdruid / Primalist
		[30482] = true, -- Have you made contact with Ivus, Archdruid? [Archdruid Renferal (13442) - Alliance]
		[97513] = true, -- The forest shakes and shudders! The winds howl! Does the Forest Lord approach? [Archdruid Renferal (13442) - Alliance] (WoW Forever)
		[97514] = true, -- The air is abuzz with energy, Arch Druid. What is the status of the Forest Lord? [Archdruid Renferal (13442) - Alliance] (WoW Forever)
		[97515] = true, -- Have you made contact with Ivus, Archdruid? [Archdruid Renferal (13442) - Alliance] (WoW Forever)
		[96825] = true, -- We must be close, Commander. I can feel the elements stirring. [Primalist Thurloga (13236) - Horde] (WoW Forever)

		-- Wing Commanders after rescue
		[96890] = true, -- Take the base. We'll be sieging it from the ground. [Wing Commander Ichman (13437) - Alliance] (WoW Forever)
		[96743] = true, -- Tactical suppression fire, Vipore. Lay it on thick. [Wing Commander Vipore (13439) - Alliance] (WoW Forever)
		[97707] = true, -- I want a surgical strike, Slidore. Carpet the road with fire! [Wing Commander Slidore (13438) - Alliance] (WoW Forever)
	}
	local knownGoodGossipIDs = {
		-- Open Quest to Smith or Murgot
		[30904] = true, -- Upgrade to seasoned units! [Alliance]
		[97833] = true, -- Upgrade to seasoned units! [Alliance] (WoW Forever / Classic Era)
		[90270] = true, -- Upgrade to seasoned units! [Alliance] (WotLK classic)
		[30905] = true, -- Upgrade to veteran units! [Alliance]
		[30906] = true, -- Upgrade to champion units! [Alliance]
		[35736] = true, -- Upgrade to seasoned units! [Horde]
		[97512] = true, -- Upgrade to seasoned units! [Horde] (classic era)
		[35737] = true, -- Upgrade to veteran units! [Horde]
		[97511] = true, -- Upgrade to veteran units! [Horde] (classic era)
		[35738] = true, -- Upgrade to champion units! [Horde]

		[32605] = true, -- With pleasure. These things stink! [Stormpike Stable Master (13617) - Alliance]
		--[32605] = true, -- With pleasure. These things stink! [Frostwolf Stable Master (13616) - Horde]

		-- Wing Commanders in the towers
		[30406] = true, -- I got your back, Ichman. GO GO GO! [Wing Commander Ichman (13437) - Alliance]
		[97516] = true, -- I got your back, Ichman. GO GO GO! [Wing Commander Ichman (13437) - Alliance] (WoW Forever)
		[30407] = true, -- I got you covered, Vipore. Move out! [Wing Commander Vipore (13439) - Alliance]
		[96694] = true, -- I got you covered, Vipore. Move out! [Wing Commander Vipore (13439) - Alliance] (WoW Forever)
		[30614] = true, -- I got your back, Slidore, but to be honest, you do stink. Take a shower, man. [Wing Commander Slidore (13438) - Alliance]
		[96695] = true, -- I got your back, Slidore, but to be honest, you do stink. Take a shower, man. [Wing Commander Slidore (13438) - Alliance] (WoW Forever)
		[98098] = true, -- I got your back, Guse. [Wing Commander Guse (13179) - Horde] (WoW Forever)

		-- Wing Commanders after rescue
		[96891] = true, -- I'm your man, Ich. Give me a beacon! [Wing Commander Ichman (13437) - Alliance] (WoW Forever)
		[96744] = true, -- I am ready to rock, Vipore! Give me a beacon. [Wing Commander Vipore (13439) - Alliance] (WoW Forever)
		[97708] = true, -- Give me the beacon, Slidore! Also, you still stink! [Wing Commander Slidore (13438) - Alliance] (WoW Forever)
	}

	local knownBadAvailableQuestIDs = {
		[7027] = true, -- Empty Stables [Stormpike Stable Master (13617) - Alliance]
		[7001] = true, -- Empty Stables [Frostwolf Stable Master (13616) - Horde]

		[5892] = true, -- Irondeep Supplies [Stormpike Quartermaster (12096) - Alliance]
		[57310] = true, -- Irondeep Supplies [Stormpike Quartermaster (12096) - Alliance] (Korrak)
		[6982] = true, -- Coldtooth Supplies [Stormpike Quartermaster (12096) - Alliance]
		[57311] = true, -- Coldtooth Supplies [Stormpike Quartermaster (12096) - Alliance] (Korrak)

		[6985] = true, -- Irondeep Supplies [Frostwolf Quartermaster (12097) - Horde]
		[5893] = true, -- Coldtooth Supplies [Frostwolf Quartermaster (12097) - Horde]

		[57305] = true, -- Armor Scraps [Murgot Deepforge (13257) - Alliance] (Korrak)

		[57303] = true, -- The Quartermaster [Mountaineer Boombellow (13797) - Alliance] (Korrak)

		[57302] = true, -- Alterac Valley Graveyards [Sergeant Durgen Stormpike (159811) - Alliance] (Korrak)
		[57304] = true, -- Capture a Mine [Sergeant Durgen Stormpike (159811) - Alliance] (Korrak)
		[57307] = true, -- Towers and Bunkers [Sergeant Durgen Stormpike (159811) - Alliance] (Korrak)
	}
	local knownGoodAvailableQuestIDs = { -- [questID] = {itemID, requiredCount}
		-- Armor Scraps (17422)
		[6781] = {17422, 20}, -- More Armor Scraps [Alliance]
		[6741] = {17422, 20}, -- More Booty! [Horde]
		[57318] = {17422, 20}, -- More Booty! [Horde] (Korrak)
		[57306] = {17422, 20}, -- More Armor Scraps [Alliance] (Korrak)

		-- Stormpike Soldier's Blood (17306) [Primalist Thurloga - Horde]
		[7385] = {17306, 5}, -- A Gallon of Blood [Horde]
		[6801] = {17306, 1}, -- Lokholar the Ice Lord [Horde]

		-- Storm Crystal (17423) [Archdruid Renferal - Alliance]
		[7386] = {17423, 5}, -- Crystal Cluster [Alliance]
		[6881] = {17423, 1}, -- Ivus the Forest Lord [Alliance]

		-- Frost Wolf Hide (17643) [Stormpike Ram Rider Commander - Alliance]
		[7026] = {17643, 1}, -- Stormpike Ram Rider Commander [Alliance] (Korrak / WoW Forever)

		-- Alterac Ram Hide (17642) [Frostwolf Wolf Rider Commander - Horde]
		[7002] = {17642, 1}, -- Ram Hide Harnesses [Horde] (Korrak / WoW Forever)
	}

	local function ReportUnknown(msg, id, name)
		local faction = UnitFactionGroup("player")
		if UnitIsMercenary and UnitIsMercenary("player") then
			if faction == "Horde" then
				faction = "Alliance (Mercenary)"
			elseif faction == "Alliance" then
				faction = "Horde (Mercenary)"
			end
		end
		print("|cFF33FF99Capping|r: ".. msg ..", TELL THE DEVS!", id, name, faction, flavor)
		geterrorhandler()("|cFF33FF99Capping|r: ".. msg ..", TELL THE DEVS! ".. tostring(id) ..", ".. tostring(name) ..", ".. tostring(faction) ..", ".. flavor)
		BasicMessageDialog.Text:SetText("Capping needs help, see chat for details")
		BasicMessageDialog:Show()
	end

	function mod:GOSSIP_SHOW()
		if not cap.db.profile.autoTurnIn then return end

		local selectedActiveQuestID
		if GetNumGossipActiveQuests() > 0 then
			local tbl = GetGossipActiveQuests()
			for i = 1, #tbl do
				local questTable = tbl[i]
				local questID = questTable.questID
				if IsQuestComplete(questID) then
					selectedActiveQuestID = questID
					break
				end
			end
		end

		local selectedAvailableQuestID, selectedAvailableQuestCount = nil, 0
		if GetNumGossipAvailableQuests() > 0 then
			local tbl = GetGossipAvailableQuests()
			for i = 1, #tbl do
				local questTable = tbl[i]
				local questID = questTable.questID
				local itemInfo = knownGoodAvailableQuestIDs[questID]
				if itemInfo then
					local requiredCount = itemInfo[2]
					if requiredCount > selectedAvailableQuestCount and GetItemCount(itemInfo[1]) >= requiredCount then
						selectedAvailableQuestID = questID
						selectedAvailableQuestCount = requiredCount
					end
				elseif not knownBadAvailableQuestIDs[questID] then
					ReportUnknown("NEW AVAILABLE QUEST", questID, questTable.title)
				end
			end
		end

		local selectedGossipID
		local gossipOptions = GetGossipOptions()
		for i = 1, #gossipOptions do
			local gossipTable = gossipOptions[i]
			local gossipOptionID = gossipTable.gossipOptionID
			if gossipOptionID then
				if knownGoodGossipIDs[gossipOptionID] then
					if not selectedGossipID then
						selectedGossipID = gossipOptionID
					end
				elseif not knownBadGossipIDs[gossipOptionID] then
					ReportUnknown("NEW GOSSIP ID FOUND", gossipOptionID, gossipTable.name)
				end
			end
		end

		if selectedGossipID then
			SelectGossipOption(selectedGossipID)
		elseif selectedAvailableQuestID then
			SelectGossipAvailableQuest(selectedAvailableQuestID)
		elseif selectedActiveQuestID then
			SelectGossipActiveQuest(selectedActiveQuestID)
		end
	end
end

do
	local hasPrinted = false
	local function allowPrints()
		hasPrinted = false
	end
	local IsQuestCompletable, CompleteQuest = IsQuestCompletable, CompleteQuest
	function mod:QUEST_PROGRESS()
		if not cap.db.profile.autoTurnIn then return end
		if IsQuestCompletable() then
			CompleteQuest()
			if not hasPrinted then
				hasPrinted = true
				C_Timer.After(10, allowPrints)
				print(L.handIn)
			end
		end
	end
end

do
	local GetNumQuestRewards, GetNumQuestChoices, GetQuestReward = GetNumQuestRewards, GetNumQuestChoices, GetQuestReward
	function mod:QUEST_COMPLETE()
		if not cap.db.profile.autoTurnIn then return end
		if GetNumQuestRewards() == 0 and GetNumQuestChoices() == 0 then
			GetQuestReward(0)
		end
	end
end

local avCapTime = isRetail and 241 or isForever and 301 or isVanilla and 303 or 245
local StartClassicSync, StopClassicSync
if isClassic then
	local SendAddonMessage = C_ChatInfo.SendAddonMessage
	local RequestBattlefieldScoreData = RequestBattlefieldScoreData
	local hereFromTheStart, hasData = true, true
	local timer, stopTimer, scoreTimer, syncTimer, allowTimer = nil, nil, nil, nil, nil
	local function allow()
		allowTimer = nil
		hereFromTheStart = false
	end
	local function stop()
		stopTimer = nil
		hereFromTheStart = true
	end
	local function OnScoreRequestTimer()
		scoreTimer = nil
		RequestBattlefieldScoreData()
	end
	local function AVSyncRequest()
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
				SendAddonMessage("Capping", "tr", "INSTANCE_CHAT")
				return
			end
		end

		hereFromTheStart = true
		hasData = true
	end

	local function SendAVTimers()
		timer = nil
		if IsInGroup(2) then -- We've not just ragequit
			local str = ""
			for bar in next, cap.bars do
				local poiId = bar:Get("capping:poiid")
				if poiId then
					local timeLeft = bar:GetRemainingTime()
					local remaining = math.floor(timeLeft)
					str = string.format("%s%d-%d~", str, poiId, remaining)
				end
			end

			if str ~= "" and string.len(str) < 250 then
				SendAddonMessage("Capping", str, "INSTANCE_CHAT")
			end
		end
	end

	local function Unwrap(self, ...)
		local inProgressDataTbl = {}
		for i = 1, select("#", ...) do
			local arg = select(i, ...)
			local id, remaining = strsplit("-", arg)
			if id and remaining then
				local poiID, barTime = tonumber(id), tonumber(remaining)
				if poiID and barTime and poiID > 0 and barTime > 5 and barTime < avCapTime + 3 and not (poiID <= 0 or barTime <= 5) then
					inProgressDataTbl[poiID] = barTime
				end
			end
		end

		if next(inProgressDataTbl) then
			self:RestoreFlagCaptures(inProgressDataTbl, avCapTime)
		end
	end

	local me = UnitName("player")
	local Ambiguate = Ambiguate
	function mod:CHAT_MSG_ADDON(prefix, msg, channel, sender)
		if prefix == "Capping" and channel == "INSTANCE_CHAT" then
			sender = Ambiguate(sender, "none")
			if msg == "tr" and sender ~= me then -- timer request
				if hasData then -- Joined a late game, don't send data
					self:CancelTimer(timer)
					timer = self:Timer(1, SendAVTimers)
				elseif stopTimer then
					self:CancelTimer(stopTimer)
					stopTimer = self:Timer(3, stop)
				end
			elseif not hereFromTheStart and sender ~= me and msg:find("~", nil, true) then
				hereFromTheStart = true
				hasData = true
				stopTimer = self:CancelTimer(stopTimer)
				Unwrap(self, strsplit("~", msg))
			end
		end
	end

	function StartClassicSync(self)
		hereFromTheStart, hasData = true, false
		self:RegisterEvent("CHAT_MSG_ADDON")
		RequestBattlefieldScoreData()
		scoreTimer = self:Timer(1, OnScoreRequestTimer)
		syncTimer = self:Timer(2, AVSyncRequest)
	end

	function StopClassicSync(self)
		timer = self:CancelTimer(timer)
		stopTimer = self:CancelTimer(stopTimer)
		scoreTimer = self:CancelTimer(scoreTimer)
		syncTimer = self:CancelTimer(syncTimer)
		allowTimer = self:CancelTimer(allowTimer)
		self:UnregisterEvent("CHAT_MSG_ADDON")
	end
end

do
	local avConflictPOIs = {
		-- Alterac Valley (map 30) - Alliance Bunkers
		[1353] = {"colorAlliance", "Dun Baldar North Bunker"},
		[1354] = {"colorHorde", "Dun Baldar North Bunker"},
		[1356] = {"colorAlliance", "Dun Baldar South Bunker"},
		[1357] = {"colorHorde", "Dun Baldar South Bunker"},
		[1381] = {"colorAlliance", "Icewing Bunker"},
		[1382] = {"colorHorde", "Icewing Bunker"},
		[1390] = {"colorAlliance", "Stonehearth Bunker"},
		[1391] = {"colorHorde", "Stonehearth Bunker"},

		-- Alterac Valley (map 30) - Horde Towers
		[1378] = {"colorHorde", "Iceblood Tower"},
		[1379] = {"colorAlliance", "Iceblood Tower"},
		[1406] = {"colorHorde", "Tower Point"},
		[1407] = {"colorAlliance", "Tower Point"},
		[1529] = {"colorHorde", "West Frostwolf Tower"},
		[1530] = {"colorAlliance", "West Frostwolf Tower"},
		[1363] = {"colorAlliance", "East Frostwolf Tower"},
		[1364] = {"colorHorde", "East Frostwolf Tower"},

		-- Alterac Valley (map 30) - Graveyards
		[1396] = {"colorAlliance", "Stormpike Aid Station"},
		[1397] = {"colorHorde", "Stormpike Aid Station"},
		[1399] = {"colorAlliance", "Stormpike Graveyard"},
		[1400] = {"colorHorde", "Stormpike Graveyard"},
		[1393] = {"colorAlliance", "Stonehearth Graveyard"},
		[1394] = {"colorHorde", "Stonehearth Graveyard"},
		[1387] = {"colorHorde", "Snowfall Graveyard"},
		[1388] = {"colorAlliance", "Snowfall Graveyard"},
		[1375] = {"colorAlliance", "Iceblood Graveyard"},
		[1376] = {"colorHorde", "Iceblood Graveyard"},
		[1369] = {"colorAlliance", "Frostwolf Graveyard"},
		[1370] = {"colorHorde", "Frostwolf Graveyard"},
		[1372] = {"colorHorde", "Frostwolf Relief Hut"},
		[1373] = {"colorAlliance", "Frostwolf Relief Hut"},
	}
	local StartBossBuffTracker, StopBossBuffTracker
	if isForever then
		local GetActiveMatchState = C_PvP.GetActiveMatchState
		local GetActiveMatchDuration = C_PvP.GetActiveMatchDuration
		local GetAreaPOIForMap = C_AreaPoiInfo.GetAreaPOIForMap
		local GetBestMapForUnit = C_Map.GetBestMapForUnit
		local GetSpellTexture = C_Spell.GetSpellTexture
		local UnitFactionGroup = UnitFactionGroup
		local format = string.format

		local allianceDestroyedBunkers = {
			[1352] = true, -- Dun Baldar North Bunker (Destroyed)
			[1355] = true, -- Dun Baldar South Bunker (Destroyed)
			[1380] = true, -- Icewing Bunker (Destroyed)
			[1389] = true, -- Stonehearth Bunker (Destroyed)
		}
		local hordeDestroyedTowers = {
			[1362] = true, -- East Frostwolf Tower (Destroyed)
			[1377] = true, -- Iceblood Tower (Destroyed)
			[1405] = true, -- Tower Point (Destroyed)
			[1528] = true, -- West Frostwolf Tower (Destroyed)
		}

		local isNpcBuffsTranslated = L.npcBuffs ~= "NPC Buffs x%d"
		local enemyDestroyedPOIs = nil
		local buffColor = nil
		local buffIcon = nil
		local buffStarted = false
		local currentStacks = nil

		local function GetRemainingStacks()
			local curMapID = GetBestMapForUnit("player")
			if not curMapID then return nil end
			local destroyed = 0
			local pois = GetAreaPOIForMap(curMapID)
			for i = 1, #pois do
				if enemyDestroyedPOIs[pois[i]] then
					destroyed = destroyed + 1
				end
			end
			return destroyed < 4 and (4 - destroyed) or 0
		end

		local function AREA_POIS_UPDATED()
			local bar = mod:GetBarByData("capping:avbuff", true)
			if not bar then
				buffMod:UnregisterEvent("AREA_POIS_UPDATED")
				return
			end
			local stacks = GetRemainingStacks()
			if not stacks then return end
			if stacks == 0 then
				currentStacks = 0
				mod:StopBarByData("capping:avbuff", true)
				buffMod:UnregisterEvent("AREA_POIS_UPDATED")
			elseif stacks ~= currentStacks then
				currentStacks = stacks
				local label = format(L.npcBuffs, stacks)
				bar:SetLabel(label)
				if isNpcBuffsTranslated then
					local englishLabel = format("NPC Buffs x%d", stacks)
					bar:Set("capping:englishname", englishLabel)
				end
			end
		end

		local function PVP_MATCH_STATE_CHANGED()
			local state = GetActiveMatchState()
			if state == 3 then -- Enum.PvPMatchState.Engaged
				if not buffStarted then
					buffStarted = true
					local remaining = 1200 - GetActiveMatchDuration()
					local stacks = GetRemainingStacks() or 4
					currentStacks = stacks
					if remaining > 0 and stacks > 0 then
						local label = format(L.npcBuffs, stacks)
						local bar = mod:StartBar(label, remaining, buffIcon, buffColor, nil, 1200)
						bar:Set("capping:avbuff", true)
						if isNpcBuffsTranslated then
							local englishLabel = format("NPC Buffs x%d", stacks)
							bar:Set("capping:englishname", englishLabel)
						end
						buffMod:RegisterEvent("AREA_POIS_UPDATED", AREA_POIS_UPDATED)
					end
				end
			elseif state == 0 or state >= 4 then -- 0 = Inactive, 4 = PostRound, 5 = Complete
				mod:StopBarByData("capping:avbuff", true)
				buffMod:UnregisterEvent("AREA_POIS_UPDATED")
			end
		end

		function StartBossBuffTracker()
			buffStarted = false
			currentStacks = nil
			if UnitFactionGroup("player") == "Horde" then
				enemyDestroyedPOIs = allianceDestroyedBunkers
				buffColor = "colorAlliance"
				buffIcon = GetSpellTexture(1334174) -- Might of the Alliance
			else
				enemyDestroyedPOIs = hordeDestroyedTowers
				buffColor = "colorHorde"
				buffIcon = GetSpellTexture(1334175) -- Might of the Horde
			end
			buffMod:RegisterEvent("PVP_MATCH_STATE_CHANGED", PVP_MATCH_STATE_CHANGED)
			PVP_MATCH_STATE_CHANGED()
		end

		function StopBossBuffTracker()
			buffMod:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
			buffMod:UnregisterEvent("AREA_POIS_UPDATED")
			enemyDestroyedPOIs = nil
			buffColor = nil
			buffIcon = nil
			buffStarted = false
			currentStacks = nil
		end
	end

	local korrakConfig = isRetail and {
		conflictPOIs = {
			-- Alliance Bunkers (map 2197)
			[6423] = {"colorAlliance", "Dun Baldar North Bunker"},
			[6424] = {"colorHorde", "Dun Baldar North Bunker"},
			[6426] = {"colorAlliance", "Dun Baldar South Bunker"},
			[6427] = {"colorHorde", "Dun Baldar South Bunker"},
			[6446] = {"colorAlliance", "Icewing Bunker"},
			[6447] = {"colorHorde", "Icewing Bunker"},
			[6454] = {"colorAlliance", "Stonehearth Bunker"},
			[6455] = {"colorHorde", "Stonehearth Bunker"},
			-- Horde Towers (map 2197)
			[6443] = {"colorHorde", "Iceblood Tower"},
			[6444] = {"colorAlliance", "Iceblood Tower"},
			[6466] = {"colorHorde", "Tower Point"},
			[6467] = {"colorAlliance", "Tower Point"},
			[6470] = {"colorHorde", "West Frostwolf Tower"},
			[6471] = {"colorAlliance", "West Frostwolf Tower"},
			[6431] = {"colorAlliance", "East Frostwolf Tower"},
			[6432] = {"colorHorde", "East Frostwolf Tower"},
			-- Graveyards (map 2197)
			[6460] = {"colorAlliance", "Stormpike Aid Station"},
			[6461] = {"colorHorde", "Stormpike Aid Station"},
			[6463] = {"colorAlliance", "Stormpike Graveyard"},
			[6464] = {"colorHorde", "Stormpike Graveyard"},
			[6457] = {"colorAlliance", "Stonehearth Graveyard"},
			[6458] = {"colorHorde", "Stonehearth Graveyard"},
			[6451] = {"colorHorde", "Snowfall Graveyard"},
			[6452] = {"colorAlliance", "Snowfall Graveyard"},
			[6440] = {"colorAlliance", "Iceblood Graveyard"},
			[6441] = {"colorHorde", "Iceblood Graveyard"},
			[6434] = {"colorAlliance", "Frostwolf Graveyard"},
			[6435] = {"colorHorde", "Frostwolf Graveyard"},
			[6437] = {"colorHorde", "Frostwolf Relief Hut"},
			[6438] = {"colorAlliance", "Frostwolf Relief Hut"},
		},
		statusPOIs = {
			[6402] = "colorAlliance", -- Irondeep Mine
			[6448] = "colorHorde", -- Irondeep Mine
			[6428] = "colorAlliance", -- Coldtooth Mine
			[6405] = "colorHorde", -- Coldtooth Mine
		},
		brawl = {
			baseCaptureTimeSeconds = avCapTime,
		},
	} or nil
	local avConfig = {
		conflictPOIs = avConflictPOIs,
		statusPOIs = {
			[1099] = "colorAlliance", -- Irondeep Mine
			[1383] = "colorHorde", -- Irondeep Mine
			[1358] = "colorAlliance", -- Coldtooth Mine
			[1102] = "colorHorde", -- Coldtooth Mine
		},
		normal = {
			baseCaptureTimeSeconds = avCapTime, -- 301 on Forever, 303 on Vanilla, 245 on TBC-Mists, 241 on Retail
		},
	}

	function mod:EnterZone(id)
		if id == 2197 then
			self:StartZone(korrakConfig) -- Korrak's Revenge (WoW 15th)
		else
			self:StartZone(avConfig)
			if not isRetail then
				self:StartGraveyardTimer()
			end
			if isForever then
				StartBossBuffTracker()
			end
		end
		if isClassic then
			self:SetupHealthCheck("11946", L.hordeBoss, "Horde Boss", isTBC and 134170 or 236452, "colorAlliance") -- Inv_misc_head_orc_01 or Achievement_Character_Orc_Male
			self:SetupHealthCheck("11948", L.allianceBoss, "Alliance Boss", 236444, "colorHorde") -- Interface/Icons/Achievement_Character_Dwarf_Male
			self:SetupHealthCheck("11947", L.galvangar, "Galvangar", isTBC and 134170 or 236452, "colorAlliance") -- Inv_misc_head_orc_01 or Achievement_Character_Orc_Male
			self:SetupHealthCheck("11949", L.balinda, "Balinda", isTBC and 134167 or 236447, "colorHorde") -- inv_misc_head_human_02 or Achievement_Character_Human_Female
			self:SetupHealthCheck("13419", L.ivus, "Ivus", 132129, "colorAlliance") -- Interface/Icons/ability_druid_forceofnature
			self:SetupHealthCheck("13256", L.lokholar, "Lokholar", 135861, "colorHorde") -- Interface/Icons/spell_frost_summonwaterelemental
			StartClassicSync(self)
		end
		self:RegisterEvent("GOSSIP_SHOW")
		self:RegisterEvent("QUEST_PROGRESS")
		self:RegisterEvent("QUEST_COMPLETE")
	end

	function mod:ExitZone()
		if not isRetail then
			self:StopGraveyardTimer()
		end
		if isForever then
			StopBossBuffTracker()
		elseif isClassic then
			StopClassicSync(self)
			self:StopHealthCheck()
		end
		self:UnregisterEvent("GOSSIP_SHOW")
		self:UnregisterEvent("QUEST_PROGRESS")
		self:UnregisterEvent("QUEST_COMPLETE")
		self:StopZone()
	end
end

mod:RegisterZone(30)
if isRetail then
	mod:RegisterZone(2197) -- Korrak's Revenge (WoW 15th)
end
