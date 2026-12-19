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

local function countPool(tierName, hard)
	if tierName == "Epic" or tierName == "Legendary" or tierName == "Mythic" then
		return rarity.Counts.High
	elseif tierName == "Expanded" or tierName == "Rare" then
		return if hard then rarity.Counts.High else rarity.Counts.Elevated
	end
	return if hard then rarity.Counts.Elevated else rarity.Counts.Standard
end

function Roll.Theme(rng, luck, hard)
	local effective = math.max(1, (luck or 1) * (if hard then rarity.HardLuck else 1))
	local boost = math.min(6, math.sqrt(effective))
	return pick(rng, themes.List, function(item)
		return item.Weight * (if item.Id == "Classic" then 1 else boost)
	end)
end

function Roll.Onboarding(step)
	if step == 1 then return locations[1], nil, nil, themes.ById.Classic end
	return locations[1], anomalies[1], rarity.Modifiers[1], themes.ById.Classic
end

-- Main and Hard share a profile counter. Story and Vault have fixed encounters.
function Roll.Next(rng, luck, hard, cleanRooms)
	local effective = math.max(1, luck * (if hard then rarity.HardLuck else 1))
	-- Diminishing returns keep high Prestige from saturating the rare pools.
	local boost = math.min(6, math.sqrt(effective))
	local location = pick(rng, locations, function(item)
		return locationWeight(item, boost)
	end)
	local theme = Roll.Theme(rng, luck, hard)
	local tier = rarity.Locations[location.Tier]
	local chance = math.min(0.9, tier.Chance + (effective-1)*0.05)
	local encounters = {}
	if (cleanRooms or 0) < 2 and rng:NextNumber() >= chance then
		return location, encounters, theme
	end

	local minimum = rarity.Anomalies[tier.Min].Rank
	local pool = {}
	for _, item in anomalies do
		if rarity.Anomalies[item.Tier].Rank >= minimum then table.insert(pool, item) end
	end
	assert(#pool > 0, "No anomalies for "..location.Tier)
	local count = pick(rng, countPool(location.Tier, hard), function(entry)
		return entry.Weight
	end).Count
	for _ = 1, math.min(count, #pool) do
		local anomaly = pick(rng, pool, function(item)
			local rank = rarity.Anomalies[item.Tier].Rank
			return item.Weight * (if rank == minimum then 1 else boost * tier.Luck)
		end)
		table.remove(pool, table.find(pool, anomaly))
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
