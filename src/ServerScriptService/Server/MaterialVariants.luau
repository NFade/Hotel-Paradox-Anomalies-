local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HotelThemesConfig = require(ReplicatedStorage.Shared.Configs.HotelThemesConfig)

local MaterialVariants = {}

local ROLE_ORDER = { "Floor", "Wall", "Ceiling", "Carpet", "Trim", "Wood", "Door" }

local function makeSlot(name, baseMaterial, studsPerTile, surface)
	return {
		Name = name,
		BaseMaterial = baseMaterial,
		StudsPerTile = studsPerTile or 8,
		ColorMap = (surface and surface.ColorMap) or "",
		NormalMap = (surface and surface.NormalMap) or "",
		RoughnessMap = (surface and surface.RoughnessMap) or "",
		MetalnessMap = (surface and surface.MetalnessMap) or "",
	}
end

local function hasAnyMap(slot)
	return slot.ColorMap ~= ""
		or slot.NormalMap ~= ""
		or slot.RoughnessMap ~= ""
		or slot.MetalnessMap ~= ""
end

MaterialVariants.BaseSlots = {
	makeSlot("HotelWallpaper", Enum.Material.SmoothPlastic, 8),
	makeSlot("HotelParquet", Enum.Material.WoodPlanks, 6),
	makeSlot("HotelWainscot", Enum.Material.Wood, 6),
	makeSlot("HotelCarpet", Enum.Material.Fabric, 4),
	makeSlot("HotelBrass", Enum.Material.Metal, 4),
	makeSlot("HotelPlaster", Enum.Material.SmoothPlastic, 8),
	makeSlot("LobbyMarble", Enum.Material.Marble, 8),
}

local slots = {}
for _, slot in MaterialVariants.BaseSlots do
	table.insert(slots, slot)
end
for _, theme in HotelThemesConfig.List do
	local materials = theme.Materials
	if materials then
		for _, role in ROLE_ORDER do
			local spec = materials[role]
			if spec and spec.Variant and spec.Variant ~= "" then
				table.insert(slots, makeSlot(spec.Variant, spec.Material, spec.StudsPerTile, spec.Surface))
			end
		end
	end
end
MaterialVariants.Slots = slots

function MaterialVariants.Init()
	for _, slot in MaterialVariants.Slots do
		if MaterialService:FindFirstChild(slot.Name) or not hasAnyMap(slot) then
			continue
		end
		pcall(function()
			local variant = Instance.new("MaterialVariant")
			variant.Name = slot.Name
			variant.BaseMaterial = slot.BaseMaterial
			variant.StudsPerTile = slot.StudsPerTile
			variant.ColorMap = slot.ColorMap
			variant.NormalMap = slot.NormalMap
			variant.RoughnessMap = slot.RoughnessMap
			variant.MetalnessMap = slot.MetalnessMap
			variant.Parent = MaterialService
		end)
	end
end

function MaterialVariants.Apply(part: BasePart, variantName: string?): boolean
	if not part or not part:IsA("BasePart") then
		return false
	end
	if type(variantName) == "string" and variantName ~= "" then
		local existing = MaterialService:FindFirstChild(variantName)
		if existing and existing:IsA("MaterialVariant") then
			part.MaterialVariant = variantName
			return true
		end
	end
	part.MaterialVariant = ""
	return false
end

return MaterialVariants
