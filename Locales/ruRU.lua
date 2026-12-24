
local _, mod = ...
local L = mod.L

L.battleBegins = "Начало сражения"
L.finalScore = "Финал: %d - %d"
L.alliance = "Альянс"
L.horde = "Орда"
--L.youNeedBases = "You need %d |4base:bases;"
--L.enemyNeedsBases = "Enemy needs %d |4base:bases;"
--L.youveWon = "You've Won"
--L.youveLost = "You've Lost"
--L.tooltipWinConditions = "Win Conditions (%s)"
--L.tooltipCurrentScore = "Current: %d - %d"
--L.tooltipBasesNotEnough = "%d |4base:bases; won't be enough."
--L.tooltipBasesCount = "%d |4base:bases;"
--L.tooltipWinConditionRow = "Assault within %s (win in %s)"
--L.tooltipBlitzWinIn = "Win in %s"
--L.tooltipNoComeback = "Comeback is no longer possible."
--L.nodeReset = "%s (Reset)"
L.flagRespawns = "Появление Флагов"
L.allianceFlag = "Флаг Альянса"
L.hordeFlag = "Флаг Орды"
--L.cartsRespawn = "Carts respawn"
L.timeRemaining = "Осталось"
--L.timeElapsed = "Time Elapsed: %s"
--L.timeElapsedTestWidget = "Battleground Score"
--L.resurrection = "Resurrection"
--L.carrierOutOfRange = "Out of range - cannot click"
--L.enemiesAnchor = "Capping (Enemies)"
--L.enemiesAnchorTooltipNote = "Open the options and lock the enemies frame to hide this moving anchor."
--L.enemiesRightClick = "|cffeda55fRight-Click|r to focus"
--L.enemiesMiddleClick = "|cffeda55fMiddle-Click|r to ping"
L.leftButton = "Левая кнопка"
L.rightButton = "Правая кнопка"
L.middleButton = "Средняя кнопка"
L.button4 = "Кнопка 4"
L.button5 = "Кнопка 5"
L.shiftKey = "SHIFT"
L.ctrlKey = "CTRL"
L.altKey = "Alt"
--L.enemiesFocusTooltip = "|cffeda55f%s|r to focus"
--L.enemiesPingTooltip = "|cffeda55f%s|r to ping"
--L.enemiesTargetCountTooltip = "%d |4teammate:teammates; targeting this enemy"
--L.enemiesFlagCarrierTooltip = "Carrying the flag"
--L.enemiesOrbCarrierTooltip = "Carrying an orb"
--L.enemiesAssaultStacksTooltip = "%d |4stack:stacks; of %s"

L.hordeGate = "Врата крепости Орды"
L.allianceGate = "Врата крепости Альянса"
L.gatePosition = "%s (%s)" -- тут точно нужен перевод?// check on live
L.west = "Запад"
L.front = "Передовая" -- тут еще вопрос (!) проверить на проде // spellcheck on live
L.east = "Восток"
L.hordeBoss = "Босс Орды"
L.allianceBoss = "Босс Альянса"
L.galvangar = "Гальвангар" -- Капитан Гальвангар <Капитан клана Северного Волка>
L.balinda = "Балинда" -- Капитан Балинда Каменный Очаг <Капитан клана Грозовой Вершины>
L.ivus = "Ивус" -- Ивус Лесной Властелин
L.lokholar = "Локолар" -- Локолар Владыка Льда
--L.npcBuffs = "NPC Buffs x%d"
L.handIn = "|cFF33FF99Capping|r: Автоматическая сдача квестовых предметов." -- проверить на проде // spellcheck on live
L.anchorTooltip = "|cffeda55fПравый клик|r открыть настройки"
--L.anchorTooltipNote = "Open the options and lock the bars to hide this moving anchor."
--L.cannotReportInCombat = "|cFF33FF99Capping|r: You cannot report timers whilst you're in combat."

--- Alliance IoC Workshop yells:
--Гном-механик кричит: Я уже почти закончил! Только не подпускай ко мне Орду – в инженерной школе не учат махать мечом!
--Гном-механик кричит: Уже сломалась? Не о чем беспокоиться. Я могу починить что угодно.
--- Horde IoC Workshop yells:
--Гоблинский механик кричит: я на полпути! Держите Альянс подальше - боевые действия не входят в мой контракт!
--Механик Гоблин кричит: «Он снова сломан ?!» Я исправлю это ... просто не ожидайте, что гарантия покроет это.
L.halfway = " по[^ ]+ти[! ]"
L.broken = "слома"

-- Wintergrasp
L.damaged = "|cFF33FF99Capping|r: %s подвергается нападению" -- проверить на проде, подумать над универсальным вариантом // spellcheck on live
L.destroyed = "|cFF33FF99Capping|r: %s разрушена" -- проверить на проде, подумать над универсальным вариантом // spellcheck on live
L.northEastKeep = "Северо-восточная башня крепости"
L.southEastKeep = "Юго-восточная башня крепости"
L.northWestKeep = "Северо-западная башня крепости"
L.southWestKeep = "Юго-западная башня крепости"
L.northWest = "Северо-западная стена"
L.southWest = "Юго-западная стена"
L.south = "Южная стена"
L.southEast = "Юго-восточная стена"
L.northEast = "Северо-восточная стена"
L.innerWest = "Внутренняя западная стена"
L.innerSouth = "Внутренняя южная стена"
L.innerEast = "Внутренняя восточная стена"
L.southGate = "Южные ворота"
L.mainEntrance = "Главный вход"
L.westTower = "Западная башня"
L.southTower = "Южная башня"
L.eastTower = "Восточная башня"

-- Ashran
--L.hordeGuardian = "Horde Guardian"
--L.allianceGuardian = "Alliance Guardian"
L.kronus = "Крон"
L.fangraal = "Фанграал"

-- Arena
--L.arenaStartTrigger = "The Arena battle has begun!" -- Needs to match the in game text exactly

-- Temple of Kotmogu
--L.greenOrb = "Green"
--L.purpleOrb = "Purple"
--L.blueOrb = "Blue"
--L.orangeOrb = "Orange"
--L.orbPointsBonus = "Orb Points x4"
