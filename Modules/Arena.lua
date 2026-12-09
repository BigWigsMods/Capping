
local mod, L, isRetail
do
	local _, core = ...
	mod, L = core:NewMod()
	isRetail = core.isRetail
end

do
	local GetSpellName = C_Spell.GetSpellName
	local GetSpellTexture = C_Spell.GetSpellTexture
	if isRetail then
		local GetIconAndTextWidgetVisualizationInfo = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo
		local GetActiveMatchState = C_PvP.GetActiveMatchState
		local tonumber, strmatch = tonumber, string.match
		local roundActive = false
		local enteredMidRound = false

		function mod:UPDATE_UI_WIDGET(widgetInfo)
			if widgetInfo.widgetSetID == 1 and widgetInfo.widgetType == 0 and GetActiveMatchState() == 3 then
				local widgetID = widgetInfo.widgetID
				local widgetData = GetIconAndTextWidgetVisualizationInfo(widgetID)
				if widgetData and widgetData.text and widgetData.state == 1 and widgetData.hasTimer then
					local minutes, seconds = strmatch(widgetData.text, "(%d+)[^%d]+(%d+)")
					minutes = tonumber(minutes)
					seconds = tonumber(seconds)
					if minutes and seconds then
						local remaining = seconds + (minutes*60) + 1
						if remaining > 4 then
							roundActive = true
							self:UnregisterEvent("UPDATE_UI_WIDGET")
							if not enteredMidRound then
								local spell = GetSpellName(34709)
								local icon = GetSpellTexture(34709)
								local shadowSightBar = self:StartBar(spell, 93, icon, "colorOther")
								shadowSightBar:Set("capping:englishname", "Shadow Sight")
							end
							local timeBar = self:StartBar(L.timeRemaining, remaining, 136106, "colorOther") -- 136106 = Interface/Icons/Spell_nature_timestop
							timeBar:Set("capping:englishname", "Time Remaining")
						end
					end
				end
			end
		end

		function mod:PVP_MATCH_STATE_CHANGED()
			local state = GetActiveMatchState()
			if state ~= 3 then -- Not Enum.PvPMatchState.Engaged
				roundActive = false
				enteredMidRound = false
				self:UnregisterEvent("UPDATE_UI_WIDGET")
				local spell = GetSpellName(34709)
				self:StopBar(spell)
				self:StopBar(L.timeRemaining)
			elseif not roundActive then -- Enum.PvPMatchState.Engaged
				self:RegisterEvent("UPDATE_UI_WIDGET")
			end
		end

		function mod:EnterZone()
			roundActive = false
			enteredMidRound = GetActiveMatchState() == 3 -- Enum.PvPMatchState.Engaged
			if enteredMidRound then
				self:RegisterEvent("UPDATE_UI_WIDGET")
			end
			self:RegisterEvent("PVP_MATCH_STATE_CHANGED")
		end

		function mod:ExitZone()
			roundActive = false
			enteredMidRound = false
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:UnregisterEvent("PVP_MATCH_STATE_CHANGED")
		end
	else
		function mod:CHAT_MSG_BG_SYSTEM_NEUTRAL(msg)
			if msg == L.arenaStartTrigger then
				self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
				local spell = GetSpellName(34709)
				local icon = GetSpellTexture(34709)
				local shadowSightBar = self:StartBar(spell, 95, icon, "colorOther")
				shadowSightBar:Set("capping:englishname", "Shadow Sight")
			end
		end

		function mod:EnterZone()
			self:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
		end

		function mod:ExitZone()
			self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
		end
	end
end

mod:RegisterZone("arena")
