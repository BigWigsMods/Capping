std = "lua51"
max_line_length = false
codes = true
exclude_files = {
	"**/Libs",
}
ignore = {
	"111/SLASH_Capping1", -- slash handlers
	"113/BasicMessageDialog", -- Alterac Valley popup
	"212/self", -- (W212) unused argument self
}
globals = {
	-- Addon
	"CappingAPI",
	"CappingFrame",
	"LibStub",

	-- WoW (general API)
	"Ambiguate",
	"bit",
	"C_AddOns",
	"C_AreaPoiInfo",
	"C_ChatInfo",
	"C_CurrencyInfo",
	"C_CVar",
	"C_EncodingUtil",
	"C_GossipInfo",
	"C_Item",
	"C_Map",
	"C_Minimap",
	"C_PvP",
	"C_QuestLog",
	"C_Spell",
	"C_Texture",
	"C_Timer",
	"C_UIFileAsset",
	"C_UIWidgetManager",
	"CombatLogGetCurrentEventInfo",
	"CompleteQuest",
	"CreateFrame",
	"FlashClientIcon",
	"GetAreaSpiritHealerTime",
	"GetBattlefieldArenaFaction",
	"GetBattlefieldEstimatedWaitTime",
	"GetBattlefieldPortExpiration",
	"GetBattlefieldStatus",
	"GetBattlefieldTimeWaited",
	"GetBattlegroundInfo",
	"GetBuildInfo",
	"geterrorhandler",
	"GetGameType",
	"GetInstanceInfo",
	"GetLocale",
	"GetNumBattlegroundTypes",
	"GetNumGroupMembers",
	"GetNumQuestChoices",
	"GetNumQuestRewards",
	"GetQuestReward",
	"GetRealZoneText",
	"GetTime",
	"InCombatLockdown",
	"IsAltKeyDown",
	"IsControlKeyDown",
	"IsInGroup",
	"IsInRaid",
	"IsLoggedIn",
	"IsQuestCompletable",
	"IsShiftKeyDown",
	"PlaySound",
	"RaidWarningFrame",
	"RaidWarningUtil",
	"RequestBattlefieldScoreData",
	"StopSound",
	"strsplit",
	"UnitCastingInfo",
	"UnitFactionGroup",
	"UnitGUID",
	"UnitHealth",
	"UnitHealthMax",
	"UnitIsDeadOrGhost",
	"UnitIsMercenary",
	"UnitName",
	"WOW_PROJECT_BURNING_CRUSADE_CLASSIC",
	"WOW_PROJECT_CAMELOT",
	"WOW_PROJECT_CATACLYSM_CLASSIC",
	"WOW_PROJECT_CLASSIC",
	"WOW_PROJECT_ID", -- XXX remove
	"WOW_PROJECT_MAINLINE", -- XXX remove
	"WOW_PROJECT_MISTS_CLASSIC",
	"WOW_PROJECT_WRATH_CLASSIC",

	-- WoW (global tables)
	"SlashCmdList",
	"TimerTracker",
	"UIParent",

	-- WoW (global strings)
	"ARENA",

	-- Classic WoW
	"GetBattlefieldScore",
	"GetBattlefieldWinner",
	"IsQuestComplete",
}
