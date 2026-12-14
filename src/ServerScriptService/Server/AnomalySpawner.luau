local anomalies = {}
for _, entry in require(game:GetService("ReplicatedStorage").Shared.Configs.AnomaliesConfig) do
	anomalies[entry.Id] = require(script.Parent.Anomalies[entry.Id])
end

local function applyModifier(model, id, hazard)
	if id == "Giant" then
		model:ScaleTo(if hazard then 1.42 else 1.55)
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
function Spawner.Spawn(room, player, rng)
	local anchors = room.Model.AnomalyAnchor:GetChildren()
	local preferred = {}
	for _, marker in anchors do
		local kind = marker:GetAttribute("Kind")
		if kind and room.Anomaly.PreferredZones and room.Anomaly.PreferredZones[kind] then
			table.insert(preferred, marker)
		end
	end
	local candidates = if #preferred > 0 and rng:NextNumber() < 0.68 then preferred else anchors
	local anchor = room.PreviewAnchor and room.Model.AnomalyAnchor:FindFirstChild(room.PreviewAnchor)
	if room.Onboarding == 2 then anchor = room.Model.AnomalyAnchor.Near end
	anchor = anchor or candidates[rng:NextInteger(1,#candidates)]
	room.Zone = anchor:GetAttribute("Zone") or "коридор"
	local cleanup = anomalies[room.Anomaly.Id].Spawn({
		RoomModel = room.Model, AnchorPoints = anchors, Players = {player},
		Anchor = anchor, ModifierId = room.Modifier.Id,
	})
	local target = room.Model.Anomaly
	applyModifier(target, room.Modifier.Id, room.Anomaly.Hazard)
	return target, cleanup
end

return Spawner
