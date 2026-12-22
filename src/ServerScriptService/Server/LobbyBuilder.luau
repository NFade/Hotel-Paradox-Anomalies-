local parts = require(script.Parent.Parts)
local config = require(game:GetService("ReplicatedStorage").Shared.Configs.UpgradesConfig)
local archDetail = require(script.Parent.ArchDetail)
local materialVariants = require(script.Parent.MaterialVariants)
local V, CF, metal = Vector3.new, CFrame.new, Enum.Material.Metal
local facing = CFrame.Angles(0, math.pi, 0)
local inward = CFrame.Angles(0, math.pi/2, 0)
local gold, mint, navy = "F6C77C", "54FFE0", "121C30"

return function(world, interact)
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	local origin = CF(0, 32, 0)
	local function block(name, size, cf, color, mat)
		return parts.Block(lobby, name, size, origin * cf, color, mat)
	end
	local function prompt(p, action, id)
		local q = Instance.new("ProximityPrompt")
		q.ActionText = action
		q.ObjectText = p.Name
		q.MaxActivationDistance = 9
		q.RequiresLineOfSight = false
		q.Parent = p
		q.Triggered:Connect(function(player) interact(player, p, id) end)
	end
	local function enter(p, id)
		p.Touched:Connect(function(hit)
			local player = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
			if player then interact(player, p, id) end
		end)
	end

	materialVariants.Apply(block("Marble", V(76,1,66), CF(0,-0.5,0), "263148", Enum.Material.Marble), "LobbyMarble")
	materialVariants.Apply(block("Ceiling", V(76,1,66), CF(0,10.5,0), navy), "HotelPlaster")
	for _, x in {-38,38} do
		materialVariants.Apply(block("Wall", V(1,10,66), CF(x,5,0), "25203A"), "HotelWallpaper")
	end
	for _, z in {-33,33} do
		materialVariants.Apply(block("Wall", V(76,10,1), CF(0,5,z), "382339"), "HotelWallpaper")
	end
	for _, x in {-25,0,25} do
		for _, z in {-20,0,20} do
			local lamp = block("Pendant", V(8,0.3,1), CF(x,9.5,z), "D2B994", Enum.Material.Neon)
			parts.Light(lamp, 28, 1.05)
		end
	end
	materialVariants.Apply(block("Runner", V(13,0.08,54), CF(0,0, -4), "812741", Enum.Material.Fabric), "HotelCarpet")
	for _, x in {-6,6} do
		block("Guide", V(0.13,0.12,53), CF(x,0,-4), "79928B", metal)
	end
	for z = -23, 16, 6 do
		for _, sign in {-1,1} do
			block("Chevron", V(2.4,0.12,0.3), CF(sign,0,z)*CFrame.Angles(0,-sign*0.52,0), "79928B", metal)
		end
	end
	parts.Label(block("Marquee", V(22,1.4,0.5), CF(0,8.8,-19)*facing, navy), "H O T E L    /    1 3", gold)
	local function arch(x, name, subtitle, color, id)
		for _, dx in {-2.45,2.45} do
			block("Frame", V(0.5,8,2), CF(x+dx,4,-30), gold, Enum.Material.Metal)
			block("Edge", V(0.24,8,0.2), CF(x+dx,4,-28.9), color, metal)
		end
		parts.Label(block("Header", V(8,1.5,2), CF(x,8.7,-30)*facing, navy), name, color)
		local door = block(id, V(4.4,7.8,0.6), CF(x,3.9,-30)*facing, "182638")
		parts.Label(door, subtitle, color)
		parts.Light(door, 12, 0.45).Color = Color3.fromHex(color)
		prompt(door, "Enter", id)
		enter(door, id)
	end
	arch(0, "MAIN SHIFT", "01\nENTER", mint, "Main")
	arch(18, "HARD SHIFT", "🔒 Prestige 1\nMore rares\n+ modifiers", "D694FF", "Hard")
	-- Reception and the brass key rack frame the left side of the lobby.
	materialVariants.Apply(block("Desk", V(13,3,4), CF(-23,1.5,-23), "5E3141", Enum.Material.Wood), "HotelWainscot")
	block("Counter", V(14,0.4,4.5), CF(-23,3.2,-23), "EAB375", Enum.Material.Marble)
	parts.Label(block("Reception", V(11,1.5,0.3), CF(-23,1.5,-20.9)*facing, navy), "R E C E P T I O N", gold)
	for i = 0,6 do
		local x = -30+i*2.35
		block("KeyPanel", V(2,6,0.7), CF(x,4.5,-32), navy)
		for j = 1,4 do
			block("Key", V(0.35,1,0.25), CF(x,1.4+j*1.25,-31.5), gold, Enum.Material.Metal)
		end
	end
	parts.Label(block("FloorGuide", V(16,1.5,0.5), CF(-23,8.5,-32)*facing, navy), "NIGHT   /   DESK", gold)
	local terminal = block("Luck", V(8,6,3), CF(-14,3,-12)*facing, "173449")
	parts.Label(terminal, "LUCK  ↑\nUPGRADE", mint)
	block("Trim", V(8,0.3,3), CF(-14,6,-12), "79928B", metal)
	prompt(terminal, "Upgrade Luck", "Luck")
	local filmTerminal = block("Film", V(8,6,3), CF(-14,3,0)*facing, "1E3046")
	parts.Label(filmTerminal, "FILM  ↑\nКАДРЫ", gold)
	block("Trim", V(8,0.3,3), CF(-14,6,0), "B8985E", metal)
	prompt(filmTerminal, "Upgrade Film", "Film")
	local drone = block("Drone", V(9,5,3), CF(15,2.5,4)*facing, "152337")
	parts.Label(drone, "DRONE\n🔒 $"..config.DronePrice, gold)
	prompt(drone,"Купить дрон за $"..config.DronePrice,"Drone")
	block("Chassis",V(3,1.3,2),CF(15,8,4),"667392",Enum.Material.Metal)
	block("Optic",V(1,0.5,0.3),CF(15,8,5),"66757A",metal)
	for _, side in {-1,1} do
		block("Rotor",V(3,0.2,3),CF(15+side*2.7,8.5,4),"66757A",metal)
		local speed = side == -1
		local name = if speed then "Speed" else "DroneLuck"
		local pad = block(name,V(6,4,3),CF(15+side*8,2,4)*facing,navy)
		parts.Label(pad,if speed then "SPEED ↑" else "LUCK ↑",mint)
		prompt(pad,"Улучшить",name)
	end
	parts.Label(block("VaultHeader", V(30,1.3,1), CF(36,9,0)*inward, navy), "OFFLINE   /   VAULT", gold)
	for slot, requirement in config.VaultRequirements do
		local z = (slot - 3) * 10
		local p = block("Vault"..slot, V(4.4,7.8,1), CF(36,3.9,z)*inward, navy)
		local locked = requirement > 0
		parts.Label(p, if locked then "🔒 Prestige "..requirement else "0"..slot.."\nКупите дрон", gold)
		local strip = block("Lock"..slot, V(4.4,0.25,1), CF(36,7.8,z)*inward, if locked then "D694FF" else "79928B", metal)
		parts.Light(strip, 9, 0.35)
		prompt(p, "Проверить", slot)
	end
	local function display(name, z, width, color)
		local cf = CF(-37.1, 5, z) * CFrame.Angles(0, -math.pi / 2, 0)
		block("DisplayTrim", V(width + 0.35, 7.7, 0.24), cf, color, metal)
		local panel = block(name, V(width, 7.35, 0.32), cf * CF(0, 0, -0.13), navy)
		parts.Label(panel, "", color)
		return panel
	end
	display("IndexBoard", -20, 17, mint)
	display("BestBoard", 0, 17, gold)
	local group = display("Group", 20, 14, mint)
	group.Sign.Title.Text = "JOIN GROUP\n+30% LUCK   •   +$500" .. (if config.GroupId <= 0 then "\nСкоро" else "")
	prompt(group, "Проверить участие", "Group")
	archDetail.LobbyMillwork(lobby, origin)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Arrival"
	spawn.Size = V(8,0.2,5)
	spawn.Anchored, spawn.Neutral, spawn.Duration = true, true, 0
	spawn.Transparency = 1
	spawn.CFrame = origin * CF(0,0.1,19)
	spawn.Parent = lobby
	lobby.Parent = world
	return spawn
end
