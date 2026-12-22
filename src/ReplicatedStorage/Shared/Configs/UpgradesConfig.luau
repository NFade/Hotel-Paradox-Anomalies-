--!strict
local Config = {
	GroupId = 0,
	GroupBonus = 0.30,
	LuckPerLevel = 0.20,
	StreakLuck = 0.02,
	StreakPay = 0.03,
	MaxStreakPay = 1.5,
	MaxStreakBonusSteps = 15,
	BaseCash = 100,
	BaseXP = 10,
	BaseFilm = 1,
	KeyMult = 1.5,
	KeyBaseChance = 0.22,
	PrestigeLevel = 3,
	VaultRequirements = { 0, 0, 0, 1, 3 },
	VaultSeconds = 1200,
	FirstVaultSeconds = 60,
	VaultReduction = 120,
	RetrySeconds = 3,
	WalkSpeed = 20,
	PursuerSpeed = 13.5,
	StunSeconds = 3.5,
	ReactionSeconds = 8,
	HazardMult = 1.5,
	DronePrice = 1200,
	DroneFirstSearch = 60,
	DroneOnlineSeconds = 180,
	DroneOfflineSeconds = 1800,
	DroneOfflineCap = 8 * 3600,
	DroneIncome = 8,
	DroneOverflowCash = 100,
	ScanDistance = 60,
}

function Config.DroneCost(level: number): number
	return math.round(350 * (1 + level * 0.6) ^ 1.75)
end

function Config.SearchSeconds(level: number, offline: boolean): number
	local base = if offline then Config.DroneOfflineSeconds else Config.DroneOnlineSeconds
	return math.max(if offline then 300 else 30, math.round(base / (1 + 0.25 * level)))
end

function Config.FilmCost(level: number): number
	return math.round(250 * 2.35 ^ level)
end

function Config.MaxFilm(level: number, hasPass: boolean): number
	return Config.BaseFilm + level + (if hasPass then 1 else 0)
end

function Config.LuckCost(level: number): number
	return math.round(75 * (1 + level * 0.32) ^ 1.5)
end

function Config.CashMult(prestige: number): number
	return 4 ^ prestige
end

function Config.PrestigeCost(prestige: number): number
	return math.round(1500 * 5 ^ prestige)
end

function Config.StartCash(prestige: number): number
	return 100 * prestige
end

local RarityConfig = require(script.Parent.RarityConfig)

function Config.MultiScanMult(count: number): number
	local n = math.floor(tonumber(count) or 1)
	if n <= 1 then return 1.0 end
	local tbl = RarityConfig.MultiScanCombo
	if tbl then
		if n >= 6 then return tbl[6] or 3.0 end
		return tbl[n] or 1.0
	end
	if n == 2 then return 1.25 end
	if n == 3 then return 1.5 end
	if n == 4 then return 2.0 end
	if n == 5 then return 2.5 end
	return 3.0
end

function Config.TotalLuck(level: number, prestige: number, member: boolean, found: number, streak: number, setBonus: number?): number
	local base = 1 + level * Config.LuckPerLevel + (if member then Config.GroupBonus else 0)
		+ (setBonus or 0) + math.floor(found / 5) * 0.1 + math.min(streak, Config.MaxStreakBonusSteps) * Config.StreakLuck
	return base * 2 ^ prestige
end

return Config
