local shared = game:GetService("ReplicatedStorage").Shared
local remotes = require(shared.Remotes)
local config = require(shared.Configs.UpgradesConfig)
local rarity = require(shared.Configs.RarityConfig)
local locations = require(shared.Configs.LocationsConfig)
local anomalies = require(shared.Configs.AnomaliesConfig)
local themes = require(shared.Configs.HotelThemesConfig)
local roll = require(shared.Utils.WeightedRoll)
local dataManager = require(script.Parent.DataManager)
local progression = require(script.Parent.Progression)
local catalog = require(shared.Configs.IndexCatalog)
local boards = require(script.Parent.LeaderboardManager)
local quests = require(script.Parent.QuestsManager)
local rewards = require(script.Parent.Rewards)
local builder = require(script.Parent.LocationBuilder)
local spawner = require(script.Parent.AnomalySpawner)
local vault = require(script.Parent.OfflineVaultManager)
local goldenKey = require(script.Parent.GoldenKey)
local doors = require(script.Parent.Doors)

local market = require(script.Parent.MarketplaceHandler)
local chase = require(script.Parent.Chase)
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local studio = runService:IsStudio()
local Shift = {}
local rng = Random.new()
local layoutRng = Random.new()
local world, arrival
local slots, runs = {}, {}

local function toast(player, message, color)
	remotes.Toast:FireClient(player, message, color or "FFCF83")
end

local function isAdmin(player)
	if runService:IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	if player.Name == "efekingggg" then return true end
	return false
end

local function luck(session)
	return progression.Luck(session.Data, session.Member, session.Streak)
end

function Shift.Update(player)
	local session = dataManager.Get(player)
	if not session then return end
	local data, room = session.Data, runs[player]
	boards.Update(player, data, room == nil)
	local daily = rewards.Daily(data, os.time())
	session.DailyDate = daily.Date
	remotes.Update:FireClient(player, {
		Cash = data.Cash, XP = data.XP, Level = data.Upgrades.LuckLevel, FilmLevel = data.Upgrades.FilmLevel or 0,
		Prestige = data.Prestige, Quests = data.Quests.Slots, Daily = daily, Member = session.Member,
		Streak = session.Streak, Luck = luck(session), Index = data.Index, Timers = vault.Timers(data),
		Location = room and room.Location.Name, Scanned = room and room.Found > 0,
		Found = room and room.Found, TotalAnomalies = room and #room.Encounters or 0,
		Complete = room and room.Found > 0 and room.Found == #room.Encounters,
		Number = room and room.Number, Onboarding = room and room.Onboarding,
		Mode = room and room.Mode, Serial = session.Serial,
		Shots = room and room.Shots, MaxShots = room and room.MaxShots, Retry = room and room.OfferUntil,
		UsedRetry = room and room.UsedRetry, AwaitingChoice = room and room.AwaitingChoice == true,
		Theme = room and room.Theme and room.Theme.Name,
		ThemeId = room and room.Theme and room.Theme.Id,
		ThemePay = room and room.Theme and room.Theme.Pay,
		ThemeColor = room and room.Theme and room.Theme.Color,
		HasKey = room and room.HasKey == true,
		Hint = room and room.Hint, Pass = market.HasPass(data), Mock = studio,
		Drone = data.Upgrades.DroneUnlocked, Speed = data.Upgrades.DroneSpeedLevel,
		DroneLuck = data.Upgrades.DroneLuckLevel, SearchAt = vault.NextSearch(data,os.time()),
	})
end

function Shift.Loaded(player)
	local session = dataManager.Get(player)
	if not session then return end
	if not session.Started then
		session.Started = true
		local found,cash = vault.Tick(session.Data,rng,os.time(),true)
		if found > 0 or cash > 0 then
			session.Welcome = "Дрон за время отсутствия  •  "..found.." находок  +$"..cash
		end
		task.spawn(function()
			while task.wait(1) and dataManager.Get(player) == session do
				local finds,earned = vault.Tick(session.Data,rng,os.time(),false)
				if finds > 0 or earned > 0 or session.DailyDate ~= math.floor(os.time() / 86400) then
					Shift.Update(player)
					if finds > 0 and not runs[player] then toast(player,"Дрон доставил находку в Vault") end
				end
			end
		end)
	end
	Shift.Update(player)
	if (session.ClientReady or player:GetAttribute("HotelClientReady")) and session.Welcome then
		toast(player,session.Welcome)
		session.Welcome = nil
	end
end

local function destroyRoom(room)
	if not room or room.Destroyed then return end
	room.Destroyed = true
	if room.StopChase then
		room.StopChase()
		room.StopChase = nil
	end
	if room.GoldenKey then room.GoldenKey.Cleanup() end
	for _, item in room.Encounters do item.Cleanup() end
	if room.Model then room.Model:Destroy() end
	slots[room.Slot] = nil
	if room.Owner and runs[room.Owner] == room then
		runs[room.Owner] = nil
	end
end

local function removeRoom(player)
	destroyRoom(runs[player])
end

local function living(player)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and character:FindFirstChild("HumanoidRootPart")
end

local function safeMove(player, destination)
	local root = living(player)
	if not root or not player.Character then return end
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	if hum and player:GetAttribute("AdminSpeed") == true then
		hum.WalkSpeed = 36
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	local pad = Instance.new("Part")
	pad.Name = "SpawnSafetyPad"
	pad.Anchored = true
	pad.CanCollide = true
	pad.CanQuery = false
	pad.CanTouch = false
	pad.Transparency = 1
	pad.Size = Vector3.new(10, 1, 10)
	pad.CFrame = CFrame.new(destination.Position - Vector3.new(0, 3.6, 0))
	pad.Parent = workspace
	root.Anchored = true
	player.Character:PivotTo(destination)
	task.spawn(function()
		local start = os.clock()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		while true do
			local elapsed = os.clock() - start
			if elapsed >= 0.45 or not root.Parent or not player.Character then break end
			if elapsed >= 0.35 then
				params.FilterDescendantsInstances = { player.Character, pad }
				if workspace:Raycast(root.Position, Vector3.new(0, -10, 0), params) then
					break
				end
			end
			task.wait(0.05)
		end
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.Anchored = false
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and player:GetAttribute("AdminSpeed") == true then
				h.WalkSpeed = 36
			end
		end
		local remaining = 0.8 - (os.clock() - start)
		if remaining > 0 then task.wait(remaining) end
		pad:Destroy()
	end)
end

function Shift.Reset(player, teleport, keepStreak)
	local oldRoom = runs[player]
	if oldRoom then
		oldRoom.Exiting = true
		if oldRoom.StopChase then
			oldRoom.StopChase()
			oldRoom.StopChase = nil
		end
	end
	local session = dataManager.Get(player)
	if session and not keepStreak then session.Streak = 0 end
	if teleport and arrival then
		pcall(function() player:RequestStreamAroundAsync(arrival.CFrame.Position, 1.5) end)
		safeMove(player, arrival.CFrame + Vector3.new(0, 3.5, 0))
	end
	destroyRoom(oldRoom)
	if session and dataManager.Get(player) == session then
		Shift.Update(player)
	end
end

local function openExitElevator(model, door)
	local exit = door or (model and model:FindFirstChild("ExitElevator", true))
	if not exit then return end
	exit.Material = Enum.Material.Metal
	exit.Color = Color3.fromHex("1F4E42")
	local sign = exit:FindFirstChild("Sign")
	local title = sign and sign:FindFirstChild("Title")
	if title and title:IsA("TextLabel") then
		title.Text = "EXIT ELEVATOR\nOPEN"
		title.TextColor3 = Color3.fromHex("76FFD8")
	end
	local openColor = Color3.fromHex("47FFAB")
	local container = exit.Parent or model
	for _, name in { "ExitIndicator", "ExitLintel" } do
		local sibling = (container and container:FindFirstChild(name)) or (model and model:FindFirstChild(name, true))
		if sibling and sibling:IsA("BasePart") then
			sibling.Color = openColor
		end
	end
	local prompt = exit:FindFirstChild("ExitPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ObjectText = "EXIT ELEVATOR"
		prompt.ActionText = "Выйти в лифт"
	end
end

local function nextRoom(player, session, mode, vaultSlot, location, encounters, number, onboarding, previewModel, theme, forceKey, oldRoom)
	local data = session.Data
	local options
	if not location then
		if not number then
			number = 1
			if mode == "Main" and not data.CompletedFirstOnboarding then
				onboarding = 1
			end
		end
		if onboarding then
			local intro, anomaly, modifier, introTheme = roll.Onboarding(1)
			location, theme = intro, introTheme
			options = { Straight = true }
			encounters = {{Anomaly = anomaly, Modifier = modifier, AnchorName = "Near"}}
		else
			location, encounters, theme = roll.Next(rng, luck(session), mode == "Hard")
		end
	end
	theme = theme or themes.ById.Classic
	local slot = 1
	while slots[slot] do slot += 1 end
	session.Serial = (session.Serial or 0) + 1
	local model = previewModel or builder.Generate(location, layoutRng:NextInteger(1, 2^31 - 1), theme, options)
	builder.Place(model, slot, session.Serial % 2 == 1, player)
	model.Name = "Run_" .. player.UserId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local maxShots = config.MaxFilm(data.Upgrades.FilmLevel or 0, market.HasPass(data))
	local room = {
		Owner = player,
		Mode = mode, Model = model, Location = location, Encounters = encounters, Found = 0,
		Slot = slot, Vault = vaultSlot, Number = number, Onboarding = onboarding, NextScan = 0,
		Serial = session.Serial, MaxShots = maxShots, Shots = maxShots,
		Theme = theme, HasKey = false,
	}
	spawner.Spawn(room, player, rng)
	goldenKey.Spawn(room, player, rng, luck(session), forceKey, function()
		if runs[player] ~= room then return end
		if mode ~= "Preview" then
			quests.Advance(data, "Key")
			progression.RecordBest(data, room)
		end
		Shift.Update(player)
		remotes.Banner:FireClient(player, {
			Kind = "Key",
			Mult = config.KeyMult,
			Title = "GOLDEN KEY 13",
			Color = "FFD66E",
		})
		toast(player, "🔑 Золотой Ключ 13  •  Награда этажа ×1.5", "FFD66E")
	end)
	if mode == "Main" or mode == "Hard" then
		data.CleanRooms = 0
	end

	local exitDoor = model:FindFirstChild("ExitElevator", true)
	if exitDoor and exitDoor:IsA("BasePart") then
		local function tryExit(fromPrompt)
			if room.Exiting or runs[player] ~= room or not player.Character then return end
			local root = living(player)
			local maxDist = if fromPrompt then 12 else 10
			if not root or (root.Position - exitDoor.Position).Magnitude > maxDist or not dataManager.Get(player) then return end
			if not fromPrompt and math.abs(exitDoor.CFrame:PointToObjectSpace(root.Position).X) > 3.6 then return end
			if room.OfferUntil and room.Found == 0 then return end
			if room.Found == 0 then
				if fromPrompt or not room.Warned then
					room.Warned = true
					toast(player, "Locked  /  Scan an anomaly first")
				end
				return
			end
			if mode == "Preview" then
				room.Exiting = true
				Shift.Reset(player, true, true)
				return
			end
			-- Lock the room immediately so queued touches/prompts cannot pay twice or trigger watchdog rescue.
			room.Exiting = true
			if room.StopChase then
				room.StopChase()
				room.StopChase = nil
			end
			-- Clean up active hazard monsters immediately so nothing can hit the player during the payout choice.
			for _, enc in room.Encounters do
				if enc.Anomaly and enc.Anomaly.Hazard and enc.Cleanup then
					pcall(enc.Cleanup)
				end
			end
			local awaitChoice = (not vaultSlot and mode ~= "Preview")
			local okReward, cash, breakdown = pcall(progression.Reward, data, room, session.Streak)
			if not okReward or type(breakdown) ~= "table" then
				warn("progression.Reward failed on exit: " .. tostring(cash))
				Shift.Reset(player, true, true)
				if player.Parent then
					toast(player, "Ошибка расчёта награды — возврат в лобби", "FFD66E")
				end
				return
			end
			if not vaultSlot then
				local okQ, errQ = pcall(quests.Advance, data, "Floor")
				if not okQ then warn("quests.Advance failed on exit: " .. tostring(errQ)) end
			end
			if vaultSlot then
				remotes.Payout:FireClient(player, breakdown)
				data.Vault.Doors[tostring(vaultSlot)] = nil
				Shift.Reset(player, true, true)
			elseif awaitChoice then
				session.Streak += 1
				if onboarding == 1 or data.BestStreak >= 2 then
					data.CompletedFirstOnboarding = true
				end
				local okV, errV = pcall(vault.Advance, data, os.time())
				if not okV then warn("vault.Advance failed on exit: " .. tostring(errV)) end
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				root.Anchored = true
				room.AwaitingChoice = true
				breakdown.AwaitChoice = true
				breakdown.Serial = room.Serial
				breakdown.NextStreak = session.Streak
				remotes.Payout:FireClient(player, breakdown)
				Shift.Update(player)
			else
				remotes.Payout:FireClient(player, breakdown)
				Shift.Reset(player, true, true)
			end
			if player.Parent then
				local bonus = if room.FirstFound and room.FirstFound.Anomaly.Hazard then "Hazard +50%   /   " else ""
				toast(player, bonus .. "+ $" .. cash .. "   /   +" .. config.BaseXP .. " XP", "76FFD8")
			end
		end

		exitDoor.Touched:Connect(function(hit)
			if not player.Character or not hit:IsDescendantOf(player.Character) then return end
			tryExit(false)
		end)
		local exitPrompt = exitDoor:FindFirstChild("ExitPrompt")
		if exitPrompt and exitPrompt:IsA("ProximityPrompt") then
			exitPrompt.Triggered:Connect(function(triggerPlayer)
				if triggerPlayer == player then
					tryExit(true)
				end
			end)
		end
	else
		warn("ExitElevator not found in generated floor model: " .. tostring(location and location.Id))
	end
	slots[slot] = true
	model.Parent = world
	pcall(function() player:RequestStreamAroundAsync(model.EntryPivot.CFrame.Position, 1.5) end)
	session.EnteringUntil = nil
	if dataManager.Get(player) ~= session or not player.Parent then
		destroyRoom(room)
		destroyRoom(oldRoom)
		return
	end
	runs[player] = room
	safeMove(player, model.EntryPivot.CFrame)
	destroyRoom(oldRoom)
	if room.Hazard then
		room.StopChase = chase.Start(player,room,function()
			if room.Exiting or runs[player] ~= room then return end
			Shift.Reset(player,true,mode == "Preview")
			toast(player,if mode == "Preview" then "TEST / Вас догнали" else "Вас догнали  /  Серия сброшена","FF637C")
		end)
	end
	Shift.Update(player)
	if not onboarding then
		remotes.Banner:FireClient(player, {
			Kind = "Theme",
			Title = theme.Name,
			Subtitle = location.Name,
			Mult = theme.Pay,
			Color = theme.Color,
			Epic = (theme.Pay >= 5.5),
		})
	end
	if not onboarding and theme.Pay > 1 then
		toast(player, theme.Name .. "  •  ×" .. tostring(theme.Pay), theme.Color)
	end
end

local function upgrade(player, session)
	if progression.Upgrade(session.Data) then
		Shift.Update(player)
		toast(player, "Luck level "..session.Data.Upgrades.LuckLevel, "69FFE1")
	else
		toast(player, "Need $"..config.LuckCost(session.Data.Upgrades.LuckLevel))
	end
end

local function upgradeFilm(player, session)
	if progression.UpgradeFilm(session.Data) then
		local count = config.MaxFilm(session.Data.Upgrades.FilmLevel or 0, market.HasPass(session.Data))
		Shift.Update(player)
		toast(player, "Плёнка: "..count.." кадр.", "FFCA76")
	else
		toast(player, "Need $"..config.FilmCost(session.Data.Upgrades.FilmLevel or 0))
	end
end

local function interact(player, part, id)
	local session, root = dataManager.Get(player), living(player)
	if not session or not root or runs[player] or (session.EnteringUntil and os.clock() < session.EnteringUntil) or (root.Position-part.Position).Magnitude > 12 then return end
	if os.clock() < (session.InteractAt or 0) then return end
	session.InteractAt = os.clock()+0.55
	if id == "Group" then
		if config.GroupId <= 0 then
			toast(player, "Группа пока не подключена")
			return
		end
		local cash = dataManager.CheckGroup(player, session)
		if not dataManager.Get(player) then return end
		if cash == nil then
			toast(player, "Проверка недоступна. Попробуйте позже")
		elseif session.Member then
			Shift.Update(player)
			toast(player, "+30% Luck" .. (if cash > 0 then "   +$500" else "   •   Бонус получен"))
		else
			remotes.JoinGroup:FireClient(player)
		end
	elseif id == "Luck" then
		upgrade(player, session)
	elseif id == "Film" then
		upgradeFilm(player, session)
	elseif id == "Drone" or id == "DroneLuck" or id == "Speed" then
		local data = session.Data
		vault.Tick(data,rng,os.time(),false)
		if vault.Buy(data,id,os.time()) then
			toast(player,if id == "Drone" then "Дрон запущен" else "Дрон улучшен","76FFD8")
		elseif id == "Drone" and data.Upgrades.DroneUnlocked then
			toast(player,"Поиск уже идёт")
		else
			toast(player,if id ~= "Drone" and not data.Upgrades.DroneUnlocked then "Сначала купите дрон" else "Недостаточно денег")
		end
		Shift.Update(player)
	elseif id == "Hard" and session.Data.Prestige < 1 then
		toast(player, "Hard Shift  /  Requires Prestige 1")
	elseif type(id) == "number" then
		local status, loc, anomaly, modifier = vault.Use(session.Data, id, os.time())
		if status == "Ready" and loc and anomaly and modifier then
			session.EnteringUntil = os.clock() + 2.5
			nextRoom(player, session, "Vault", id, loc, {{Anomaly = anomaly, Modifier = modifier}})
		else
			local messages = {
				Locked = "Requires Prestige "..config.VaultRequirements[id],
				NoDrone = "Купите дрон в лобби", Empty = "Пусто  /  Дрон ведёт поиск",
				Busy = "One decoder at a time", Decoding = "Still decoding",
				Started = "Decoding  /  Clear a room to save 2 min",
			}
			toast(player, messages[status] or "Sample unavailable")
			Shift.Update(player)
		end
	else
		session.EnteringUntil = os.clock() + 2.5
		nextRoom(player, session, id)
	end
end

local function validVector(v)
	return typeof(v) == "Vector3" and v.Magnitude < 1e6
end

local function hitTarget(player, room, hit, origin, direction)
	if typeof(hit) ~= "Instance" or not hit:IsA("BasePart") or not hit:GetAttribute("TargetAnomalyPart")
		or not validVector(origin) or not validVector(direction) or direction.Magnitude < 0.001 then return false end
	local item
	for _, candidate in room.Encounters do
		if hit:IsDescendantOf(candidate.Target) then
			item = candidate
			break
		end
	end
	if not item then return false end
	local head = player.Character:FindFirstChild("Head")
	if not head or (origin-head.Position).Magnitude > 18 then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {player.Character}
	local shot = workspace:Raycast(origin, direction.Unit * (config.ScanDistance+18), params)
	-- The pursuer moves between the client frame and the server tick.
	if not shot or not shot.Instance:IsDescendantOf(item.Target) then return false end
	local line = shot.Position-head.Position
	if line.Magnitude > config.ScanDistance or line.Magnitude < 0.001 then return false end
	local check = workspace:Raycast(head.Position, line.Unit*(line.Magnitude+0.3), params)
	return check and check.Instance:IsDescendantOf(item.Target) and item
end

local function scan(player, session, serial, hit, origin, direction)
	local room = runs[player]
	if not room or room.Exiting or room.Serial ~= serial or (room.Found > 0 and room.Found == #room.Encounters) or room.Shots <= 0 or os.clock() < room.NextScan or not living(player) then return end
	if not player.Character:FindFirstChild("Scanner") then
		toast(player, "Equip the scanner")
		return
	end
	room.NextScan = os.clock()+0.4
	local item = hitTarget(player, room, hit, origin, direction)
	if item and item.Found then return end
	if not item then
		room.Shots = 0
		if room.Found > 0 then
			toast(player,"Промах  /  Кадры закончились  •  EXIT ELEVATOR открыт")
		elseif studio and (not room.UsedRetry or (room.Mode ~= "Preview" and not market.HasPass(session.Data))) then
			local deadline = workspace:GetServerTimeNow()+config.RetrySeconds
			room.OfferUntil = deadline
			task.delay(config.RetrySeconds,function()
				if not room.Exiting and runs[player] == room and room.OfferUntil == deadline then
					Shift.Reset(player,true,room.Mode == "Preview")
					toast(player,if room.Mode == "Preview" then "TEST / Сканы закончились" else "Сканы закончились  /  Серия сброшена","FF637C")
				end
			end)
		else
			Shift.Reset(player,true,room.Mode == "Preview")
			toast(player,if room.Mode == "Preview" then "TEST / Сканы закончились" else "Сканы закончились  /  Серия сброшена","FF637C")
			return
		end
		Shift.Update(player)
		return
	end

	item.Found = true
	item.Target:SetAttribute("Found",true)
	room.Found += 1
	room.OfferUntil = nil
	room.Shots = math.max(0, room.Shots - 1)
	room.FirstFound = room.FirstFound or item
	-- Capture actual room/wing multiplier at scan time (so roaming Pursuer/WanderingGhost outside Backrooms = x1.0).
	local actualPos = (item.Target and item.Target:IsA("PVInstance") and item.Target:GetPivot().Position) or (living(player) and living(player).Position)
	local roomMult, roomName, roomId = progression.RoomMult(item, room.Model, actualPos)
	item.CapturedRoomMult, item.CapturedRoomName, item.CapturedRoomId = roomMult, roomName, roomId
	if room.HintTarget == item then room.Hint, room.HintTarget = nil, nil end
	if item.Anomaly.Hazard then chase.Stun(room) end
	openExitElevator(room.Model, room.Model:FindFirstChild("ExitElevator", true))
	local anomaly, modifier = item.Anomaly, item.Modifier
	local sample = room.Vault and session.Data.Vault.Doors[tostring(room.Vault)]
	local fresh, bonus = false, ""
	if room.Mode ~= "Preview" and (not sample or not sample.Logged) then
		fresh = progression.Log(session.Data, anomaly, modifier, roomId)
		if roomMult > 1 then quests.Advance(session.Data, "Special") end
		if room.Found == 2 then quests.Advance(session.Data, "Combo") end
		if sample then sample.Logged = true end
		if room.Found > 1 then
			local cash, xp = progression.Bonus(session.Data,room,session.Streak,item)
			bonus = "  +$"..cash.."  +"..xp.." XP"
		end
		progression.RecordBest(session.Data, room)
	end
	local prefix = if modifier.Id == "Normal" then "" else modifier.Id.." "
	local remaining = #room.Encounters - room.Found
	local stayHint = if remaining > 0 and room.Shots > 0
		then "  •  Осталось: "..remaining.."  •  Кадры: "..room.Shots.." (останьтесь или в лифт)"
		else ""
	Shift.Update(player)
	remotes.Banner:FireClient(player, {
		Kind = "Scan",
		Name = anomaly.Name,
		Tier = anomaly.Tier,
		AnomalyMult = anomaly.Pay,
		ModId = modifier.Id,
		ModMult = modifier.Pay,
		Hazard = anomaly.Hazard == true,
		HazardMult = config.HazardMult,
		RoomName = roomName,
		RoomMult = roomMult,
		Color = rarity.Anomalies[anomaly.Tier].Color,
	})
	toast(player, (if anomaly.Hazard then "Оглушён 3,5 с  /  " elseif fresh then "NEW  /  " else "")..anomaly.Tier.."  •  "..prefix..anomaly.Name..bonus..stayHint,
		rarity.Anomalies[anomaly.Tier].Color)
end

local function previewEncounters(model, location, ids, names)
	local encounters, used, occupied = {}, {}, {}
	local minimum = rarity.Anomalies[rarity.Locations[location.Tier].Min].Rank
	for i, id in ids do
		local name = names[i]
		assert(#ids == 1 or name, "Pin every preview target")
		local anchor = name and model.AnomalyAnchor:FindFirstChild(name)
		if name then
			assert(anchor, "Unknown anchor for this layout: "..name)
			local key = anchor:GetAttribute("RoomKey")
			assert(not occupied[key], "Use separate rooms for preview targets")
			occupied[key] = true
		end
		for _, anomaly in anomalies do
			local eligible = rarity.Anomalies[anomaly.Tier].Rank >= minimum
			if eligible and not used[anomaly.Id] and (not id or anomaly.Id == id)
				and (not anchor or spawner.SupportsAnchor(anomaly,anchor)) then
				used[anomaly.Id] = true
				table.insert(encounters,{Anomaly = anomaly, Modifier = rarity.Modifiers[1], AnchorName = name})
				break
			end
		end
		assert(#encounters == i, "Anomaly unavailable, duplicated or incompatible with anchor")
	end
	return encounters
end

local function previewFloor(player, locationId, anomalyId, anchorName, seed, themeId, forceKey)
	local session = dataManager.Get(player)
	assert(session and living(player) and not runs[player], "Start a Play test and wait in the lobby")
	seed = seed or 1
	assert(type(seed) == "number" and seed%1 == 0 and seed >= 1 and seed < 2^31, "Use an integer layout seed from 1 to 2147483647")
	local ids = if type(anomalyId) == "table" then anomalyId else {anomalyId or false}
	local names = if type(anchorName) == "table" then anchorName else {anchorName}
	assert(#ids >= 1 and #ids <= 6, "Select one to six anomalies")
	local theme = if themeId == "Random" then roll.Theme(rng, luck(session), false)
		elseif themeId then assert(themes.ById[themeId], "Unknown theme ID: "..tostring(themeId))
		else themes.ById.Classic
	for _, location in locations do
		if location.Id ~= locationId then continue end
		local model = builder.Generate(location, seed, theme)
		local ok, encounters = pcall(previewEncounters,model,location,ids,names)
		if not ok then
			model:Destroy()
			error(encounters)
		end
		nextRoom(player,session,"Preview",nil,location,encounters,nil,nil,model,theme,forceKey)
		return
	end
	error("Unknown floor ID: "..tostring(locationId))
end

-- Command Bar uses a separate require cache from the running game scripts.
function Shift.Preview(player, locationId, anomalyId, anchorName, seed, themeId, forceKey)
	assert(studio, "Floor preview is Studio-only")
	local preview = game:GetService("ServerStorage"):FindFirstChild("HotelFloorPreview")
	assert(preview, "Start a Play test and switch to the server")
	return preview:Invoke(player, locationId, anomalyId, anchorName, seed, themeId, forceKey)
end

function Shift.Start()
	world = Instance.new("Folder")
	world.Name = "HotelParadox"
	arrival = require(script.Parent.LobbyBuilder)(world, interact)
	world.Lobby.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	world.Parent = workspace
	boards.Start(world.Lobby, dataManager.HasAccess)
	if studio then
		local preview = Instance.new("BindableFunction")
		preview.Name = "HotelFloorPreview"
		preview.OnInvoke = previewFloor
		preview.Parent = game:GetService("ServerStorage")
	end
	local watchdogElapsed = 0
	runService.Heartbeat:Connect(function(dt)
		watchdogElapsed += dt
		if watchdogElapsed < 0.25 then return end
		watchdogElapsed = 0
		for _, player in players:GetPlayers() do
			local root = living(player)
			if not root or root.Position.Y >= 15 then continue end
			local room = runs[player]
			if room then
				if not room.Exiting and room.Model and room.Model.Parent then
					local entry = room.Model:FindFirstChild("EntryPivot")
					if entry then safeMove(player, entry.CFrame) end
				end
			elseif arrival then
				safeMove(player, arrival.CFrame + Vector3.new(0, 3.5, 0))
			end
		end
	end)
	remotes.Action.OnServerEvent:Connect(function(player, action, ...)
		local session = dataManager.Get(player)
		if not session then
			if action == "Ready" then player:SetAttribute("HotelClientReady",true) end
			return
		end
		if action == "Ready" then
			if os.clock() >= (session.ReadyAt or 0) then
				session.ReadyAt = os.clock()+1
				session.ClientReady = true
				Shift.Loaded(player)
			end
			return
		end
		local now = os.clock()
		if action == "Look" then
			if now < (session.LookAt or 0) then return end
			local camPos, camLook = ...
			if validVector(camPos) and validVector(camLook) and camLook.Magnitude > 0.001 then
				session.LookAt = now + 0.09
				player:SetAttribute("CameraPos", camPos)
				player:SetAttribute("CameraLook", camLook.Unit)
			end
			return
		end
		if action == "Scan" then
			scan(player, session, ...)
			return
		end
		if now < (session.ActionAt or 0) then return end
		session.ActionAt = now+0.12
		local room = runs[player]
		if action == "EquipBadge" then
			local key = ...
			if type(key) == "string" and #key <= 64 and catalog.Badge(session.Data.Index, key) then
				session.Data.Index.EquippedShowcaseId = key
				Shift.Update(player)
				toast(player, "Бейдж обновлён • виден в лобби", "72FEDD")
			end
		elseif action == "ClaimQuest" or action == "ClaimDaily" or action == "Code" then
			local cash = if action == "ClaimQuest" then quests.Claim(session.Data, ...)
				elseif action == "ClaimDaily" then rewards.ClaimDaily(session.Data, os.time())
				else rewards.Code(session.Data, ...)
			Shift.Update(player)
			if cash > 0 then
				toast(player, "Награда   +$" .. cash, "72FEDD")
			else
				toast(player, if action == "Code" then "Код неверный или уже использован" else "Награда пока недоступна")
			end
		elseif action == "NextFloor" and room and room.AwaitingChoice and not room.ChoiceHandled and room.Serial == (...) then
			room.ChoiceHandled = true
			room.AwaitingChoice = false
			local root = living(player)
			if root then root.Anchored = false end
			local nextNum = (room.Number or 1) + 1
			local ok, err = pcall(nextRoom, player, session, room.Mode, nil, nil, nil, nextNum, nil, nil, nil, nil, room)
			if not ok then
				warn("nextRoom failed on NextFloor (retrying): " .. tostring(err))
				local ok2, err2 = pcall(nextRoom, player, session, room.Mode, nil, nil, nil, nextNum, nil, nil, nil, nil, room)
				if not ok2 then
					warn("nextRoom retry failed, returning safely to lobby: " .. tostring(err2))
					Shift.Reset(player, true, true)
					if player.Parent then
						toast(player, "Ошибка генерации этажа — возврат в лобби", "FFD66E")
					end
				end
			end
		elseif action == "ToLobby" and room and room.AwaitingChoice and not room.ChoiceHandled and room.Serial == (...) then
			room.ChoiceHandled = true
			room.AwaitingChoice = false
			local root = living(player)
			if root then root.Anchored = false end
			Shift.Reset(player, true, true)
		elseif action == "Mock" then
			local product, serial, slot = ...
			if room and room.Mode == "Preview" and product == "Extra" then return end
			local result = market.Mock(session.Data,room,product,serial,slot,workspace:GetServerTimeNow())
			if result then
				Shift.Update(player)
				toast(player,"TEST  /  "..result,"76FFD8")
			end
		elseif action == "Luck" then
			upgrade(player, session)
		elseif action == "Film" then
			upgradeFilm(player, session)
		elseif action == "Leave" and room and not room.Exiting and (room.Vault or room.Mode == "Preview") then
			Shift.Reset(player, true, true)
		elseif action == "Admin" then
			if not isAdmin(player) then return end
			local sub, arg1, arg2, arg3, arg4 = ...
			if sub == "AddCash" then
				local amt = tonumber(arg1) or 0
				session.Data.Cash = math.max(0, (session.Data.Cash or 0) + amt)
				Shift.Update(player)
				toast(player, "ADMIN: $" .. session.Data.Cash, "72FEDD")
			elseif sub == "ResetCash" then
				session.Data.Cash = 0
				Shift.Update(player)
				toast(player, "ADMIN: $0", "FFD66E")
			elseif sub == "AddLuck" then
				local d = math.floor(tonumber(arg1) or 10)
				session.Data.Upgrades.LuckLevel = math.max(0, (session.Data.Upgrades.LuckLevel or 0) + d)
				Shift.Update(player)
				toast(player, "ADMIN: Luck Lv." .. session.Data.Upgrades.LuckLevel, "72FEDD")
			elseif sub == "AddFilm" then
				local d = math.floor(tonumber(arg1) or 5)
				session.Data.Upgrades.FilmLevel = math.max(0, (session.Data.Upgrades.FilmLevel or 0) + d)
				if room then
					local m = config.MaxFilm(session.Data.Upgrades.FilmLevel, market.HasPass(session.Data))
					room.MaxShots = m
					room.Shots = m
				end
				Shift.Update(player)
				toast(player, "ADMIN: Film Lv." .. session.Data.Upgrades.FilmLevel, "9AC8FF")
			elseif sub == "AddPrestige" then
				local d = math.floor(tonumber(arg1) or 1)
				session.Data.Prestige = math.max(0, (session.Data.Prestige or 0) + d)
				Shift.Update(player)
				toast(player, "ADMIN: Prestige P" .. session.Data.Prestige, "EEA6FF")
			elseif sub == "AddStreak" then
				local d = math.floor(tonumber(arg1) or 10)
				session.Streak = math.max(0, (session.Streak or 0) + d)
				session.Data.BestStreak = math.max(session.Data.BestStreak or 0, session.Streak)
				Shift.Update(player)
				toast(player, "ADMIN: Streak " .. session.Streak, "FFD66E")
			elseif sub == "UnlockIndex" then
				session.Data.Index = session.Data.Index or {}
				for _, tab in catalog.Tabs do
					session.Data.Index[tab] = session.Data.Index[tab] or {}
					for _, entry in catalog.Entries[tab] do
						session.Data.Index[tab][entry.Id] = session.Data.Index[tab][entry.Id] or { Count = 1 }
					end
				end
				Shift.Update(player)
				toast(player, "ADMIN: Весь Index открыт", "72FEDD")
			elseif sub == "LaunchFloor" then
				local targetLoc = locations[1]
				if type(arg1) == "string" then
					for _, loc in locations do
						if loc.Id == arg1 then
							targetLoc = loc
							break
						end
					end
				end
				local targetTheme = (type(arg2) == "string" and themes.ById[arg2]) or themes.ById.Classic
				local encounters
				if type(arg3) == "string" and arg3 ~= "" and arg3 ~= "Random" then
					for _, an in anomalies do
						if an.Id == arg3 then
							encounters = { { Anomaly = an, Modifier = rarity.Modifiers[1] } }
							break
						end
					end
				end
				if not encounters then
					local _, rolledEnc = roll.Next(rng, luck(session), false)
					encounters = rolledEnc
				end
				if room then
					room.AwaitingChoice = false
					room.ChoiceHandled = true
				end
				local root = living(player)
				if root then root.Anchored = false end
				local ok, err = pcall(nextRoom, player, session, "Main", nil, targetLoc, encounters, (room and room.Number or 0) + 1, nil, nil, targetTheme, arg4 == true, room)
				if not ok then
					warn("Admin LaunchFloor failed: " .. tostring(err))
					toast(player, "ADMIN ошибка: " .. tostring(err), "FF6B6B")
				end
			elseif sub == "TPAnomaly" then
				if room and room.Encounters and #room.Encounters > 0 then
					local item
					for _, candidate in room.Encounters do
						if not candidate.Found then
							item = candidate
							break
						end
					end
					item = item or room.Encounters[1]
					local targetPos = (item.Target and item.Target:IsA("PVInstance") and item.Target:GetPivot().Position)
						or (item.Anchor and item.Anchor:IsA("BasePart") and item.Anchor.Position)
					if targetPos and room.Model then
						doors.OpenNearby(room.Model, targetPos)
						local doorsFolder = room.Model:FindFirstChild("Doors")
						if doorsFolder then
							for _, entry in doorsFolder:GetChildren() do
								local threshold = entry:FindFirstChild("Threshold")
								local dPos = (threshold and threshold:IsA("BasePart") and threshold.Position)
									or (entry:IsA("PVInstance") and entry:GetPivot().Position)
								if dPos and (dPos - targetPos).Magnitude <= 14 then
									local force = entry:FindFirstChild("ForceOpen")
									if force and force:IsA("BindableEvent") and not entry:GetAttribute("Open") then
										force:Fire()
									end
									doors.OpenNearby(room.Model, dPos)
								end
							end
						end
						local look
						if item.Anchor and item.Anchor:IsA("BasePart") then
							look = item.Anchor.CFrame.LookVector
						elseif item.Target and item.Target:IsA("PVInstance") then
							look = item.Target:GetPivot().LookVector
						end
						local flatLook = if look then Vector3.new(look.X, 0, look.Z) else Vector3.zero
						local rayParams = RaycastParams.new()
						rayParams.FilterType = Enum.RaycastFilterType.Exclude
						local ignore = {}
						if player.Character then table.insert(ignore, player.Character) end
						if item.Target then table.insert(ignore, item.Target) end
						rayParams.FilterDescendantsInstances = ignore
						local dest = targetPos + Vector3.new(0, 3.2, 0)
						if flatLook.Magnitude > 0.05 then
							local candidateOffset = -flatLook.Unit * 3
							if not workspace:Raycast(targetPos, candidateOffset, rayParams) then
								dest = targetPos + candidateOffset
							end
						end
						local floorHit = workspace:Raycast(Vector3.new(dest.X, targetPos.Y + 1, dest.Z), Vector3.new(0, -14, 0), rayParams)
						local y = if floorHit then floorHit.Position.Y + 3.0
							elseif item.Anchor and item.Anchor:IsA("BasePart") then item.Anchor.Position.Y + 3.0
							else targetPos.Y + 2.5
						dest = Vector3.new(dest.X, y, dest.Z)
						local lookAt = if (dest - targetPos).Magnitude > 0.1 then CFrame.lookAt(dest, targetPos) else CFrame.new(dest)
						safeMove(player, lookAt)
						toast(player, "ADMIN TP → " .. (item.Anomaly.Name or item.Anomaly.Id) .. " (" .. tostring(item.Zone or "?") .. ")", "72FEDD")
					end
				end
			elseif sub == "OpenExit" then
				if room then
					room.Found = math.max(room.Found or 0, 1)
					room.FirstFound = room.FirstFound or room.Encounters[1]
					openExitElevator(room.Model)
					Shift.Update(player)
					toast(player, "ADMIN: EXIT ELEVATOR открыт", "72FEDD")
				end
			elseif sub == "AutoScanAll" then
				if room then
					for _, item in room.Encounters do
						item.Found = true
						if item.Target then item.Target:SetAttribute("Found", true) end
					end
					room.FirstFound = room.FirstFound or room.Encounters[1]
					room.Found = #room.Encounters
					openExitElevator(room.Model)
					Shift.Update(player)
					toast(player, "ADMIN: Все аномалии (" .. #room.Encounters .. ") просканированы", "72FEDD")
				end
			elseif sub == "ToLobby" then
				local root = living(player)
				if root then root.Anchored = false end
				Shift.Reset(player, true, true)
				toast(player, "ADMIN: В Лобби (Streak сохранён)", "72FEDD")
			elseif sub == "ToggleSpeed" then
				local on = not (player:GetAttribute("AdminSpeed") == true)
				player:SetAttribute("AdminSpeed", on)
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum.WalkSpeed = if on then 36 else config.WalkSpeed end
				toast(player, "ADMIN: Скорость " .. (if on then "×2 (36)" else "обычная"), if on then "72FEDD" else "FFD66E")
			elseif sub == "ToggleGod" then
				local on = not (player:GetAttribute("AdminGod") == true)
				player:SetAttribute("AdminGod", on)
				toast(player, "ADMIN: Бессмертие " .. (if on then "ВКЛ" else "ВЫКЛ"), if on then "72FEDD" else "FFD66E")
			end
		elseif action == "Prestige" then
			if runs[player] then
				toast(player, "Return to the lobby to prestige")
			elseif progression.Prestige(session.Data) then
				session.Streak = 0
				Shift.Update(player)
				toast(player, "Prestige "..session.Data.Prestige.." unlocked!", "EEA6FF")
			else
				toast(player, "Check Luck level and balance")
			end
		end
	end)
	return arrival
end

return Shift
