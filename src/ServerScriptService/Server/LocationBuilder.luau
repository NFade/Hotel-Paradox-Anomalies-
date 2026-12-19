local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local doors = require(script.Parent.Doors)
local parts = require(script.Parent.Parts)
local graph = require(script.Parent.FloorGraphGenerator)
local themeApplier = require(script.Parent.ThemeApplier)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local brass = "BD9765"
local neon = Enum.Material.Neon
local Builder = {}

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function dirVec(dirName)
	local d = graph.Dirs[dirName]
	return V(d.DX, 0, -d.DZ)
end

-- Local -Z points outward along dirName.
local function faceFrame(center, dirName, dist)
	local dv = dirVec(dirName)
	return center * CFrame.lookAt(dv * dist, dv * (dist + 1))
end

-- Local +Z points outward along dirName (into an attached room), local -Z points into the corridor.
local function outwardRoomFrame(center, dirName, dist)
	local dv = dirVec(dirName)
	return center * CFrame.lookAt(dv * dist, dv * (dist - 1))
end

local function block(parent, name, size, cf, color, mat, role)
	local p = parts.Block(parent, name, size, cf, color, mat)
	if role then p:SetAttribute("ThemeRole", role) end
	return p
end

local function tagProp(part, propType)
	part:SetAttribute("ThemeProp", propType)
	return part
end

local function addBoundaryLink(parent, frame, fromZ, toZ)
	local p = parts.Marker(parent, "CorridorLink", frame)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0, 0.3, fromZ), V(0, 0.3, toZ)
	a0.Parent, a1.Parent = p, p
	local link = Instance.new("PathfindingLink")
	link.Attachment0, link.Attachment1 = a0, a1
	link.IsBidirectional = true
	link.Parent = p
end

local function buildWallOpening(model, wallFrame, wallWidth, openingWidth, wallColor)
	local sideW = (wallWidth - openingWidth) / 2
	if sideW > 0.05 then
		for _, s in { -1, 1 } do
			local seg = block(model, "Wall", V(sideW, 10, 1), wallFrame * CF(s * (openingWidth / 2 + sideW / 2), 5, 0), wallColor, nil, "Wall")
			for _, y in { 0.6, 8.8 } do
				block(model, "Trim", V(sideW, 0.2, 1.04), wallFrame * CF(s * (openingWidth / 2 + sideW / 2), y, 0), brass, Enum.Material.Metal, "Trim")
			end
			seg.CanCollide = true
		end
	end
end

local function buildStairFlight(model, cellCenter, flightSide, location)
	local pitch = graph.PITCH
	local stair = folder(model, "Stairs")
	-- Rotate so flight sits against local -X wall (opposite side is open).
	local rot = outwardRoomFrame(cellCenter, flightSide, 0) * angle(0, -math.pi / 2, 0)
	local function make(name, size, cf, color, role)
		return block(stair, name, size, rot * cf, color, Enum.Material.Wood, role)
	end
	-- Flight spans X in [-10.75, -4.75] (width 6), rising from Z=+7.5 (y=0) to Z=-7.5 (y=pitch).
	local run = 15
	local slope = math.atan2(pitch, run)
	local len = math.sqrt(pitch ^ 2 + run ^ 2)
	local ramp = make("StairCollision", V(6, 0.5, len), CF(-7.75, pitch / 2 - 0.25 / math.cos(slope), 0) * angle(slope, 0, 0), "835F50", "Wood")
	ramp.Transparency = 1
	local lower = parts.Marker(stair, "Lower", rot * CF(-7.75, 0.3, 9.2))
	local upper = parts.Marker(stair, "Upper", rot * CF(-7.75, pitch + 0.3, -9.2))
	local link = Instance.new("PathfindingLink")
	link.Attachment0 = Instance.new("Attachment", lower)
	link.Attachment1 = Instance.new("Attachment", upper)
	link.IsBidirectional = true
	link.Parent = ramp
	for i = 1, 22 do
		local step = make("Tread", V(6, i / 2, run / 22), CF(-7.75, i / 4, 7.5 - (i - 0.5) * run / 22), "835F50", "Wood")
		step.CanCollide, step.CanQuery, step.CanTouch = false, false, false
	end
	make("Stringer", V(0.35, pitch, run), CF(-4.65, pitch / 2, 0), "503341", "Wood")
	make("End", V(6, pitch, 0.3), CF(-7.75, pitch / 2, -7.5), "503341", "Wood")
	make("Rail", V(0.32, 3.2, run), CF(-4.65, pitch + 1.6, 0), "72463F", "Wood")
	make("Rail", V(6.2, 3.2, 0.32), CF(-7.75, pitch + 1.6, 7.5), "72463F", "Wood")
	block(stair, "Handrail", V(0.36, 0.24, len), rot * CF(-10.5, pitch / 2 + 3, 0) * angle(slope, 0, 0), brass, Enum.Material.Metal, "Trim")
	parts.Label(make("Up", V(5.5, 1.3, 0.3), CF(-4.35, 6, 0) * angle(0, -math.pi / 2, 0), "241F30"), "←  2-Й ЭТАЖ", brass)
	parts.Label(make("Down", V(5.5, 1.3, 0.3), CF(-4.35, 12.6, 0) * angle(0, -math.pi / 2, 0), "241F30"), "ВЫХОДЫ  •  1  →", brass)

	-- Split Level 2 slab around stairwell cutout X in [-10.75,-4.75], Z in [-7.5,7.5].
	block(model, "Landing", V(16.75, 1, 24), rot * CF(3.625, pitch - 0.5, 0), "533B44", nil, "Floor")
	block(model, "Landing", V(7.25, 1, 4.5), rot * CF(-8.375, pitch - 0.5, -9.75), "533B44", nil, "Floor")
	block(model, "Landing", V(7.25, 1, 4.5), rot * CF(-8.375, pitch - 0.5, 9.75), "533B44", nil, "Floor")
end

local function attachRoom(model, anchors, location, cellCenter, roomSpec)
	local level = roomSpec.Level
	local halfSpan = if model:GetAttribute("LargeCell_" .. level .. "_" .. roomSpec.GX .. "_" .. roomSpec.GZ) then 11.5 else 6
	local fOut = outwardRoomFrame(cellCenter, roomSpec.Dir, 12)
	-- Recessed alcove connecting corridor inner wall (halfSpan) to room front wall (12).
	local depth = 12 - halfSpan
	if depth > 0.1 then
		local alcCenter = outwardRoomFrame(cellCenter, roomSpec.Dir, halfSpan + depth / 2)
		block(model, "AlcoveFloor", V(7.4, 0.5, depth + 0.5), alcCenter * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor")
		block(model, "AlcoveCeiling", V(7.4, 0.5, depth + 0.5), alcCenter * CF(0, 10.25, 0), "242135", nil, "Ceiling")
		block(model, "Carpet", V(4.6, 0.08, depth + 0.4), alcCenter, location.Carpet, Enum.Material.Fabric, "Carpet")
		for _, s in { -1, 1 } do
			block(model, "AlcoveWall", V(1, 10, depth + 0.5), alcCenter * CF(s * 3.7, 5, 0), location.Wall, nil, "Wall")
		end
	end

	-- Doorway wall flush at d = 12 facing into the corridor.
	block(model, "Lintel", V(4.7, 2.1, 1), fOut * CF(0, 8.95, 0), location.Wall, nil, "Wall")
	for _, s in { -1, 1 } do
		block(model, "Wall", V(1.6, 10, 1), fOut * CF(s * 3.15, 5, 0), location.Wall, nil, "Wall")
		block(model, "DoorFrame", V(0.25, 7.9, 1.1), fOut * CF(s * 2.35, 3.95, 0), brass, Enum.Material.Metal, "Trim")
	end
	local label = block(model, "BranchPlaque", V(5.2, 1.15, 0.22), fOut * CF(0, 8.85, -0.62), "231C31")
	parts.Label(label, roomSpec.Label, "FFE8BB")
	local door = doors.Build(model.Doors, fOut, roomSpec.Id, roomSpec.Label)
	label.Parent = door
	if roomSpec.Kind == "Bedroom" then
		interior.Bedroom(model, fOut, roomSpec.Id, location, anchors)
	elseif roomSpec.Kind == "Bathroom" then
		interior.Bathroom(model, fOut, anchors, roomSpec.Id)
	else
		wings.Build(model, fOut, roomSpec.Kind, anchors, door, level)
	end
end

local function buildCell(model, anchors, location, cell, plan, corridorCount)
	local CELL, PITCH = graph.CELL, graph.PITCH
	local level = cell.Level
	local center = CF(cell.GX * CELL, (level - 1) * PITCH, -cell.GZ * CELL)
	local isLarge = cell.IsAtrium or cell.IsStair
	local half = if isLarge then 11.5 else 6
	local span = half * 2
	if isLarge then
		model:SetAttribute("LargeCell_" .. level .. "_" .. cell.GX .. "_" .. cell.GZ, true)
	end

	-- Floor & ceiling slabs (leave stairwell shaft open between L1 ceiling and L2 floor).
	if not (cell.IsStair and level == 2) then
		block(model, "CorridorFloor", V(span + 1, 0.5, span + 1), center * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor")
	end
	if not (cell.IsStair and level == 1) then
		block(model, "CorridorCeiling", V(span + 1, 0.5, span + 1), center * CF(0, 10.25, 0), "242135", nil, "Ceiling")
	end

	-- Corridor center carpet & ceiling fixture
	if not cell.IsStair then
		block(model, "Carpet", V(6.2, 0.08, 6.2), center, location.Carpet, Enum.Material.Fabric, "Carpet")
	end
	local lamp = parts.Block(model, "Pendant", V(if isLarge then 5 else 2.8, 0.25, if isLarge then 1.6 else 1.1), center * CF(0, 9.55, 0), "CCB595", neon)
	tagProp(lamp, "CeilingDecor")
	parts.Light(lamp, if isLarge then 22 else 16, if isLarge then 0.95 else 0.65)

	-- Map rooms by direction for fast wall-opening lookup.
	local roomByDir = {}
	for _, r in cell.Rooms do roomByDir[r.Dir] = r end

	for _, dirName in { "N", "E", "S", "W" } do
		local fFace = faceFrame(center, dirName, half)
		if cell.Edges[dirName] then
			-- Open corridor arm from half to 12.
			local armLen = 12 - half
			if armLen > 0.1 then
				local armCenter = faceFrame(center, dirName, half + armLen / 2)
				if not (cell.IsStair and level == 2) then
					block(model, "CorridorFloor", V(12, 0.5, armLen + 0.5), armCenter * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor")
				else
					block(model, "Landing", V(12, 1, armLen + 0.5), armCenter * CF(0, -0.5, 0), "533B44", nil, "Floor")
				end
				block(model, "CorridorCeiling", V(12, 0.5, armLen + 0.5), armCenter * CF(0, 10.25, 0), "242135", nil, "Ceiling")
				block(model, "Carpet", V(6.2, 0.08, armLen + 0.4), armCenter, location.Carpet, Enum.Material.Fabric, "Carpet")
				for _, s in { -1, 1 } do
					block(model, "Wall", V(1, 10, armLen + 0.5), armCenter * CF(s * 6, 5, 0), location.Wall, nil, "Wall")
					for _, y in { 0.6, 8.8 } do
						block(model, "Trim", V(1.04, 0.2, armLen + 0.5), armCenter * CF(s * 6, y, 0), brass, Enum.Material.Metal, "Trim")
					end
				end
				buildWallOpening(model, fFace, span + 1, 11.5, location.Wall)
			end
			-- Place seam PathfindingLink once per undirected edge.
			if dirName == "N" or dirName == "E" then
				addBoundaryLink(model, faceFrame(center, dirName, 12), 2.5, -2.5)
			end
		elseif roomByDir[dirName] then
			buildWallOpening(model, fFace, span + 1, 6.4, location.Wall)
		else
			-- Closed solid wall with themed decor slots.
			block(model, "Wall", V(span + 1, 10, 1), fFace * CF(0, 5, 0), location.Wall, nil, "Wall")
			for _, y in { 0.6, 8.8 } do
				block(model, "Trim", V(span + 1, 0.2, 1.04), fFace * CF(0, y, 0), brass, Enum.Material.Metal, "Trim")
			end
			if not (cell.IsExit and dirName == cell.ExitDir) and not (cell.IsStair and dirName == cell.FlightSide) then
				local decorAnchor = parts.Marker(model, "WallLampSlot", fFace * CF(-3.2, 6.2, -0.55) * angle(0, math.pi, 0))
				tagProp(decorAnchor, "WallLamp")
				if not cell.IsAtrium or level == 2 then
					interior.Painting(model, fFace * CF(1.6, 6.0, -0.58) * angle(0, math.pi, 0), location.Carpet)
				end
			end
		end
	end

	-- Special cell interiors & anchors.
	if cell.IsAtrium and level == 1 then
		interior.AtriumReception(model, location, anchors, center)
		local plaque = block(model, "FloorPlaque", V(11, 1.4, 0.35), center * CF(0, 8.9, -10.8), "242135")
		parts.Label(plaque, "1  /  " .. location.Name, "FFE5B5")
	elseif cell.IsAtrium and level == 2 then
		interior.AtriumLounge(model, location, anchors, center)
		local plaque = block(model, "FloorPlaque", V(11, 1.4, 0.35), center * CF(0, 8.9, -10.8), "242135")
		parts.Label(plaque, "2  /  " .. location.Name, "FFE5B5")
	end

	if cell.IsStair and level == 1 then
		buildStairFlight(model, center, cell.FlightSide, location)
	end

	if cell.IsExit then
		local ef = outwardRoomFrame(center, cell.ExitDir, half - 0.85)
		local exitFacing = angle(0, math.pi, 0)
		for _, safe in { true, false } do
			local x = if safe then -2.45 else 2.45
			local color = if safe then "47FFAB" else "FF5569"
			local door = parts.Block(model, if safe then "SafeExit" else "QuarantineExit", V(4.3, 7.8, 1), ef * CF(x, 3.9, 0), "132236")
			parts.Label(door, if safe then "SAFE\nEXIT" else "QUARANTINE\n🔒 SCAN", color)
			for _, dx in { -2.15, 2.15 } do
				parts.Block(model, "ExitFrame", V(0.16, 7.8, 1.1), ef * CF(x + dx, 3.9, 0), color, Enum.Material.Metal)
			end
			parts.Light(parts.Block(model, "ExitLintel", V(4.46, 0.25, 1.1), ef * CF(x, 7.9, 0), color, Enum.Material.Metal), 9, 0.42)
		end
		local far = interior.Anchor(anchors, "Far", ef * CF(0, 0.1, -3.5) * exitFacing, "коридор у выходов", "Corridor")
		far:SetAttribute("Level", 1)
		parts.Marker(model, "ExitPivot", ef * CF(0, 3, -3.5))
	end

	-- Extra corridor & corner anchors for multi-anomaly floors, Golden Key, and theme decor.
	if not cell.IsAtrium and not cell.IsStair and not cell.IsExit then
		corridorCount[level] += 1
		local idx = corridorCount[level]
		local name = if level == 1 and idx == 1 then "Corridor"
			elseif level == 2 and idx == 1 then "UpperFar"
			else "Corridor" .. level .. "_" .. idx
		local anchor = interior.Anchor(anchors, name, center * CF(0, 0.1, 0), "коридор (" .. cell.Type .. ")", "Corridor")
		anchor:SetAttribute("Level", level)
		if idx <= 2 then
			local c1 = parts.Marker(model, "CornerDecorSlot", center * CF(-4.2, 0, -4.2))
			tagProp(c1, "CornerDecor")
			interior.HiddenAnchor(anchors, name .. "_FloorCorner", center * CF(-4.1, 0.08, -4.1),
				"коридор, угол у пола", "FloorCorner", name)
			interior.HiddenAnchor(anchors, name .. "_CeilingCorner", center * CF(4.1, 9.92, 4.1) * angle(0, 0, math.pi),
				"коридор, угол у потолка", "CeilingCorner", name)
		end
	end

	-- Build attached rooms/wings.
	for _, r in cell.Rooms do
		attachRoom(model, anchors, location, center, r)
	end
end

function Builder.Plan(location, seed, options)
	return graph.Plan(location, seed, options)
end

function Builder.Generate(location, seed, theme, options)
	local plan = graph.Plan(location, seed, options)
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	model:SetAttribute("Tier", location.Tier)
	model:SetAttribute("LayoutSeed", seed)
	model:SetAttribute("RouteShape", plan.RouteShape)
	model:SetAttribute("SegmentCount", #plan.Cells[1] + #plan.Cells[2])
	folder(model, "Doors")
	folder(model, "Wardrobes")
	local anchors = folder(model, "AnomalyAnchor")

	local corridorCount = { [1] = 0, [2] = 0 }
	for level = 1, 2 do
		for _, cell in plan.Cells[level] do
			buildCell(model, anchors, location, cell, plan, corridorCount)
		end
	end

	for _, anchor in anchors:GetChildren() do
		local level = anchor:GetAttribute("Level") or (if anchor.Position.Y >= graph.PITCH then 2 else 1)
		anchor:SetAttribute("Level", level)
		local prefix = level .. "-й этаж, "
		local zone = anchor:GetAttribute("Zone") or "коридор"
		if not string.find(zone, "-й этаж,", 1, true) then
			anchor:SetAttribute("Zone", prefix .. zone)
		end
		local publicZone = anchor:GetAttribute("PublicZone")
		if publicZone and not string.find(publicZone, "-й этаж,", 1, true) then
			anchor:SetAttribute("PublicZone", prefix .. publicZone)
		end
	end

	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0, 3.5, 4))
	if theme then
		themeApplier.Apply(model, theme)
	end
	return model
end

function Builder.Place(model, slot, alternate, owner)
	model:PivotTo(CF(slot * 700, 35.5, if alternate then -700 else -1400))
	doors.Bind(model, owner)
end

return Builder
