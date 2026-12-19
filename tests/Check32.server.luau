if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local server = game.ServerScriptService.Server
local shared = game.ReplicatedStorage.Shared
local roll = require(shared.Utils.WeightedRoll)
local config = require(shared.Configs.UpgradesConfig)
local rarity = require(shared.Configs.RarityConfig)
local themesConfig = require(shared.Configs.HotelThemesConfig)
local locationsConfig = require(shared.Configs.LocationsConfig)
local catalog = require(shared.Configs.AnomaliesConfig)
local vault = require(server.OfflineVaultManager)
local prog = require(server.Progression)
local market = require(server.MarketplaceHandler)
local builder = require(server.LocationBuilder)
local spawner = require(server.AnomalySpawner)
local doors = require(server.Doors)
local themeApplier = require(server.ThemeApplier)
local goldenKey = require(server.GoldenKey)

local rng = Random.new(123)
local d = {
	Cash = 4000, XP = 0, BestStreak = 0, Prestige = 0,
	Vault = { MaxSlots = 3, Doors = {} },
	Index = { Anomalies = { InvertedChair = { Count = 1 } }, Locations = {}, Themes = {} },
	Upgrades = { DroneUnlocked = false, DroneSpeedLevel = 0, DroneLuckLevel = 0, LuckLevel = 3, FilmLevel = 0 },
}

-- Onboarding & Roll checks (including 8 themes and 2-4 anomalies)
local loc, first, _, introTheme = roll.Onboarding(1)
local second, chair, normal, introTheme2 = roll.Onboarding(2)
assert(not first and loc == second and chair.Id == "InvertedChair" and normal.Id == "Normal")
assert(introTheme.Id == "Classic" and introTheme2.Id == "Classic")

local rolledTiers, rolledThemes, counts = {}, {}, {}
local clean = 0
for i = 1, 20000 do
	local location, entries, theme = roll.Next(rng, 2, i % 2 == 0, clean)
	rolledTiers[location.Tier] = true
	rolledThemes[theme.Id] = true
	counts[#entries] = true
	clean = if #entries == 0 then clean + 1 else 0
	assert(clean <= 2 and #entries <= 4)
	local ids = {}
	for _, item in entries do
		local a = item.Anomaly
		assert(not ids[a.Id] and item.Modifier)
		ids[a.Id] = true
		assert(rarity.Anomalies[a.Tier].Rank >= rarity.Anomalies[rarity.Locations[location.Tier].Min].Rank)
	end
end
for i = 0, 4 do assert(counts[i], "Missing encounter count " .. i) end
for tier in rarity.Locations do assert(rolledTiers[tier], tier) end
for _, theme in themesConfig.List do assert(rolledThemes[theme.Id], "Missing rolled theme " .. theme.Id) end

-- Film upgrade scaling & Prestige reset
assert(config.MaxFilm(0, false) == 1 and config.MaxFilm(0, true) == 2)
assert(prog.UpgradeFilm(d) and d.Upgrades.FilmLevel == 1 and config.MaxFilm(1, false) == 2)
assert(prog.UpgradeFilm(d) and d.Upgrades.FilmLevel == 2 and config.MaxFilm(2, true) == 4)
assert(config.FilmCost(4) > config.FilmCost(2))

-- Vault & Economy checks
assert(vault.Use(d, 1, 1) == "NoDrone")
assert(vault.Tick(d, rng, 999999, true) == 0 and not next(d.Vault.Doors))
assert(vault.Buy(d, "Drone", 1000) and not vault.Buy(d, "Drone", 1000))
assert(vault.Use(d, 1, 1000) == "Empty")
assert(vault.Tick(d, rng, 1059, false) == 0)
local found, income = vault.Tick(d, rng, 1060, false)
assert(found == 1 and income == config.DroneIncome)
assert(vault.Use(d, 1, 1060) == "Started" and d.Vault.Doors["1"].ReadyAt == 1120)
vault.Advance(d, 1061)
assert(vault.Use(d, 1, 1061) == "Ready")
assert(vault.Buy(d, "Speed", 1061) and vault.Buy(d, "DroneLuck", 1061))
d.LastLogoutUnix = 1061
local later = 1061 + 86400
local filled, cash = vault.Tick(d, rng, later, true)
assert(filled == 2 and cash == (math.floor(config.DroneOfflineCap / config.SearchSeconds(1, true)) - 2) * config.DroneOverflowCash)
assert(vault.Tick(d, rng, later, true) == 0)
local seen = { InvertedChair = true }
for _, door in d.Vault.Doors do
	assert(not seen[door.AnomalyId])
	seen[door.AnomalyId] = true
end
assert(vault.Use(d, 2, later) == "Started" and vault.Use(d, 3, later) == "Busy")
vault.Advance(d, later)
assert(d.Vault.Doors["2"].ReadyAt == later + 1080)
assert(vault.Instant(d, "2", later) and not vault.Instant(d, "2", later))
local r = { Serial = 4, Shots = 0, OfferUntil = 10 }
assert(not market.Mock(d, r, "Retry", 3, nil, 9) and not market.Mock(d, r, "Retry", 4, nil, 11))
assert(market.Mock(d, r, "Retry", 4, nil, 9) and r.Shots == 1)
r.Shots, r.OfferUntil = 0, 14
assert(not market.Mock(d, r, "Retry", 4, nil, 13))
assert(market.Mock(d, r, "Extra", 4, nil, 13) and market.HasPass(d))
assert(prog.Prestige(d) and d.Upgrades.DroneUnlocked and d.Upgrades.DroneSpeedLevel == 0 and d.Upgrades.FilmLevel == 0 and market.HasPass(d) and d.Vault.Doors["1"])
print("[HP36] Economy, Film, 8 Themes roll, 2-4 anomalies, and Vault PASS")

-- Grid FloorGraphGenerator checks across 60 seeds & all locations
local function signature(plan)
	local names = {}
	for level = 1, 2 do
		for _, cell in plan.Cells[level] do
			table.insert(names, level .. ":" .. cell.Key .. "=" .. cell.Type)
			for _, rm in cell.Rooms do
				table.insert(names, rm.Id .. "@" .. rm.Dir .. "=" .. rm.Label)
			end
		end
	end
	return table.concat(names, ",")
end

local seenShapes, seenTypes, seenTwoStairs = {}, {}, false
local tierCounts = {}
for _, location in locationsConfig do
	tierCounts[location.Tier] = (tierCounts[location.Tier] or 0) + 1
	local signatures = {}
	for seed = 1, 60 do
		local layoutSeed = seed * 48271
		local plan = builder.Plan(location, layoutSeed)
		local sig = signature(plan)
		assert(sig == signature(builder.Plan(location, layoutSeed)), "Non-deterministic plan")
		signatures[sig] = true
		seenShapes[plan.RouteShape] = true
		if #plan.Stairs >= 2 then seenTwoStairs = true end

		-- Verify zero duplicate corridor cells & room footprint overlap & empty space below L2 Poolrooms
		local cellSet = { [1] = {}, [2] = {} }
		for level = 1, 2 do
			for _, cell in plan.Cells[level] do
				assert(not cellSet[level][cell.Key], "Duplicate cell " .. cell.Key)
				cellSet[level][cell.Key] = true
				seenTypes[cell.Type] = true
			end
		end
		local roomOcc = { [1] = {}, [2] = {} }
		local ids = {}
		local expected = location.Bedrooms + location.UpperBedrooms + 2 + #location.Wings
		assert(#plan.Rooms == expected, "Room count mismatch in " .. location.Id)
		for _, rm in plan.Rooms do
			assert(not ids[rm.Id], "Duplicate room ID " .. rm.Id)
			ids[rm.Id] = true
			if rm.Disguised then
				assert(tonumber(rm.Label) and math.floor(tonumber(rm.Label) / 100) == rm.Level, "Disguised wing not masked: " .. rm.Id)
			end
			for _, fp in rm.FootprintCells do
				local k = fp.GX .. "," .. fp.GZ
				assert(not cellSet[rm.Level][k], "Room overlaps corridor at " .. k)
				assert(not roomOcc[rm.Level][k], "Rooms overlap at " .. k)
				roomOcc[rm.Level][k] = true
				if rm.Level == 2 and rm.Kind == "Poolrooms" then
					assert(not cellSet[1][k] and not roomOcc[1][k], "Space under upper Poolrooms occupied at " .. k)
				end
			end
		end
	end
	local firstSig = next(signatures)
	assert(next(signatures, firstSig), "No layout variation for " .. location.Id)
end
for tier in rarity.Locations do assert(tierCounts[tier] >= 2, tier) end
for _, shape in { "L", "Z", "T", "Loop", "DoubleBranch" } do assert(seenShapes[shape], "Missing shape " .. shape) end
for _, t in { "Straight", "TurnLeft", "TurnRight", "TJunction", "Crossroads", "Atrium", "StairSegment", "DeadEnd", "ExitHall" } do
	assert(seenTypes[t], "Missing segment type " .. t)
end
assert(seenTwoStairs, "Expected 2 stairs on rare/mythic floors")
print("[HP36] FloorGraphGenerator 60 seeds x 14 locations PASS")

-- ThemeApplier smoke test on all 8 themes + Golden Key 13 checks
for _, theme in themesConfig.List do
	local model = builder.Generate(loc, 7, theme, { Straight = true })
	assert(model:GetAttribute("ThemeId") == theme.Id)
	assert(model.PrimaryPart:FindFirstChild("ThemeAmbience"))
	if theme.Id ~= "Classic" then
		assert(model:FindFirstChild("DefaultPainting", true) == nil, "DefaultPainting leaked in theme " .. theme.Id)
	end
	for _, desc in model:GetDescendants() do
		if desc.Name == "FloorPlaque" then
			assert(desc.Position.Y < 11, "Unexpected floating Level 2 FloorPlaque")
		end
	end
	model:Destroy()
end
assert(goldenKey.Chance(1, themesConfig.ById.Classic) < goldenKey.Chance(6, themesConfig.ById.Inferno))
do
	local model = builder.Generate(loc, 41, themesConfig.ById.Golden)
	local item = { Anomaly = chair, Modifier = normal }
	local room = { Model = model, Encounters = { item }, Theme = themesConfig.ById.Golden, HasKey = false }
	spawner.Spawn(room, nil, rng)
	local keyInfo = goldenKey.Spawn(room, nil, rng, 1, true, function() end)
	assert(keyInfo and keyInfo.Anchor ~= item.Anchor and keyInfo.Anchor:GetAttribute("Kind") ~= "CeilingCorner")
	assert(not keyInfo.Model.Shaft.CanCollide and not keyInfo.Model.Shaft.CanQuery)
	assert(keyInfo.Collect() and room.HasKey and not keyInfo.Collect())
	item.Cleanup()
	keyInfo.Cleanup()
	model:Destroy()
end
print("[HP36] ThemeApplier (all 8 themes) & GoldenKey13 PASS")

-- Theme & GoldenKey payout math + Index theme logging
local hazard
for _, an in catalog do
	if an.Hazard then hazard = an end
end
local payRoom = { FirstFound = { Anomaly = hazard, Modifier = normal }, Location = loc, Theme = themesConfig.ById.Inferno, HasKey = true }
local expectedPay = math.round(config.BaseCash * rarity.Locations[loc.Tier].Pay * 20 * 1.5 * config.CashMult(d.Prestige) * hazard.Pay * config.HazardMult)
local breakdown = prog.Breakdown(d, payRoom, 0, payRoom.FirstFound)
local rewarded, rewardBreakdown = prog.Reward(d, payRoom, 0)
assert(rewarded == expectedPay and breakdown.Total == rewarded and rewardBreakdown.Total == rewarded and d.Index.Themes.Inferno == true)

-- Room multiplier contract checks (all 8 room kinds)
local expectedRoomMults = {
	Backrooms = 2.5,
	Poolrooms = 3.0,
	Radiation = 4.0,
	Rift = 5.0,
	Void = 6.0,
	Dining = 1.5,
	Bathroom = 1.3,
	Bedroom = 1.0,
}
for kind, expectedMult in expectedRoomMults do
	local marker = Instance.new("Part")
	marker:SetAttribute("Kind", kind)
	local mult = prog.RoomMult({ Anchor = marker })
	marker:Destroy()
	assert(mult == expectedMult, string.format("RoomMult mismatch for %s: got %s expected %s", kind, tostring(mult), tostring(expectedMult)))
end
do
	local marker = Instance.new("Part")
	marker:SetAttribute("Kind", "Poolrooms")
	local poolPayRoom = { FirstFound = { Anomaly = hazard, Modifier = normal, Anchor = marker }, Location = loc, Theme = themesConfig.ById.Inferno, HasKey = true }
	local bd = prog.Breakdown(d, poolPayRoom, 2, poolPayRoom.FirstFound)
	local rew = prog.Reward(d, poolPayRoom, 2)
	marker:Destroy()
	assert(bd.Total == rew, "Breakdown.Total must match Reward for room-multiplied payout")
end
print("[HP36] Theme x20, GoldenKey x1.5, RoomMult & Breakdown payout + Index PASS")

-- Varied Backrooms & Poolrooms Variant + BasinFloor/Water 2.6-stud separation check
do
	local expectedB = { "L_Maze", "T_Cross", "U_Loop", "Alcove_Hall" }
	local expectedP = { "L_Basin", "Island_Bridge", "T_Canals", "U_Atrium" }
	local seenB, seenP = {}, {}
	local function allSeen(list, seen)
		for _, v in list do
			if not seen[v] then return false end
		end
		return true
	end
	for s = 1, 32 do
		local m = builder.Generate(loc, s, themesConfig.ById.Classic)
		local br = assert(m:FindFirstChild("Backrooms"), "Missing Backrooms wing")
		local pr = assert(m:FindFirstChild("Poolrooms"), "Missing Poolrooms wing")
		local bv = br:GetAttribute("Variant")
		local pv = pr:GetAttribute("Variant")
		assert(typeof(bv) == "string" and bv ~= "", "Backrooms missing Variant attribute")
		assert(typeof(pv) == "string" and pv ~= "", "Poolrooms missing Variant attribute")
		seenB[bv] = true
		seenP[pv] = true
		local basin = assert(pr:FindFirstChild("BasinFloor"), "Poolrooms missing BasinFloor")
		local water = assert(pr:FindFirstChild("Water"), "Poolrooms missing Water")
		local basinTop = basin.Position.Y + basin.Size.Y * 0.5
		local waterTop = water.Position.Y + water.Size.Y * 0.5
		assert(math.abs((waterTop - basinTop) - 2.6) <= 0.05, "Poolrooms BasinFloor/Water separation must be 2.6 studs")
		m:Destroy()
		if allSeen(expectedB, seenB) and allSeen(expectedP, seenP) then break end
	end
	for _, v in expectedB do
		assert(seenB[v], "Missing Backrooms variant: " .. v)
	end
	for _, v in expectedP do
		assert(seenP[v], "Missing Poolrooms variant: " .. v)
	end
	print("[HP36] All 4 Backrooms & 4 Poolrooms variants + BasinFloor/Water 2.6 separation PASS")
end

-- 32 combinations & compact Tendrils wardrobe test
local function create(location, alternate, straight)
	local model = builder.Generate(location, 1, themesConfig.ById.Classic, if straight then { Straight = true } else nil)
	builder.Place(model, 5, alternate)
	return model
end

for _, an in catalog do
	for _, m in rarity.Modifiers do
		local model = create(loc, false, true)
		local item = { Anomaly = an, Modifier = m }
		spawner.Spawn({ Encounters = { item }, Model = model }, nil, rng)
		assert(#item.Target:GetChildren() > 0 and item.Zone and item.Zone ~= "")
		item.Cleanup()
		model:Destroy()
	end
end
for _, name in { "101_Wardrobe", "101_UnderDesk", "101_BehindDoor", "101_FloorCorner", "101_CeilingCorner" } do
	local model = create(loc, false, true)
	local marker = model.AnomalyAnchor[name]
	local tendrils = catalog[2]
	assert(not spawner.SupportsAnchor(chair, marker) and spawner.SupportsAnchor(tendrils, marker))
	local item = { Anomaly = tendrils, Modifier = normal, AnchorName = name }
	spawner.Spawn({ Encounters = { item }, Model = model }, nil, rng)
	assert(item.Anchor == marker and #item.Target:GetChildren() > 0)
	if name == "101_Wardrobe" then
		local wardrobe = model.Wardrobes["101"]
		assert(not wardrobe:FindFirstChild("ForceOpen") and not wardrobe.Left.Panel:FindFirstChildOfClass("PathfindingModifier"))
		model.Parent = workspace
		local origin = (wardrobe.Threshold.CFrame * CFrame.new(0, -1.15, -3)).Position
		local eye = item.Target.Eye
		local hit = workspace:Raycast(origin, eye.Position - origin)
		assert(hit and hit.Instance:IsDescendantOf(wardrobe), "Closed cabinet must occlude the eyes")
		doors.OpenNearby(model, wardrobe.Threshold.Position)
		task.wait(0.5)
		assert(not wardrobe:GetAttribute("Open"))
	end
	item.Cleanup()
	model:Destroy()
end
print("[HP36] 32 combinations & compact Tendrils wardrobe PASS")
