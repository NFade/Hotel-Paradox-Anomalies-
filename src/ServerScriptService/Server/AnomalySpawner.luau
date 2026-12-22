local doors = require(script.Parent.Doors)
local sharedConfigs = game:GetService("ReplicatedStorage").Shared.Configs
local anomaliesConfig = require(sharedConfigs.AnomaliesConfig)
local rarityConfig = require(sharedConfigs.RarityConfig)
local anomalies = {}
for _, entry in anomaliesConfig do
	local mod = script.Parent.Anomalies:FindFirstChild(entry.Id)
	if mod then
		anomalies[entry.Id] = require(mod)
	end
end

local SMALL_CLASSES = { Tiny = true, Hidden = true, Wall = true }
local GIANT_SCALES = {
	ThirteenthHour = 1.3,
	Pursuer = 1.06,
	InvertedChair = 1.15,
	ExtraDoor = 1.12,
	Ghost = 1.2,
	WanderingGhost = 1.18,
	Entity = 1.12,
	FaultyLight = 1.36,
	SinkFlood = 1.22,
	WasherSpiral = 1.18,
	VendingHand = 1.2,
	MimicDrawer = 1.12,
}

local function getAttr(anchor, key)
	if typeof(anchor) == "Instance" then
		return anchor:GetAttribute(key)
	end
	return anchor and anchor[key]
end

local function listContains(list, value)
	if not list or value == nil then return false end
	if list[value] == true then return true end
	for _, entry in list do
		if entry == value then return true end
	end
	return false
end

local function matchesPreferred(preferred, kind, zone)
	if not preferred then return false end
	if kind and listContains(preferred, kind) then return true end
	if type(zone) == "string" then
		if listContains(preferred, zone) then return true end
		for k, v in preferred do
			local target = if type(k) == "string" and v == true then k elseif type(v) == "string" then v else nil
			if target and string.find(zone, target, 1, true) then
				return true
			end
		end
	end
	return false
end

local function matchesRequiredKind(requiredKind, kind, zone)
	if not requiredKind then return true end
	if kind == requiredKind then return true end
	if type(zone) == "string" and string.find(zone, requiredKind, 1, true) then return true end
	return false
end

local function isGiantSafeAnchor(anchor)
	local isHidden = getAttr(anchor, "Hidden") == true
	local anchorClass = getAttr(anchor, "AnchorClass") or (if isHidden then "Hidden" else "Medium")
	local allowGiant = getAttr(anchor, "AllowGiant")
	return allowGiant == true and not isHidden and not SMALL_CLASSES[anchorClass]
end

local function applyModifier(model, id, anchor)
	if not model then return end
	if id == "Giant" then
		if not isGiantSafeAnchor(anchor) then return end
		-- Keep a clear head under the 7.9 stud lintel and 9.4 stud lamps.
		model:ScaleTo(GIANT_SCALES[model.Name] or 1.35)
	elseif id == "Phantom" then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 0.5
				p.Color = Color3.fromHex("A482FF")
			end
		end
	elseif id == "Rainbow" then
		local pieces = {}
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then table.insert(pieces, p) end
		end
		for i, p in pieces do
			p.Color = Color3.fromHSV((i - 1) / math.max(1, #pieces), 0.86, 1)
		end
	end
end

local Spawner = {}

function Spawner.SupportsAnchor(anomalyCfg, anchor, modifierId, ignoreRequiredKind)
	if not anomalyCfg or not anchor then return false end
	local isHidden = getAttr(anchor, "Hidden") == true
	local anchorClass = getAttr(anchor, "AnchorClass") or (if isHidden then "Hidden" else "Medium")
	local allowGiant = getAttr(anchor, "AllowGiant")
	local allowed = anomalyCfg.AllowedClasses

	if modifierId == "Giant" then
		if allowGiant ~= true or isHidden or SMALL_CLASSES[anchorClass] then
			return false
		end
	end

	if anomalyCfg.IsLarge then
		local ambush = anomalyCfg.Id == "Pursuer" and getAttr(anchor, "AllowPursuer") == true
		if isHidden or SMALL_CLASSES[anchorClass] or (allowGiant == false and not ambush) then
			return false
		end
	end

	if allowed then
		if not listContains(allowed, anchorClass) then
			return false
		end
	end

	if isHidden and not anomalyCfg.HiddenAnchors and not (allowed and listContains(allowed, anchorClass)) then
		return false
	end

	if not ignoreRequiredKind and anomalyCfg.RequiredKind then
		if not matchesRequiredKind(anomalyCfg.RequiredKind, getAttr(anchor, "Kind"), getAttr(anchor, "Zone")) then
			return false
		end
	end

	return true
end

function Spawner.HintZone(model, anchor)
	local doorId = getAttr(anchor, "RevealDoor")
	local door = doorId and model:FindFirstChild("Doors") and model.Doors:FindFirstChild(doorId)
	if door and not door:GetAttribute("Revealed") then return getAttr(anchor, "PublicZone") end
	return getAttr(anchor, "Zone")
end

local function collectCandidates(available, item, level, modId, ignoreRequiredKind)
	local candidates, giantPreferred, preferred = {}, {}, {}
	local anomalyCfg = item.Anomaly
	for _, marker in available do
		if not Spawner.SupportsAnchor(anomalyCfg, marker, modId, ignoreRequiredKind) then continue end
		if level and getAttr(marker, "Level") ~= level then continue end
		table.insert(candidates, marker)
		if anomalyCfg.IsLarge and (getAttr(marker, "AllowGiant") == true or getAttr(marker, "AnchorClass") == "Large") then
			table.insert(giantPreferred, marker)
		end
	end
	local pool = if #giantPreferred > 0 then giantPreferred else candidates
	for _, marker in pool do
		if matchesPreferred(anomalyCfg.PreferredZones, getAttr(marker, "Kind"), getAttr(marker, "Zone")) then
			table.insert(preferred, marker)
		end
	end
	return pool, preferred
end

local function choose(available, item, level, rng)
	local modId = item.Modifier and item.Modifier.Id
	if item.AnchorName then
		for _, marker in available do
			if marker.Name ~= item.AnchorName then continue end
			if Spawner.SupportsAnchor(item.Anomaly, marker, modId) then
				return marker
			end
			if item.Anomaly.RequiredKind and Spawner.SupportsAnchor(item.Anomaly, marker, modId, true) then
				return marker
			end
			return nil
		end
		return nil
	end

	local pool, preferred = collectCandidates(available, item, level, modId, false)
	if #pool == 0 and level ~= nil then
		pool, preferred = collectCandidates(available, item, nil, modId, false)
	end
	if #pool == 0 and item.Anomaly.RequiredKind then
		pool, preferred = collectCandidates(available, item, level, modId, true)
		if #pool == 0 and level ~= nil then
			pool, preferred = collectCandidates(available, item, nil, modId, true)
		end
	end
	if #pool == 0 then return nil end

	local selected = if #preferred > 0 and rng:NextNumber() < 0.72 then preferred else pool
	return selected[rng:NextInteger(1, #selected)]
end

local function canUseGiant(available, item)
	for _, marker in available do
		if item.AnchorName and marker.Name ~= item.AnchorName then continue end
		if Spawner.SupportsAnchor(item.Anomaly, marker, "Giant") then
			return true
		end
		if item.Anomaly.RequiredKind and Spawner.SupportsAnchor(item.Anomaly, marker, "Giant", true) then
			return true
		end
	end
	return false
end

function Spawner.Spawn(room, player, rng)
	local available = room.Model.AnomalyAnchor:GetChildren()
	local targets = Instance.new("Folder")
	targets.Name = "Anomalies"
	targets.Parent = room.Model
	local spawned = {}

	for index, item in room.Encounters do
		local mod = anomalies[item.Anomaly.Id]
		if not mod then
			warn("Anomaly module missing for " .. tostring(item.Anomaly.Id))
			continue
		end

		-- Gracefully downgrade Giant if no valid AllowGiant anchor remains.
		if item.Modifier and item.Modifier.Id == "Giant" and not canUseGiant(available, item) then
			item.Modifier = rarityConfig.Modifiers[1]
		end

		-- Split the first pair across floors when anchors permit. Previews can pin anchors.
		local prevLevel = spawned[1] and spawned[1].Level
		local level = if index == 2 and prevLevel and not item.AnchorName then 3 - prevLevel else nil
		local anchor = choose(available, item, level, rng)
		if not anchor then
			if item.AnchorName then
				error("Missing or incompatible anomaly anchor: " .. tostring(item.AnchorName))
			end
			-- Room exhausted of compatible anchors: trim extra encounters cleanly.
			if #spawned >= 1 then
				continue
			end
			-- Last-resort safety for index 1: allow any non-hidden anchor for non-large anomalies.
			if not item.Anomaly.IsLarge then
				for _, marker in available do
					if not getAttr(marker, "Hidden") then
						anchor = marker
						break
					end
				end
			end
			if not anchor then
				assert(#available > 0, "Room has no anomaly anchors")
				anchor = available[1]
			end
		end

		local roomKey = getAttr(anchor, "RoomKey")
		for i = #available, 1, -1 do
			local candidate = available[i]
			if candidate == anchor or (roomKey ~= nil and getAttr(candidate, "RoomKey") == roomKey) then
				table.remove(available, i)
			end
		end

		item.Anchor = anchor
		item.Level = getAttr(anchor, "Level")
		item.Zone = getAttr(anchor, "Zone")
		item.Target, item.Cleanup = mod.Spawn({
			RoomModel = targets,
			RoomRoot = room.Model,
			AnchorPoints = available,
			Players = { player },
			Anchor = anchor,
			ModifierId = item.Modifier.Id,
		})
		applyModifier(item.Target, item.Modifier.Id, anchor)
		local revealDoor = getAttr(anchor, "RevealDoor")
		if revealDoor then
			local doorsFolder = room.Model:FindFirstChild("Doors")
			local door = doorsFolder and doorsFolder:FindFirstChild(revealDoor)
			if door then doors.RevealLights(door, item.Target) end
		end
		if item.Anomaly.Hazard then room.Hazard = item end
		table.insert(spawned, item)
	end

	room.Encounters = spawned
end

return Spawner
