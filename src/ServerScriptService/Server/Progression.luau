local configs = game:GetService("ReplicatedStorage").Shared.Configs
local config = require(configs.UpgradesConfig)
local rarity = require(configs.RarityConfig)
local Progression = {}

function Progression.Slots(prestige)
	local count = 0
	for _, threshold in config.VaultRequirements do
		if prestige >= threshold then count += 1 end
	end
	return count
end

function Progression.Luck(data, member, streak)
	local count = 0
	for _ in data.Index.Anomalies do count += 1 end
	return config.TotalLuck(data.Upgrades.LuckLevel, data.Prestige, member, count, streak)
end

function Progression.Upgrade(data)
	local cost = config.LuckCost(data.Upgrades.LuckLevel)
	if data.Cash < cost then return false end
	data.Cash -= cost
	data.Upgrades.LuckLevel += 1
	return true
end

function Progression.UpgradeFilm(data)
	local level = data.Upgrades.FilmLevel or 0
	local cost = config.FilmCost(level)
	if data.Cash < cost then return false end
	data.Cash -= cost
	data.Upgrades.FilmLevel = level + 1
	return true
end

function Progression.Prestige(data)
	if data.Upgrades.LuckLevel < config.PrestigeLevel or data.Cash < config.PrestigeCost(data.Prestige) then
		return false
	end
	data.Prestige += 1
	data.Cash = config.StartCash(data.Prestige)
	data.Upgrades.LuckLevel = 0
	data.Upgrades.FilmLevel = 0
	data.Upgrades.DroneSpeedLevel = 0
	data.Upgrades.DroneLuckLevel = 0
	data.Vault.MaxSlots = Progression.Slots(data.Prestige)
	return true
end

function Progression.Log(data, anomaly, modifier)
	local entries = data.Index.Anomalies
	local entry = entries[anomaly.Id] or { Discovered = true, Count = 0, Modifiers = {} }
	entry.Count += 1
	entry.Modifiers[modifier.Id] = true
	entries[anomaly.Id] = entry
	return entry.Count == 1
end

local function payout(data, room, streak, item)
	local pay = config.BaseCash * rarity.Locations[room.Location.Tier].Pay
		* (if room.Theme then room.Theme.Pay else 1)
		* (if room.HasKey then config.KeyMult else 1)
		* (1 + math.min(streak, config.MaxStreakBonusSteps) * config.StreakPay)
		* config.CashMult(data.Prestige)
	if item then
		pay *= item.Anomaly.Pay * item.Modifier.Pay
		if item.Anomaly.Hazard then pay *= config.HazardMult end
	end
	return pay
end

function Progression.Bonus(data, room, streak, item)
	local cash = math.round(payout(data,room,streak,item)*0.5)
	local xp = math.round(config.BaseXP*0.5)
	data.Cash += cash
	data.XP += xp
	return cash, xp
end

function Progression.Reward(data, room, streak)
	local cash = math.round(payout(data,room,streak,room.FirstFound))
	data.Cash += cash
	data.XP += config.BaseXP
	if not room.Vault then data.BestStreak = math.max(data.BestStreak, streak + 1) end
	data.Index.Locations[room.Location.Id] = true
	if room.Theme then
		data.Index.Themes = data.Index.Themes or {}
		data.Index.Themes[room.Theme.Id] = true
	end
	return cash
end

return Progression
