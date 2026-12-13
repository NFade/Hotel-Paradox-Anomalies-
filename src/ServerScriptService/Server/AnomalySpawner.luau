local anomalies = {}
for _, entry in require(game:GetService("ReplicatedStorage").Shared.Configs.AnomaliesConfig) do
	anomalies[entry.Id] = require(script.Parent.Anomalies[entry.Id])
end

local function applyModifier(model, id)
	if id == "Giant" then
		model:ScaleTo(1.55)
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
	local candidates = {}
	for _, marker in anchors do
		if not room.Anomaly.Bedroom or marker:GetAttribute("Entrance") then
			table.insert(candidates,marker)
		end
	end
	if #candidates == 0 then candidates = anchors end
	local anchor = if room.Number == 2 then room.Model.AnomalyAnchor.Near else candidates[rng:NextInteger(1,#candidates)]
	room.Zone = anchor:GetAttribute("Zone") or "коридор"
	local cleanup = anomalies[room.Anomaly.Id].Spawn({
		RoomModel = room.Model, AnchorPoints = anchors, Players = {player},
		Anchor = anchor, ModifierId = room.Modifier.Id,
	})
	local target = room.Model.Anomaly
	applyModifier(target, room.Modifier.Id)
	return target, cleanup
end

return Spawner
