local anomalies = {}
for _, entry in require(game:GetService("ReplicatedStorage").Shared.Configs.AnomaliesConfig) do
	anomalies[entry.Id] = require(script.Parent.Anomalies[entry.Id])
end

local function applyModifier(model, id)
	if id == "Giant" then
		-- Keep a clear head under the 7.9 stud lintel and 9.4 stud lamps.
		local scales = { ThirteenthHour = 1.3, Pursuer = 1.06, InvertedChair = 1.15, ExtraDoor = 1.12, Ghost = 1.2, Entity = 1.12, FaultyLight = 1.36 }
		model:ScaleTo(scales[model.Name] or 1.5)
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

local function choose(available, item, level, rng)
	local candidates, preferred = {}, {}
	for _, marker in available do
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

local Spawner = {}
function Spawner.Spawn(room, player, rng)
	local available = room.Model.AnomalyAnchor:GetChildren()
	local targets = Instance.new("Folder")
	targets.Name = "Anomalies"
	targets.Parent = room.Model
	for index, item in room.Encounters do
		-- Split the first pair across floors. Previews can pin both anchors.
		local level = if index == 2 then 3-room.Encounters[1].Level else nil
		local anchor = choose(available,item,level,rng)
		table.remove(available,table.find(available,anchor))
		item.Level = anchor:GetAttribute("Level")
		item.Zone = anchor:GetAttribute("Zone")
		item.Target, item.Cleanup = anomalies[item.Anomaly.Id].Spawn({
			RoomModel = targets, AnchorPoints = available, Players = {player},
			Anchor = anchor, ModifierId = item.Modifier.Id,
		})
		applyModifier(item.Target,item.Modifier.Id)
		if item.Anomaly.Hazard then room.Hazard = item end
	end
end

return Spawner
