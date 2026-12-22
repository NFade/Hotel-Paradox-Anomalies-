local replicatedStorage = game:GetService("ReplicatedStorage")
local parts = require(script.Parent.Parts)
local materialVariants = require(script.Parent.MaterialVariants)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local ThemeApplier = {}

local skipWings = {
	Backrooms = true,
	Poolrooms = true,
	Radiation = true,
	Rift = true,
	Void = true,
}

local FROST_FLOOR_PHYSICS = PhysicalProperties.new(0.7, 0.14, 0.0, 1.0, 0.0)

local THEME_REMOVED_PROPS = {
	Classic = {},
	Golden = {
		CorridorProp_WaterCooler = true,
		CorridorProp_VendingMachine = true,
	},
	Overgrown = {
		CorridorProp_WaterCooler = true,
		CorridorProp_VendingMachine = true,
		CorridorProp_FireCabinet = true,
		TV = true,
		Screen = true,
		ExhaustVent = true,
	},
	Frost = {
		CorridorProp_PottedPlant = true,
		CorridorProp_WaterCooler = true,
		CorridorProp_VendingMachine = true,
		CorridorProp_FireCabinet = true,
		CorridorProp_MaidCart = true,
		Planter = true,
		Leaves = true,
		TV = true,
		Screen = true,
	},
	Medieval = {
		TableLamp = true,
		FloorLamp = true,
		Clock = true,
		MinuteHand = true,
		HourHand = true,
		TV = true,
		Screen = true,
		LightSwitch = true,
		ExhaustVent = true,
		GramophoneBox = true,
		GramophoneHorn = true,
		Planter = true,
		Leaves = true,
		CorridorProp_PottedPlant = true,
		CorridorProp_GrandfatherClock = true,
		CorridorProp_VendingMachine = true,
		CorridorProp_WaterCooler = true,
		CorridorProp_FireCabinet = true,
		CorridorProp_MaidCart = true,
		CorridorProp_LuggageCart = true,
	},
	CyberNoir = {
		CorridorProp_GrandfatherClock = true,
		CorridorProp_PottedPlant = true,
		GramophoneBox = true,
		GramophoneHorn = true,
		Planter = true,
		Leaves = true,
		Clock = true,
		MinuteHand = true,
		HourHand = true,
	},
	Void = {
		TableLamp = true,
		FloorLamp = true,
		Clock = true,
		MinuteHand = true,
		HourHand = true,
		TV = true,
		Screen = true,
		LightSwitch = true,
		ExhaustVent = true,
		GramophoneBox = true,
		GramophoneHorn = true,
		Planter = true,
		Leaves = true,
		CorridorProp_PottedPlant = true,
		CorridorProp_GrandfatherClock = true,
		CorridorProp_VendingMachine = true,
		CorridorProp_WaterCooler = true,
		CorridorProp_FireCabinet = true,
		CorridorProp_MaidCart = true,
		CorridorProp_LuggageCart = true,
	},
	Inferno = {
		TableLamp = true,
		FloorLamp = true,
		Clock = true,
		MinuteHand = true,
		HourHand = true,
		TV = true,
		Screen = true,
		LightSwitch = true,
		ExhaustVent = true,
		GramophoneBox = true,
		GramophoneHorn = true,
		Planter = true,
		Leaves = true,
		CorridorProp_PottedPlant = true,
		CorridorProp_GrandfatherClock = true,
		CorridorProp_VendingMachine = true,
		CorridorProp_WaterCooler = true,
		CorridorProp_FireCabinet = true,
		CorridorProp_MaidCart = true,
		CorridorProp_LuggageCart = true,
	},
}

local PROTECTED_PROPS = {
	Wardrobe = true,
	UnderSinkCabinet = true,
	Nightstand = true,
	SinkFaucet = true,
	Doors = true,
	WallTV = true,
}

local function isInsideWallTV(instance, roomModel)
	local node = instance.Parent
	while node and node ~= roomModel do
		if node.Name == "WallTV" then
			return true
		end
		node = node.Parent
	end
	return false
end

local function isInsideBiomeWing(instance, roomModel)
	local node = instance.Parent
	while node and node ~= roomModel do
		if node:IsA("Model") and skipWings[node.Name] then
			return true
		end
		node = node.Parent
	end
	return false
end

local function isExitElevatorSemantic(instance, roomModel)
	local name = instance.Name
	if name == "ExitIndicator" or name == "ExitLintel" or name == "SafeExit" or name == "QuarantineExit" then
		return true
	end
	local node = instance.Parent
	while node and node ~= roomModel do
		if node.Name == "ExitElevator" then
			return name == "Title" or name == "Sign" or name == "ExitIndicator" or name == "ExitLintel" or instance:IsA("PointLight")
		end
		node = node.Parent
	end
	return false
end

local function inferRole(part)
	local explicit = part:GetAttribute("ThemeRole")
	if explicit then return explicit end
	local name = part.Name
	if name == "Wall" or name == "BackWall" or name == "ExitWall" or name == "HallReturn" or name == "Fascia" or name == "Lintel" or name == "Wallpaper" or name == "AlcoveWall" or name == "FrontWall" or name == "CornerPillar" or name == "CorridorFacade" or name == "CorridorLintel" then
		return "Wall"
	elseif name == "Floor" or name == "CorridorFloor" or name == "HallFloor" or name == "Parquet" or name == "Landing" or name == "AlcoveFloor" or name == "ThresholdFloor" then
		return "Floor"
	elseif name == "Ceiling" or name == "CorridorCeiling" or name == "HallCeiling" or name == "AlcoveCeiling" or name == "ThresholdCeiling" then
		return "Ceiling"
	elseif name == "Carpet" or name == "Rug" or name == "DiningRunner" or name == "AlcoveCarpet" or name == "StairRunner" then
		return "Carpet"
	elseif name == "Trim" or name == "CarpetSeam" or name == "DoorFrame" or name == "Handrail" or name == "RugBorder" or name == "StairRod" or name == "Baluster" or name == "BaseboardCap" or name == "ChairRail" or name == "CorniceFillet" or name == "BeamBracket" or name == "PilasterCap" or name == "CasingRosette" or name == "PedimentBar" then
		return "Trim"
	elseif name == "Headboard" or name == "Bed" or name == "Nightstand" or name == "Desk" or name == "Leg" or name == "ConciergeDesk" or name == "CoffeeTable" or name == "Armrest" or name == "WardrobeSide" or name == "WardrobeShelf" or name == "WardrobeBack" or name == "Tread" or name == "Riser" or name == "Stringer" or name == "Newel" or name == "Baseboard" or name == "Wainscot" or name == "WainscotStile" or name == "Cornice" or name == "CeilingBeam" or name == "Pilaster" or name == "PilasterBase" or name == "DoorCasing" or name == "PlinthBlock" then
		return "Wood"
	elseif name == "Panel" then
		return "Door"
	end
	return nil
end

local function applySurface(part, spec)
	if not spec then return end
	materialVariants.Apply(part, spec.Variant)
	if part:IsA("MeshPart") then
		local surface = spec.Surface
		if not surface then return end
		local hasMap = surface.ColorMap ~= "" or surface.NormalMap ~= "" or surface.RoughnessMap ~= "" or surface.MetalnessMap ~= ""
		if not hasMap then return end
		local sa = part:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
		sa.Name = "ThemePBR"
		if surface.ColorMap ~= "" then sa.ColorMap = surface.ColorMap end
		if surface.NormalMap ~= "" then sa.NormalMap = surface.NormalMap end
		if surface.RoughnessMap ~= "" then sa.RoughnessMap = surface.RoughnessMap end
		if surface.MetalnessMap ~= "" then sa.MetalnessMap = surface.MetalnessMap end
		sa.Parent = part
	end
end

local function tryCustomAsset(themeId, propType, parent, cf)
	local assets = replicatedStorage:FindFirstChild("Assets")
	local themesFolder = assets and assets:FindFirstChild("Themes")
	local themeFolder = themesFolder and themesFolder:FindFirstChild(themeId)
	local template = themeFolder and themeFolder:FindFirstChild(propType)
	if not template then return false end
	local clone = template:Clone()
	if clone:IsA("Model") then
		clone:PivotTo(cf)
	elseif clone:IsA("BasePart") then
		clone.CFrame = cf
	end
	for _, desc in clone:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
		end
	end
	clone.Parent = parent
	return true
end

local function decorPart(parent, name, size, cf, color, material, transparency)
	local p = parts.Block(parent, name, size, cf, color, material)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	if transparency then p.Transparency = transparency end
	return p
end

local function buildWallLamp(parent, cf, theme)
	local id = theme.Id
	if id == "Medieval" then
		decorPart(parent, "TorchBracket", V(0.35, 1.35, 0.55), cf * CF(0, 0, -0.25), "4A433D", Enum.Material.Metal)
		decorPart(parent, "TorchShaft", V(0.28, 1.65, 0.28), cf * CF(0, 0.35, -0.58) * angle(-0.32, 0, 0), "4A3121", Enum.Material.WoodPlanks)
		local ember = decorPart(parent, "TorchEmber", V(0.45, 0.55, 0.45), cf * CF(0, 1.15, -0.82), "FFB15A", Enum.Material.Glass, 0.15)
		parts.Light(ember, 15, 0.9)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(Color3.fromHex("FFC069"), Color3.fromHex("FF6A2B"))
		emitter.LightEmission = 0.65
		emitter.Rate = 9
		emitter.Speed = NumberRange.new(1.2, 2.4)
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Size = NumberSequence.new(0.18, 0.04)
		emitter.Parent = ember
	elseif id == "Frost" then
		decorPart(parent, "LanternFrame", V(0.55, 1.3, 0.55), cf * CF(0, 0.1, -0.42), "9BC4DA", Enum.Material.Metal)
		local core = decorPart(parent, "LanternIce", V(0.38, 0.9, 0.38), cf * CF(0, 0.1, -0.42), "B8EAFF", Enum.Material.Glass, 0.28)
		parts.Light(core, 15, 0.8)
	elseif id == "CyberNoir" then
		decorPart(parent, "HoloMount", V(0.3, 0.45, 0.45), cf * CF(0, 0, -0.15), "26303E", Enum.Material.Metal)
		local plaque = decorPart(parent, "HoloPlaque", V(2.4, 1.1, 0.08), cf * CF(0, 0, -0.38), "65BFC9", Enum.Material.Glass, 0.52)
		parts.Label(plaque, "SECTOR // 13", "B6F0F5")
		parts.Light(plaque, 13, 0.62)
	elseif id == "Inferno" then
		decorPart(parent, "SconceIron", V(0.45, 1.5, 0.5), cf * CF(0, 0, -0.25), "2E2322", Enum.Material.Metal)
		local core = decorPart(parent, "EmberLantern", V(0.38, 0.85, 0.38), cf * CF(0, 0.25, -0.5), "D97A43", Enum.Material.Glass, 0.2)
		parts.Light(core, 15, 0.85)
	elseif id == "Void" then
		local crystal = decorPart(parent, "VoidCrystal", V(0.55, 1.65, 0.55), cf * CF(0, 0.2, -0.55) * angle(0.2, 0.5, 0.18), "7E59B5", Enum.Material.Glass, 0.22)
		parts.Light(crystal, 13, 0.65)
	elseif id == "Golden" then
		decorPart(parent, "GoldSconce", V(0.45, 1.25, 0.45), cf * CF(0, 0, -0.28), "E3B857", Enum.Material.Metal)
		local globe = decorPart(parent, "GoldGlobe", V(0.55, 0.55, 0.55), cf * CF(0, 0.72, -0.45), "FFE5A6", Enum.Material.Glass, 0.18)
		globe.Shape = Enum.PartType.Ball
		parts.Light(globe, 15, 0.82)
	elseif id == "Overgrown" then
		decorPart(parent, "MossBracket", V(0.5, 1.1, 0.45), cf * CF(0, 0, -0.25), "4C6143", Enum.Material.Grass)
		local bulb = decorPart(parent, "SporeBulb", V(0.5, 0.6, 0.5), cf * CF(0, 0.35, -0.45), "C2E09D", Enum.Material.Glass, 0.28)
		bulb.Shape = Enum.PartType.Ball
		parts.Light(bulb, 13, 0.7)
	end
end

local function buildPaintingReplacement(parent, cf, theme)
	local id = theme.Id
	if id == "Medieval" then
		decorPart(parent, "BannerRod", V(3.8, 0.22, 0.22), cf * CF(0, 2.2, -0.18), "6A5E50", Enum.Material.Metal)
		decorPart(parent, "Banner", V(2.9, 5.2, 0.12), cf * CF(0, -0.4, -0.18), "6E2326", Enum.Material.Fabric)
		decorPart(parent, "BannerTrim", V(2.2, 0.22, 0.14), cf * CF(0, -2.5, -0.19), "C9A15A", Enum.Material.Metal)
		decorPart(parent, "Shield", V(1.6, 2.1, 0.22), cf * CF(0, 0.35, -0.32), "6C6866", Enum.Material.Metal)
		decorPart(parent, "ShieldCrest", V(0.45, 1.4, 0.26), cf * CF(0, 0.35, -0.35), "C9A15A", Enum.Material.Metal)
	elseif id == "Overgrown" then
		for _, dx in { -1.8, -0.5, 0.9, 2.0 } do
			decorPart(parent, "Vine", V(0.24, 3.8 + math.abs(dx) * 0.5, 0.22), cf * CF(dx, 0.3, -0.22) * angle(0, 0, dx * 0.08), "3F6E3D", Enum.Material.Grass)
		end
	elseif id == "Frost" then
		decorPart(parent, "FrostCrest", V(4.8, 3.4, 0.18), cf * CF(0, 0, -0.15), "79A8C7", Enum.Material.Ice, 0.25)
		decorPart(parent, "FrostRim", V(5.2, 3.8, 0.12), cf * CF(0, 0, -0.08), "C5E2F2", Enum.Material.Metal)
	elseif id == "Golden" then
		decorPart(parent, "ReliefFrame", V(5.8, 4.2, 0.26), cf * CF(0, 0, -0.12), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ReliefVelvet", V(5.1, 3.5, 0.18), cf * CF(0, 0, -0.18), "6B1C2F", Enum.Material.Fabric)
		decorPart(parent, "ReliefEmblem", V(1.5, 1.5, 0.22), cf * CF(0, 0, -0.24) * angle(0, 0, math.pi / 4), "E8C367", Enum.Material.Metal)
	elseif id == "CyberNoir" then
		decorPart(parent, "HoloFrame", V(5.6, 3.4, 0.18), cf * CF(0, 0, -0.12), "232B38", Enum.Material.Metal)
		local panel = decorPart(parent, "HoloSign", V(5.1, 2.9, 0.08), cf * CF(0, 0, -0.24), "4E8C99", Enum.Material.Glass, 0.56)
		parts.Label(panel, "HOTEL // 13\nPARADOX WING", "B8EBF0")
	elseif id == "Void" then
		decorPart(parent, "VoidRiftCrack", V(0.32, 4.8, 0.18), cf * CF(0, 0, -0.14) * angle(0, 0, 0.3), "4A316E", Enum.Material.Slate)
		decorPart(parent, "VoidShard", V(0.65, 1.8, 0.55), cf * CF(1.6, 0.5, -0.65) * angle(0.3, 0.4, 0.5), "7952B5", Enum.Material.Glass, 0.25)
	elseif id == "Inferno" then
		decorPart(parent, "BasaltPlate", V(5.4, 3.6, 0.24), cf * CF(0, 0, -0.14), "261B1A", Enum.Material.Basalt)
		decorPart(parent, "CoalCrack", V(0.28, 3.2, 0.14), cf * CF(-0.8, 0.1, -0.22) * angle(0, 0, 0.42), "C96634", Enum.Material.Glass, 0.22)
		decorPart(parent, "CoalCrack", V(0.22, 2.6, 0.14), cf * CF(0.9, -0.2, -0.22) * angle(0, 0, -0.5), "C96634", Enum.Material.Glass, 0.25)
	end
end

local function buildCeilingDecor(parent, cf, theme)
	local id = theme.Id
	if id == "Classic" then
		-- Vintage hotel brass & frosted milk-glass ceiling drum (ceiling bottom at y_local = +0.45).
		decorPart(parent, "BrassCanopy", V(0.85, 0.10, 0.85), cf * CF(0, 0.40, 0), "BD9765", Enum.Material.Metal)
		decorPart(parent, "BrassStem", V(0.18, 0.28, 0.18), cf * CF(0, 0.26, 0), "BD9765", Enum.Material.Metal)
		local rim = decorPart(parent, "ClassicLampRim", V(0.14, 2.24, 2.24), cf * CF(0, 0.14, 0) * angle(0, 0, math.pi / 2), "C9A15A", Enum.Material.Metal)
		rim.Shape = Enum.PartType.Cylinder
		local drum = decorPart(parent, "GlassDrum", V(0.38, 1.96, 1.96), cf * CF(0, -0.06, 0) * angle(0, 0, math.pi / 2), "F2DFBA", Enum.Material.Glass, 0.12)
		drum.Shape = Enum.PartType.Cylinder
		local finial = decorPart(parent, "ClassicLampFinial", V(0.08, 0.34, 0.34), cf * CF(0, -0.27, 0) * angle(0, 0, math.pi / 2), "C9A15A", Enum.Material.Metal)
		finial.Shape = Enum.PartType.Cylinder
		local light = parts.Light(drum, 18, 0.85)
		light.Color = Color3.fromHex("FFE0B2")
	elseif id == "Golden" then
		-- Hollow gleaming gold chandelier ring reaching flush from ceiling bottom (y_local = +0.45).
		decorPart(parent, "ChandelierCanopy", V(0.65, 0.10, 0.65), cf * CF(0, 0.40, 0), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierStem", V(0.20, 1.90, 0.20), cf * CF(0, -0.50, 0), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierRing", V(3.4, 0.24, 0.22), cf * CF(0, -1.45, 1.59), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(3.4, 0.24, 0.22), cf * CF(0, -1.45, -1.59), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(0.22, 0.24, 2.96), cf * CF(1.59, -1.45, 0), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(0.22, 0.24, 2.96), cf * CF(-1.59, -1.45, 0), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierCrossbar", V(2.96, 0.14, 0.14), cf * CF(0, -1.45, 0), "E3B857", Enum.Material.Metal)
		decorPart(parent, "ChandelierCrossbar", V(0.14, 0.14, 2.96), cf * CF(0, -1.45, 0), "E3B857", Enum.Material.Metal)
		for i = 0, 3 do
			local arm = cf * CF(0, -1.62, 0) * angle(0, i * math.pi / 2, 0) * CF(1.59, 0, 0)
			local crystal = decorPart(parent, "CrystalDrop", V(0.35, 0.72, 0.35), arm, "FFE8B8", Enum.Material.Glass, 0.2)
			if i == 0 then
				local light = parts.Light(crystal, 20, 0.92)
				light.Color = Color3.fromHex("FFE4A8")
			end
		end
	elseif id == "Medieval" then
		-- Hanging iron rod reaching flush from ceiling slab bottom (y_local = +0.45) to ring (-1.35).
		decorPart(parent, "ChandelierCanopy", V(0.55, 0.1, 0.55), cf * CF(0, 0.4, 0), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierChain", V(0.18, 1.8, 0.18), cf * CF(0, -0.45, 0), "3A3430", Enum.Material.Metal)
		-- Hollow 3.2 x 3.2 wrought-iron perimeter ring + center crossbars (no solid slab).
		decorPart(parent, "ChandelierRing", V(3.2, 0.24, 0.22), cf * CF(0, -1.35, 1.49), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(3.2, 0.24, 0.22), cf * CF(0, -1.35, -1.49), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(0.22, 0.24, 2.76), cf * CF(1.49, -1.35, 0), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierBand", V(0.22, 0.24, 2.76), cf * CF(-1.49, -1.35, 0), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierCrossbar", V(2.76, 0.14, 0.14), cf * CF(0, -1.35, 0), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierCrossbar", V(0.14, 0.14, 1.31), cf * CF(0, -1.35, 0.725), "3A3430", Enum.Material.Metal)
		decorPart(parent, "ChandelierCrossbar", V(0.14, 0.14, 1.31), cf * CF(0, -1.35, -0.725), "3A3430", Enum.Material.Metal)
		for i, pos in { V(0, 0, 1.49), V(0, 0, -1.49), V(1.49, 0, 0), V(-1.49, 0, 0) } do
			decorPart(parent, "Candle", V(0.24, 0.72, 0.24), cf * CF(pos.X, -0.92, pos.Z), "EFE4C8", Enum.Material.SmoothPlastic)
			local flame = decorPart(parent, "Flame", V(0.18, 0.3, 0.18), cf * CF(pos.X, -0.45, pos.Z), "FFB95E", Enum.Material.Glass, 0.15)
			if i == 1 then
				local light = parts.Light(flame, 20, 0.95)
				light.Color = Color3.fromHex("FFB96B")
				local emitter = Instance.new("ParticleEmitter")
				emitter.Color = ColorSequence.new(Color3.fromHex("FFD280"), Color3.fromHex("FF7B33"))
				emitter.LightEmission = 0.65
				emitter.Rate = 3
				emitter.Speed = NumberRange.new(0.8, 1.6)
				emitter.Lifetime = NumberRange.new(0.5, 1.1)
				emitter.Size = NumberSequence.new(0.12, 0.03)
				emitter.EmissionDirection = Enum.NormalId.Top
				emitter.Parent = flame
			end
		end
	elseif id == "Inferno" then
		-- Forged iron chain reaching flush from ceiling slab bottom (y_local = +0.45) to basket (-1.35).
		decorPart(parent, "BrazierCanopy", V(0.55, 0.1, 0.55), cf * CF(0, 0.4, 0), "241C1B", Enum.Material.Metal)
		decorPart(parent, "BrazierChain", V(0.2, 1.8, 0.2), cf * CF(0, -0.45, 0), "241C1B", Enum.Material.Metal)
		-- Hollow 2.4 x 2.4 forged iron brazier basket.
		decorPart(parent, "BrazierRing", V(2.4, 0.28, 0.2), cf * CF(0, -1.35, 1.1), "241C1B", Enum.Material.Metal)
		decorPart(parent, "BrazierBar", V(2.4, 0.28, 0.2), cf * CF(0, -1.35, -1.1), "241C1B", Enum.Material.Metal)
		decorPart(parent, "BrazierBar", V(0.2, 0.28, 2.0), cf * CF(1.1, -1.35, 0), "241C1B", Enum.Material.Metal)
		decorPart(parent, "BrazierBar", V(0.2, 0.28, 2.0), cf * CF(-1.1, -1.35, 0), "241C1B", Enum.Material.Metal)
		decorPart(parent, "BrazierBase", V(2.0, 0.14, 2.0), cf * CF(0, -1.42, 0), "241C1B", Enum.Material.Metal)
		local core = decorPart(parent, "EmberCore", V(1.6, 0.45, 1.6), cf * CF(0, -1.25, 0), "D96B32", Enum.Material.Glass, 0.18)
		local light = parts.Light(core, 19, 0.9)
		light.Color = Color3.fromHex("FF7B3D")
	elseif id == "Frost" then
		-- Frozen silver-iron & crystal ceiling lantern with asymmetric icicle cluster.
		decorPart(parent, "FrostCanopy", V(0.65, 0.10, 0.65), cf * CF(0, 0.40, 0), "8FB6CC", Enum.Material.Metal)
		decorPart(parent, "FrostRod", V(0.14, 0.65, 0.14), cf * CF(0, 0.08, 0), "8FB6CC", Enum.Material.Metal)
		local lf = cf * CF(0, -0.58, 0)
		decorPart(parent, "FrostLanternCap", V(1.15, 0.14, 1.15), lf * CF(0, 0.50, 0), "7D9FB5", Enum.Material.Metal)
		decorPart(parent, "FrostLanternBase", V(1.05, 0.12, 1.05), lf * CF(0, -0.50, 0), "7D9FB5", Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				decorPart(parent, "FrostLanternBar", V(0.10, 0.96, 0.10), lf * CF(sx * 0.44, 0, sz * 0.44), "8FB6CC", Enum.Material.Metal)
			end
		end
		local core = decorPart(parent, "FrostLanternCore", V(0.72, 0.82, 0.72), lf, "BFEAFF", Enum.Material.Glass, 0.20)
		local light = parts.Light(core, 18, 0.82)
		light.Color = Color3.fromHex("B5E6FF")
		local icicles = {
			{ x = -0.50, z = 0.42, h = 1.15, rx = 0.05, ry = 0.4, rz = -0.06 },
			{ x = 0.48, z = -0.38, h = 1.65, rx = -0.04, ry = 1.1, rz = 0.05 },
			{ x = 0.25, z = 0.50, h = 0.85, rx = 0.06, ry = 0.8, rz = 0.04 },
			{ x = -0.32, z = -0.48, h = 1.38, rx = -0.05, ry = 0.2, rz = -0.04 },
		}
		for _, ic in icicles do
			decorPart(parent, "Icicle", V(0.22, ic.h, 0.22), lf * CF(ic.x, -0.46, ic.z) * angle(ic.rx, ic.ry, ic.rz) * CF(0, -ic.h / 2, 0), "CBEBFF", Enum.Material.Ice, 0.22)
		end
	elseif id == "Overgrown" then
		-- Abandoned rusted iron lantern tangled in hanging vines.
		decorPart(parent, "LanternCanopy", V(0.65, 0.10, 0.65), cf * CF(0, 0.40, 0), "3D352B", Enum.Material.Metal)
		decorPart(parent, "LanternChain", V(0.14, 0.65, 0.14), cf * CF(0, 0.08, 0), "3D352B", Enum.Material.Metal)
		local lf = cf * CF(0, -0.58, 0) * angle(0.07, 0.25, -0.05)
		decorPart(parent, "LanternCap", V(1.15, 0.14, 1.15), lf * CF(0, 0.50, 0), "463E31", Enum.Material.Metal)
		decorPart(parent, "LanternBase", V(1.05, 0.12, 1.05), lf * CF(0, -0.50, 0), "463E31", Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				decorPart(parent, "LanternBar", V(0.10, 0.96, 0.10), lf * CF(sx * 0.44, 0, sz * 0.44), "463E31", Enum.Material.Metal)
			end
		end
		local core = decorPart(parent, "LanternCore", V(0.70, 0.80, 0.70), lf, "CBD49B", Enum.Material.Glass, 0.18)
		local light = parts.Light(core, 17, 0.78)
		light.Color = Color3.fromHex("C8D99B")
		local vines = {
			{ anchor = cf * CF(0.30, 0.38, 0.24), h = 2.8, rx = 0.06, rz = -0.08, color = "3A6B39" },
			{ anchor = lf * CF(-0.48, 0.45, -0.46), h = 2.2, rx = -0.05, rz = 0.06, color = "2F5A30" },
			{ anchor = lf * CF(0.46, 0.42, -0.45), h = 1.6, rx = 0.04, rz = 0.07, color = "3A6B39" },
			{ anchor = lf * CF(-0.45, 0.40, 0.48), h = 3.05, rx = -0.07, rz = -0.05, color = "2F5A30" },
		}
		for _, v in vines do
			decorPart(parent, "HangingVine", V(0.20, v.h, 0.20), v.anchor * angle(v.rx, 0, v.rz) * CF(0, -v.h / 2, 0), v.color, Enum.Material.Grass)
		end
	elseif id == "CyberNoir" then
		-- Sleek matte dark-gunmetal suspended linear industrial fixture.
		for _, sx in { -1, 1 } do
			decorPart(parent, "CyberRod", V(0.10, 0.56, 0.10), cf * CF(sx * 1.45, 0.17, 0), "3A4A5C", Enum.Material.Metal)
			decorPart(parent, "CyberEndCap", V(0.16, 0.26, 0.74), cf * CF(sx * 1.92, -0.10, 0), "3A4A5C", Enum.Material.Metal)
		end
		decorPart(parent, "CyberFixtureBody", V(3.8, 0.22, 0.68), cf * CF(0, -0.10, 0), "1C232E", Enum.Material.Metal)
		decorPart(parent, "CyberLouver", V(3.6, 0.06, 0.74), cf * CF(0, -0.02, 0), "3A4A5C", Enum.Material.Metal)
		decorPart(parent, "CyberLouver", V(3.6, 0.04, 0.72), cf * CF(0, -0.18, 0), "3A4A5C", Enum.Material.Metal)
		local diffuser = decorPart(parent, "CyberDiffuser", V(3.4, 0.08, 0.42), cf * CF(0, -0.22, 0), "78D6E3", Enum.Material.Glass, 0.14)
		local light = parts.Light(diffuser, 19, 0.86)
		light.Color = Color3.fromHex("8BE4F0")
	elseif id == "Void" then
		-- Fractured floating obsidian halo + hovering violet crystal (NO eyes, NO TargetAnomalyPart).
		decorPart(parent, "VoidCanopy", V(0.65, 0.10, 0.65), cf * CF(0, 0.40, 0), "20182E", Enum.Material.Basalt)
		local hf = cf * CF(0, -0.75, 0) * angle(0.12, 0.2, -0.1)
		decorPart(parent, "VoidHalo", V(2.4, 0.18, 0.18), hf * CF(0, 0.06, 1.11) * angle(0, 0.08, 0.06), "20182E", Enum.Material.Basalt)
		decorPart(parent, "VoidHalo", V(2.4, 0.18, 0.18), hf * CF(0, -0.06, -1.11) * angle(0, -0.06, -0.08), "20182E", Enum.Material.Basalt)
		decorPart(parent, "VoidHalo", V(0.18, 0.18, 2.04), hf * CF(1.11, -0.04, 0) * angle(0.09, 0, 0.05), "20182E", Enum.Material.Basalt)
		decorPart(parent, "VoidHalo", V(0.18, 0.18, 2.04), hf * CF(-1.11, 0.05, 0) * angle(-0.07, 0, -0.06), "20182E", Enum.Material.Basalt)
		local crystal = decorPart(parent, "VoidDecor", V(0.65, 1.35, 0.65), cf * CF(0, -0.75, 0) * angle(0.35, 0.55, 0.25), "7E54C2", Enum.Material.Glass, 0.22)
		local light = parts.Light(crystal, 17, 0.72)
		light.Color = Color3.fromHex("9A70E8")
	end
end

local FIRE_CABINET_PALETTES = {
	CyberNoir = { Casing = "1E2633", Frame = "587082", Gauge = "6CE0EE", Glass = "8AB8C4", Extinguisher = "B0222A" },
	Medieval = { Casing = "5E201E", Frame = "453D35", Extinguisher = "B82424" },
	Inferno = { Casing = "3B1F1C", Frame = "261E1D", Extinguisher = "B82424" },
	Frost = { Casing = "436678", Frame = "7A9DB0", Extinguisher = "B82424" },
	Overgrown = { Casing = "4E3A2B", Frame = "4B563E", Extinguisher = "B82424" },
	Void = { Casing = "2B1E3B", Frame = "493463", Extinguisher = "B82424" },
}

local CABINET_CASING_PARTS = {
	CabinetSideL = true,
	CabinetSideR = true,
	CabinetTop = true,
	CabinetBottom = true,
}

local CABINET_FRAME_PARTS = {
	CabinetFrameTop = true,
	CabinetFrameBottom = true,
	CabinetFrameLeft = true,
	CabinetFrameRight = true,
}

local LAMP_METAL_PARTS = {
	LampBase = true,
	Stem = true,
	FloorLampPole = true,
	LampCollar = true,
	LampFinial = true,
}

local function restyleRoomProps(roomModel, theme, decorFolder)
	local id = theme.Id
	local cabPalette = FIRE_CABINET_PALETTES[id]
	local restyleCyberLamps = (id == "CyberNoir")
	local restyleWarmVanity = (id == "Medieval" or id == "Inferno")
	if not cabPalette and not restyleCyberLamps and not restyleWarmVanity then
		return
	end

	for _, desc in roomModel:GetDescendants() do
		if desc:IsDescendantOf(decorFolder) or isInsideBiomeWing(desc, roomModel) then
			continue
		end
		if isExitElevatorSemantic(desc, roomModel) then
			continue
		end
		if cabPalette and desc:IsA("Model") and desc.Name == "CorridorProp_FireCabinet" then
			local casingColor = Color3.fromHex(cabPalette.Casing)
			local frameColor = Color3.fromHex(cabPalette.Frame)
			local extColor = Color3.fromHex(cabPalette.Extinguisher)
			local gaugeColor = cabPalette.Gauge and Color3.fromHex(cabPalette.Gauge)
			local glassColor = cabPalette.Glass and Color3.fromHex(cabPalette.Glass)
			for _, p in desc:GetDescendants() do
				if p:IsA("BasePart") then
					if CABINET_CASING_PARTS[p.Name] then
						p.Color = casingColor
					elseif CABINET_FRAME_PARTS[p.Name] then
						p.Color = frameColor
					elseif p.Name == "Extinguisher" then
						p.Color = extColor
					elseif gaugeColor and p.Name == "Gauge" then
						p.Color = gaugeColor
					elseif glassColor and p.Name == "CabinetGlass" then
						p.Color = glassColor
					end
				end
			end
		elseif restyleCyberLamps and desc:IsA("Model") and (desc.Name == "TableLamp" or desc.Name == "FloorLamp") then
			for _, p in desc:GetDescendants() do
				if p:IsA("BasePart") then
					if p.Name == "Shade" then
						p.Color = Color3.fromHex("202A36")
						p.Material = Enum.Material.Metal
					elseif LAMP_METAL_PARTS[p.Name] then
						p.Color = Color3.fromHex("5E6F7E")
						p.Material = Enum.Material.Metal
					elseif p.Name == "Bulb" then
						p.Color = Color3.fromHex("8BE6F2")
						p.Material = Enum.Material.Glass
					end
				elseif p:IsA("PointLight") or p:IsA("SpotLight") then
					p.Color = Color3.fromHex("95E4F0")
				end
			end
		elseif desc:IsA("BasePart") and desc.Name == "VanityLamp" then
			if restyleCyberLamps then
				desc.Color = Color3.fromHex("7EDCE8")
				desc.Material = Enum.Material.Glass
				desc.Transparency = 0.14
				for _, l in desc:GetDescendants() do
					if l:IsA("PointLight") or l:IsA("SpotLight") then
						l.Color = Color3.fromHex("90E2EE")
					end
				end
			elseif restyleWarmVanity then
				desc.Color = Color3.fromHex("D9A35F")
				desc.Material = Enum.Material.Glass
				desc.Transparency = 0.18
				for _, l in desc:GetDescendants() do
					if l:IsA("PointLight") or l:IsA("SpotLight") then
						l.Color = Color3.fromHex("FFB96B")
					end
				end
			end
		end
	end
end

local function buildCornerDecor(parent, cf, theme)
	local id = theme.Id
	if id == "Overgrown" then
		decorPart(parent, "FloorRoot", V(0.55, 1.1, 2.2), cf * CF(0, 0.35, 0) * angle(0.22, 0.6, 0), "4A3828", Enum.Material.Wood)
	elseif id == "Frost" then
		decorPart(parent, "FrostDrift", V(2.4, 0.55, 2.4), cf * CF(0, 0.2, 0) * angle(0, 0.35, 0), "C2E2F2", Enum.Material.Ice, 0.15)
	elseif id == "Void" then
		-- Static matte Void ceiling/corner decor, visually distinct from Tendrils anomaly.
		decorPart(parent, "VoidDecorTendril", V(0.22, 2.2, 0.24), cf * CF(0, 8.8, 0) * angle(0.35, 0.2, -0.4), "281E38", Enum.Material.Basalt)
		decorPart(parent, "VoidDecorTendril", V(0.18, 1.6, 0.2), cf * CF(0.35, 9.1, -0.3) * angle(-0.3, 0.6, 0.45), "281E38", Enum.Material.Basalt)
		decorPart(parent, "VoidDecorCrystal", V(0.55, 1.5, 0.55), cf * CF(0, 1.8, 0) * angle(0.2, 0.5, 0.35), "7952B5", Enum.Material.Glass, 0.26)
	elseif id == "Inferno" then
		decorPart(parent, "EmberCrack", V(0.24, 0.12, 3.2), cf * CF(0, 0.04, 0) * angle(0, 0.45, 0), "C96634", Enum.Material.Glass, 0.22)
		local ember = decorPart(parent, "EmberGlow", V(0.35, 0.35, 0.35), cf * CF(0, 0.2, 0), "FF8B47", Enum.Material.Glass, 0.3)
		parts.Light(ember, 9, 0.45)
	end
end

local function buildDoorForging(doorPanel, theme)
	if theme.Id ~= "Inferno" and theme.Id ~= "Medieval" then return end
	local bandColor = if theme.Id == "Inferno" then "241C1B" else "4F4842"
	for _, dy in { -2.2, 2.2 } do
		local band = Instance.new("Part")
		band.Name = "ForgedBand"
		band.Anchored = false
		band.CanCollide = false
		band.CanQuery = false
		band.CanTouch = false
		band.Massless = true
		band.Size = V(doorPanel.Size.X + 0.06, 0.28, doorPanel.Size.Z + 0.08)
		band.Color = Color3.fromHex(bandColor)
		band.Material = Enum.Material.Metal
		band.CFrame = doorPanel.CFrame * CF(0, dy, 0)
		band.Parent = doorPanel.Parent
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = doorPanel, band
		weld.Parent = band
	end
end

local function attachParticles(parent, cf, theme)
	local cfg = theme.Particles
	if not cfg then return end
	local anchor = parts.Marker(parent, "ThemeParticles", cf)
	anchor.Size = V(24, 8, 24)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "AmbientParticles"
	emitter.Color = ColorSequence.new(Color3.fromHex(cfg.Color))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.55),
		NumberSequenceKeypoint.new(0.75, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = cfg.Rate
	emitter.Speed = NumberRange.new(cfg.Speed * 0.5, cfg.Speed)
	emitter.Lifetime = NumberRange.new(cfg.Lifetime * 0.65, cfg.Lifetime)
	emitter.Size = NumberSequence.new(cfg.Size)
	emitter.Drag = cfg.Drag
	emitter.SpreadAngle = Vector2.new(cfg.Spread, cfg.Spread)
	emitter.EmissionDirection = if theme.Id == "Frost" then Enum.NormalId.Bottom else Enum.NormalId.Top
	emitter.LockedToPart = false
	emitter.Parent = anchor
end

local function stripMismatchedProps(roomModel, theme, decorFolder)
	local removedSet = THEME_REMOVED_PROPS[theme.Id]
	if not removedSet or next(removedSet) == nil then
		return
	end

	local anchors = roomModel:FindFirstChild("AnomalyAnchor")
	local toDestroy = {}

	for _, desc in roomModel:GetDescendants() do
		if desc:IsDescendantOf(decorFolder) or isInsideBiomeWing(desc, roomModel) then
			continue
		end
		if isExitElevatorSemantic(desc, roomModel) then
			continue
		end
		if anchors and (desc == anchors or desc:IsDescendantOf(anchors)) then
			continue
		end
		if (desc:IsA("Model") or desc:IsA("BasePart")) and removedSet[desc.Name] and not PROTECTED_PROPS[desc.Name] and not isInsideWallTV(desc, roomModel) then
			table.insert(toDestroy, desc)
		end
	end

	if removedSet.CorridorProp_VendingMachine and anchors then
		for _, anchor in anchors:GetChildren() do
			if anchor:GetAttribute("Kind") == "Vending" then
				table.insert(toDestroy, anchor)
			end
		end
	end

	for _, inst in toDestroy do
		if inst.Parent then
			inst:Destroy()
		end
	end
end

function ThemeApplier.Apply(roomModel, theme)
	if not theme then return end
	roomModel:SetAttribute("ThemeId", theme.Id)
	roomModel:SetAttribute("ThemeName", theme.Name)
	local decorFolder = Instance.new("Folder")
	decorFolder.Name = "ThemeDecor"
	decorFolder.Parent = roomModel

	stripMismatchedProps(roomModel, theme, decorFolder)

	local lightColor = Color3.fromHex(theme.Lighting.LightColor)
	local lightScale = theme.Lighting.LightBrightness or 1.0
	local propTargets = {}

	for _, desc in roomModel:GetDescendants() do
		if desc:IsDescendantOf(decorFolder) or isInsideBiomeWing(desc, roomModel) then
			continue
		end
		if isExitElevatorSemantic(desc, roomModel) then
			continue
		end
		if desc:IsA("BasePart") then
			local propType = desc:GetAttribute("ThemeProp")
			if propType then
				table.insert(propTargets, { Part = desc, Type = propType })
			end
			local role = inferRole(desc)
			local spec = role and theme.Materials[role]
			if spec then
				desc.Material = spec.Material
				desc.Color = Color3.fromHex(spec.Color)
				applySurface(desc, spec)
				if role == "Floor" and theme.Id == "Frost" then
					desc.CustomPhysicalProperties = FROST_FLOOR_PHYSICS
				end
				if role == "Door" then
					buildDoorForging(desc, theme)
				end
			end
		elseif desc:IsA("PointLight") then
			local parent = desc.Parent
			if parent and (parent.Name == "ExitLintel" or parent.Name == "ExitIndicator" or parent.Name == "SafeExit" or parent.Name == "QuarantineExit" or parent.Name == "ExitElevator") then
				continue
			end
			desc.Color = desc.Color:Lerp(lightColor, 0.72)
			desc.Brightness = math.clamp(desc.Brightness * lightScale, 0.25, 1.45)
		end
	end

	restyleRoomProps(roomModel, theme, decorFolder)

	-- Layer 2: replace/augment tagged props (using Assets/Themes/<Id>/<PropType> when present).
	local function removeOriginal(part)
		if part:GetAttribute("ReplaceContainer") and part.Parent and part.Parent.Name == "DefaultPainting" then
			part.Parent:Destroy()
		elseif part.Parent then
			part:Destroy()
		end
	end
	for _, target in propTargets do
		local p, propType = target.Part, target.Type
		local cf = p.CFrame
		if theme.Id ~= "Classic" and tryCustomAsset(theme.Id, propType, decorFolder, cf) then
			if propType == "WallLamp" or propType == "Painting" or propType == "CeilingDecor" then
				removeOriginal(p)
			end
			continue
		end
		if propType == "WallLamp" and theme.Id ~= "Classic" then
			buildWallLamp(decorFolder, cf, theme)
		elseif propType == "Painting" and theme.Id ~= "Classic" then
			removeOriginal(p)
			buildPaintingReplacement(decorFolder, cf, theme)
		elseif propType == "CeilingDecor" then
			local roomKey = p:GetAttribute("RoomKey")
			local segTag = p:GetAttribute("SegmentTag")
			local beforeCount = #decorFolder:GetChildren()
			removeOriginal(p)
			buildCeilingDecor(decorFolder, cf, theme)
			if roomKey or segTag then
				local children = decorFolder:GetChildren()
				for i = beforeCount + 1, #children do
					local part = children[i]
					if part:FindFirstChildOfClass("PointLight") then
						if roomKey then part:SetAttribute("RoomKey", roomKey) end
						if segTag then part:SetAttribute("SegmentTag", segTag) end
					end
				end
			end
		elseif propType == "CornerDecor" then
			buildCornerDecor(decorFolder, cf, theme)
		end
	end

	-- Layer 3: ambient particle emitters on both floors.
	if roomModel.PrimaryPart then
		attachParticles(decorFolder, roomModel.PrimaryPart.CFrame * CF(0, 3, -10), theme)
		attachParticles(decorFolder, roomModel.PrimaryPart.CFrame * CF(0, 14, -10), theme)
	end

	-- Layer 4: ambience sound slot (ready for Phase 3.5 SoundIds).
	local soundParent = roomModel.PrimaryPart or roomModel
	local sound = Instance.new("Sound")
	sound.Name = "ThemeAmbience"
	sound.Looped = true
	sound.Volume = theme.AmbienceVolume or 0.3
	sound.SoundId = theme.AmbienceSoundId or ""
	sound.Parent = soundParent
	if sound.SoundId ~= "" then
		sound:Play()
	end
end

return ThemeApplier
