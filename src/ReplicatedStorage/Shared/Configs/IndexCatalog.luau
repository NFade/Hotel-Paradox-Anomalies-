local rarity = require(script.Parent.RarityConfig)
local anomalies = require(script.Parent.AnomaliesConfig)
local themes = require(script.Parent.HotelThemesConfig).List

local Catalog = {
	Tabs = { "Anomalies", "Modifiers", "Themes", "Rooms" },
	Names = { Anomalies = "Аномалии", Modifiers = "Модификаторы", Themes = "Темы отеля", Rooms = "Комнаты / Биомы" },
	Entries = {}, ByKey = {}, Total = 0, SetBonus = 0.05,
}

local function add(tab, id, name, tier, hint, mult)
	local key = tab .. "/" .. id
	local card = {
		Key = key, Tab = tab, Id = id, Name = name, Tier = tier, Mult = mult,
		Hint = hint, Color = rarity.Anomalies[tier].Color,
	}
	Catalog.Entries[tab] = Catalog.Entries[tab] or {}
	table.insert(Catalog.Entries[tab], card)
	Catalog.ByKey[key] = card
	Catalog.Total += 1
end

for _, item in anomalies do
	add("Anomalies", item.Id, item.Name, item.Tier, if item.RequiredKind == "BathroomSink" then "Снимок у раковины в санузле" else "Сканируйте аномалию", item.Pay)
end
local modTier = { Normal = "Common", Giant = "Rare", Phantom = "Epic", Rainbow = "Mythic" }
for _, item in rarity.Modifiers do
	add("Modifiers", item.Id, item.Id, modTier[item.Id], "Снимок с модификатором ×" .. item.Pay, item.Pay)
end
for _, item in themes do
	local w = item.Weight
	local tier = if w >= 40 then "Common" elseif w >= 15 then "Uncommon" elseif w >= 7 then "Rare"
		elseif w >= 3 then "Epic" elseif w > 1 then "Legendary" else "Mythic"
	add("Themes", item.Id, item.Name, tier, "Пройдите отель ×" .. item.Pay, item.Pay)
end
local rooms = {
	{"WritersRoom", "StandardTwin", "CheckOutRoom"},
	{"KingSuite", "VIPLounge", "ClassicTub", "GlassShower", "VintageTile", "Laundry", "Storage"},
	{"Dining", "Backrooms"}, {"Poolrooms", "Radiation"}, {"Rift"}, {"Void"},
}
local tiers = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"}
for rank, ids in rooms do
	for _, id in ids do
		add("Rooms", id, rarity.RoomNames[id], tiers[rank], "Снимок в " .. rarity.RoomNames[id], rarity.RoomPay[id])
	end
end

function Catalog.Progress(index)
	local total, sets, counts = 0, 0, {}
	for _, tab in Catalog.Tabs do
		local count = 0
		for _, card in Catalog.Entries[tab] do
			if index[tab] and index[tab][card.Id] then count += 1 end
		end
		counts[tab] = count
		total += count
		if count == #Catalog.Entries[tab] then sets += 1 end
	end
	return total, sets, counts
end

function Catalog.Mult(value)
	return "×" .. (string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", ""))
end

function Catalog.Badge(index, key)
	if key == "Best" and index.BestFind then
		local best = index.BestFind
		return "🏆 " .. Catalog.Mult(best.TotalMult), rarity.Anomalies[best.AnomalyTier].Color
	end
	local card = Catalog.ByKey[key]
	if card and index[card.Tab] and index[card.Tab][card.Id] then
		return card.Name, card.Color
	end
	return nil
end

return Catalog
