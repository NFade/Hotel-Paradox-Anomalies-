local parts = require(script.Parent.Parts)
local V, CF = Vector3.new, CFrame.new

local WALNUT = "4B2B2E"
local BRASS = "BD9765"
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local ArchDetail = {}

local function trimPart(parent, name, size, cf, color, material, role, segmentTag)
	local p = parts.Block(parent, name, size, cf, color, material)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p:SetAttribute("ThemeRole", role)
	if segmentTag then
		p:SetAttribute("SegmentTag", segmentTag)
	end
	return p
end

local function emitPilaster(parent, at, x, h, segmentTag)
	-- Base sits on y = 0..0.64; shaft fills 0.64..(h - 0.60); cap sits (h - 0.60)..(h - 0.34).
	trimPart(parent, "PilasterBase", V(0.54, 0.64, 0.20), at(x, 0.32, 0.10), WALNUT, WOOD, "Wood", segmentTag)
	local shaftH = h - 1.24
	if shaftH > 0.2 then
		trimPart(parent, "Pilaster", V(0.42, shaftH, 0.16), at(x, 0.64 + shaftH * 0.5, 0.08), WALNUT, WOOD, "Wood", segmentTag)
	end
	trimPart(parent, "PilasterCap", V(0.56, 0.26, 0.22), at(x, h - 0.47, 0.11), BRASS, METAL, "Trim", segmentTag)
end

-- Wall inner face defaults to z_local = +0.5 with inward direction +Z (matching LocationBuilder.faceFrame).
function ArchDetail.WallMillwork(parent, wallFrame, width, segmentTag, opts)
	if width <= 0.1 then return end
	local faceZ = (opts and opts.FaceZ) or 0.5
	local inward = (opts and opts.InwardSign) or 1
	local h = (opts and opts.Height) or 10.0
	local skipWainscot = (opts and opts.SkipWainscot) == true
	local skipPilasters = (opts and opts.SkipPilasters) == true
	local hasPilasters = (not skipPilasters) and width >= 8.5

	local function at(x, y, d)
		return wallFrame * CF(x, y, faceZ + inward * d)
	end

	-- Baseboard (0.00..0.56, depth 0.14) + brass cap (0.54..0.62, depth 0.17).
	trimPart(parent, "Baseboard", V(width, 0.56, 0.14), at(0, 0.28, 0.07), WALNUT, WOOD, "Wood", segmentTag)
	trimPart(parent, "BaseboardCap", V(width, 0.08, 0.17), at(0, 0.58, 0.085), BRASS, METAL, "Trim", segmentTag)

	-- Wainscot backing + vertical stiles + proud chair rail.
	if not skipWainscot and width >= 0.2 then
		trimPart(parent, "Wainscot", V(width, 2.66, 0.05), at(0, 1.96, 0.025), WALNUT, WOOD, "Wood", segmentTag)
		if hasPilasters then
			local usable = width - 1.84
			local bays = math.max(1, math.floor(usable / 3.4 + 0.5))
			for i = 1, bays - 1 do
				local x = -usable * 0.5 + i * (usable / bays)
				trimPart(parent, "WainscotStile", V(0.14, 2.54, 0.09), at(x, 1.96, 0.045), WALNUT, WOOD, "Wood", segmentTag)
			end
		elseif width >= 0.3 then
			local span = width - 0.14
			local bays = math.max(1, math.floor(span / 3.4 + 0.5))
			for i = 0, bays do
				local x = -span * 0.5 + i * (span / bays)
				trimPart(parent, "WainscotStile", V(0.14, 2.54, 0.09), at(x, 1.96, 0.045), WALNUT, WOOD, "Wood", segmentTag)
			end
		end
		trimPart(parent, "ChairRail", V(width, 0.16, 0.14), at(0, 3.35, 0.07), BRASS, METAL, "Trim", segmentTag)
	end

	-- Crown cornice (max 0.22 inward protrusion) + fillet.
	trimPart(parent, "Cornice", V(width, 0.32, 0.22), at(0, h - 0.26, 0.11), WALNUT, WOOD, "Wood", segmentTag)
	trimPart(parent, "CorniceFillet", V(width, 0.09, 0.14), at(0, h - 0.48, 0.07), BRASS, METAL, "Trim", segmentTag)

	-- End pilasters (kept strictly within [-width/2, +width/2] and clear of 90° corner neighbors).
	if hasPilasters then
		for _, sx in { -1, 1 } do
			emitPilaster(parent, at, sx * (width * 0.5 - 0.65), h, segmentTag)
		end
	end
end

-- Coffered ceiling ribs framing the perimeter (or custom OffsetsX/OffsetsZ) clear of center pendants.
function ArchDetail.CeilingBeams(parent, center, spanX, spanZ, segmentTag, opts)
	local h = (opts and opts.Height) or 10.0
	local beamW = 0.44
	local beamH = 0.38
	local crossH = 0.36 -- 0.02 shallower than primary beams to eliminate intersection Z-fighting.
	local bracketLen = 0.28
	local hasCustomOffsets = opts and (opts.OffsetsX ~= nil or opts.OffsetsZ ~= nil)

	if not hasCustomOffsets then
		local rx = spanX * 0.5 - 1.4
		local rz = spanZ * 0.5 - 1.4
		if rx > 0.6 and rz > 0.6 then
			local beamY = h - beamH * 0.5
			local crossY = h - crossH * 0.5
			local bossY = h - 0.21
			local xBeamLen = 2 * rz + beamW
			local zBeamLen = math.max(0.2, 2 * rx - beamW)
			for _, sx in { -1, 1 } do
				trimPart(parent, "CeilingBeam", V(beamW, beamH, xBeamLen), center * CF(sx * rx, beamY, 0), WALNUT, WOOD, "Wood", segmentTag)
			end
			for _, sz in { -1, 1 } do
				trimPart(parent, "CeilingBeam", V(zBeamLen, crossH, beamW), center * CF(0, crossY, sz * rz), WALNUT, WOOD, "Wood", segmentTag)
			end
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					trimPart(parent, "BeamBracket", V(0.56, 0.42, 0.56), center * CF(sx * rx, bossY, sz * rz), BRASS, METAL, "Trim", segmentTag)
				end
			end
		end
		return
	end

	local offsetsX = opts.OffsetsX
	local offsetsZ = opts.OffsetsZ

	if offsetsX then
		local beamY = h - beamH * 0.5 -- 9.81 when h = 10.0
		local bracketY = h - 0.22
		for _, ox in offsetsX do
			trimPart(parent, "CeilingBeam", V(beamW, beamH, spanZ), center * CF(ox, beamY, 0), WALNUT, WOOD, "Wood", segmentTag)
			for _, sz in { -1, 1 } do
				local bz = sz * (spanZ * 0.5 - bracketLen * 0.5)
				trimPart(parent, "BeamBracket", V(0.52, 0.44, bracketLen), center * CF(ox, bracketY, bz), BRASS, METAL, "Trim", segmentTag)
			end
		end
	end

	if offsetsZ then
		local beamY = h - crossH * 0.5
		local bracketY = h - 0.21
		for _, oz in offsetsZ do
			trimPart(parent, "CeilingBeam", V(spanX, crossH, beamW), center * CF(0, beamY, oz), WALNUT, WOOD, "Wood", segmentTag)
			for _, sx in { -1, 1 } do
				local bx = sx * (spanX * 0.5 - bracketLen * 0.5)
				trimPart(parent, "BeamBracket", V(bracketLen, 0.42, 0.52), center * CF(bx, bracketY, oz), BRASS, METAL, "Trim", segmentTag)
			end
		end
	end
end

-- Full door architrave on the corridor side (-Z of fOut), centered around z_local = -0.54.
function ArchDetail.DoorCasing(parent, fOut, openWidth, openHeight, segmentTag, _isBiome)
	local z = -0.54
	local jambX = openWidth * 0.5 + 0.14
	local casingH = openHeight - 0.72

	for _, sx in { -1, 1 } do
		local x = sx * jambX
		trimPart(parent, "PlinthBlock", V(0.42, 0.72, 0.22), fOut * CF(x, 0.36, z), WALNUT, WOOD, "Wood", segmentTag)
		if casingH > 0.1 then
			trimPart(parent, "DoorCasing", V(0.34, casingH, 0.16), fOut * CF(x, 0.72 + casingH * 0.5, z), WALNUT, WOOD, "Wood", segmentTag)
		end
		trimPart(parent, "CasingRosette", V(0.40, 0.36, 0.20), fOut * CF(x, openHeight + 0.18, z), BRASS, METAL, "Trim", segmentTag)
	end
	trimPart(parent, "PedimentBar", V(openWidth + 0.88, 0.22, 0.20), fOut * CF(0, openHeight + 0.20, z), BRASS, METAL, "Trim", segmentTag)
end

-- Perimeter millwork, grand pilasters, and coffered beams framing the 9 Lobby pendants.
function ArchDetail.LobbyMillwork(lobby, origin)
	local tag = "Lobby"
	local wallOpts = { FaceZ = 0, InwardSign = 1, Height = 10.0 }

	local function wallSpan(pos, lookOut, width, skipPilasters, skipWainscot)
		local wf = origin * CFrame.lookAt(pos, lookOut)
		ArchDetail.WallMillwork(lobby, wf, width, tag, {
			FaceZ = wallOpts.FaceZ,
			InwardSign = wallOpts.InwardSign,
			Height = wallOpts.Height,
			SkipPilasters = skipPilasters,
			SkipWainscot = skipWainscot,
		})
	end

	local function pilasterAt(pos, lookOut)
		local wf = origin * CFrame.lookAt(pos, lookOut)
		emitPilaster(lobby, function(x, y, d)
			return wf * CF(x, y, d)
		end, 0, 10.0, tag)
	end

	-- West wall (inner face x = -37.5, inward +X): skip displays at z=-20 (w=17), z=0 (w=17), z=20 (w=14).
	local westClear = {
		{ -32.5, -29.0 },
		{ -11.0, -9.0 },
		{ 9.0, 12.5 },
		{ 27.5, 32.5 },
	}
	for _, seg in westClear do
		local zc = (seg[1] + seg[2]) * 0.5
		wallSpan(V(-37.5, 0, zc), V(-38.5, 0, zc), seg[2] - seg[1], true, false)
	end
	for _, seg in { { -29.0, -11.0 }, { -9.0, 9.0 }, { 12.5, 27.5 } } do
		local zc = (seg[1] + seg[2]) * 0.5
		wallSpan(V(-37.5, 0, zc), V(-38.5, 0, zc), seg[2] - seg[1], true, true)
	end
	for _, z in { -31.8, -10.0, 10.75, 31.8 } do
		pilasterAt(V(-37.5, 0, z), V(-38.5, 0, z))
	end

	-- East wall (inner face x = +37.5, inward -X): skip Vault doors zone z in [-23, +23].
	for _, seg in { { -32.5, -23.0 }, { 23.0, 32.5 } } do
		local zc = (seg[1] + seg[2]) * 0.5
		wallSpan(V(37.5, 0, zc), V(38.5, 0, zc), seg[2] - seg[1], false, false)
	end

	-- North wall (inner face z = -32.5, inward +Z): skip KeyPanel/FloorGuide [-31.5, -14.5], Main [-4.5, 4.5], Hard [13.5, 22.5].
	wallSpan(V(-34.5, 0, -32.5), V(-34.5, 0, -33.5), 6.0, true, false)
	wallSpan(V(-9.5, 0, -32.5), V(-9.5, 0, -33.5), 10.0, false, false)
	wallSpan(V(9.0, 0, -32.5), V(9.0, 0, -33.5), 9.0, false, false)
	wallSpan(V(30.0, 0, -32.5), V(30.0, 0, -33.5), 15.0, false, false)
	for _, seg in { { -31.5, -14.5 }, { -4.5, 4.5 }, { 13.5, 22.5 } } do
		local xc = (seg[1] + seg[2]) * 0.5
		wallSpan(V(xc, 0, -32.5), V(xc, 0, -33.5), seg[2] - seg[1], true, true)
	end

	-- South wall (inner face z = +32.5, inward -Z): continuous millwork with 4 grand pilasters.
	wallSpan(V(0, 0, 32.5), V(0, 0, 33.5), 75.0, true, false)
	for _, x in { -36.8, -12.5, 12.5, 36.8 } do
		pilasterAt(V(x, 0, 32.5), V(x, 0, 33.5))
	end

	-- Coffered ceiling ribs centered cleanly between the 9 pendants (x in {-25, 0, 25}, z in {-20, 0, 20}).
	ArchDetail.CeilingBeams(lobby, origin, 75.0, 65.0, tag, {
		OffsetsX = { -12.5, 12.5 },
		OffsetsZ = { -10, 10 },
	})
end

return ArchDetail
