local parts = require(script.Parent.Parts)
local graph = require(script.Parent.FloorGraphGenerator)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local wood, fabric, metal = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Metal
local walnut, darkWalnut, brass, plaqueBg = "6A4333", "4E3129", "BD9765", "241F30"

local StairBuilder = {}

local function dirVec(dirName)
	local d = graph.Dirs[dirName]
	return V(d.DX, 0, -d.DZ)
end

-- Local +Z points outward along dirName (toward the closed flightSide wall).
local function outwardRoomFrame(center, dirName, dist)
	local dv = dirVec(dirName)
	return center * CFrame.lookAt(dv * dist, dv * (dist - 1))
end

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function setVisualOnly(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

function StairBuilder.Build(model, cellCenter, flightSide, location, segmentTag)
	local pitch = graph.PITCH
	local segTag = segmentTag or "Stair"
	local runnerColor = (location and location.Carpet) or "6B2A38"
	local stair = folder(model, "Stairs")

	-- +pi/2 rotates local (-1, 0, 0) onto outwardRoomFrame's +Z (flightSide),
	-- so X in [-11.0, -6.0] sits flush against the closed flightSide wall
	-- and never enters the corridor opening envelope X in [-5.5, +5.5].
	local rot = outwardRoomFrame(cellCenter, flightSide, 0) * angle(0, math.pi / 2, 0)

	local function make(parent, name, size, cf, color, material, role)
		local p = parts.Block(parent, name, size, rot * cf, color, material)
		p:SetAttribute("SegmentTag", segTag)
		if role then p:SetAttribute("ThemeRole", role) end
		return p
	end

	local function makeVisual(name, size, cf, color, material, role)
		return setVisualOnly(make(stair, name, size, cf, color, material, role))
	end

	local function makeNewel(x, baseY, z)
		make(stair, "Newel", V(0.42, 3.6, 0.42), CF(x, baseY + 1.8, z), darkWalnut, wood, "Wood")
		local finial = make(stair, "Finial", V(0.44, 0.44, 0.44), CF(x, baseY + 3.82, z), brass, metal, "Trim")
		finial.Shape = Enum.PartType.Ball
		setVisualOnly(finial)
	end

	-- Split Level 1 ceiling (y in [10.0, 10.5]) and Level 2 floor (y in [10.5, 11.0])
	-- around shaft cutout X in [-11.0, -6.0], Z in [-7.0, +7.0].
	local slabs = {
		{ Name = "SlabE", Size = V(18.0, 0.5, 24.0), X = 3.0, Z = 0.0 },
		{ Name = "SlabN", Size = V(6.0, 0.5, 5.0), X = -9.0, Z = -9.5 },
		{ Name = "SlabS", Size = V(6.0, 0.5, 5.0), X = -9.0, Z = 9.5 },
	}
	for _, s in slabs do
		make(model, s.Name, s.Size, CF(s.X, 10.25, s.Z), "242135", nil, "Ceiling")
		make(model, s.Name, s.Size, CF(s.X, 10.75, s.Z), "533B44", nil, "Floor")
	end

	-- Seal the 1-stud inter-floor wall gap (Y in [10.0, 11.0]) along the closed flightSide wall inside the shaft cutout.
	local wallColor = (location and location.Wall) or "5A2D38"
	make(stair, "WallBand", V(1.0, pitch - 10.0, 14.0), CF(-11.5, 10.0 + (pitch - 10.0) * 0.5, 0), wallColor, nil, "Wall")

	-- Flight geometry: 20 crisp steps spanning X in [-10.9, -6.1], rising from Z=+7 (y=0) to Z=-7 (y=pitch).
	local run = 14.0
	local steps = 20
	local rise = pitch / steps
	local stepRun = run / steps
	local slope = math.atan2(pitch, run)
	local len = math.sqrt(pitch ^ 2 + run ^ 2)

	-- Smooth invisible collision ramp aligned exactly to tread tops.
	local ramp = make(stair, "StairCollision", V(4.85, 0.4, len), CF(-8.5, pitch / 2 - 0.2 / math.cos(slope), 0) * angle(slope, 0, 0), walnut, wood, "Wood")
	ramp.Transparency = 1
	ramp.CanCollide = true

	-- Bidirectional PathfindingLink connecting lower and upper landings.
	-- Put link endpoints on full-width navmesh, outside the narrow railings.
	local lower = parts.Marker(stair, "Lower", rot * CF(-2.5, 0.3, 7.5))
	local upper = parts.Marker(stair, "Upper", rot * CF(-2.5, pitch + 0.3, -7.5))
	lower:SetAttribute("SegmentTag", segTag)
	upper:SetAttribute("SegmentTag", segTag)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = lower, upper
	local link = Instance.new("PathfindingLink")
	link.Attachment0, link.Attachment1 = a0, a1
	link.IsBidirectional = true
	link.Label = "HotelStair"
	link.Parent = ramp

	-- Landing runner extensions flush inside X in [-11.0, -6.0].
	makeVisual("StairRunner", V(3.2, 0.06, 3.4), CF(-8.5, 0.03, 8.7), runnerColor, fabric, "Carpet")
	makeVisual("StairRunner", V(3.2, 0.06, 3.4), CF(-8.5, pitch + 0.03, -8.7), runnerColor, fabric, "Carpet")

	-- Steps: treads with nosing, risers, continuous carpet runner, brass stair rods, and outer balusters.
	for i = 1, steps do
		local topY = i * rise
		local prevY = (i - 1) * rise
		local zFront = 7.0 - (i - 1) * stepRun
		local zCenter = 7.0 - (i - 0.5) * stepRun + 0.07
		local zRiser = zFront - 0.07

		makeVisual("Tread", V(4.8, 0.24, 0.84), CF(-8.5, topY - 0.12, zCenter), walnut, wood, "Wood")
		makeVisual("Riser", V(4.7, rise, 0.14), CF(-8.5, topY - rise / 2, zRiser), darkWalnut, wood, "Wood")
		makeVisual("StairRunner", V(3.2, 0.06, 0.86), CF(-8.5, topY + 0.03, zCenter), runnerColor, fabric, "Carpet")
		makeVisual("StairRunner", V(3.2, rise + 0.04, 0.06), CF(-8.5, topY - rise / 2, zRiser + 0.08), runnerColor, fabric, "Carpet")

		local rod = makeVisual("StairRod", V(3.35, 0.07, 0.07), CF(-8.5, prevY + 0.05, zFront + 0.04), brass, metal, "Trim")
		rod.Shape = Enum.PartType.Cylinder

		-- Open balustrade spindle seated from tread edge up into sloped handrail.
		local balZ = 7.0 - (i - 0.5) * stepRun
		local railY = pitch / 2 + 3.05 - balZ * (pitch / run)
		local balH = math.max(2.0, railY - topY)
		makeVisual("Baluster", V(0.12, balH, 0.12), CF(-6.22, topY + balH / 2, balZ), darkWalnut, wood, "Wood")
	end

	-- Twin sloped side stringers (open underneath).
	for _, x in { -10.82, -6.18 } do
		local trim = (0.35 + 0.475 * math.cos(slope)) / math.sin(slope)
		local axis = CF(x, pitch / 2 - 0.35, 0) * angle(slope, 0, 0)
		make(stair, "Stringer", V(0.26, 0.95, len-trim), axis * CF(0,0,-trim/2), darkWalnut, wood, "Wood")
	end

	-- Support columns under the upper edge of the opening (strictly inside X in [-11.0, -6.0]).
	for _, x in { -6.28, -10.72 } do
		make(stair, "Column", V(0.55, 10.0, 0.55), CF(x, 5.0, -6.75), darkWalnut, wood, "Wood")
	end

	-- Sloped outer balustrade handrail and bottom/top newel posts.
	makeNewel(-6.22, 0, 7.0)
	makeNewel(-6.22, pitch, -7.0)
	make(stair, "Handrail", V(0.32, 0.2, len), CF(-6.22, pitch / 2 + 3.05, 0) * angle(slope, 0, 0), walnut, wood, "Wood")

	-- Level 2 stairwell guard railing (north exit edge Z = -7.0 remains 100% OPEN).
	makeNewel(-6.22, pitch, 7.0)
	makeNewel(-10.79, pitch, 7.0)

	-- East edge of shaft drop (X = -6.22, Z in [-7.0, +7.0]).
	make(stair, "Rail", V(0.30, 0.20, 14.0), CF(-6.22, pitch + 3.15, 0), walnut, wood, "Wood")
	make(stair, "Rail", V(0.24, 0.20, 14.0), CF(-6.22, pitch + 0.25, 0), darkWalnut, wood, "Wood")
	for i = 1, 14 do
		local z = -6.1 + (i - 1) * (12.2 / 13)
		makeVisual("Baluster", V(0.12, 2.8, 0.12), CF(-6.22, pitch + 1.70, z), darkWalnut, wood, "Wood")
	end

	-- South edge of shaft drop (Z = +7.0, X in [-10.79, -6.22]).
	make(stair, "Rail", V(4.57, 0.20, 0.30), CF(-8.505, pitch + 3.15, 7.0), walnut, wood, "Wood")
	make(stair, "Rail", V(4.57, 0.20, 0.24), CF(-8.505, pitch + 0.25, 7.0), darkWalnut, wood, "Wood")
	for i = 1, 5 do
		local x = -10.0 + (i - 1) * 0.75
		makeVisual("Baluster", V(0.12, 2.8, 0.12), CF(x, pitch + 1.70, 7.0), darkWalnut, wood, "Wood")
	end

	-- Wall-mounted directional plaques flush on closed flightSide wall (X = -10.9, facing +X).
	local lowerPlaque = makeVisual("StairPlaque", V(4.2, 1.0, 0.16), CF(-10.9, 4.6, 4.2) * angle(0, -math.pi / 2, 0), plaqueBg)
	parts.Label(lowerPlaque, "2-Й ЭТАЖ  ↑", "FFE5B5")
	local upperPlaque = makeVisual("StairPlaque", V(4.4, 1.0, 0.16), CF(-10.9, pitch + 4.4, -4.2) * angle(0, -math.pi / 2, 0), plaqueBg)
	parts.Label(upperPlaque, "1-Й ЭТАЖ  •  ВЫХОДЫ  ↓", "FFE5B5")
end

return StairBuilder
