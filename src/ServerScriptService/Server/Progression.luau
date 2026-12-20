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

function Progression.RoomMult(item)
	local anchor = item and item.Anchor
	if not anchor then return 1.0, nil end
	local kind = anchor:GetAttribute("Kind")
	local pay = rarity.RoomPay[kind]
	if pay then return pay, rarity.RoomNames[kind] end
	local variant = anchor:GetAttribute("RoomVariant")
	if variant and rarity.RoomPay[variant] then
		return rarity.RoomPay[variant], rarity.RoomNames[variant]
	end
	return 1.0, rarity.RoomNames[kind]
end

local function computeBreakdown(data, room, streak, item)
	local pay = config.BaseCash
	local steps = {}
	local function push(mult, label, sub, color)
		pay *= mult
		table.insert(steps, { Label = label, Sub = sub or "", Mult = mult, Color = color })
	end

	local locMult = rarity.Locations[room.Location.Tier].Pay
	local locInfo = rarity.Anomalies[room.Location.Tier]
	if locMult > 1 then
		push(locMult, string.upper(room.Location.Tier), room.Location.Name, locInfo and locInfo.Color or "98F0DA")
	end

	local themeMult = if room.Theme then room.Theme.Pay else 1
	if themeMult > 1 then
		push(themeMult, room.Theme.Name, "", room.Theme.Color)
	end

	if item then
		push(item.Anomaly.Pay, string.upper(item.Anomaly.Tier), item.Anomaly.Name, rarity.Anomalies[item.Anomaly.Tier].Color)
		if item.Modifier.Pay > 1 then
			push(item.Modifier.Pay, string.upper(item.Modifier.Id), "", "DA96FF")
		end
	end

	local roomMult, roomName = Progression.RoomMult(item)
	if roomMult > 1 then
		push(roomMult, roomName or "SPECIAL", "", "69CBFF")
	end

	if room.HasKey then
		push(config.KeyMult, "GOLDEN KEY", "", "FFD66E")
	end

	if item and item.Anomaly.Hazard then
		push(config.HazardMult, "HAZARD", "", "FF6088")
	end

	local maxStreakBonus = (config.MaxStreakPay or 1.5) - 1
	local streakMult = 1 + math.min(streak * config.StreakPay, maxStreakBonus)
	if streakMult > 1 then
		push(streakMult, "STREAK", tostring(streak), "76FFD8")
	end

	local pMult = config.CashMult(data.Prestige)
	if pMult > 1 then
		push(pMult, "PRESTIGE P" .. data.Prestige, "", "EEA6FF")
	end

	return pay, {
		ExitType = "ELEVATOR",
		Base = config.BaseCash,
		Steps = steps,
		Total = math.round(pay),
		XP = config.BaseXP,
	}
end

function Progression.Breakdown(data, room, streak, item)
	local _, breakdown = computeBreakdown(data, room, streak, item)
	return breakdown
end

local function payout(data, room, streak, item)
	local pay = computeBreakdown(data, room, streak, item)
	return pay
end

function Progression.Bonus(data, room, streak, item)
	local cash = math.round(payout(data, room, streak, item) * 0.5)
	local xp = math.round(config.BaseXP * 0.5)
	data.Cash += cash
	data.XP += xp
	return cash, xp
end

function Progression.Reward(data, room, streak)
	local breakdown = Progression.Breakdown(data, room, streak, room.FirstFound)
	local cash = breakdown.Total
	data.Cash += cash
	data.XP += config.BaseXP
	if not room.Vault then data.BestStreak = math.max(data.BestStreak, streak + 1) end
	data.Index.Locations[room.Location.Id] = true
	if room.Theme then
		data.Index.Themes = data.Index.Themes or {}
		data.Index.Themes[room.Theme.Id] = true
	end
	return cash, breakdown
end

return Progression
