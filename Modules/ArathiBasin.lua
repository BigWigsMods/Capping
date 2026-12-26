
local mod, L, isForever, isClassic, isVanilla, isTBC
do
	local _, core = ...
	mod, L = core:NewMod()
	isForever = core.isForever
	isClassic = core.isClassic
	isVanilla = core.isVanilla
	isTBC = core.isTBC
end

do
	local poiEnglishNames = {
		-- Arathi Basin (map 2107)
		[6076] = "Gold Mine",
		[6077] = "Farm",
		[6078] = "Lumber Mill",
		[6079] = "Blacksmith",
		[6080] = "Stables",

		-- Arathi Basin Classic (map 529)
		[1612] = "Stables", -- Alliance conflict (Classic / WoW Forever) / dynamic (Retail)
		[1613] = "Stables", -- Horde conflict (Classic / WoW Forever)
		[1617] = "Blacksmith", -- Alliance conflict (Classic / WoW Forever)
		[1618] = "Blacksmith", -- Horde conflict (Classic / WoW Forever) / dynamic (Retail)
		[1622] = "Lumber Mill", -- Alliance conflict (Classic / WoW Forever)
		[1623] = "Lumber Mill", -- Horde conflict (Classic / WoW Forever) / dynamic (Retail)
		[1627] = "Gold Mine", -- Alliance conflict (Classic / WoW Forever)
		[1628] = "Gold Mine", -- Horde conflict (Classic / WoW Forever) / dynamic (Retail)
		[1632] = "Farm", -- Alliance conflict (Classic / WoW Forever) / dynamic (Retail)
		[1633] = "Farm", -- Horde conflict (Classic / WoW Forever)

		-- Arathi Basin Snowy PvP Brawl (map 1681)
		[5204] = "Blacksmith",
		[5205] = "Farm",
		[5206] = "Stables",
		[5207] = "Gold Mine",
		[5208] = "Lumber Mill",

		-- Arathi Basin Brawl Vs AI (map 2177)
		[5199] = "Lumber Mill",
		[5200] = "Stables",
		[5201] = "Gold Mine",
		[5202] = "Farm",
		[5203] = "Blacksmith",
	}
	-- Minimap POI textureIndex values (Interface/Minimap/POIIcons.blp) for contested bases.
	local conflictIcons = {
		-- Gold Mine
		[17] = "colorAlliance",
		[19] = "colorHorde",
		-- Lumber Mill
		[22] = "colorAlliance",
		[24] = "colorHorde",
		-- Blacksmith
		[27] = "colorAlliance",
		[29] = "colorHorde",
		-- Farm
		[32] = "colorAlliance",
		[34] = "colorHorde",
		-- Stables
		[37] = "colorAlliance",
		[39] = "colorHorde",
	}
	-- Classic & WoW Forever use independent per-faction tick intervals that vary by base count (12s/9s/6s/3s/1s)
	-- rather than Retail's shared fixed 2s tick, so we run a custom per-base score estimator.
	if isForever or isClassic then
		local pointsPerBasePerSecond = { -- Points per second (tick interval varies per base count)
			10/12, -- 1 base: +10 every 12s
			10/9, -- 2 bases: +10 every 9s
			10/6, -- 3 bases: +10 every 6s
			10/3, -- 4 bases: +10 every 3s
			30, -- 5 bases: +30 every 1s
		}
		local zoneConfig
		if isForever then
			zoneConfig = {
				-- WoW Forever (map 529) (max score 2000): independent per-team ticks like vanilla
				baseCaptureTimeSeconds = 60,
				conflictIcons = conflictIcons,
				englishNames = poiEnglishNames,
				totalNumberOfBases = 5,
				pointsPerBasePerSecond = pointsPerBasePerSecond,
				baseAssaultFlagCastTimeSeconds = 10,
			}
		else
			zoneConfig = {
				-- Classic (map 529)
				baseCaptureTimeSeconds = isVanilla and 63 or isTBC and 60 or 65, -- 63s in Vanilla, 60s in TBC, 65s in Wrath/Cata/Mists
				conflictIcons = conflictIcons,
				englishNames = poiEnglishNames,
				allianceWidgetID = 1893,
				hordeWidgetID = 1894,
				totalNumberOfBases = 5,
				pointsPerBasePerSecond = pointsPerBasePerSecond,
				baseAssaultFlagCastTimeSeconds = 10,
			}
		end

		local format = string.format
		local GetTime = GetTime
		local abs, floor, max, min = math.abs, math.floor, math.max, math.min
		local prevScoreAlliance, prevScoreHorde = 0, 0
		local prevBasesAlliance, prevBasesHorde = 0, 0
		local lastTickTimeAlliance, lastTickTimeHorde = 0, 0
		local prevFinalScoreAlliance, prevFinalScoreHorde = 0, 0
		local poiUpdateTimer = nil
		local widgetUpdateTimer = nil
		local trackedWidgets = isForever and { [7467] = true, [1645] = true } or { [zoneConfig.allianceWidgetID] = true, [zoneConfig.hordeWidgetID] = true }

		local GetScoreAndBases
		if isForever then
			local GetDoubleStatusBarWidgetVisualizationInfo = C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo
			local GetDoubleStateIconRowVisualizationInfo = C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
			local function CountCapturedBases(icons)
				local count = 0
				for i = 1, #icons do
					if icons[i].iconState == 2 then -- iconState: 0 = hidden, 1 = contested, 2 = captured
						count = count + 1
					end
				end
				return count
			end

			function GetScoreAndBases()
				-- 7467: DoubleStatusBar (Alliance/Horde scores), 1645: DoubleStateIconRow (base counter)
				local scoreWidgetInfo = GetDoubleStatusBarWidgetVisualizationInfo(7467)
				local basesWidgetInfo = GetDoubleStateIconRowVisualizationInfo(1645)
				if not scoreWidgetInfo or not scoreWidgetInfo.leftBarMax or scoreWidgetInfo.leftBarMax == 0 or not basesWidgetInfo or basesWidgetInfo.shownState ~= 1 or not basesWidgetInfo.leftIcons or not basesWidgetInfo.rightIcons then
					return nil
				end
				local basesAlliance = CountCapturedBases(basesWidgetInfo.leftIcons)
				local basesHorde = CountCapturedBases(basesWidgetInfo.rightIcons)
				return scoreWidgetInfo.leftBarValue, scoreWidgetInfo.rightBarValue, scoreWidgetInfo.leftBarMax, basesAlliance, basesHorde
			end
		else
			local GetIconAndTextWidgetVisualizationInfo = C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo
			local strmatch, tonumber = string.match, tonumber
			local allianceWidgetID = zoneConfig.allianceWidgetID
			local hordeWidgetID = zoneConfig.hordeWidgetID
			local function ParseClassicABWidget(text)
				local basesStr, scoreStr, maxStr = strmatch(text, "(%d+)[^%d]+(%d+)[^%d]+(%d+)") -- e.g. "Bases: 2  Resources: 500/2000"
				if scoreStr then
					return tonumber(scoreStr), tonumber(maxStr), tonumber(basesStr)
				end
				return nil, nil, nil
			end

			-- Classic (Vanilla/TBC/Wrath/Cata/Mists) uses separate IconAndText widgets on map 529.
			function GetScoreAndBases()
				local allianceTbl = GetIconAndTextWidgetVisualizationInfo(allianceWidgetID)
				local hordeTbl = GetIconAndTextWidgetVisualizationInfo(hordeWidgetID)
				if allianceTbl and allianceTbl.text and hordeTbl and hordeTbl.text then
					local scoreAlliance, maxScoreAlliance, basesAlliance = ParseClassicABWidget(allianceTbl.text)
					local scoreHorde, _, basesHorde = ParseClassicABWidget(hordeTbl.text)
					if scoreAlliance and scoreHorde and basesAlliance and basesHorde and maxScoreAlliance and maxScoreAlliance > 0 then
						return scoreAlliance, scoreHorde, maxScoreAlliance, basesAlliance, basesHorde
					end
				end
				return nil
			end
		end

		local function PredictTimeToWin(currentScore, maxScore, currentBases, elapsed, pendingBaseTimes)
			local totalBases = #pointsPerBasePerSecond
			local currentRate = pointsPerBasePerSecond[currentBases] or 0
			local remaining = max(0, maxScore - (currentScore + elapsed * currentRate))
			if remaining <= 0 then
				return 0
			end
			local prevTime = 0
			for i = 1, #pendingBaseTimes do
				local pendingBaseTime = pendingBaseTimes[i]
				local activeBases = min(totalBases, currentBases + i - 1)
				local activeRate = pointsPerBasePerSecond[activeBases] or 0
				local pointsGained = activeRate * (pendingBaseTime - prevTime)
				if pointsGained >= remaining then
					return prevTime + remaining / activeRate
				end
				remaining = remaining - pointsGained
				prevTime = pendingBaseTime
			end
			local finalBases = min(totalBases, currentBases + #pendingBaseTimes)
			local postRate = pointsPerBasePerSecond[finalBases] or 0
			return postRate > 0 and (prevTime + remaining / postRate) or 10000
		end

		local function PredictScoreAtTime(currentScore, maxScore, currentBases, elapsed, pendingBaseTimes, targetTime)
			local totalBases = #pointsPerBasePerSecond
			local currentRate = pointsPerBasePerSecond[currentBases] or 0
			local projectedScore = currentScore + elapsed * currentRate
			local prevTime = 0
			for i = 1, #pendingBaseTimes do
				local pendingBaseTime = pendingBaseTimes[i]
				local activeBases = min(totalBases, currentBases + i - 1)
				local activeRate = pointsPerBasePerSecond[activeBases] or 0
				if pendingBaseTime >= targetTime then
					projectedScore = projectedScore + activeRate * (targetTime - prevTime)
					return min(maxScore, projectedScore)
				end
				projectedScore = projectedScore + activeRate * (pendingBaseTime - prevTime)
				prevTime = pendingBaseTime
			end
			local postRate = pointsPerBasePerSecond[min(totalBases, currentBases + #pendingBaseTimes)] or 0
			projectedScore = projectedScore + postRate * (targetTime - prevTime)
			return min(maxScore, projectedScore)
		end

		-- Per-base score predictor for Classic/Forever AB
		local function UpdateScorePrediction(forceUpdate)
			local scoreAlliance, scoreHorde, maxScore, basesAlliance, basesHorde = GetScoreAndBases()
			if scoreAlliance then
				local currentTime = GetTime()
				if scoreAlliance >= maxScore or scoreHorde >= maxScore then -- Match ended: clear final-score and win-condition bars
					mod:StopFinalScoreBar()
					mod:UpdateWinCondition(nil)
					prevFinalScoreAlliance, prevFinalScoreHorde = 0, 0
					return
				end

				local basesChangedAlliance = basesAlliance ~= prevBasesAlliance
				local basesChangedHorde = basesHorde ~= prevBasesHorde
				local basesChanged = basesChangedAlliance or basesChangedHorde

				-- Track per-faction tick timestamps. Reset timer if base count changed without a score tick
				local tickedAlliance, tickedHorde = false, false
				if basesAlliance == 0 then
					prevScoreAlliance, lastTickTimeAlliance = scoreAlliance, 0
				elseif scoreAlliance ~= prevScoreAlliance then
					prevScoreAlliance, lastTickTimeAlliance, tickedAlliance = scoreAlliance, currentTime, true
				elseif basesChangedAlliance then
					lastTickTimeAlliance = currentTime
				end
				if basesHorde == 0 then
					prevScoreHorde, lastTickTimeHorde = scoreHorde, 0
				elseif scoreHorde ~= prevScoreHorde then
					prevScoreHorde, lastTickTimeHorde, tickedHorde = scoreHorde, currentTime, true
				elseif basesChangedHorde then
					lastTickTimeHorde = currentTime
				end
				if not tickedAlliance and not tickedHorde and not basesChanged and not forceUpdate then return end

				prevBasesAlliance, prevBasesHorde = basesAlliance, basesHorde

				local currentRateAlliance, currentRateHorde = pointsPerBasePerSecond[basesAlliance] or 0, pointsPerBasePerSecond[basesHorde] or 0
				local elapsedAlliance = lastTickTimeAlliance > 0 and (currentTime - lastTickTimeAlliance) or 0
				local elapsedHorde = lastTickTimeHorde > 0 and (currentTime - lastTickTimeHorde) or 0
				local alliancePendingBaseTimes = mod:GetPendingBaseTimes("Alliance")
				local hordePendingBaseTimes = mod:GetPendingBaseTimes("Horde")

				local timeRemainingAlliance = PredictTimeToWin(scoreAlliance, maxScore, basesAlliance, elapsedAlliance, alliancePendingBaseTimes)
				local timeRemainingHorde = PredictTimeToWin(scoreHorde, maxScore, basesHorde, elapsedHorde, hordePendingBaseTimes)

				if timeRemainingAlliance >= 10000 and timeRemainingHorde >= 10000 then
					mod:StopFinalScoreBar()
					mod:UpdateWinCondition(nil)
					prevFinalScoreAlliance, prevFinalScoreHorde = 0, 0
					return
				end

				local matchEndTime = min(timeRemainingAlliance, timeRemainingHorde)
				local projectedScoreAlliance = PredictScoreAtTime(scoreAlliance, maxScore, basesAlliance, elapsedAlliance, alliancePendingBaseTimes, matchEndTime)
				local projectedScoreHorde = PredictScoreAtTime(scoreHorde, maxScore, basesHorde, elapsedHorde, hordePendingBaseTimes, matchEndTime)

				local existingBar = mod:GetBarByData("capping:finalscore", true)
				local existingLabel = existingBar and existingBar:GetLabel() or ""
				local updateBar = basesChanged or forceUpdate
				local winningFaction
				if abs(timeRemainingAlliance - timeRemainingHorde) >= 0.05 then
					winningFaction = timeRemainingHorde < timeRemainingAlliance and "Horde" or "Alliance"
				end
				if timeRemainingHorde < timeRemainingAlliance then -- Horde is winning
					local finalScoreAlliance = min(10 * floor((projectedScoreAlliance + 5) * 0.1), maxScore - 10)
					local finalScoreText = format(L.finalScore, finalScoreAlliance, maxScore)
					if updateBar or existingLabel == "" or (finalScoreText ~= existingLabel and finalScoreAlliance ~= (prevFinalScoreAlliance + 10)) then
						mod:StartFinalScoreBar(finalScoreText, timeRemainingHorde, "Horde")
						prevFinalScoreAlliance, prevFinalScoreHorde = finalScoreAlliance, maxScore
					end
				elseif timeRemainingAlliance < timeRemainingHorde then -- Alliance is winning
					local finalScoreHorde = min(10 * floor((projectedScoreHorde + 5) * 0.1), maxScore - 10)
					local finalScoreText = format(L.finalScore, maxScore, finalScoreHorde)
					if updateBar or existingLabel == "" or (finalScoreText ~= existingLabel and finalScoreHorde ~= (prevFinalScoreHorde + 10)) then
						mod:StartFinalScoreBar(finalScoreText, timeRemainingAlliance, "Alliance")
						prevFinalScoreAlliance, prevFinalScoreHorde = maxScore, finalScoreHorde
					end
				else -- Draw
					local finalScoreText = format(L.finalScore, maxScore, maxScore)
					if updateBar or finalScoreText ~= existingLabel then
						mod:StartFinalScoreBar(finalScoreText, timeRemainingAlliance)
						prevFinalScoreAlliance, prevFinalScoreHorde = maxScore, maxScore
					end
				end
				-- Keep remaining > 0 until maxScore is actually reached, so elapsed tick time doesn't hide the win-condition bar early (e.g. 1990/2000)
				local actualRemainingAlliance = max(0.01, maxScore - scoreAlliance - elapsedAlliance * currentRateAlliance)
				local actualRemainingHorde = max(0.01, maxScore - scoreHorde - elapsedHorde * currentRateHorde)
				mod:UpdateWinCondition({
					maxScore = maxScore,
					winningFaction = winningFaction,
					scoreRemainingAlliance = actualRemainingAlliance,
					scoreRemainingHorde = actualRemainingHorde,
					basesAlliance = basesAlliance,
					basesHorde = basesHorde,
					finalScoreAlliance = prevFinalScoreAlliance,
					finalScoreHorde = prevFinalScoreHorde,
					finalDuration = matchEndTime,
					forceRestart = updateBar,
				})
			end
		end

		local function OnPOIUpdateTimer()
			poiUpdateTimer = nil
			widgetUpdateTimer = mod:CancelTimer(widgetUpdateTimer)
			UpdateScorePrediction(true)
		end

		local function OnPOIChange()
			mod:CancelTimer(poiUpdateTimer)
			poiUpdateTimer = mod:Timer(0.5, OnPOIUpdateTimer)
		end
		zoneConfig.onPOIChange = OnPOIChange

		local function OnWidgetUpdateTimer()
			widgetUpdateTimer = nil
			UpdateScorePrediction()
		end

		-- Classic: Wait until the next frame to read the widgets, since both teams' base counts reset to 0 and count back up on every base change.
		-- Forever: Wait until the next frame to read the widgets, since 5-base ticks and simultaneous team ticks fire multiple score updates in the same frame.
		local function UPDATE_UI_WIDGET(widgetInfo)
			if not widgetUpdateTimer and widgetInfo and trackedWidgets[widgetInfo.widgetID] then
				widgetUpdateTimer = mod:Timer(0, OnWidgetUpdateTimer)
			end
		end

		function mod:EnterZone()
			prevScoreAlliance, prevScoreHorde = 0, 0
			prevBasesAlliance, prevBasesHorde = 0, 0
			lastTickTimeAlliance, lastTickTimeHorde = 0, 0
			prevFinalScoreAlliance, prevFinalScoreHorde = 0, 0
			self:StartWinCondition(zoneConfig)
			self:StartFlagCaptures(zoneConfig)
			self:StartGraveyardTimer()
			self:RegisterEvent("UPDATE_UI_WIDGET", UPDATE_UI_WIDGET)
		end

		function mod:ExitZone()
			poiUpdateTimer = self:CancelTimer(poiUpdateTimer)
			widgetUpdateTimer = self:CancelTimer(widgetUpdateTimer)
			self:StopFinalScoreBar()
			self:StopWinCondition()
			self:UnregisterEvent("UPDATE_UI_WIDGET")
			self:StopFlagCaptures()
			self:StopGraveyardTimer()
		end

		mod:RegisterZone(529) -- Arathi Basin Classic
	else -- Retail
		-- Captured (non-contested) POI textureIndex values used by Core's Blitz 50s base-reset timer.
		local blitzResetIcons = {
			-- Gold Mine
			[18] = "colorAlliance",
			[20] = "colorHorde",
			-- Lumber Mill
			[23] = "colorAlliance",
			[25] = "colorHorde",
			-- Blacksmith
			[28] = "colorAlliance",
			[30] = "colorHorde",
			-- Farm
			[33] = "colorAlliance",
			[35] = "colorHorde",
			-- Stables
			[38] = "colorAlliance",
			[40] = "colorHorde",
		}
		local blitzResetWidgets = {
			[6076] = { colorAlliance = 5299, colorHorde = 5302 }, -- Gold Mine
			[6077] = { colorAlliance = 5296, colorHorde = 5303 }, -- Farm
			[6078] = { colorAlliance = 5298, colorHorde = 5301 }, -- Lumber Mill
			[6079] = { colorAlliance = 5297, colorHorde = 5304 }, -- Blacksmith
			[6080] = { colorAlliance = 5295, colorHorde = 5300 }, -- Stables
		}
		local retailConfig = {
			-- Retail/Training Grounds (map 2107)
			conflictIcons = conflictIcons,
			englishNames = poiEnglishNames,
			widgetID = 1671,
			basesWidgetID = 1645,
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
				-- Rated Solo (Blitz) (map 2107): bases score for 45s and reset to neutral 50s after capture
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
		local snowyConfig = {
			-- Arathi Basin Snowy PvP Brawl (map 1681)
			conflictIcons = conflictIcons,
			englishNames = poiEnglishNames,
			widgetID = 1671,
			basesWidgetID = 1645,
			totalNumberOfBases = 5,
			brawl = retailConfig.normal,
		}
		-- Various retail Arathi Basin brawls
		local brawlConfig = {
			conflictIcons = conflictIcons,
			englishNames = poiEnglishNames,
			widgetID = 1671,
			totalNumberOfBases = 5,
			brawl = {
				baseCaptureTimeSeconds = 60,
			},
		}

		function mod:EnterZone(id)
			-- XXX Validate tick rates/interval for 529 (Classic Brawl) and 2177 (Comp Stomp) when available
			self:StartZone(id == 2107 and retailConfig or id == 1681 and snowyConfig or brawlConfig)
		end

		function mod:ExitZone()
			self:StopZone()
		end

		mod:RegisterZone(2107) -- Arathi Basin
		mod:RegisterZone(529) -- Arathi Basin Classic
		mod:RegisterZone(1681) -- Arathi Basin Snowy PvP Brawl
		mod:RegisterZone(2177) -- Arathi Basin Brawl Vs AI
	end
end
