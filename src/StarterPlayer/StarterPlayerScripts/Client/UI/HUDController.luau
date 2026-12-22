local input = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local remote = require(shared:WaitForChild("Remotes"))
local config = require(shared.Configs.UpgradesConfig)
local IndexUI = require(script.Parent.IndexUI)
local player = game:GetService("Players").LocalPlayer
local HUD = { State = {} }
local ink, white, mint, gold = "11192C", "FFFFFF", "72FEDD", "FFCA76"

local function box(parent, name, size, pos, bg, fg, maxSize, button)
	local item = Instance.new(if button then "TextButton" else "TextLabel")
	item.Name = name
	item.BackgroundColor3, item.TextColor3 = Color3.fromHex(bg), Color3.fromHex(fg)
	item.Font, item.TextScaled, item.TextWrapped = Enum.Font.GothamBold, true, true
	item.Text = ""
	item.Size, item.Position = size, pos
	item.Parent = parent
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0,9)
	round.Parent = item
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0,5), UDim.new(0,5)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0,3), UDim.new(0,3)
	padding.Parent = item
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = item
	return item
end

local function prestigeText(state)
	local p = state.Prestige
	return string.format("P%d   →   P%d      •      CASH ×%g    LUCK ×%g\nNeed $%g   +   Luck Lv.%d\nResets cash & levels   /   Start with $%g\nKeep Index, XP and Vault\n\nP1   Hard Shift + Vault 04\nP2   Double mods + speed  (planned)\nP3   Vault 05 + Rift  (Rift planned)\nP4+   Faster decoding  (planned)",
		p, p+1, config.CashMult(p+1), 2^(p+1), config.PrestigeCost(p), config.PrestigeLevel, config.StartCash(p+1))
end

function HUD.Start()
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn, gui.Name, gui.DisplayOrder = false, "HotelHUD", 5
	gui.Parent = player:WaitForChild("PlayerGui")
	HUD.Gui = gui
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local bar = Instance.new("Frame")
	bar.AnchorPoint, bar.Position = Vector2.new(0.5,0), UDim2.new(0.5,0,0,5)
	bar.Size, bar.BackgroundTransparency = UDim2.new(0.97,0,0,38), 1
	bar.Parent = gui
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(900,40)
	cap.Parent = bar
	local function tile(name, start, width, bg, fg, action)
		return box(bar,name,UDim2.new(width,-4,1,0),UDim2.fromScale(start,0),bg,fg,16,action)
	end
	local stats = tile("Stats",0,0.34,ink,white)
	stats.Text = "Loading profile…"
	local upgrade = tile("Luck",0.34,0.18,mint,ink,true)
	local film = tile("Film",0.52,0.16,"9AC8FF",ink,true)
	local prestige = tile("Prestige",0.68,0.14,gold,ink,true)
	local index = tile("Index",0.82,0.09,"34446A",white,true)
	local leave = tile("Leave",0.91,0.09,"99294C",white,true)
	index.Text, leave.Text, leave.Visible = "Index", "Lobby", false
	local goals = box(bar,"Goals",UDim2.new(0.25,0,0,38),UDim2.fromOffset(0,44),"34446A",white,15,true)
	goals.Text = "Цели и награды"
	local hint = box(bar,"Hint",UDim2.new(0.47,0,0,38),UDim2.new(0.51,0,0,44),ink,white,15)
	hint.AnchorPoint, hint.BackgroundTransparency = Vector2.new(0.5,0), 0.18
	local keyBadge = box(bar,"KeyBadge",UDim2.fromOffset(78,28),UDim2.new(0.51,0,0,86),gold,ink,14)
	keyBadge.AnchorPoint, keyBadge.ZIndex = Vector2.new(0.5,0), 2
	keyBadge.Text, keyBadge.Visible = "🔑 ×1.5", false
	local width = Instance.new("UISizeConstraint")
	width.MaxSize, width.Parent = Vector2.new(540,36), hint
	local toast = box(gui,"Toast",UDim2.new(0.76,0,0,34),UDim2.new(0.5,0,0,92),gold,ink,19)
	toast.AnchorPoint, toast.Visible, toast.ZIndex = Vector2.new(0.5,0), false, 4
	width:Clone().Parent = toast
	local panel = Instance.new("Frame")
	panel.Name, panel.BackgroundColor3 = "Menu", Color3.fromHex(ink)
	panel.Size, panel.Position = UDim2.new(0.92,0,1,-62), UDim2.new(0.5,0,0.5,24)
	panel.AnchorPoint, panel.Visible, panel.Active = Vector2.new(0.5,0.5), false, true
	panel.ZIndex = 3
	panel.Parent = gui
	-- Transparent Modal button unlocks the mouse cursor automatically when LockFirstPerson is active.
	local panelModal = Instance.new("TextButton")
	panelModal.Name = "ModalUnlock"
	panelModal.Size, panelModal.BackgroundTransparency, panelModal.Text = UDim2.fromScale(1,1), 1, ""
	panelModal.AutoButtonColor, panelModal.Modal, panelModal.ZIndex = false, true, 0
	panelModal.Parent = panel
	-- Lightweight PC cursor-unlock button toggled with Tab inside a hotel shift so top-bar UI stays clickable.
	local cursorUnlock = Instance.new("TextButton")
	cursorUnlock.Name = "CursorUnlock"
	cursorUnlock.Size, cursorUnlock.BackgroundTransparency, cursorUnlock.Text = UDim2.fromOffset(1,1), 1, ""
	cursorUnlock.AutoButtonColor, cursorUnlock.Modal, cursorUnlock.Visible = false, true, false
	cursorUnlock.Parent = gui
	HUD.Panel = panel
	HUD.CursorUnlock = cursorUnlock
	HUD.FlashlightOn = true
	HUD.HasModalOpen = function()
		local retryOpen = HUD.RetryOffer ~= nil and HUD.RetryOffer.Visible
		return panel.Visible or retryOpen or cursorUnlock.Visible or HUD.PayoutOpen == true or HUD.State.AwaitingChoice == true
	end
	require(script.Parent.ShiftControls)(HUD,box,bar)
	local max = Instance.new("UISizeConstraint")
	max.MaxSize, max.Parent = Vector2.new(440,360), panel
	Instance.new("UICorner",panel)
	local title = box(panel,"Title",UDim2.new(1,-60,0,34),UDim2.fromOffset(8,3),ink,gold,18)
	local close = box(panel,"Close",UDim2.fromOffset(40,34),UDim2.new(1,-44,0,4),"34446A",white,18,true)
	close.Text, close.Modal = "×", true
	local body = box(panel,"Details",UDim2.new(1,-12,1,-94),UDim2.fromOffset(6,43),"1E2942",white,17)
	local confirm = box(panel,"Confirm",UDim2.new(1,-12,0,38),UDim2.new(0,6,1,-44),mint,ink,16,true)
	confirm.Modal = true
	local journal = IndexUI.new(panel, function(...) remote.Action:FireServer(...) end)
	local mode
	local function renderMenu()
		local state = HUD.State
		if not state.Index then return end
		local small = mode == "Prestige"
		body.Visible, confirm.Visible = small, small
		max.MaxSize = if small then Vector2.new(440,360) elseif mode == "Index" then Vector2.new(836,735) else Vector2.new(555,515)
		title.Text = if small then "PRESTIGE" elseif mode == "Goals" then "ЦЕЛИ  /  НАГРАДЫ" else "INDEX    •    "..state.XP.." XP    /    3.5"
		if small then
			body.Text = prestigeText(state)
			confirm.Text = if state.Location then "Return to lobby first" else "Confirm Prestige"
		end
		journal(mode, state)
	end
	local function toggle(which)
		if not HUD.State.Index or HUD.State.AwaitingChoice or HUD.RetryOffer.Visible or HUD.PayoutOpen then return end
		panel.Visible = not panel.Visible or mode ~= which
		if panel.Visible then cursorUnlock.Visible = false end
		mode = which
		renderMenu()
	end
	input.InputBegan:Connect(function(event, processed)
		if processed then return end
		if event.KeyCode == Enum.KeyCode.I then
			toggle("Index")
		elseif event.KeyCode == Enum.KeyCode.G then
			toggle("Goals")
		elseif event.KeyCode == Enum.KeyCode.Tab and HUD.State.Location ~= nil and not panel.Visible and not (HUD.RetryOffer and HUD.RetryOffer.Visible) then
			cursorUnlock.Visible = not cursorUnlock.Visible
		end
	end)
	goals.Activated:Connect(function() toggle("Goals") end)
	index.Activated:Connect(function() toggle("Index") end)
	prestige.Activated:Connect(function() toggle("Prestige") end)
	close.Activated:Connect(function() panel.Visible = false end)
	confirm.Activated:Connect(function()
		panel.Visible = false
		if mode == "Prestige" then remote.Action:FireServer("Prestige") end
	end)
	upgrade.Activated:Connect(function() remote.Action:FireServer("Luck") end)
	film.Activated:Connect(function() remote.Action:FireServer("Film") end)
	leave.Activated:Connect(function() remote.Action:FireServer("Leave") end)
	local token = 0
	local function showToast(text, hex)
		token += 1
		local current = token
		toast.Text, toast.BackgroundColor3, toast.Visible = text, Color3.fromHex(hex), true
		task.delay(2.4,function() if current == token then toast.Visible = false end end)
	end
	remote.Toast.OnClientEvent:Connect(showToast)
	remote.JoinGroup.OnClientEvent:Connect(function()
		if config.GroupId <= 0 then return end
		local ok = pcall(function() game:GetService("GroupService"):PromptJoinAsync(config.GroupId) end)
		showToast(if ok then "После вступления повторите проверку на стенде" else "Группа недоступна", gold)
	end)
	remote.Update.OnClientEvent:Connect(function(state)
		local old = HUD.State
		HUD.State = state
		local ready = state.Daily.Available
		for _, q in state.Quests do
			if q.Progress == q.Goal then ready = true end
		end
		goals.Text = if ready then "Цели  •  🎁" else "Цели и награды"
		goals.TextColor3 = Color3.fromHex(if ready then gold else white)
		if old.Location ~= state.Location or old.Serial ~= state.Serial then
			panel.Visible = false
			cursorUnlock.Visible = false
		end
		local streakPay = config.StreakPay or 0.03
		local maxStreakPay = config.MaxStreakPay or 1.5
		local streakVal = state.Streak or 0
		local streakMult = math.min(maxStreakPay, 1 + streakVal * streakPay)
		local streakMultStr = string.format("%.2f", streakMult):gsub("0+$", ""):gsub("%.$", "")
		local streakText = if streakMult > 1
			then string.format("Streak %d (×%s)", streakVal, streakMultStr)
			else string.format("Streak %d", streakVal)
		stats.Text = string.format("$%g   •   %s   •   Luck ×%.2f", state.Cash, streakText, state.Luck)
		upgrade.Text = string.format("Luck %d ↑ $%g",state.Level,config.LuckCost(state.Level))
		local filmLvl = state.FilmLevel or 0
		film.Text = string.format("Кадры: %d ↑ $%g",config.MaxFilm(filmLvl,state.Pass==true),config.FilmCost(filmLvl))
		prestige.Text, leave.Visible = "P"..state.Prestige, (state.Mode == "Vault" or state.Mode == "Preview")
		keyBadge.Visible = state.Location ~= nil and state.HasKey == true
		local found = state.Found or 0
		local total = state.TotalAnomalies or 0
		local shots = state.Shots or 0
		local frames = string.format("Кадры: %d/%d", shots, state.MaxShots or 1)
		local hasMore = (total == 0 or total > found) and shots > 0 and not state.Complete
		local themeTag = if state.Theme and (state.ThemePay or 1) > 1 then " ["..state.Theme.." ×"..tostring(state.ThemePay).."]"
			elseif state.Theme then " ["..state.Theme.."]"
			else ""
		if not state.Location then
			hint.Text = if state.Drone then "MAIN SHIFT  /  Дрон в поиске" else "MAIN SHIFT  •  Дрон за $"..config.DronePrice
		elseif (state.Scanned or found > 0) and (state.Complete or shots == 0) then
			hint.Text = "Найдено: "..found.."  •  "..frames.."  →  EXIT ELEVATOR открыт"
		elseif state.Hint then
			hint.Text = (if state.Scanned or found > 0 then "Найдено: "..found.." • EXIT ELEVATOR открыт  •  " else "")..state.Hint.."  •  "..frames
		elseif state.Scanned or found > 0 then
			if hasMore then
				hint.Text = "Найдено: "..found.."/"..(if total > 0 then tostring(total) else "?").."  •  "..frames.."  •  EXIT ELEVATOR открыт — ищи ещё или выходи"
			else
				hint.Text = "Найдено: "..found.."  •  "..frames.."  •  EXIT ELEVATOR открыт — можно выйти"
			end
		elseif state.Onboarding == 1 then
			hint.Text = "01  •  Найди аномалию (Q или тап) → EXIT ELEVATOR  •  "..frames
		elseif state.Onboarding == 2 then
			hint.Text = "02  •  Снимок — Q или тап  /  "..frames
		else
			hint.Text = (state.Number or state.Mode).." • "..state.Location..themeTag.." / "..frames
		end
		if panel.Visible then renderMenu() end
	end)
	remote.Action:FireServer("Ready")
	return HUD
end

return HUD
