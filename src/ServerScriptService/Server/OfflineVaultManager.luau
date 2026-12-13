local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.Configs.UpgradesConfig)
local roll = require(shared.Utils.WeightedRoll)
local locations = require(shared.Configs.LocationsConfig)
local anomalies = require(shared.Configs.AnomaliesConfig)
local modifiers = require(shared.Configs.RarityConfig).Modifiers
local Vault = {}

local function find(pool, id)
	for _, item in pool do
		if item.Id == id then return item end
	end
	return nil
end

function Vault.Buy(data, kind, now)
	local upgrades, v = data.Upgrades, data.Vault
	if kind == "Drone" then
		if upgrades.DroneUnlocked or data.Cash < config.DronePrice then return false end
		data.Cash -= config.DronePrice
		upgrades.DroneUnlocked = true
		v.LastTick, v.FirstSearch, v.Progress, v.IncomeSeconds = now, true, 0, 0
		return true
	end
	if not upgrades.DroneUnlocked then return false end
	local field = if kind == "Speed" then "DroneSpeedLevel" elseif kind == "DroneLuck" then "DroneLuckLevel" else nil
	if not field then return false end
	local price = config.DroneCost(upgrades[field])
	if data.Cash < price then return false end
	data.Cash -= price
	upgrades[field] += 1
	return true
end

local function deposit(data, rng)
	local vault = data.Vault
	local excluded = table.clone(data.Index.Anomalies)
	local slot
	for i = 1, vault.MaxSlots do
		local key = tostring(i)
		local door = vault.Doors[key]
		if door then excluded[door.AnomalyId] = true elseif not slot then slot = key end
	end
	if not slot then return false end
	local result = roll.Drone(rng, excluded, data.Upgrades.DroneLuckLevel)
	if not result then return false end
	vault.Doors[slot] = result
	return true
end

local function interval(data, offline)
	if data.Vault.FirstSearch then return config.DroneFirstSearch end
	return config.SearchSeconds(data.Upgrades.DroneSpeedLevel, offline)
end

function Vault.NextSearch(data, now)
	if not data.Upgrades.DroneUnlocked then return nil end
	return (data.Vault.LastTick or now) + math.ceil((1-(data.Vault.Progress or 0))*interval(data,false))
end

-- Store a fraction, not a deadline: disconnecting cannot restart a search or
-- convert offline hours to the faster online rate.
function Vault.Tick(data, rng, now, offline)
	local v = data.Vault
	if not data.Upgrades.DroneUnlocked then return 0, 0 end
	local last = v.LastTick or now
	if offline then last = math.max(last, data.LastLogoutUnix or 0) end
	if now <= last then return 0, 0 end
	local seconds = math.min(now-last, config.DroneOfflineCap)
	v.LastTick = now
	local income = (v.IncomeSeconds or 0) + seconds
	v.IncomeSeconds = income % 60
	local count = 0
	for _ in data.Index.Anomalies do count += 1 end
	local cash = if offline then 0 else math.floor(income/60)*count*config.DroneIncome
	local found = 0
	local progress = v.Progress or 0
	while seconds > 0 do
		local duration = interval(data, offline)
		local needed = (1-progress) * duration
		if seconds + 1e-7 < needed then
			progress += seconds / duration
			break
		end
		seconds -= needed
		progress, v.FirstSearch = 0, false
		if deposit(data,rng) then found += 1 else cash += config.DroneOverflowCash end
	end
	v.Progress = progress
	cash *= config.CashMult(data.Prestige)
	data.Cash += cash
	return found, cash
end

function Vault.Use(data, slot, now)
	local v = data.Vault
	if slot > v.MaxSlots then return "Locked" end
	if not data.Upgrades.DroneUnlocked then return "NoDrone" end
	local door = v.Doors[tostring(slot)]
	if not door then return "Empty" end
	if door.ReadyAt then
		if door.ReadyAt > now then return "Decoding" end
		return "Ready", find(locations, door.LocationVariantId), find(anomalies, door.AnomalyId),
			find(modifiers, door.ModifierId)
	end
	for _, other in v.Doors do
		if other.ReadyAt and other.ReadyAt > now then return "Busy" end
	end
	door.ReadyAt = now + (if v.FirstStarted then config.VaultSeconds else config.FirstVaultSeconds)
	v.FirstStarted = true
	return "Started"
end

function Vault.Advance(data, now)
	for _, door in data.Vault.Doors do
		if door.ReadyAt and door.ReadyAt > now then
			door.ReadyAt = math.max(now, door.ReadyAt - config.VaultReduction)
		end
	end
end

function Vault.Instant(data, slot, now)
	if not data.Upgrades.DroneUnlocked or type(slot) ~= "string" then return false end
	local door = data.Vault.Doors[slot]
	if not door or not door.ReadyAt or door.ReadyAt <= now then return false end
	door.ReadyAt = now
	return true
end

function Vault.Timers(data)
	local timers = {}
	for key, door in data.Vault.Doors do timers[key] = door.ReadyAt or 0 end
	return timers
end

return Vault
