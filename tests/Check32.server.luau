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
local interior = require(server.Interior)
local spawner = require(server.AnomalySpawner)
local doors = require(server.Doors)
local themeApplier = require(server.ThemeApplier)
local goldenKey = require(server.GoldenKey)

local locationsById = {}
for _, entry in locationsConfig do
	locationsById[entry.Id] = entry
end

local rng = Random.new(123)
local d = {
	Cash = 4000, XP = 0, BestStreak = 0, Prestige = 0,
	Vault = { MaxSlots = 3, Doors = {} },
	Index = { Anomalies = { InvertedChair = { Count = 1 } }, Locations = {}, Themes = {} },
	Upgrades = { DroneUnlocked = false, DroneSpeedLevel = 0, DroneLuckLevel = 0, LuckLevel = 3, FilmLevel = 0 },
}

-- Onboarding & Roll checks (1-step anomaly intro, 8 themes, no empty floors, 1-6 anomalies)
local loc, chair, normal, introTheme = roll.Onboarding(1)
assert(loc and chair and chair.Id == "InvertedChair" and normal and normal.Id == "Normal")
assert(introTheme and introTheme.Id == "Classic")

local rolledTiers, rolledThemes, counts = {}, {}, {}
for i = 1, 20000 do
	local useLuck = if i % 5 == 0 then 12 elseif i % 2 == 0 then 4 else 1
	local hard = (i % 2 == 0)
	local location, entries, theme = roll.Next(rng, useLuck, hard, 0)
	rolledTiers[location.Tier] = true
	rolledThemes[theme.Id] = true
	assert(#entries >= 1 and #entries <= 6, "Expected 1-6 anomalies per floor, got " .. #entries)
	counts[#entries] = true
	local ids = {}
	local minRank = rarity.Anomalies[rarity.Locations[location.Tier].Min].Rank
	local hasMinOrHigher = false
	for _, item in entries do
		local a = item.Anomaly
		assert(not ids[a.Id] and item.Modifier)
		ids[a.Id] = true
		local rank = rarity.Anomalies[a.Tier].Rank
		assert(rank >= 1, "Invalid anomaly tier for " .. a.Id)
		if rank >= minRank then hasMinOrHigher = true end
	end
	assert(hasMinOrHigher, "No anomaly met minimum tier " .. location.Tier)
end
assert(not counts[0], "Found empty floor (0 anomalies) in 20,000 rolls")
for i = 1, 6 do assert(counts[i], "Missing encounter count " .. i) end
for tier in rarity.Locations do assert(rolledTiers[tier], tier) end
for _, theme in themesConfig.List do assert(rolledThemes[theme.Id], "Missing rolled theme " .. theme.Id) end

-- Soft Streak cap check (StreakPay = 0.03, MaxStreakPay = 1.5, capped even at Streak = 50)
assert(config.StreakPay == 0.03, "Expected StreakPay == 0.03, got " .. tostring(config.StreakPay))
assert(config.MaxStreakPay == 1.5, "Expected MaxStreakPay == 1.5, got " .. tostring(config.MaxStreakPay))
do
	local sampleItem = { Anomaly = chair, Modifier = normal }
	local streakRoom = { FirstFound = sampleItem, Location = loc, Theme = themesConfig.ById.Classic }
	local bdZero = prog.Breakdown(d, streakRoom, 0, sampleItem)
	local bdCap = prog.Breakdown(d, streakRoom, 50, sampleItem)
	assert(bdCap.ExitType == "ELEVATOR", "Expected ExitType == ELEVATOR, got " .. tostring(bdCap.ExitType))
	local streakStep
	for _, step in bdCap.Steps do
		if step.Label == "STREAK" then streakStep = step end
	end
	assert(streakStep and math.abs(streakStep.Mult - 1.5) < 1e-6, "Streak multiplier must cap at 1.5 at Streak = 50")
	assert(bdCap.Total == math.round(bdZero.Total * 1.5), "Capped streak payout mismatch")
end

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
print("[HP36] Economy, Film, 8 Themes roll, 1-6 anomalies, soft Streak cap, and Vault PASS")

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
				if rm.Level == 2 and (rm.Kind == "Poolrooms" or rm.Kind == "Void") then
					assert(not cellSet[1][k] and not roomOcc[1][k], "Space under upper pool or shaft occupied at " .. k)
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

-- ThemeApplier smoke test on all 8 themes + single ExitElevator + Golden Key 13 exclusions
for _, theme in themesConfig.List do
	local model = builder.Generate(loc, 7, theme, { Straight = true })
	assert(model:GetAttribute("ThemeId") == theme.Id)
	assert(model.PrimaryPart:FindFirstChild("ThemeAmbience"))
	assert(model:FindFirstChild("ExitElevator", true) ~= nil, "Missing ExitElevator in theme " .. theme.Id)
	assert(model:FindFirstChild("SafeExit", true) == nil, "Legacy SafeExit leaked in theme " .. theme.Id)
	assert(model:FindFirstChild("QuarantineExit", true) == nil, "Legacy QuarantineExit leaked in theme " .. theme.Id)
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
	local forbiddenKeyAnchors = { BathroomSink = true, CeilingCorner = true, WasherDrum = true }
	local linenLoc = locationsById["Hotel_Uncommon_Linen"] or loc
	for seed = 1, 40 do
		local model = builder.Generate(linenLoc, seed * 37, themesConfig.ById.Golden)
		local item = { Anomaly = chair, Modifier = normal }
		local room = { Model = model, Encounters = { item }, Theme = themesConfig.ById.Golden, HasKey = false }
		spawner.Spawn(room, nil, rng)
		local keyInfo = goldenKey.Spawn(room, nil, rng, 1, true, function() end)
		assert(keyInfo and keyInfo.Anchor ~= item.Anchor)
		local keyKind = keyInfo.Anchor:GetAttribute("Kind")
		local keyClass = keyInfo.Anchor:GetAttribute("AnchorClass")
		assert(not forbiddenKeyAnchors[keyKind], "GoldenKey picked forbidden Kind: " .. tostring(keyKind))
		assert(not forbiddenKeyAnchors[keyClass], "GoldenKey picked forbidden AnchorClass: " .. tostring(keyClass))
		if seed == 1 then
			assert(not keyInfo.Model.Shaft.CanCollide and not keyInfo.Model.Shaft.CanQuery)
			assert(keyInfo.Collect() and room.HasKey and not keyInfo.Collect())
		end
		item.Cleanup()
		keyInfo.Cleanup()
		model:Destroy()
	end
end
print("[HP36] ThemeApplier (all 8 themes), single ExitElevator & GoldenKey13 exclusions PASS")

-- Theme & GoldenKey payout math + Index theme logging
local hazard
for _, an in catalog do
	if an.Hazard then hazard = an end
end
local payRoom = { FirstFound = { Anomaly = hazard, Modifier = normal }, Location = loc, Theme = themesConfig.ById.Inferno, HasKey = true }
local expectedPay = math.round(config.BaseCash * rarity.Locations[loc.Tier].Pay * 20 * 1.5 * config.CashMult(d.Prestige) * hazard.Pay * config.HazardMult)
local breakdown = prog.Breakdown(d, payRoom, 0, payRoom.FirstFound)
local rewarded, rewardBreakdown = prog.Reward(d, payRoom, 0)
assert(rewarded == expectedPay and breakdown.Total == rewarded and rewardBreakdown.Total == rewarded and d.Index.Themes.Inferno.Count == 1)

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
		local m = builder.Generate(locationsById.Hotel_Expanded_Promenade, s, themesConfig.ById.Classic)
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

-- Room variants & Interior.Specs exact sizes + Large/AllowGiant suite anchor check
do
	local specs = assert(interior.Specs, "Missing Interior.Specs table")
	local function getSpec(kind, name)
		if kind == "Wing" then return require(server.WingBuilder).Sizes[name] end
		return specs[name] or (specs[kind] and specs[kind][name])
	end
	local expectedSpecs = {
		{ Kind = "Bedroom", Name = "WritersRoom", W = 16, D = 18 },
		{ Kind = "Bedroom", Name = "StandardTwin", W = 20, D = 22 },
		{ Kind = "Bedroom", Name = "CheckOutRoom", W = 20, D = 22 },
		{ Kind = "Bedroom", Name = "KingSuite", W = 28, D = 30 },
		{ Kind = "Bedroom", Name = "VIPLounge", W = 30, D = 34 },
		{ Kind = "Bathroom", Name = "ClassicTub", W = 11, D = 13 },
		{ Kind = "Bathroom", Name = "GlassShower", W = 14, D = 14 },
		{ Kind = "Bathroom", Name = "VintageTile", W = 12, D = 13 },
		{ Kind = "Wing", Name = "Storage", W = 14, D = 16 },
		{ Kind = "Wing", Name = "Laundry", W = 20, D = 24 },
	}
	for _, entry in expectedSpecs do
		local spec = assert(getSpec(entry.Kind, entry.Name), "Missing Interior.Specs entry: " .. entry.Name)
		local w = spec.Width or spec.W
		local depth = spec.Depth or spec.D
		assert(w == entry.W and depth == entry.D, string.format(
			"Interior.Specs mismatch for %s: got %sx%s expected %dx%d",
			entry.Name, tostring(w), tostring(depth), entry.W, entry.D
		))
	end

	local seenVariants = {}
	local suiteHasLargeGiant = { KingSuite = false, VIPLounge = false }
	local scanLocs = {
		locationsById["Hotel_Expanded_Promenade"] or loc,
		locationsById["Hotel_Corridor_A"] or loc,
		locationsById["Hotel_Corridor_B"] or loc,
		locationsById["Hotel_Mythic_Paradox"] or loc,
	}
	for _, scanLoc in scanLocs do
		for s = 1, 20 do
			local plan = builder.Plan(scanLoc, s * 997)
			local needModel = false
			for _, rm in plan.Rooms do
				local v = rm.Variant
				if v then
					seenVariants[v] = true
					if suiteHasLargeGiant[v] == false then needModel = true end
				end
				if rm.Kind == "Storage" or rm.Kind == "Laundry" then seenVariants[rm.Kind] = true end
			end
			if needModel then
				local m = builder.Generate(scanLoc, s * 997, themesConfig.ById.Classic)
				local anchors = m:FindFirstChild("AnomalyAnchor")
				for _, rm in plan.Rooms do
					if suiteHasLargeGiant[rm.Variant] == false and anchors then
						for _, a in anchors:GetChildren() do
							if a:GetAttribute("RoomKey") == rm.Id
								and a:GetAttribute("AnchorClass") == "Large"
								and a:GetAttribute("AllowGiant") == true then
								suiteHasLargeGiant[rm.Variant] = true
								break
							end
						end
					end
				end
				m:Destroy()
			end
		end
	end
	for _, entry in expectedSpecs do
		assert(seenVariants[entry.Name], "Room variant never generated across seeds: " .. entry.Name)
	end
	assert(suiteHasLargeGiant.KingSuite, "KingSuite must provide a Large + AllowGiant anchor")
	assert(suiteHasLargeGiant.VIPLounge, "VIPLounge must provide a Large + AllowGiant anchor")
	print("[HP36] Room variants (5 Bedroom, 3 Bathroom, Storage, Laundry) & Interior.Specs PASS")

	-- Build 3.4.6: FloorLamp / TableLamp real light sources & CorridorProps inward wall check.
	local checkedFloorLamp, checkedTableLamp, checkedCorridorProp = 0, 0, 0
	for seed = 1, 20 do
		if seed % 4 == 0 then task.wait() end
		local m = builder.Generate(locationsById["Hotel_Uncommon_Linen"] or loc, seed, themesConfig.ById.Classic)
		for _, desc in m:GetDescendants() do
			if desc:IsA("Model") and (desc.Name == "FloorLamp" or desc.Name == "TableLamp") then
				local point = desc:FindFirstChildWhichIsA("PointLight", true)
				local spot = desc:FindFirstChildWhichIsA("SpotLight", true)
				assert(point and point.Enabled and point.Shadows and point.Brightness >= 1.4,
					desc.Name .. " must have an enabled shadow-casting PointLight (Brightness >= 1.4)")
				assert(spot and spot.Enabled and spot.Shadows and spot.Face == Enum.NormalId.Bottom,
					desc.Name .. " must have an enabled downward shadow-casting SpotLight")
				local shade = desc:FindFirstChild("Shade", true)
				local bulb = desc:FindFirstChild("Bulb", true)
				assert(shade and not shade.CastShadow, desc.Name .. " Shade must have CastShadow = false")
				assert(bulb and not bulb.CastShadow, desc.Name .. " Bulb must have CastShadow = false")
				if desc.Name == "FloorLamp" then
					checkedFloorLamp += 1
				else
					checkedTableLamp += 1
				end
			end
		end
		local cpFolder = m:FindFirstChild("CorridorProps")
		if cpFolder then
			local plan = builder.Plan(locationsById["Hotel_Uncommon_Linen"] or loc, seed)
			local origin = m.EntryPivot.CFrame * CFrame.new(0, -3.5, -4)
			local cellsByTag = {}
			for level = 1, 2 do
				for _, cell in plan.Cells[level] do
					cellsByTag["Cell:" .. level .. ":" .. cell.Key] = cell
				end
			end
			for _, desc in cpFolder:GetDescendants() do
				if not desc:IsA("BasePart") or desc.Transparency >= 0.99 then continue end
				local cell = cellsByTag[desc:GetAttribute("SegmentTag")]
				if cell and not (cell.IsAtrium or cell.IsStair) then
					local rel = origin:PointToObjectSpace(desc.Position)
					local dx = math.abs(rel.X - cell.GX * plan.CellSize)
					local dz = math.abs(rel.Z + cell.GZ * plan.CellSize)
					assert(dx <= 5.55 and dz <= 5.55,
						string.format("CorridorProp part %s embedded/outside wall (dx=%.2f, dz=%.2f)", desc.Name, dx, dz))
					checkedCorridorProp += 1
				end
			end
		end
		m:Destroy()
	end
	assert(checkedFloorLamp > 0, "Expected at least one FloorLamp across seeds")
	assert(checkedTableLamp > 0, "Expected at least one TableLamp across seeds")
	assert(checkedCorridorProp > 0, "Expected at least one CorridorProp part checked across seeds")
	print(string.format("[HP34.6] Lamp real lights (Floor=%d, Table=%d) & CorridorProps inward check (%d parts) PASS",
		checkedFloorLamp, checkedTableLamp, checkedCorridorProp))
end

-- Strict anchor classes & AllowGiant + 13 anomalies x 4 modifiers + compact Tendrils wardrobe test
local function create(location, alternate, straight)
	local model = builder.Generate(location, 1, themesConfig.ById.Classic, if straight then { Straight = true } else nil)
	builder.Place(model, 5, alternate)
	return model
end

do
	local byId = {}
	for _, an in catalog do
		byId[an.Id] = an
		local mod = server.Anomalies:FindFirstChild(an.Id)
		assert(mod, "Missing anomaly module: " .. an.Id)
		require(mod)
	end
	assert(#catalog == 13, "Expected 13 anomalies in AnomaliesConfig, got " .. #catalog)
	assert(#rarity.Modifiers == 4, "Expected 4 modifiers in RarityConfig, got " .. #rarity.Modifiers)
	for _, requiredId in { "SinkFlood", "WanderingGhost", "MimicDrawer", "WasherSpiral", "VendingHand" } do
		assert(byId[requiredId], "Missing required Build 3.4.5 anomaly: " .. requiredId)
	end

	local giantMod
	for _, m in rarity.Modifiers do
		if m.Id == "Giant" then giantMod = m end
	end
	assert(giantMod, "Missing Giant modifier")

	local function makeAnchor(className, allowGiant, hidden)
		local p = Instance.new("Part")
		p:SetAttribute("AnchorClass", className)
		p:SetAttribute("AllowGiant", allowGiant)
		if hidden then p:SetAttribute("Hidden", true) end
		return p
	end
	local tinyA = makeAnchor("Tiny", false, true)
	local hiddenA = makeAnchor("Hidden", false, true)
	local wallA = makeAnchor("Wall", false, false)
	local medNoGiantA = makeAnchor("Medium", false, false)
	local largeGiantA = makeAnchor("Large", true, false)
	for _, an in catalog do
		if an.IsLarge then
			assert(not spawner.SupportsAnchor(an, tinyA), an.Id .. " IsLarge allowed on Tiny")
			assert(not spawner.SupportsAnchor(an, hiddenA), an.Id .. " IsLarge allowed on Hidden")
			assert(not spawner.SupportsAnchor(an, wallA), an.Id .. " IsLarge allowed on Wall")
		end
		assert(not spawner.SupportsAnchor(an, medNoGiantA, giantMod.Id), an.Id .. " Giant allowed on AllowGiant=false")
		assert(not spawner.SupportsAnchor(an, tinyA, giantMod.Id), an.Id .. " Giant allowed on Tiny")
		assert(not spawner.SupportsAnchor(an, hiddenA, giantMod.Id), an.Id .. " Giant allowed on Hidden")
		assert(not spawner.SupportsAnchor(an, wallA, giantMod.Id), an.Id .. " Giant allowed on Wall")
	end
	assert(spawner.SupportsAnchor(byId.Pursuer or chair, largeGiantA, giantMod.Id), "Large+AllowGiant anchor must support Giant modifier")
	for _, p in { tinyA, hiddenA, wallA, medNoGiantA, largeGiantA } do p:Destroy() end
	print("[HP36] Strict anchor classes & AllowGiant rules PASS")
end

local spawnTestLocs = {
	locationsById["Hotel_Uncommon_Linen"] or loc,
	locationsById["Hotel_Uncommon_SideRoom"] or loc,
	locationsById["Hotel_Expanded_Promenade"] or loc,
}
local spawnedCombos = 0
for _, an in catalog do
	for _, m in rarity.Modifiers do
		task.wait()
		local spawned = false
		for _, candLoc in spawnTestLocs do
			local model = builder.Generate(candLoc, 7, themesConfig.ById.Classic)
			local compatible
			for _, marker in model.AnomalyAnchor:GetChildren() do
				if spawner.SupportsAnchor(an, marker, m.Id) then
					compatible = marker
					break
				end
			end
			if compatible then
				builder.Place(model, 5, false)
				local item = { Anomaly = an, Modifier = m, AnchorName = compatible.Name }
				spawner.Spawn({ Encounters = { item }, Model = model }, nil, rng)
				assert(item.Target and #item.Target:GetChildren() > 0 and item.Zone and item.Zone ~= "",
					"Failed spawning " .. an.Id .. " x " .. m.Id)
				item.Cleanup()
				model:Destroy()
				spawned = true
				spawnedCombos += 1
				break
			end
			model:Destroy()
		end
		if not spawned then
			-- Verify directly when a modifier (e.g. Giant) is intentionally forbidden on this anomaly's anchors.
			local modModule = require(server.Anomalies[an.Id])
			local container = Instance.new("Folder")
			local dummyAnchor = Instance.new("Part")
			dummyAnchor.Anchored = true
			dummyAnchor.CFrame = CFrame.new(0, 5, 0)
			dummyAnchor:SetAttribute("Kind", "Bedroom")
			dummyAnchor:SetAttribute("AnchorClass", if m.Id == "Giant" then "Large" else "Medium")
			dummyAnchor:SetAttribute("AllowGiant", m.Id == "Giant")
			dummyAnchor:SetAttribute("Zone", "test")
			local target, cleanup = modModule.Spawn({
				RoomModel = container, AnchorPoints = { dummyAnchor }, Players = {},
				Anchor = dummyAnchor, ModifierId = m.Id,
			})
			assert(target and #target:GetChildren() > 0, "Direct spawn failed for " .. an.Id .. " x " .. m.Id)
			if cleanup then cleanup() end
			dummyAnchor:Destroy()
			container:Destroy()
			spawnedCombos += 1
		end
	end
end
assert(spawnedCombos == #catalog * #rarity.Modifiers, "Incomplete anomaly x modifier matrix")
for _, name in { "101_Wardrobe", "101_UnderDesk", "101_BehindDoor", "101_FloorCorner", "101_CeilingCorner" } do
	local model = create(loc, false, true)
	local marker = model.AnomalyAnchor:FindFirstChild(name)
	local tendrils
	for _, an in catalog do
		if an.Id == "Tendrils" then tendrils = an end
	end
	if marker and tendrils then
		assert(not spawner.SupportsAnchor(chair, marker) and spawner.SupportsAnchor(tendrils, marker))
		local item = { Anomaly = tendrils, Modifier = normal, AnchorName = name }
		spawner.Spawn({ Encounters = { item }, Model = model }, nil, rng)
		assert(item.Anchor == marker and #item.Target:GetChildren() > 0)
		if name == "101_Wardrobe" then
			local wardrobe = model.Wardrobes["101"]
			assert(not wardrobe:FindFirstChild("ForceOpen") and not wardrobe.Left.Panel:FindFirstChildOfClass("PathfindingModifier"))
			model.Parent = workspace
			local origin = (wardrobe.Threshold.CFrame * CFrame.new(0, -1.15, -3)).Position
			local eye = item.Target:FindFirstChild("Eye")
			if eye then
				local hit = workspace:Raycast(origin, eye.Position - origin)
				assert(hit and hit.Instance:IsDescendantOf(wardrobe), "Closed cabinet must occlude the eyes")
			end
			doors.OpenNearby(model, wardrobe.Threshold.Position)
			task.wait(0.5)
			assert(not wardrobe:GetAttribute("Open"))
		end
		item.Cleanup()
	end
	model:Destroy()
end
print("[HP36] 13x4 (52) combinations & compact Tendrils wardrobe PASS")

-- Build 3.4.7 regressions: Studio crash seed (Hotel_Epic_Threshold 110159319), ExitPrompt, and SinkFlood blood spill.
do
	local thresh = locationsById["Hotel_Epic_Threshold"]
	assert(thresh, "Missing Hotel_Epic_Threshold location")
	local regSeeds = { 110159319, 1, 13, 42, 77, 108, 255, 1024, 9999, 54321, 77777 }
	for _, s in regSeeds do
		local m = builder.Generate(thresh, s, themesConfig.ById.Classic)
		local exitDoor = m:FindFirstChild("ExitElevator", true)
		assert(exitDoor, "Missing ExitElevator in Hotel_Epic_Threshold seed=" .. tostring(s))
		local exitPrompt = exitDoor:FindFirstChild("ExitPrompt")
		assert(exitPrompt and exitPrompt:IsA("ProximityPrompt") and exitPrompt.ClickablePrompt,
			"Missing clickable ExitPrompt on ExitElevator seed=" .. tostring(s))
		m:Destroy()
	end
	print("[HP34.7] Hotel_Epic_Threshold crash seed=110159319 + 10 seeds & ExitPrompt PASS")

	-- SinkFlood dry start, real recessed sink, countertop overflow & open-door corridor spill verification.
	local sinkModel = create(loc, false, true)
	local sinkAnchor = sinkModel.AnomalyAnchor:FindFirstChild("Bathroom_Sink")
	local sinkFloodCfg
	for _, an in catalog do
		if an.Id == "SinkFlood" then sinkFloodCfg = an end
	end
	assert(sinkAnchor and sinkFloodCfg, "Missing Bathroom_Sink anchor or SinkFlood config")

	-- Verify real recessed sink geometry in bathroom.
	local counterLeft = sinkModel:FindFirstChild("CounterLeft", true)
	local counterRight = sinkModel:FindFirstChild("CounterRight", true)
	local counterFront = sinkModel:FindFirstChild("CounterFront", true)
	local counterBack = sinkModel:FindFirstChild("CounterBack", true)
	local bowlBottom = sinkModel:FindFirstChild("BowlBottom", true)
	assert(counterLeft and counterRight and counterFront and counterBack and bowlBottom,
		"Bathroom vanity must have cutout CounterLeft/Right/Front/Back and recessed BowlBottom")
	assert(bowlBottom.Position.Y < counterFront.Position.Y - 0.35,
		string.format("BowlBottom (%.2f) must be recessed >0.35 studs below CounterFront (%.2f)",
			bowlBottom.Position.Y, counterFront.Position.Y))

	local item = { Anomaly = sinkFloodCfg, Modifier = normal, AnchorName = "Bathroom_Sink" }
	spawner.Spawn({ Encounters = { item }, Model = sinkModel }, nil, rng)
	local target = item.Target
	local sensor = target and target:FindFirstChild("FaucetSensor")
	local basinBlood = target and target:FindFirstChild("BasinBlood")
	local counterPool = target and target:FindFirstChild("CounterBloodPool")
	local pool = target and target:FindFirstChild("RoomBloodPool")
	local spill = target and target:FindFirstChild("CorridorBloodSpill")
	assert(sensor and sensor.CanQuery == true, "SinkFlood must create queryable FaucetSensor")
	assert(basinBlood and counterPool and pool and spill,
		"SinkFlood must create BasinBlood, CounterBloodPool, RoomBloodPool and CorridorBloodSpill")
	assert(not target:FindFirstChild("OverflowSheet"), "SinkFlood must not emit flat OverflowSheet rectangle")
	assert(not target:FindFirstChild("OverflowRill1"), "SinkFlood must not emit legacy OverflowRill1 stick")
	assert(basinBlood.Transparency == 1 and counterPool.Transparency == 1 and pool.Transparency == 1 and spill.Transparency == 1,
		"SinkFlood must start 100% dry immediately after spawn")
	task.wait(0.25)
	assert(basinBlood.Transparency == 1 and counterPool.Transparency == 1 and pool.Transparency == 1 and spill.Transparency == 1,
		"SinkFlood must stay 100% dry before FloodTriggered is set")

	local faucet = sinkModel:FindFirstChild("SinkFaucet", true)
	assert(faucet, "Missing SinkFaucet in bathroom")
	local roomOrigin = target:GetAttribute("WorldRoomOrigin")
	if typeof(roomOrigin) ~= "CFrame" then
		local relOrigin = faucet:GetAttribute("RoomOriginRel")
		assert(typeof(relOrigin) == "CFrame", "SinkFaucet must carry RoomOriginRel attribute")
		roomOrigin = (faucet.CFrame * CFrame.new(0, -3.21, -0.72)) * relOrigin
	end
	assert(typeof(roomOrigin) == "CFrame", "SinkFlood must expose WorldRoomOrigin CFrame")
	assert((basinBlood.Position - faucet.Position).Magnitude < 3.0,
		string.format("BasinBlood (%.2f studs from faucet) drifted after PivotTo!", (basinBlood.Position - faucet.Position).Magnitude))

	local doorsFolder = sinkModel:FindFirstChild("Doors")
	local bathDoor = nil
	if doorsFolder then
		local bestDist = 5.0
		for _, child in doorsFolder:GetChildren() do
			if child:IsA("Model") then
				local ref = child:FindFirstChild("Threshold") or child.PrimaryPart
				local pos = if ref then ref.Position else child:GetPivot().Position
				local dist = (pos - roomOrigin.Position).Magnitude
				if dist <= bestDist then
					bathDoor, bestDist = child, dist
				end
			end
		end
	end
	if bathDoor then
		bathDoor:SetAttribute("Open", true)
	end

	faucet:SetAttribute("FloodTriggered", true)
	local deadline = os.clock() + 10.0
	local relSpill = roomOrigin:PointToObjectSpace(spill.Position)
	while os.clock() < deadline do
		relSpill = roomOrigin:PointToObjectSpace(spill.Position)
		if counterPool.Transparency < 0.8 and pool.Transparency < 0.8 and spill.Transparency < 0.8 and relSpill.Z < -3.0 then
			break
		end
		task.wait(0.2)
	end
	assert(counterPool.Transparency < 0.8 and pool.Transparency < 0.8 and spill.Transparency < 0.8,
		"SinkFlood CounterBloodPool, RoomBloodPool and CorridorBloodSpill must become visible after trigger")
	assert(counterPool.Color.R > counterPool.Color.B * 2.5, "SinkFlood CounterBloodPool must be crimson blood, got " .. tostring(counterPool.Color))
	assert(pool.Color.R > pool.Color.B * 2.5, "SinkFlood RoomBloodPool must be crimson blood, got " .. tostring(pool.Color))
	assert(spill.Color.R > spill.Color.B * 2.5, "SinkFlood CorridorBloodSpill must be crimson blood, got " .. tostring(spill.Color))
	assert(target:FindFirstChild("CorridorBloodLobeL") and target:FindFirstChild("CorridorBloodLobeR"),
		"SinkFlood must create CorridorBloodLobeL and CorridorBloodLobeR")
	assert(relSpill.Z < -1.5 and relSpill.Z > -11.0,
		"CorridorBloodSpill must spill well into open corridor (-11.0 < z < -1.5), got z=" .. tostring(relSpill.Z))
	item.Cleanup()
	assert(faucet:GetAttribute("FloodAnomaly") == false and faucet:GetAttribute("FloodTriggered") == false and faucet:GetAttribute("FloodActive") == false,
		"SinkFlood cleanup must reset FloodAnomaly, FloodTriggered and FloodActive")
	sinkModel:Destroy()
	print("[HP34.7] SinkFlood recessed basin, dry start, countertop overflow & open-door corridor spill PASS")
end

-- Build 3.4.9: Stairwell WallBand seal, FirstPersonViewmodel module, distinct PromptAnim & real 3D TargetPrimary/TargetSecondary coverage.
do
	local clientScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	local clientFolder = clientScripts and clientScripts:FindFirstChild("Client")
	assert(clientFolder and clientFolder:FindFirstChild("FirstPersonViewmodel"),
		"Missing StarterPlayerScripts.Client.FirstPersonViewmodel module")

	local seenAnims = {}
	local sawWallBand = false
	for seed = 1, 20 do
		if seed % 4 == 0 then task.wait() end
		local m = builder.Generate(locationsById["Hotel_Uncommon_Linen"] or loc, seed, themesConfig.ById.Classic)
		builder.Place(m, 5, false)
		local stairs = m:FindFirstChild("Stairs")
		if stairs then
			local band = stairs:FindFirstChild("WallBand")
			assert(band and band:IsA("BasePart") and band.Size.Y >= 0.99,
				"StairBuilder must emit WallBand sealing the Y in [10..11] stairwell gap")
			sawWallBand = true
		end
		for _, desc in m:GetDescendants() do
			if not desc:IsA("ProximityPrompt") then continue end
			local anim = desc:GetAttribute("PromptAnim")
			if typeof(anim) ~= "string" or anim == "" then continue end
			seenAnims[anim] = (seenAnims[anim] or 0) + 1
			local t1 = desc:FindFirstChild("TargetPrimary")
			local t2 = desc:FindFirstChild("TargetSecondary")
			assert(t1 and t1:IsA("ObjectValue") and t1.Value ~= nil,
				"Prompt missing TargetPrimary for PromptAnim='" .. anim .. "' on " .. desc:GetFullName())
			if anim == "Door" then
				assert(t1.Value:IsA("BasePart") and t1.Value.Name == "Handle", "Door TargetPrimary must be Handle")
				assert(t1.Value:FindFirstChild("GripFront") and t1.Value:FindFirstChild("GripBack"),
					"Door Handle must carry GripFront and GripBack attachments")
			elseif anim == "Wardrobe" then
				assert(t1.Value.Name == "Handle" and t2 and t2.Value and t2.Value.Name == "Handle",
					"Wardrobe must expose both left and right Handle targets")
			elseif anim == "Curtains" then
				assert(t1.Value:IsA("Attachment") and t1.Value.Name == "CurtainGrip"
					and t2 and t2.Value and t2.Value:IsA("Attachment") and t2.Value.Name == "CurtainGrip",
					"Curtains must expose both left and right CurtainGrip attachments")
			elseif anim == "ShowerCurtain" then
				assert(t1.Value:IsA("Attachment") and t1.Value.Name == "CurtainGrip",
					"ShowerCurtain must expose CurtainGrip attachment")
			end
		end
		m:Destroy()
	end
	assert(sawWallBand, "Expected at least one Stairs WallBand check")
	for _, requiredAnim in { "Door", "Wardrobe", "Curtains", "ShowerCurtain", "LightSwitch", "ReceptionBell", "SinkFaucet", "TableLamp", "Drawer", "Quick" } do
		assert((seenAnims[requiredAnim] or 0) > 0, "Missing PromptAnim '" .. requiredAnim .. "' across generated hotel prompts")
	end
	print(string.format("[HP34.9] WallBand, FirstPersonViewmodel & 3D IK targets PASS (Door=%d Wardrobe=%d Curtains=%d Shower=%d Switch=%d Bell=%d Faucet=%d Lamp=%d Drawer=%d Vending=%d)",
		seenAnims.Door or 0, seenAnims.Wardrobe or 0, seenAnims.Curtains or 0, seenAnims.ShowerCurtain or 0,
		seenAnims.LightSwitch or 0, seenAnims.ReceptionBell or 0, seenAnims.SinkFaucet or 0,
		seenAnims.TableLamp or 0, seenAnims.Drawer or 0, seenAnims.VendingButton or 0))
end

-- Build 3.4.11: Multi-Scan Combo (1..6+) exact payout matching & mobile Pursuer/WanderingGhost actual-position RoomMult.
do
	local expectedCombo = { [1] = 1.0, [2] = 1.25, [3] = 1.5, [4] = 2.0, [5] = 2.5, [6] = 3.0, [7] = 3.0 }
	for count, mult in expectedCombo do
		assert(prog.ComboMult(count) == mult,
			string.format("ComboMult(%d) expected %g, got %g", count, mult, prog.ComboMult(count)))
		local testData = { Cash = 0, XP = 0, Prestige = 0, BestStreak = 0, Index = { Anomalies = {}, Locations = {}, Themes = {} }, Upgrades = { LuckLevel = 0 } }
		local testRoom = { Location = loc, Theme = themesConfig.ById.Classic, Found = count, HasKey = false }
		local testItem = { Anomaly = chair, Modifier = normal, CapturedRoomMult = 1.0, CapturedRoomName = nil }
		local bd = prog.Breakdown(testData, testRoom, 0, testItem)
		local foundComboChip = nil
		local product = bd.Base
		for _, step in bd.Steps do
			product *= step.Mult
			if step.Label == "MULTI-SCAN COMBO" then foundComboChip = step end
		end
		if count == 1 then
			assert(not foundComboChip, "1 anomaly must NOT show MULTI-SCAN COMBO chip")
		else
			assert(foundComboChip and foundComboChip.Mult == mult,
				string.format("Expected MULTI-SCAN COMBO ×%g for %d anomalies", mult, count))
		end
		assert(bd.Total == math.round(product),
			string.format("Breakdown.Total (%d) must equal math.round(product=%g) for %d anomalies", bd.Total, product, count))
	end

	-- Verify mobile anomalies (Pursuer / WanderingGhost) use ACTUAL world position, NOT Backrooms spawn anchor!
	local backroomsLoc = locationsById["Hotel_Expanded_Promenade"] or loc
	local brModel = builder.Generate(backroomsLoc, 1, themesConfig.ById.Classic)
	local brDoor = brModel.Doors:FindFirstChild("Backrooms")
	assert(brDoor and brDoor:GetAttribute("RoomKind") == "Backrooms", "Missing Backrooms door metadata")
	local brInsidePos = (brDoor.Threshold.CFrame * CFrame.new(0, 0, 12)).Position
	local corrPos = brModel.EntryPivot.CFrame.Position

	local specialKinds = { Backrooms = true, Poolrooms = true, Radiation = true, Rift = true, Void = true }
	for _, marker in brModel.AnomalyAnchor:GetChildren() do
		local k = marker:GetAttribute("Kind")
		if specialKinds[k] then
			local posMult = prog.RoomAtPosition(brModel, marker.Position)
			assert(posMult >= 2.5, "Special-wing anchor " .. marker.Name .. " (Kind=" .. tostring(k) .. ") lies outside its wing bounds!")
		end
	end

	local pursuerCfg, ghostCfg
	for _, an in catalog do
		if an.Id == "Pursuer" then pursuerCfg = an end
		if an.Id == "WanderingGhost" then ghostCfg = an end
	end
	local brAnchor = brModel.AnomalyAnchor:FindFirstChild("Backrooms") or brModel.AnomalyAnchor:GetChildren()[1]
	for _, mobileCfg in { pursuerCfg, ghostCfg } do
		if mobileCfg and brAnchor then
			local dummy = Instance.new("Model")
			local p = Instance.new("Part")
			p.Anchored = true
			p.CFrame = CFrame.new(brInsidePos)
			p.Parent = dummy
			dummy.PrimaryPart = p
			dummy.Parent = brModel
			local mItem = { Anomaly = mobileCfg, Modifier = normal, Anchor = brAnchor, Target = p }
			local inMult, inName = prog.RoomMult(mItem, brModel)
			assert(inMult == 2.5 and inName == "BACKROOMS",
				mobileCfg.Id .. " inside Backrooms must yield 2.5 BACKROOMS, got " .. tostring(inMult))
			p.CFrame = CFrame.new(corrPos)
			local outMult, outName = prog.RoomMult(mItem, brModel)
			assert(outMult == 1.0 and outName == nil,
				mobileCfg.Id .. " in ordinary corridor must yield 1.0 (no false Backrooms bonus), got " .. tostring(outMult))
			dummy:Destroy()
		end
	end
	brModel:Destroy()
	print("[HP34.11] Multi-Scan Combo (1..6+) & mobile actual-position RoomMult PASS")
end
