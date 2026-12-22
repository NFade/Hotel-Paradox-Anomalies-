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

-- Build 3.5.1 checks
local lobbyBuilder = require(server.LobbyBuilder)
local materialVariants = require(server.MaterialVariants)
local locationBuilder = require(server.LocationBuilder)
local locationsConfig = require(configs.LocationsConfig)

-- 1. LobbyBuilder Group stand sign uses real newline, never literal "\n".
local tempWorld = Instance.new("Folder")
lobbyBuilder(tempWorld, function() end)
local groupStand = assert(tempWorld:FindFirstChild("Group", true), "[HP35.1] Missing Lobby Group stand")
local groupSign = assert(groupStand:FindFirstChild("Sign"), "[HP35.1] Missing Group.Sign")
local groupTitle = assert(groupSign:FindFirstChild("Title"), "[HP35.1] Missing Group.Sign.Title")
assert(string.find(groupTitle.Text, "\n", 1, true) ~= nil, "[HP35.1] Group sign missing real newline")
assert(string.find(groupTitle.Text, "\\n", 1, true) == nil, "[HP35.1] Group sign contains literal \\n")
tempWorld:Destroy()

-- 2. MaterialVariants.Init() and Slots coverage (7 base + 8 themes x 7 roles >= 63).
materialVariants.Init()
local slots = materialVariants.Slots
assert(typeof(slots) == "table" and #slots >= 63, "[HP35.1] Expected >= 63 MaterialVariant slots, got " .. tostring(slots and #slots))
local seenSlotNames = {}
local baseRoleCount = 0
local ROLE_NAMES = { "Floor", "Wall", "Ceiling", "Carpet", "Trim", "Wood", "Door" }
local themeIds = {}
for _, theme in themes.List do
	table.insert(themeIds, theme.Id)
end
assert(#themeIds == 8, "[HP35.1] Expected 8 hotel themes, got " .. #themeIds)
local matchedThemeRole = {}
for _, slot in slots do
	assert(typeof(slot.Name) == "string" and slot.Name ~= "", "[HP35.1] MaterialVariant slot missing Name")
	assert(not seenSlotNames[slot.Name], "[HP35.1] Duplicate MaterialVariant slot Name: " .. slot.Name)
	seenSlotNames[slot.Name] = true
	assert(typeof(slot.BaseMaterial) == "EnumItem", "[HP35.1] Slot missing BaseMaterial: " .. slot.Name)
	assert(typeof(slot.StudsPerTile) == "number" and slot.StudsPerTile > 0, "[HP35.1] Slot invalid StudsPerTile: " .. slot.Name)
	assert(typeof(slot.ColorMap) == "string", "[HP35.1] Slot missing ColorMap string: " .. slot.Name)
	assert(typeof(slot.NormalMap) == "string", "[HP35.1] Slot missing NormalMap string: " .. slot.Name)
	assert(typeof(slot.RoughnessMap) == "string", "[HP35.1] Slot missing RoughnessMap string: " .. slot.Name)
	assert(typeof(slot.MetalnessMap) == "string", "[HP35.1] Slot missing MetalnessMap string: " .. slot.Name)
	local matchedTheme
	for _, tid in themeIds do
		if string.find(slot.Name, tid, 1, true) then
			matchedTheme = tid
			break
		end
	end
	if matchedTheme then
		for _, role in ROLE_NAMES do
			if string.find(slot.Name, role, 1, true) then
				matchedThemeRole[matchedTheme .. ":" .. role] = true
			end
		end
	else
		baseRoleCount += 1
	end
end
assert(baseRoleCount >= 7, "[HP35.1] Expected >= 7 base MaterialVariant slots, got " .. baseRoleCount)
for _, tid in themeIds do
	for _, role in ROLE_NAMES do
		assert(matchedThemeRole[tid .. ":" .. role], "[HP35.1] Missing MaterialVariant slot for " .. tid .. " / " .. role)
	end
end

-- 3. Hotel_Uncommon_Linen (seeds 1..10) millwork emission & hygiene.
local MILLWORK_NAMES = {
	Baseboard = true,
	BaseboardCap = true,
	Wainscot = true,
	WainscotStile = true,
	ChairRail = true,
	Cornice = true,
	CorniceFillet = true,
	Pilaster = true,
	PilasterBase = true,
	PilasterCap = true,
	CeilingBeam = true,
	BeamBracket = true,
	DoorCasing = true,
	PlinthBlock = true,
	CasingRosette = true,
	PedimentBar = true,
}
local REQUIRED_MILLWORK = {
	"Baseboard",
	"Wainscot",
	"ChairRail",
	"Cornice",
	"Pilaster",
	"CeilingBeam",
	"DoorCasing",
}
local linenLoc
for _, entry in locationsConfig do
	if entry.Id == "Hotel_Uncommon_Linen" then
		linenLoc = entry
		break
	end
end
assert(linenLoc ~= nil, "[HP35.1] Missing Hotel_Uncommon_Linen in LocationsConfig")

local emittedMillwork = {}
local totalMillworkParts = 0
for seed = 1, 10 do
	local model = locationBuilder.Generate(linenLoc, seed)
	for _, desc in model:GetDescendants() do
		if not desc:IsA("BasePart") or not MILLWORK_NAMES[desc.Name] then continue end
		totalMillworkParts += 1
		emittedMillwork[desc.Name] = (emittedMillwork[desc.Name] or 0) + 1
		assert(desc.CanCollide == false, string.format("[HP35.1] Millwork part %s (seed=%d) has CanCollide=true", desc:GetFullName(), seed))
		local role = desc:GetAttribute("ThemeRole")
		assert(role == "Wood" or role == "Trim", string.format("[HP35.1] Millwork part %s (seed=%d) has invalid ThemeRole=%s", desc:GetFullName(), seed, tostring(role)))
	end
	model:Destroy()
end
for _, name in REQUIRED_MILLWORK do
	assert((emittedMillwork[name] or 0) > 0, "[HP35.1] Hotel_Uncommon_Linen seeds 1..10 never emitted millwork part: " .. name)
end
print(string.format("[HP35.1] Group sign, MaterialVariants (%d slots), and millwork (%d parts across 10 seeds) PASS", #slots, totalMillworkParts))
