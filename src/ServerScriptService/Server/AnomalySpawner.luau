local doors = require(script.Parent.Doors)
local anomalies = {}
for _, entry in require(game:GetService("ReplicatedStorage").Shared.Configs.AnomaliesConfig) do
	anomalies[entry.Id] = require(script.Parent.Anomalies[entry.Id])
end

local function applyModifier(model, id, hidden)
	if id == "Giant" then
		-- Keep a clear head under the 7.9 stud lintel and 9.4 stud lamps.
		local scales = { ThirteenthHour = 1.3, Pursuer = 1.06, InvertedChair = 1.15, ExtraDoor = 1.12, Ghost = 1.2, Entity = 1.12, FaultyLight = 1.36 }
		model:ScaleTo(if hidden then 1.15 else scales[model.Name] or 1.5)
	elseif id == "Phantom" then
		for _, p in model:GetChildren() do
			p.Transparency = 0.5
			p.Color = Color3.fromHex("A482FF")
			p.Material = Enum.Material.Neon
		end
	elseif id == "Rainbow" then
		local pieces = model:GetChildren()
		for i, p in pieces do
			p.Color = Color3.fromHSV((i-1)/#pieces, 0.86, 1)
			p.Material = Enum.Material.Neon
		end
	end
end

local Spawner = {}

function Spawner.SupportsAnchor(anomaly, anchor)
	return not anchor:GetAttribute("Hidden") or anomaly.HiddenAnchors == true
end

function Spawner.HintZone(model, anchor)
	local doorId = anchor:GetAttribute("RevealDoor")
	local door = doorId and model.Doors:FindFirstChild(doorId)
	if door and not door:GetAttribute("Revealed") then return anchor:GetAttribute("PublicZone") end
	return anchor:GetAttribute("Zone")
end

local function choose(available, item, level, rng)
	local candidates, preferred = {}, {}
	for _, marker in available do
		if not Spawner.SupportsAnchor(item.Anomaly,marker) then continue end
		if item.AnchorName then
			if marker.Name == item.AnchorName then return marker end
			continue
		end
		if level and marker:GetAttribute("Level") ~= level then continue end
		table.insert(candidates,marker)
		local zones = item.Anomaly.PreferredZones
		if zones and zones[marker:GetAttribute("Kind")] then table.insert(preferred,marker) end
	end
	assert(#candidates > 0, "Missing or duplicate anomaly anchor")
	local pool = if #preferred > 0 and rng:NextNumber() < 0.68 then preferred else candidates
	return pool[rng:NextInteger(1,#pool)]
end

function Spawner.Spawn(room, player, rng)
	local available = room.Model.AnomalyAnchor:GetChildren()
	local targets = Instance.new("Folder")
	targets.Name = "Anomalies"
	targets.Parent = room.Model
	for index, item in room.Encounters do
		-- Split the first pair across floors. Previews can pin both anchors.
		local level = if index == 2 then 3-room.Encounters[1].Level else nil
		local anchor = choose(available,item,level,rng)
		local roomKey = anchor:GetAttribute("RoomKey")
		for i = #available, 1, -1 do
			if available[i]:GetAttribute("RoomKey") == roomKey then table.remove(available,i) end
		end
		item.Anchor = anchor
		item.Level = anchor:GetAttribute("Level")
		item.Zone = anchor:GetAttribute("Zone")
		item.Target, item.Cleanup = anomalies[item.Anomaly.Id].Spawn({
			RoomModel = targets, AnchorPoints = available, Players = {player},
			Anchor = anchor, ModifierId = item.Modifier.Id,
		})
		applyModifier(item.Target,item.Modifier.Id,anchor:GetAttribute("Hidden"))
		local revealDoor = anchor:GetAttribute("RevealDoor")
		if revealDoor then doors.RevealLights(room.Model.Doors[revealDoor],item.Target) end
		if item.Anomaly.Hazard then room.Hazard = item end
	end
end

return Spawner
