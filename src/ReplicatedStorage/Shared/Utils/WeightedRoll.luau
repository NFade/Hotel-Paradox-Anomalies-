local configs = script.Parent.Parent.Configs
local rarity = require(configs.RarityConfig)
local locations = require(configs.LocationsConfig)
local anomalies = require(configs.AnomaliesConfig)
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

function Roll.Onboarding(step)
	if step == 1 then return locations[1], nil, nil end
	return locations[1], anomalies[1], rarity.Modifiers[1]
end

function Roll.Next(rng, luck, hard)
	luck *= if hard then rarity.HardLuck else 1
	local location = pick(rng, locations, function(item)
		return locationWeight(item, luck)
	end)
	local tier = rarity.Locations[location.Tier]
	if rng:NextNumber() >= tier.Chance then
		return location, nil, nil
	end
	local minimum = rarity.Anomalies[tier.Min].Rank
	local anomaly = pick(rng, anomalies, function(item)
		local rank = rarity.Anomalies[item.Tier].Rank
		if rank < minimum then return 0 end
		return item.Weight * (if rank == minimum then 1 else luck * tier.Luck)
	end)
	local modifier = pick(rng, rarity.Modifiers, function(item)
		return item.Weight * (if item.Id == "Normal" then 1 else luck)
	end)
	return location, anomaly, modifier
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
