local configs = script.Parent.Parent.Configs
local rarity = require(configs.RarityConfig)
local locations = require(configs.LocationsConfig)
local anomalies = require(configs.AnomaliesConfig)
local themes = require(configs.HotelThemesConfig)
local Roll = {}

local function pick(rng, pool, weight)
	local total = 0
	local weights = {}
	for i, item in pool do
		weights[i] = weight(item)
		total += weights[i]
	end
	assert(total > 0, "Empty roll pool")
	local draw = rng:NextNumber() * total
	local last
	for i, item in pool do
		if weights[i] > 0 then
			last = item
			draw -= weights[i]
			if draw < 0 then return item end
		end
	end
	return last
end

-- Split a tier's weight across its variants, so adding a corridor won't skew tier odds.
local totals = {}
for _, location in locations do
	totals[location.Tier] = (totals[location.Tier] or 0) + location.Weight
end

local function locationWeight(location, luck)
	local boost = if location.Tier == "Common" then 1 else luck
	return rarity.Locations[location.Tier].Weight * boost * location.Weight / totals[location.Tier]
end

local TIER_SCORE = {
	Common = 0,
	Uncommon = 1,
	Expanded = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
}

local function countPool(location, theme, effectiveLuck, hard)
	local score = TIER_SCORE[location.Tier] or 0
	if hard then score += 2 end
	if theme then
		if theme.Pay >= 4 then
			score += 2
		elseif theme.Pay >= 2 then
			score += 1
		end
	end
	if effectiveLuck >= 4 then
		score += 2
	elseif effectiveLuck >= 2 then
		score += 1
	end
	if (location.Length or 0) >= 128 then score += 1 end

	if score >= 6 then
		return rarity.Counts.Extreme or rarity.Counts.High
	elseif score >= 4 then
		return rarity.Counts.High
	elseif score >= 2 then
		return rarity.Counts.Elevated
	end
	return rarity.Counts.Standard
end

function Roll.Theme(rng, luck, hard)
	local effective = math.max(1, (luck or 1) * (if hard then rarity.HardLuck else 1))
	local boost = math.min(6, math.sqrt(effective))
	return pick(rng, themes.List, function(item)
		return item.Weight * (if item.Id == "Classic" then 1 else boost)
	end)
end

-- Single-step onboarding: always spawns 1 InvertedChair so players immediately learn scanning + Exit Elevator.
function Roll.Onboarding(_step)
	return locations[1], anomalies[1], rarity.Modifiers[1], themes.ById.Classic
end

-- Main and Hard share a profile counter. Every floor ALWAYS spawns 1..6 anomalies (no empty floors).
function Roll.Next(rng, luck, hard, _cleanRooms)
	local effective = math.max(1, (luck or 1) * (if hard then rarity.HardLuck else 1))
	-- Diminishing returns keep high Prestige from saturating the rare pools.
	local boost = math.min(6, math.sqrt(effective))
	local location = pick(rng, locations, function(item)
		return locationWeight(item, boost)
	end)
	local theme = Roll.Theme(rng, luck, hard)
	local tier = rarity.Locations[location.Tier]
	local encounters = {}

	local minimum = rarity.Anomalies[tier.Min].Rank
	local pool, fallbackPool = {}, {}
	for _, item in anomalies do
		if rarity.Anomalies[item.Tier].Rank >= minimum then
			table.insert(pool, item)
		else
			table.insert(fallbackPool, item)
		end
	end
	assert(#pool > 0, "No anomalies for "..location.Tier)

	local count = pick(rng, countPool(location, theme, effective, hard), function(entry)
		return entry.Weight
	end).Count
	count = math.max(1, math.min(count, #anomalies, 6))

	for _ = 1, count do
		local activePool = if #pool > 0 then pool else fallbackPool
		if #activePool == 0 then break end
		local activeMin = if activePool == pool then minimum else 1
		local anomaly = pick(rng, activePool, function(item)
			local rank = rarity.Anomalies[item.Tier].Rank
			return item.Weight * (if rank == activeMin then 1 else boost * tier.Luck)
		end)
		table.remove(activePool, table.find(activePool, anomaly))
		local modifier = pick(rng, rarity.Modifiers, function(item)
			return item.Weight * (if item.Id == "Normal" then 1 else boost)
		end)
		table.insert(encounters, {Anomaly = anomaly, Modifier = modifier})
	end
	return location, encounters, theme
end

function Roll.Drone(rng, excluded, level)
	local candidates = {}
	for _, entry in anomalies do
		if not excluded[entry.Id] then table.insert(candidates, entry) end
	end
	if #candidates == 0 then return nil end
	local result = pick(rng, candidates, function(entry)
		return entry.Weight * (1 + level * 0.4) ^ (rarity.Anomalies[entry.Tier].Rank - 1)
	end)
	local location = pick(rng, locations, function(entry)
		local minimum = rarity.Locations[entry.Tier].Min
		return if rarity.Anomalies[result.Tier].Rank >= rarity.Anomalies[minimum].Rank then locationWeight(entry, 1) else 0
	end)
	local modifier = pick(rng, rarity.Modifiers, function(item)
		return item.Weight * (if item.Id == "Normal" then 1 else 1 + level * 0.25)
	end)
	return { AnomalyId = result.Id, ModifierId = modifier.Id, LocationVariantId = location.Id }
end

return Roll
