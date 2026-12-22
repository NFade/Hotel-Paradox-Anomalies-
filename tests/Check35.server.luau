if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local server = game.ServerScriptService.Server
local configs = game.ReplicatedStorage.Shared.Configs
local catalog = require(configs.IndexCatalog)
local rarity = require(configs.RarityConfig)
local themes = require(configs.HotelThemesConfig)
local config = require(configs.UpgradesConfig)
local anomalies = require(configs.AnomaliesConfig)
local prog = require(server.Progression)
local quests = require(server.QuestsManager)
local rewards = require(server.Rewards)
local boards = require(server.LeaderboardManager)

local d = {
	Cash = 0, XP = 0, Prestige = 2, BestStreak = 0, RedeemedCodes = {}, Upgrades = { LuckLevel = 0 },
	Index = { Locations = {}, Themes = { Classic = true }, Anomalies = {
		InvertedChair = { Count = 5, Modifiers = { Normal = true } },
	} },
}
local idx = d.Index
prog.Reconcile(idx)
prog.Reconcile(idx)
assert(idx.Modifiers.Normal.Count == 1 and idx.Themes.Classic.Count == 1 and catalog.Progress(idx) == 3)
assert(not catalog.Badge(idx, "Best") and not catalog.Badge(idx, "Rooms/Void"))
quests.Init(d)
local floorId = d.Quests.Slots[1].Id
assert(#d.Quests.Slots == 3 and quests.Claim(d, floorId) == 0)
local first = { Anomaly = anomalies[1], Modifier = rarity.Modifiers[1], Found = true, CapturedRoomMult = 1 }
local hazard
for _, a in anomalies do
	if a.Hazard then hazard = a break end
end
local second = { Anomaly = hazard, Modifier = rarity.Modifiers[2], CapturedRoomName = "POOLROOMS", CapturedRoomMult = 3 }
local room = { Location = { Tier = "Uncommon", Id = "Hotel", Name = "Hotel" }, Theme = themes.ById.Medieval,
	Found = 1, FirstFound = first, Encounters = {first, second}, Mode = "Preview" }
prog.RecordBest(d, room)
assert(not idx.BestFind)
room.Mode = "Main"
prog.RecordBest(d, room)
assert(idx.BestFind.TotalMult == 3 and idx.BestFind.ComboCount == 1)
room.HasKey = true
prog.RecordBest(d, room)
assert(idx.BestFind.TotalMult == 4.5 and idx.BestFind.HasKey)
local paid = prog.Reward(d, room, 10)
assert(idx.BestFind.Cash == paid and paid > config.BaseCash * idx.BestFind.TotalMult)
room.Found, second.Found = 2, true
local bonus = prog.Bonus(d, room, 10, second)
prog.RecordBest(d, room)
local record = idx.BestFind
local expected = 1.5 * 2 * hazard.Pay * 2 * 3 * config.KeyMult * config.HazardMult * 1.25
assert(math.abs(record.TotalMult - expected) < 0.00001)
assert(record.AnomalyId == hazard.Id and record.ModId == "Giant" and record.ComboCount == 2 and record.Cash == bonus)
assert(record.RoomName == "POOLROOMS" and record.ThemeMult == 2 and record.Hazard and record.HazardMult == config.HazardMult)
assert(catalog.Badge(idx, "Best") == "🏆 " .. catalog.Mult(expected))
room.HasKey, second.Found, room.Found, d.Prestige = false, false, 1, 6
prog.Reward(d, room, 20)
assert(idx.BestFind == record and idx.BestFind.Cash == bonus, "weaker find with high Prestige replaced the record")
assert(prog.Log(d, hazard, second.Modifier, "Poolrooms"))
assert(not prog.Log(d, hazard, second.Modifier, "Poolrooms"))
assert(idx.Modifiers.Giant.Count == 2 and idx.Rooms.Poolrooms.Count == 2 and idx.Anomalies[hazard.Id].Modifiers.Giant)
assert(catalog.Badge(idx, "Rooms/Poolrooms") == "POOLROOMS")
assert(not catalog.Badge(idx, "custom text"))
local entryId = d.Quests.Slots[2].Id
assert(quests.Claim(d, entryId) > 0 and quests.Claim(d, entryId) == 0)
assert(d.Quests.Slots[2].Kind == "Key")
quests.Advance(d, "Key")
assert(quests.Claim(d, d.Quests.Slots[2].Id) > 0 and d.Quests.Slots[2].Kind == "Special")
for _ = 1, 4 do quests.Advance(d, "Floor") end
assert(d.Quests.Slots[1].Progress == 3 and quests.Claim(d, floorId) == 300 and quests.Claim(d, floorId) == 0)
for _, tab in catalog.Tabs do
	for _, card in catalog.Entries[tab] do idx[tab][card.Id] = { Count = 1 } end
end
local count, sets = catalog.Progress(idx)
assert(count == catalog.Total and sets == 4)
d.Prestige = 0
assert(math.abs(prog.Luck(d, true, 0) - (1 + math.floor(count/5)*0.1 + 4*catalog.SetBonus + 0.30)) < 1e-6)
d.Quests = nil
quests.Init(d)
for _ = 1, 15 do
	for _, q in d.Quests.Slots do
		assert(q.Kind ~= "Entry")
		for _ = 1, q.Goal do quests.Advance(d, q.Kind) end
		assert(quests.Claim(d, q.Id) > 0)
	end
end

local cash = d.Cash
assert(rewards.Code(d, {}) == 0 and rewards.Code(d, "unknown") == 0)
assert(rewards.Code(d, " hotel500 ") == 500 and rewards.Code(d, "HOTEL500") == 0)
assert(rewards.Group(d, false) == 0 and rewards.Group(d, true) == 500 and rewards.Group(d, true) == 0)
assert(d.Cash == cash + 1000)
for day = 1, 8 do
	local time = day * 86400
	local daily = rewards.Daily(d, time)
	assert(daily.Available and daily.Day == (day-1)%7 + 1)
	assert(rewards.ClaimDaily(d, time) == daily.Amounts[daily.Day])
	assert(rewards.ClaimDaily(d, time+86399) == 0)
end
assert(rewards.Daily(d, 10*86400).Day == 1)
local called = false
assert(boards.ReadTop(false, function() called = true end) == nil and not called)
assert(boards.ReadTop(true, function() error("NoAccess") end) == nil)
local rows = { [1] = { Id = 1, Index = 4, Best = 3000 }, [2] = { Id = 2, Index = 7, Best = 1000 } }
assert(boards.Rows("Index", rows, nil)[1].Id == 2 and boards.Rows("Best", rows, nil)[1].Id == 1)
local merged = boards.Rows("Index", rows, { { Id = 1, Index = 9 } })
assert(#merged == 2 and merged[1].Index == 9)
print("[HP35] BestFind, Index, quests, codes, daily, group and NoAccess PASS")
