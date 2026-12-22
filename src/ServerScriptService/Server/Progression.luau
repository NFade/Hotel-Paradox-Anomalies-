local configs = game:GetService("ReplicatedStorage").Shared.Configs
local config = require(configs.UpgradesConfig)
local rarity = require(configs.RarityConfig)
local catalog = require(configs.IndexCatalog)
local quests = require(script.Parent.QuestsManager)
local Progression = {}

function Progression.Slots(prestige)
	local count = 0
	for _, threshold in config.VaultRequirements do
		if prestige >= threshold then count += 1 end
	end
	return count
end

function Progression.Luck(data, member, streak)
	local count, sets = catalog.Progress(data.Index)
	return config.TotalLuck(data.Upgrades.LuckLevel, data.Prestige, member, count, streak, sets * catalog.SetBonus)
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

function Progression.Reconcile(index)
	index.Rooms = index.Rooms or {}
	index.Modifiers = index.Modifiers or {}
	for id, entry in index.Themes do
		if entry == true then index.Themes[id] = { Count = 1 } end
	end
	-- Old profiles only know which modifiers were seen per species.
	if not index.MigratedCounts then
		for _, entry in index.Anomalies do
			for id in entry.Modifiers or {} do
				local record = index.Modifiers[id] or { Count = 0 }
				record.Count += 1
				index.Modifiers[id] = record
			end
		end
		index.MigratedCounts = true
	end
end

local function discover(data, tab, id, modifier)
	if not id or not catalog.ByKey[tab .. "/" .. id] then return false end
	local entries = data.Index[tab]
	local entry = entries[id] or { Count = 0 }
	entry.Discovered = true
	entry.Count += 1
	if modifier then
		entry.Modifiers = entry.Modifiers or {}
		entry.Modifiers[modifier] = true
	end
	entries[id] = entry
	if entry.Count == 1 then quests.Advance(data, "Entry") end
	return entry.Count == 1
end

function Progression.Log(data, anomaly, modifier, roomId)
	local fresh = discover(data, "Anomalies", anomaly.Id, modifier.Id)
	discover(data, "Modifiers", modifier.Id)
	discover(data, "Rooms", roomId, modifier.Id)
	return fresh
end

function Progression.ComboMult(count)
	return config.MultiScanMult(count)
end

-- Resolve actual room/wing multiplier from a world position using exact door Threshold frames & room bounds.
function Progression.RoomAtPosition(roomModel, worldPos)
	local doorsFolder = roomModel and roomModel:FindFirstChild("Doors")
	if not doorsFolder or typeof(worldPos) ~= "Vector3" then
		return 1.0, nil
	end
	for _, door in doorsFolder:GetChildren() do
		local threshold = door:FindFirstChild("Threshold")
		local kind = door:GetAttribute("RoomKind")
		local width = tonumber(door:GetAttribute("RoomWidth"))
		local depth = tonumber(door:GetAttribute("RoomDepth"))
		if threshold and threshold:IsA("BasePart") and kind and width and depth then
			local lp = threshold.CFrame:PointToObjectSpace(worldPos)
			-- Threshold sits at fOut * CF(0, 3.9, 0) with +Z pointing into the room.
			if lp.Z >= 0.5 and lp.Z <= depth and math.abs(lp.X) <= width * 0.5 and lp.Y >= -7.2 and lp.Y <= 6.5 then
				local variant = door:GetAttribute("RoomVariant")
				local id = if variant and rarity.RoomPay[variant] then variant else kind
				return rarity.RoomPay[id] or 1, rarity.RoomNames[id], id
			end
		end
	end
	return 1.0, nil
end

function Progression.RoomMult(item, roomModel, worldPos)
	if not item then return 1.0, nil end
	if item.CapturedRoomMult ~= nil then
		return item.CapturedRoomMult, item.CapturedRoomName, item.CapturedRoomId
	end
	local isMobile = item.Anomaly and (item.Anomaly.Hazard == true or item.Anomaly.Patrol == true)
	if isMobile then
		local target = item.Target
		local pos = worldPos or (target and target:IsA("PVInstance") and target:GetPivot().Position)
		local model = roomModel or (target and target.Parent and target.Parent.Parent)
		if model and pos then
			return Progression.RoomAtPosition(model, pos)
		end
		return 1.0, nil
	end
	local anchor = item.Anchor
	if not anchor then return 1.0, nil end
	local variant = anchor:GetAttribute("RoomVariant")
	local kind = anchor:GetAttribute("Kind")
	-- Hidden furniture anchors have a hiding-place kind, not a room variant.
	if not variant and roomModel and not rarity.RoomNames[kind] then
		local pay, name, id = Progression.RoomAtPosition(roomModel, anchor.Position)
		if id then return pay, name, id end
	end
	local id = if variant and rarity.RoomPay[variant] then variant else kind
	return rarity.RoomPay[id] or 1, rarity.RoomNames[id], id
end

local function computeBreakdown(data, room, streak, item, skipCombo)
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

	local roomMult, roomName = Progression.RoomMult(item, room and room.Model)
	if roomMult > 1 then
		push(roomMult, roomName or "SPECIAL", "", "69CBFF")
	end

	local foundCount = (room and room.Found) or 1
	local comboMult = if skipCombo then 1 else Progression.ComboMult(foundCount)
	if comboMult > 1 then
		push(comboMult, "MULTI-SCAN COMBO", tostring(foundCount) .. " ANOMALIES", "FF9F43")
	end

	if room.HasKey then
		push(config.KeyMult, "GOLDEN KEY", "", "FFD66E")
	end

	if item and item.Anomaly.Hazard then
		push(config.HazardMult, "HAZARD", "", "FF6088")
	end

	-- Capture the find before personal cash boosts and rounding.
	local find = item and {
		TotalMult = pay / config.BaseCash,
		AnomalyId = item.Anomaly.Id, AnomalyName = item.Anomaly.Name,
		AnomalyTier = item.Anomaly.Tier, AnomalyMult = item.Anomaly.Pay,
		ModId = item.Modifier.Id, ModMult = item.Modifier.Pay,
		LocationName = room.Location.Name, LocationMult = locMult,
		ThemeName = if room.Theme then room.Theme.Name else "Classic", ThemeMult = themeMult,
		RoomName = roomName or "Коридор", RoomMult = roomMult,
		HasKey = room.HasKey == true, KeyMult = if room.HasKey then config.KeyMult else 1,
		Hazard = item.Anomaly.Hazard == true, HazardMult = if item.Anomaly.Hazard then config.HazardMult else 1,
		ComboCount = foundCount, ComboMult = comboMult, Cash = item.PaidCash or 0,
	}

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
	}, find
end

-- Every find competes independently with the floor's current key and combo.
-- Cash tracks the actual credit (bonus on scan, main award on exit).
function Progression.RecordBest(data, room)
	if room.Mode == "Preview" or not room.FirstFound then return end
	local function consider(item)
		local _, _, find = computeBreakdown(data, room, 0, item, false)
		local best = data.Index.BestFind
		if not best or find.TotalMult > best.TotalMult then
			data.Index.BestFind = find
			item.Record = find
		elseif best == item.Record then
			best.Cash = find.Cash
		end
	end
	consider(room.FirstFound)
	for _, item in room.Encounters or {} do
		if item.Found and item ~= room.FirstFound then consider(item) end
	end
end

function Progression.Breakdown(data, room, streak, item)
	local _, breakdown = computeBreakdown(data, room, streak, item, false)
	return breakdown
end

local function payout(data, room, streak, item)
	local pay = computeBreakdown(data, room, streak, item, true)
	return pay
end

function Progression.Bonus(data, room, streak, item)
	local cash = math.round(payout(data, room, streak, item) * 0.5)
	local xp = math.round(config.BaseXP * 0.5)
	data.Cash += cash
	data.XP += xp
	item.PaidCash = cash
	return cash, xp
end

function Progression.Reward(data, room, streak)
	local breakdown = Progression.Breakdown(data, room, streak, room.FirstFound)
	local cash = breakdown.Total
	data.Cash += cash
	data.XP += config.BaseXP
	if room.FirstFound then room.FirstFound.PaidCash = cash end
	Progression.RecordBest(data, room)
	if not room.Vault then data.BestStreak = math.max(data.BestStreak, streak + 1) end
	data.Index.Locations[room.Location.Id] = true
	if room.Theme then
		data.Index.Themes = data.Index.Themes or {}
		discover(data, "Themes", room.Theme.Id, room.FirstFound and room.FirstFound.Modifier.Id)
	end
	return cash, breakdown
end

return Progression
