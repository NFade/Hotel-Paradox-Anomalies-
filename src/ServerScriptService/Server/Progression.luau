local configs = game:GetService("ReplicatedStorage").Shared.Configs
local config = require(configs.UpgradesConfig)
local rarity = require(configs.RarityConfig)
local Progression = {}

function Progression.Slots(prestige)
	local count = 0
	for _, threshold in config.VaultRequirements do
		if prestige >= threshold then count += 1 end
	end
	return count
end

function Progression.Luck(data, member, streak)
	local count = 0
	for _ in data.Index.Anomalies do count += 1 end
	return config.TotalLuck(data.Upgrades.LuckLevel, data.Prestige, member, count, streak)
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

function Progression.Log(data, anomaly, modifier)
	local entries = data.Index.Anomalies
	local entry = entries[anomaly.Id] or { Discovered = true, Count = 0, Modifiers = {} }
	entry.Count += 1
	entry.Modifiers[modifier.Id] = true
	entries[anomaly.Id] = entry
	return entry.Count == 1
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
				local pay = rarity.RoomPay[kind] or (variant and rarity.RoomPay[variant]) or 1.0
				local name = rarity.RoomNames[kind] or (variant and rarity.RoomNames[variant])
				return pay, name
			end
		end
	end
	return 1.0, nil
end

function Progression.RoomMult(item, roomModel, worldPos)
	if not item then return 1.0, nil end
	if item.CapturedRoomMult ~= nil then
		return item.CapturedRoomMult, item.CapturedRoomName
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
	if variant and rarity.RoomPay[variant] and rarity.RoomPay[variant] > 1 then
		return rarity.RoomPay[variant], rarity.RoomNames[variant]
	end
	local pay = rarity.RoomPay[kind]
	if pay then return pay, rarity.RoomNames[kind] end
	if variant and rarity.RoomPay[variant] then
		return rarity.RoomPay[variant], rarity.RoomNames[variant]
	end
	return 1.0, rarity.RoomNames[kind]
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
	}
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
	return cash, xp
end

function Progression.Reward(data, room, streak)
	local breakdown = Progression.Breakdown(data, room, streak, room.FirstFound)
	local cash = breakdown.Total
	data.Cash += cash
	data.XP += config.BaseXP
	if not room.Vault then data.BestStreak = math.max(data.BestStreak, streak + 1) end
	data.Index.Locations[room.Location.Id] = true
	if room.Theme then
		data.Index.Themes = data.Index.Themes or {}
		data.Index.Themes[room.Theme.Id] = true
	end
	return cash, breakdown
end

return Progression
