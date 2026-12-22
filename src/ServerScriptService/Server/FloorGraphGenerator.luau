local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local Generator = {}

Generator.CELL = 24
Generator.PITCH = 11

local DIRS = {
	N = { Name = "N", DX = 0, DZ = 1, Opp = "S" },
	E = { Name = "E", DX = 1, DZ = 0, Opp = "W" },
	S = { Name = "S", DX = 0, DZ = -1, Opp = "N" },
	W = { Name = "W", DX = -1, DZ = 0, Opp = "E" },
}
Generator.Dirs = DIRS
local DIR_ORDER = { "N", "E", "S", "W" }

-- Right/left turn mapping when facing dir (traveling INTO a cell along dir).
local TURN_LEFT = { N = "W", W = "S", S = "E", E = "N" }
local TURN_RIGHT = { N = "E", E = "S", S = "W", W = "N" }

local function key(gx, gz)
	return gx .. "," .. gz
end

local function roomSize(kind, variant)
	local spec = interior.GetSpec(kind, variant)
	if spec then return spec.Width, spec.Depth end
	return wings.Size(kind)
end

local function pickVariant(kind, rng)
	if kind == "Bedroom" then
		local list = interior.BedroomVariants
		return list[rng:NextInteger(1, #list)]
	elseif kind == "Bathroom" then
		local list = interior.BathroomVariants
		return list[rng:NextInteger(1, #list)]
	end
	return nil
end

local function footprintCells(gx, gz, dirName, width, depth)
	local d = DIRS[dirName]
	local px, pz = -d.DZ, d.DX
	local sideRadius = math.max(0, math.ceil((width / 2 + 0.5 - Generator.CELL / 2) / Generator.CELL))
	-- FrontWall sits at d = 12.5 and EndWall outer face sits at d = 12.5 + depth + 0.5.
	local depthCells = math.ceil((depth + 1.0) / Generator.CELL)
	local list = {}
	for k = 1, depthCells do
		for s = -sideRadius, sideRadius do
			table.insert(list, { GX = gx + k * d.DX + s * px, GZ = gz + k * d.DZ + s * pz })
		end
	end
	return list
end

local function edgeCount(cell)
	local n = 0
	for _ in cell.Edges do n += 1 end
	return n
end

local function makeCell(cells, list, occupied, level, gx, gz)
	local k = key(gx, gz)
	local existing = cells[k]
	if existing then return existing end
	local cell = {
		GX = gx, GZ = gz, Level = level, Key = k,
		Edges = {}, Rooms = {}, Type = "DeadEnd",
		ParentDir = nil, IsAtrium = false, IsExit = false, IsStair = false,
		FlightSide = nil,
	}
	cells[k] = cell
	occupied[k] = "Corridor"
	table.insert(list, cell)
	return cell
end

local function connect(cells, a, b)
	local dx, dz = b.GX - a.GX, b.GZ - a.GZ
	local dirName
	if dx == 0 and dz == 1 then dirName = "N"
	elseif dx == 1 and dz == 0 then dirName = "E"
	elseif dx == 0 and dz == -1 then dirName = "S"
	elseif dx == -1 and dz == 0 then dirName = "W"
	else error("Cannot connect non-adjacent cells") end
	local d = DIRS[dirName]
	a.Edges[dirName] = b.Key
	b.Edges[d.Opp] = a.Key
end

local function walkLine(cells, list, occupied, level, cur, dirName, steps)
	local d = DIRS[dirName]
	for _ = 1, steps do
		local nx, nz = cur.GX + d.DX, cur.GZ + d.DZ
		local k = key(nx, nz)
		if occupied[k] and not cells[k] then break end
		local nxt = makeCell(cells, list, occupied, level, nx, nz)
		connect(cells, cur, nxt)
		cur = nxt
	end
	return cur
end

local function shuffle(items, rng)
	for i = #items, 2, -1 do
		local j = rng:NextInteger(1, i)
		items[i], items[j] = items[j], items[i]
	end
end

local function tierLength(tier, rng)
	if tier == "Common" then return rng:NextInteger(6, 7)
	elseif tier == "Uncommon" then return rng:NextInteger(7, 8)
	elseif tier == "Expanded" then return rng:NextInteger(8, 9)
	elseif tier == "Rare" then return rng:NextInteger(9, 10)
	elseif tier == "Epic" then return rng:NextInteger(10, 11)
	elseif tier == "Legendary" then return rng:NextInteger(11, 12)
	end
	return rng:NextInteger(12, 14)
end

local function wantsTwoStairs(tier)
	return tier == "Rare" or tier == "Epic" or tier == "Legendary" or tier == "Mythic"
end

local function computeBfs(cellsByLevel, stairs)
	local dist, parentDir = {}, {}
	local stairMap = {}
	for _, s in stairs do
		stairMap[key(s.GX, s.GZ)] = true
	end
	local queue = { { Level = 1, Key = key(0, 0) } }
	local startId = "1:" .. key(0, 0)
	dist[startId] = 0
	local head = 1
	while head <= #queue do
		local node = queue[head]
		head += 1
		local nodeId = node.Level .. ":" .. node.Key
		local cell = cellsByLevel[node.Level][node.Key]
		for dirName, neighborKey in cell.Edges do
			local nid = node.Level .. ":" .. neighborKey
			if dist[nid] == nil then
				dist[nid] = dist[nodeId] + 1
				parentDir[nid] = dirName
				table.insert(queue, { Level = node.Level, Key = neighborKey })
			end
		end
		if stairMap[node.Key] then
			local otherLevel = 3 - node.Level
			if cellsByLevel[otherLevel][node.Key] then
				local nid = otherLevel .. ":" .. node.Key
				if dist[nid] == nil then
					dist[nid] = dist[nodeId] + 1
					table.insert(queue, { Level = otherLevel, Key = node.Key })
				end
			end
		end
	end
	return dist, parentDir
end

local function classifyCell(cell, parentDir)
	if cell.IsAtrium then return "Atrium" end
	if cell.IsExit then return "ExitHall" end
	if cell.IsStair then return "StairSegment" end
	local count = edgeCount(cell)
	if count <= 1 then return "DeadEnd" end
	if count == 4 then return "Crossroads" end
	if count == 3 then return "TJunction" end
	-- Exactly 2 edges: straight or turn.
	if (cell.Edges.N and cell.Edges.S) or (cell.Edges.E and cell.Edges.W) then
		return "Straight"
	end
	local incoming = parentDir or "N"
	local leftDir = TURN_LEFT[incoming]
	if cell.Edges[leftDir] then return "TurnLeft" end
	return "TurnRight"
end

local function buildStraightGraph(cellsByLevel, lists, occupied)
	local l1 = makeCell(cellsByLevel[1], lists[1], occupied[1], 1, 0, 0)
	l1.IsAtrium = true
	local c1 = walkLine(cellsByLevel[1], lists[1], occupied[1], 1, l1, "N", 1)
	c1.IsStair = true
	c1.FlightSide = "W"
	local tail1 = walkLine(cellsByLevel[1], lists[1], occupied[1], 1, c1, "N", 4)
	tail1.IsExit = true
	tail1.ExitDir = "N"

	local l2 = makeCell(cellsByLevel[2], lists[2], occupied[2], 2, 0, 0)
	l2.IsAtrium = true
	local c2 = walkLine(cellsByLevel[2], lists[2], occupied[2], 2, l2, "N", 1)
	c2.IsStair = true
	c2.FlightSide = "W"
	walkLine(cellsByLevel[2], lists[2], occupied[2], 2, c2, "N", 3)

	local stairs = { { GX = c1.GX, GZ = c1.GZ, Key = c1.Key, FlightSide = "W" } }
	return "Straight", stairs, tail1
end

local function buildRandomGraph(location, rng, cellsByLevel, lists, occupied)
	local shapes = { "L", "Z", "T", "Loop", "DoubleBranch" }
	local shape = shapes[rng:NextInteger(1, #shapes)]
	local target = tierLength(location.Tier, rng)
	local sideA = if rng:NextInteger(1, 2) == 1 then "E" else "W"
	local sideB = DIRS[sideA].Opp

	local c1, l1, o1 = cellsByLevel[1], lists[1], occupied[1]
	local start = makeCell(c1, l1, o1, 1, 0, 0)
	start.IsAtrium = true

	if shape == "L" then
		local a = rng:NextInteger(2, math.max(2, math.floor(target * 0.55)))
		local b = math.max(2, target - a - 1)
		local corner = walkLine(c1, l1, o1, 1, start, "N", a)
		walkLine(c1, l1, o1, 1, corner, sideA, b)
	elseif shape == "Z" then
		local a = rng:NextInteger(2, math.max(2, math.floor(target * 0.35)))
		local b = rng:NextInteger(2, math.max(2, math.floor(target * 0.35)))
		local c = math.max(2, target - a - b - 1)
		local p1 = walkLine(c1, l1, o1, 1, start, "N", a)
		local p2 = walkLine(c1, l1, o1, 1, p1, sideA, b)
		walkLine(c1, l1, o1, 1, p2, "N", c)
	elseif shape == "T" then
		local a = rng:NextInteger(2, math.max(2, math.floor(target * 0.45)))
		local rem = math.max(3, target - a - 1)
		local b = math.max(2, math.floor(rem / 2))
		local c = math.max(1, rem - b)
		local hub = walkLine(c1, l1, o1, 1, start, "N", a)
		walkLine(c1, l1, o1, 1, hub, sideA, b)
		walkLine(c1, l1, o1, 1, hub, sideB, c)
	elseif shape == "Loop" then
		local stem = walkLine(c1, l1, o1, 1, start, "N", 1)
		local w = rng:NextInteger(2, 3)
		local h = rng:NextInteger(2, 3)
		local topLeft = walkLine(c1, l1, o1, 1, stem, "N", h)
		local topRight = walkLine(c1, l1, o1, 1, topLeft, sideA, w)
		local botRight = walkLine(c1, l1, o1, 1, topRight, "S", h)
		local bot = walkLine(c1, l1, o1, 1, botRight, sideB, w)
		if bot ~= stem then connect(c1, bot, stem) end
		local spur = walkLine(c1, l1, o1, 1, topRight, "N", 1)
		if #l1 < target then
			walkLine(c1, l1, o1, 1, spur, sideA, 1)
		end
	else -- DoubleBranch
		local p1 = walkLine(c1, l1, o1, 1, start, "N", 2)
		walkLine(c1, l1, o1, 1, p1, sideA, 2)
		walkLine(c1, l1, o1, 1, p1, sideB, 2)
		local p2 = walkLine(c1, l1, o1, 1, p1, "N", 2)
		walkLine(c1, l1, o1, 1, p2, sideA, 1)
		walkLine(c1, l1, o1, 1, p2, sideB, 1)
		walkLine(c1, l1, o1, 1, p2, "N", math.max(1, target - #l1))
	end

	-- Choose ExitHall as the farthest leaf from (0,0) (or attach a leaf if none exist).
	local d1 = computeBfs(cellsByLevel, {})
	local exitCell, bestDist = nil, -1
	for _, cell in l1 do
		if cell.IsAtrium then continue end
		local dist = d1["1:" .. cell.Key] or 0
		if edgeCount(cell) == 1 and dist > bestDist then
			exitCell, bestDist = cell, dist
		end
	end
	if not exitCell then
		local farthest
		for _, cell in l1 do
			local dist = d1["1:" .. cell.Key] or 0
			if not cell.IsAtrium and dist > bestDist then
				farthest, bestDist = cell, dist
			end
		end
		local candidates = { farthest }
		for _, cell in l1 do
			if not cell.IsAtrium and cell ~= farthest then
				table.insert(candidates, cell)
			end
		end
		for _, base in candidates do
			for _, dirName in { "N", "E", "W", "S" } do
				local d = DIRS[dirName]
				if not base.Edges[dirName] and not o1[key(base.GX + d.DX, base.GZ + d.DZ)] then
					exitCell = walkLine(c1, l1, o1, 1, base, dirName, 1)
					break
				end
			end
			if exitCell then break end
		end
		exitCell = exitCell or farthest
	end
	exitCell.IsExit = true
	-- Exit door sits on the wall opposite the incoming corridor edge.
	for dirName in exitCell.Edges do
		exitCell.ExitDir = DIRS[dirName].Opp
		break
	end
	if not exitCell.ExitDir then
		for _, dirName in DIR_ORDER do
			if not exitCell.Edges[dirName] then
				exitCell.ExitDir = dirName
				break
			end
		end
	end

	-- Choose 1 stair (or 2 on Rare/Epic/Legendary/Mythic floors).
	local stairCandidates = {}
	for _, cell in l1 do
		if cell.IsAtrium or cell.IsExit then continue end
		local freeFace
		for _, dirName in { "W", "E", "S", "N" } do
			if not cell.Edges[dirName] then
				freeFace = dirName
				break
			end
		end
		if freeFace and edgeCount(cell) <= 3 then
			table.insert(stairCandidates, { Cell = cell, FlightSide = freeFace, Dist = d1["1:" .. cell.Key] or 0 })
		end
	end
	table.sort(stairCandidates, function(a, b) return a.Dist < b.Dist end)
	local stairs = {}
	if #stairCandidates > 0 then
		local mode = rng:NextInteger(1, 3) -- Near / Mid / Far
		local idx = if mode == 1 then 1 elseif mode == 2 then math.max(1, math.ceil(#stairCandidates / 2)) else #stairCandidates
		local first = stairCandidates[idx]
		first.Cell.IsStair = true
		first.Cell.FlightSide = first.FlightSide
		table.insert(stairs, { GX = first.Cell.GX, GZ = first.Cell.GZ, Key = first.Cell.Key, FlightSide = first.FlightSide })

		if wantsTwoStairs(location.Tier) then
			for i = #stairCandidates, 1, -1 do
				local cand = stairCandidates[i]
				local manhattan = math.abs(cand.Cell.GX - first.Cell.GX) + math.abs(cand.Cell.GZ - first.Cell.GZ)
				if cand.Cell ~= first.Cell and manhattan >= 2 then
					cand.Cell.IsStair = true
					cand.Cell.FlightSide = cand.FlightSide
					table.insert(stairs, { GX = cand.Cell.GX, GZ = cand.Cell.GZ, Key = cand.Cell.Key, FlightSide = cand.FlightSide })
					break
				end
			end
		end
	end
	if #stairs == 0 then
		-- Fallback: spur a stair cell off start keeping Atrium E and S closed.
		for _, dirName in { "W", "N" } do
			local d = DIRS[dirName]
			if not start.Edges[dirName] and not o1[key(start.GX + d.DX, start.GZ + d.DZ)] then
				local sc = walkLine(c1, l1, o1, 1, start, dirName, 1)
				local flight = TURN_LEFT[dirName]
				sc.IsStair, sc.FlightSide = true, flight
				table.insert(stairs, { GX = sc.GX, GZ = sc.GZ, Key = sc.Key, FlightSide = flight })
				break
			end
		end
	end

	-- Build Level 2 mirroring stair cells and connecting them.
	local c2, l2, o2 = cellsByLevel[2], lists[2], occupied[2]
	local stair2Cells = {}
	for _, s in stairs do
		local sc = makeCell(c2, l2, o2, 2, s.GX, s.GZ)
		sc.IsStair = true
		sc.FlightSide = s.FlightSide
		table.insert(stair2Cells, sc)
	end
	-- Connect multiple stairs on Level 2 cleanly using bounded BFS avoiding FlightSides.
	if #stair2Cells >= 2 then
		local a, b = stair2Cells[1], stair2Cells[2]
		local blockedFace = {}
		for _, sc in stair2Cells do
			blockedFace[sc.Key] = sc.FlightSide
		end
		local minX = math.min(a.GX, b.GX) - 2
		local maxX = math.max(a.GX, b.GX) + 2
		local minZ = math.min(a.GZ, b.GZ) - 2
		local maxZ = math.max(a.GZ, b.GZ) + 2
		local startK, goalK = key(a.GX, a.GZ), key(b.GX, b.GZ)
		local prev = { [startK] = false }
		local queue = { { GX = a.GX, GZ = a.GZ, Key = startK } }
		local head = 1
		local reached = false
		while head <= #queue do
			local cur = queue[head]
			head += 1
			if cur.Key == goalK then
				reached = true
				break
			end
			local curBlocked = blockedFace[cur.Key]
			for _, dirName in DIR_ORDER do
				if curBlocked == dirName then continue end
				local d = DIRS[dirName]
				local nx, nz = cur.GX + d.DX, cur.GZ + d.DZ
				if nx < minX or nx > maxX or nz < minZ or nz > maxZ then continue end
				local nk = key(nx, nz)
				if blockedFace[nk] == d.Opp then continue end
				if prev[nk] ~= nil then continue end
				prev[nk] = cur
				table.insert(queue, { GX = nx, GZ = nz, Key = nk })
			end
		end
		assert(reached, "Could not connect two stairs on Level 2")
		local node = { GX = b.GX, GZ = b.GZ, Key = goalK }
		while prev[node.Key] do
			local p = prev[node.Key]
			local cellA = makeCell(c2, l2, o2, 2, p.GX, p.GZ)
			local cellB = makeCell(c2, l2, o2, 2, node.GX, node.GZ)
			connect(c2, cellA, cellB)
			node = p
		end
	end

	-- Grow Level 2 corridor up to ~75% of Level 1 length.
	local targetL2 = math.max(4, math.floor(#l1 * 0.75))
	local guard = 0
	while #l2 < targetL2 and guard < 60 do
		guard += 1
		local base = l2[rng:NextInteger(1, #l2)]
		local freeDirs = {}
		for _, dirName in DIR_ORDER do
			if base.IsStair and dirName == base.FlightSide then continue end
			local d = DIRS[dirName]
			if not base.Edges[dirName] and not o2[key(base.GX + d.DX, base.GZ + d.DZ)] then
				table.insert(freeDirs, dirName)
			end
		end
		if #freeDirs > 0 then
			local pickDir = freeDirs[rng:NextInteger(1, #freeDirs)]
			walkLine(c2, l2, o2, 2, base, pickDir, 1)
		end
	end

	-- Pick a non-stair Level 2 cell with E closed as the Lounge/Atrium hub.
	local hub2
	for _, cell in l2 do
		if not cell.IsStair and not cell.Edges.E then
			hub2 = cell
			break
		end
	end
	if not hub2 then
		for _, base in l2 do
			for _, dirName in { "N", "S", "E" } do
				if base.IsStair and dirName == base.FlightSide then continue end
				local d = DIRS[dirName]
				if not base.Edges[dirName] and not o2[key(base.GX + d.DX, base.GZ + d.DZ)] then
					hub2 = walkLine(c2, l2, o2, 2, base, dirName, 1)
					break
				end
			end
			if hub2 then break end
		end
	end
	if not hub2 then
		for _, cell in l2 do
			if not cell.IsStair then hub2 = cell; break end
		end
	end
	hub2.IsAtrium = true

	return shape, stairs, exitCell
end

local function canPlaceFootprint(occupied, level, fp, alsoCheckLevel1)
	for _, p in fp do
		local k = key(p.GX, p.GZ)
		if occupied[level][k] then return false end
		if alsoCheckLevel1 and occupied[1][k] then return false end
	end
	return true
end

local function reserveFootprint(occupied, level, fp, tag, alsoReserveLevel1)
	for _, p in fp do
		local k = key(p.GX, p.GZ)
		occupied[level][k] = tag
		if alsoReserveLevel1 then occupied[1][k] = tag .. "_Below" end
	end
end

local function freeFaces(cell)
	local faces = {}
	for _, dirName in DIR_ORDER do
		if cell.Edges[dirName] then continue end
		if cell.IsAtrium and cell.Level == 1 and (dirName == "S" or dirName == "E") then continue end
		if cell.IsAtrium and cell.Level == 2 and dirName == "E" then continue end
		if cell.IsStair and dirName == cell.FlightSide then continue end
		if cell.IsExit and dirName == cell.ExitDir then continue end
		local blocked = false
		for _, r in cell.Rooms do
			if r.Dir == dirName then blocked = true; break end
		end
		if not blocked then table.insert(faces, dirName) end
	end
	return faces
end

local function tryAttach(lists, occupied, level, spec, rng)
	local w, d = roomSize(spec.Kind, spec.Variant)
	local needsClearanceBelow = level == 2 and (spec.Kind == "Poolrooms" or spec.Kind == "Void")
	local candidates = {}
	for _, cell in lists[level] do
		-- Never attach any room to Atrium, StairSegment, or ExitHall.
		if cell.IsAtrium or cell.IsExit or cell.IsStair then continue end
		for _, dirName in freeFaces(cell) do
			local fp = footprintCells(cell.GX, cell.GZ, dirName, w, d)
			if canPlaceFootprint(occupied, level, fp, needsClearanceBelow) then
				table.insert(candidates, { Cell = cell, Dir = dirName, Footprint = fp })
			end
		end
	end
	if #candidates == 0 then return false end
	local chosen = candidates[rng:NextInteger(1, #candidates)]
	reserveFootprint(occupied, level, chosen.Footprint, spec.Id or spec.Kind, needsClearanceBelow)
	local room = {
		Id = spec.Id,
		Kind = spec.Kind,
		Variant = spec.Variant,
		Label = spec.Label,
		Level = level,
		GX = chosen.Cell.GX,
		GZ = chosen.Cell.GZ,
		Dir = chosen.Dir,
		Width = w,
		Depth = d,
		FootprintCells = chosen.Footprint,
		Disguised = spec.Disguised == true,
	}
	table.insert(chosen.Cell.Rooms, room)
	return room
end

local function growSpur(cellsByLevel, lists, occupied, level, rng)
	local candidates = {}
	for _, cell in lists[level] do
		if cell.IsExit or cell.IsStair then continue end
		for _, dirName in freeFaces(cell) do
			local d = DIRS[dirName]
			local k = key(cell.GX + d.DX, cell.GZ + d.DZ)
			if not occupied[level][k] then
				table.insert(candidates, { Cell = cell, Dir = dirName })
			end
		end
	end
	if #candidates == 0 then return false end
	local pick = candidates[rng:NextInteger(1, #candidates)]
	walkLine(cellsByLevel[level], lists[level], occupied[level], level, pick.Cell, pick.Dir, 1)
	return true
end

local function tryPlan(location, attemptSeed, straight)
	local rng = Random.new(attemptSeed)
	local cellsByLevel = { [1] = {}, [2] = {} }
	local lists = { [1] = {}, [2] = {} }
	local occupied = { [1] = {}, [2] = {} }

	local shape, stairs, exitCell
	if straight then
		shape, stairs, exitCell = buildStraightGraph(cellsByLevel, lists, occupied)
	else
		shape, stairs, exitCell = buildRandomGraph(location, rng, cellsByLevel, lists, occupied)
	end

	-- Collect all rooms/wings, largest first for clean grid packing.
	local specs = {}
	for _, kind in location.Wings do
		local label = wings.ServiceLabel(kind)
		table.insert(specs, {
			Kind = kind,
			Id = kind,
			Label = label,
			Disguised = (label == nil),
			PreferredLevel = rng:NextInteger(1, 2),
		})
	end
	table.insert(specs, { Kind = "Bathroom", Variant = pickVariant("Bathroom", rng), Id = "Bathroom", Label = "САНУЗЕЛ", PreferredLevel = 1, FixedLevel = true })
	table.insert(specs, { Kind = "Bathroom", Variant = pickVariant("Bathroom", rng), Id = "UpperBathroom", Label = "САНУЗЕЛ", PreferredLevel = 2, FixedLevel = true })
	for _ = 1, location.Bedrooms do
		table.insert(specs, { Kind = "Bedroom", Variant = pickVariant("Bedroom", rng), PreferredLevel = 1, FixedLevel = true })
	end
	for _ = 1, location.UpperBedrooms do
		table.insert(specs, { Kind = "Bedroom", Variant = pickVariant("Bedroom", rng), PreferredLevel = 2, FixedLevel = true })
	end
	table.sort(specs, function(a, b)
		local aw, ad = roomSize(a.Kind, a.Variant)
		local bw, bd = roomSize(b.Kind, b.Variant)
		return (aw * ad) > (bw * bd)
	end)

	local placedRooms = {}
	for _, spec in specs do
		local level = spec.PreferredLevel
		local placed = tryAttach(lists, occupied, level, spec, rng)
		if not placed and not spec.FixedLevel then
			level = 3 - level
			placed = tryAttach(lists, occupied, level, spec, rng)
		end
		local tries = 0
		while not placed and tries < 24 do
			tries += 1
			if not growSpur(cellsByLevel, lists, occupied, level, rng) then
				if not spec.FixedLevel then
					level = 3 - level
					growSpur(cellsByLevel, lists, occupied, level, rng)
				else
					break
				end
			end
			placed = tryAttach(lists, occupied, level, spec, rng)
		end
		-- Graceful last resort: if a FixedLevel room ran out of space on its preferred floor, try the opposite floor.
		if not placed and spec.FixedLevel then
			local other = 3 - level
			placed = tryAttach(lists, occupied, other, spec, rng)
			local otherTries = 0
			while not placed and otherTries < 16 do
				otherTries += 1
				if not growSpur(cellsByLevel, lists, occupied, other, rng) then break end
				placed = tryAttach(lists, occupied, other, spec, rng)
			end
		end
		if not placed then
			return false, "Could not place room " .. tostring(spec.Kind) .. " in " .. location.Id .. " seed=" .. tostring(attemptSeed)
		end
		table.insert(placedRooms, placed)
	end

	-- Shuffle labels per floor so disguised wings look like ordinary numbered rooms.
	for level = 1, 2 do
		local unlabelled = {}
		for _, room in placedRooms do
			if room.Level == level and not room.Label then
				table.insert(unlabelled, room)
			end
		end
		shuffle(unlabelled, rng)
		for i, room in unlabelled do
			local num = tostring(level * 100 + i)
			room.Label = num
			room.Id = room.Id or num
		end
	end

	-- Classify every cell type and verify full BFS connectivity.
	local dist, parentDir = computeBfs(cellsByLevel, stairs)
	for level = 1, 2 do
		for _, cell in lists[level] do
			local nid = level .. ":" .. cell.Key
			if dist[nid] == nil then
				return false, "Unreachable cell " .. nid .. " in " .. location.Id .. " seed=" .. tostring(attemptSeed)
			end
			cell.ParentDir = parentDir[nid]
			cell.Type = classifyCell(cell, cell.ParentDir)
		end
	end

	return true, {
		CellSize = Generator.CELL,
		Pitch = Generator.PITCH,
		RouteShape = shape,
		Cells = lists,
		CellMap = cellsByLevel,
		Stairs = stairs,
		Rooms = placedRooms,
		ExitCell = exitCell,
		Occupied = occupied,
		Dirs = DIRS,
	}
end

function Generator.Plan(location, seed, options)
	local straight = options and options.Straight == true
	local ok, result = tryPlan(location, seed, straight)
	if ok then
		return result
	end
	if not straight then
		for attempt = 1, 8 do
			local retrySeed = ((seed + attempt * 7919) % 2147483646) + 1
			local retryOk, retryResult = tryPlan(location, retrySeed, false)
			if retryOk then
				return retryResult
			end
		end
		local fallbackOk, fallbackResult = tryPlan(location, seed, true)
		if fallbackOk then
			return fallbackResult
		end
		error(fallbackResult)
	end
	error(result)
end

return Generator
