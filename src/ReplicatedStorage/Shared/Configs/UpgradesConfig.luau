--!strict
local Config = {
	GroupId = 0,
	GroupBonus = 0.30,
	LuckPerLevel = 0.12,
	StreakLuck = 0.02,
	StreakPay = 0.08,
	MaxStreakBonusSteps = 15,
	BaseCash = 100,
	BaseXP = 10,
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

function Config.LuckCost(level: number): number
	return math.round(100 * (1 + level * 0.45) ^ 1.65)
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

function Config.TotalLuck(level: number, prestige: number, member: boolean, found: number, streak: number): number
	local base = 1 + level * Config.LuckPerLevel + (if member then Config.GroupBonus else 0)
		+ math.floor(found / 5) * 0.1 + math.min(streak, Config.MaxStreakBonusSteps) * Config.StreakLuck
	return base * 2 ^ prestige
end

return Config
