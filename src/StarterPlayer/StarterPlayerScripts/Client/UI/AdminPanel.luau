local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local function isLocalAdmin(player)
	return RunService:IsStudio()
		or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
		or player.Name == "efekingggg"
end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function makeButton(parent, text, bgHex, textHex, zIndex)
	local btn = Instance.new("TextButton")
	btn.BackgroundColor3 = Color3.fromHex(bgHex)
	btn.Text = text
	btn.TextColor3 = Color3.fromHex(textHex)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.TextWrapped = true
	btn.AutoButtonColor = true
	btn.BorderSizePixel = 0
	btn.ZIndex = zIndex or 2
	btn.Parent = parent
	corner(btn, 7)
	stroke(btn, Color3.fromHex("FFD66E"), 1, 0.72)
	return btn
end

local function makeSection(parent, titleText, layoutOrder)
	local box = Instance.new("Frame")
	box.Name = "Section_" .. tostring(layoutOrder)
	box.Size = UDim2.new(1, 0, 0, 0)
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.BackgroundColor3 = Color3.fromHex("1A2036")
	box.BorderSizePixel = 0
	box.LayoutOrder = layoutOrder
	box.ZIndex = 2
	box.Parent = parent
	corner(box, 10)
	stroke(box, Color3.fromHex("394366"), 1, 0.3)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = box

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 7)
	list.Parent = box

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 20)
	title.BackgroundTransparency = 1
	title.Text = titleText
	title.TextColor3 = Color3.fromHex("FFD66E")
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.LayoutOrder = 1
	title.ZIndex = 2
	title.Parent = box

	return box
end

return function(_hud)
	local player = Players.LocalPlayer
	if not isLocalAdmin(player) then
		return
	end

	local shared = ReplicatedStorage:WaitForChild("Shared")
	local configs = shared:WaitForChild("Configs")
	local remotes = require(shared:WaitForChild("Remotes"))
	local locations = require(configs:WaitForChild("LocationsConfig"))
	local themes = require(configs:WaitForChild("HotelThemesConfig")).List
	local anomalies = require(configs:WaitForChild("AnomaliesConfig"))

	local function send(sub, ...)
		remotes.Action:FireServer("Admin", sub, ...)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminPanelGui"
	gui.DisplayOrder = 30
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "AdminToggle"
	toggleBtn.AnchorPoint = Vector2.new(1, 0)
	toggleBtn.Position = UDim2.new(1, -10, 0, 52)
	toggleBtn.Size = UDim2.fromOffset(96, 30)
	toggleBtn.BackgroundColor3 = Color3.fromHex("2A1E3D")
	toggleBtn.Text = "⚙ ADMIN"
	toggleBtn.TextColor3 = Color3.fromHex("FFD66E")
	toggleBtn.Font = Enum.Font.GothamBlack
	toggleBtn.TextSize = 13
	toggleBtn.BorderSizePixel = 0
	toggleBtn.ZIndex = 5
	toggleBtn.Parent = gui
	corner(toggleBtn, 8)
	stroke(toggleBtn, Color3.fromHex("FFD66E"), 1.5, 0.15)

	local panel = Instance.new("Frame")
	panel.Name = "AdminPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.92, 0, 0.82, 0)
	panel.BackgroundColor3 = Color3.fromHex("121626")
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = gui
	corner(panel, 12)
	stroke(panel, Color3.fromHex("FFD66E"), 2, 0.05)

	local sizeCap = Instance.new("UISizeConstraint")
	sizeCap.MaxSize = Vector2.new(470, 480)
	sizeCap.Parent = panel

	-- Unlocks cursor inside LockFirstPerson while the panel is open.
	local modalUnlock = Instance.new("TextButton")
	modalUnlock.Name = "ModalUnlock"
	modalUnlock.Size = UDim2.fromScale(1, 1)
	modalUnlock.BackgroundTransparency = 1
	modalUnlock.Text = ""
	modalUnlock.AutoButtonColor = false
	modalUnlock.Modal = true
	modalUnlock.ZIndex = 0
	modalUnlock.Parent = panel

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 42)
	header.BackgroundColor3 = Color3.fromHex("1D2238")
	header.BorderSizePixel = 0
	header.ZIndex = 2
	header.Parent = panel
	corner(header, 12)

	local headerMask = Instance.new("Frame")
	headerMask.Size = UDim2.new(1, 0, 0, 12)
	headerMask.Position = UDim2.new(0, 0, 1, -12)
	headerMask.BackgroundColor3 = Color3.fromHex("1D2238")
	headerMask.BorderSizePixel = 0
	headerMask.ZIndex = 2
	headerMask.Parent = header

	local headerLine = Instance.new("Frame")
	headerLine.Size = UDim2.new(1, 0, 0, 1)
	headerLine.Position = UDim2.new(0, 0, 1, -1)
	headerLine.BackgroundColor3 = Color3.fromHex("FFD66E")
	headerLine.BackgroundTransparency = 0.55
	headerLine.BorderSizePixel = 0
	headerLine.ZIndex = 3
	headerLine.Parent = header

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -56, 1, 0)
	title.Position = UDim2.fromOffset(14, 0)
	title.BackgroundTransparency = 1
	title.Text = "⚙ ADMIN PANEL  (F4)"
	title.TextColor3 = Color3.fromHex("FFD66E")
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 16
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 3
	title.Parent = header

	local closeBtn = makeButton(header, "✕", "3B2433", "FFD66E", 3)
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -8, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(30, 28)
	closeBtn.TextSize = 15

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Content"
	scroll.Position = UDim2.fromOffset(10, 50)
	scroll.Size = UDim2.new(1, -20, 1, -58)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = Color3.fromHex("FFD66E")
	scroll.ZIndex = 2
	scroll.Parent = panel

	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingRight = UDim.new(0, 6)
	scrollPad.PaddingBottom = UDim.new(0, 6)
	scrollPad.Parent = scroll

	local scrollLayout = Instance.new("UIListLayout")
	scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scrollLayout.Padding = UDim.new(0, 10)
	scrollLayout.Parent = scroll

	-- 1. Экономика и Статы
	local econSection = makeSection(scroll, "💰 Экономика и Статы", 1)
	local econGrid = Instance.new("Frame")
	econGrid.Size = UDim2.new(1, 0, 0, 114)
	econGrid.BackgroundTransparency = 1
	econGrid.LayoutOrder = 2
	econGrid.ZIndex = 2
	econGrid.Parent = econSection

	local econLayout = Instance.new("UIGridLayout")
	econLayout.CellSize = UDim2.new(1 / 3, -5, 0, 34)
	econLayout.CellPadding = UDim2.fromOffset(6, 6)
	econLayout.SortOrder = Enum.SortOrder.LayoutOrder
	econLayout.Parent = econGrid

	local econButtons = {
		{ "+$10K", "1F473A", "72FEDD", function() send("AddCash", 10000) end },
		{ "+$1M", "1F473A", "72FEDD", function() send("AddCash", 1000000) end },
		{ "Сброс $", "472531", "FF8A8A", function() send("ResetCash") end },
		{ "+10 Luck", "253752", "9AC8FF", function() send("AddLuck", 10) end },
		{ "+50 Luck", "253752", "9AC8FF", function() send("AddLuck", 50) end },
		{ "+5 Кадров", "253752", "9AC8FF", function() send("AddFilm", 5) end },
		{ "+1 Prestige", "3B2752", "EEA6FF", function() send("AddPrestige", 1) end },
		{ "+10 Streak", "4A3B1E", "FFD66E", function() send("AddStreak", 10) end },
		{ "Весь Index", "2A3E2E", "72FEDD", function() send("UnlockIndex") end },
	}
	for i, spec in econButtons do
		local b = makeButton(econGrid, spec[1], spec[2], spec[3], 3)
		b.LayoutOrder = i
		b.Activated:Connect(spec[4])
	end

	-- 2. Запуск этажа
	local launchSection = makeSection(scroll, "🏨 Запуск этажа", 2)

	local locIndex = 1
	local themeIndex = 1
	local anomalyChoices = { { Id = "Random", Label = "Random" } }
	for _, an in anomalies do
		table.insert(anomalyChoices, {
			Id = an.Id,
			Label = an.Name .. " (" .. an.Id .. ")",
		})
	end
	local anomalyIndex = 1
	local forceKey = false

	local function makeSelector(parent, labelText, order, getText, onStep)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundColor3 = Color3.fromHex("111626")
		row.BorderSizePixel = 0
		row.LayoutOrder = order
		row.ZIndex = 2
		row.Parent = parent
		corner(row, 7)

		local caption = Instance.new("TextLabel")
		caption.Size = UDim2.fromOffset(82, 32)
		caption.Position = UDim2.fromOffset(8, 0)
		caption.BackgroundTransparency = 1
		caption.Text = labelText
		caption.TextColor3 = Color3.fromHex("A8B6D6")
		caption.Font = Enum.Font.GothamBold
		caption.TextSize = 12
		caption.TextXAlignment = Enum.TextXAlignment.Left
		caption.ZIndex = 3
		caption.Parent = row

		local prevBtn = makeButton(row, "◀", "262E4A", "FFD66E", 3)
		prevBtn.AnchorPoint = Vector2.new(0, 0.5)
		prevBtn.Position = UDim2.new(0, 92, 0.5, 0)
		prevBtn.Size = UDim2.fromOffset(28, 24)
		prevBtn.TextSize = 12

		local nextBtn = makeButton(row, "▶", "262E4A", "FFD66E", 3)
		nextBtn.AnchorPoint = Vector2.new(1, 0.5)
		nextBtn.Position = UDim2.new(1, -4, 0.5, 0)
		nextBtn.Size = UDim2.fromOffset(28, 24)
		nextBtn.TextSize = 12

		local valueLabel = Instance.new("TextLabel")
		valueLabel.Position = UDim2.fromOffset(124, 0)
		valueLabel.Size = UDim2.new(1, -160, 1, 0)
		valueLabel.BackgroundTransparency = 1
		valueLabel.Text = getText()
		valueLabel.TextColor3 = Color3.fromHex("FFFFFF")
		valueLabel.Font = Enum.Font.GothamSemibold
		valueLabel.TextSize = 12
		valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
		valueLabel.ZIndex = 3
		valueLabel.Parent = row

		prevBtn.Activated:Connect(function()
			onStep(-1)
			valueLabel.Text = getText()
		end)
		nextBtn.Activated:Connect(function()
			onStep(1)
			valueLabel.Text = getText()
		end)
	end

	makeSelector(launchSection, "Локация", 2, function()
		local loc = locations[locIndex]
		return loc.Name .. " [" .. tostring(loc.Tier or "?") .. "]"
	end, function(delta)
		locIndex = ((locIndex - 1 + delta) % #locations) + 1
	end)

	makeSelector(launchSection, "Тема", 3, function()
		local theme = themes[themeIndex]
		return theme.Name .. " (×" .. tostring(theme.Pay or 1) .. ")"
	end, function(delta)
		themeIndex = ((themeIndex - 1 + delta) % #themes) + 1
	end)

	makeSelector(launchSection, "Аномалия", 4, function()
		return anomalyChoices[anomalyIndex].Label
	end, function(delta)
		anomalyIndex = ((anomalyIndex - 1 + delta) % #anomalyChoices) + 1
	end)

	local launchRow = Instance.new("Frame")
	launchRow.Size = UDim2.new(1, 0, 0, 36)
	launchRow.BackgroundTransparency = 1
	launchRow.LayoutOrder = 5
	launchRow.ZIndex = 2
	launchRow.Parent = launchSection

	local keyBtn = makeButton(launchRow, "🔑 Ключ 13: ВЫКЛ", "2D263E", "D5CBEB", 3)
	keyBtn.Size = UDim2.new(0.5, -4, 1, 0)
	keyBtn.Activated:Connect(function()
		forceKey = not forceKey
		keyBtn.Text = if forceKey then "🔑 Ключ 13: ВКЛ" else "🔑 Ключ 13: ВЫКЛ"
		keyBtn.BackgroundColor3 = if forceKey then Color3.fromHex("4D3B16") else Color3.fromHex("2D263E")
		keyBtn.TextColor3 = if forceKey then Color3.fromHex("FFD66E") else Color3.fromHex("D5CBEB")
	end)

	local goBtn = makeButton(launchRow, "▶ ЗАПУСТИТЬ", "1B6E52", "E8FFF6", 3)
	goBtn.Position = UDim2.new(0.5, 4, 0, 0)
	goBtn.Size = UDim2.new(0.5, -4, 1, 0)
	goBtn.Font = Enum.Font.GothamBlack
	goBtn.Activated:Connect(function()
		local loc = locations[locIndex]
		local theme = themes[themeIndex]
		local choice = anomalyChoices[anomalyIndex]
		send("LaunchFloor", loc.Id, theme.Id, choice.Id, forceKey)
		panel.Visible = false
	end)

	-- 3. Текущий этаж
	local floorSection = makeSection(scroll, "⚡ Текущий этаж", 3)
	local floorGrid = Instance.new("Frame")
	floorGrid.Size = UDim2.new(1, 0, 0, 114)
	floorGrid.BackgroundTransparency = 1
	floorGrid.LayoutOrder = 2
	floorGrid.ZIndex = 2
	floorGrid.Parent = floorSection

	local floorLayout = Instance.new("UIGridLayout")
	floorLayout.CellSize = UDim2.new(0.5, -4, 0, 34)
	floorLayout.CellPadding = UDim2.fromOffset(6, 6)
	floorLayout.SortOrder = Enum.SortOrder.LayoutOrder
	floorLayout.Parent = floorGrid

	local tpBtn = makeButton(floorGrid, "📍 TP к аномалии", "24354F", "9AC8FF", 3)
	tpBtn.LayoutOrder = 1
	tpBtn.Activated:Connect(function() send("TPAnomaly") end)

	local exitBtn = makeButton(floorGrid, "🚪 Открыть Лифт", "1F473A", "72FEDD", 3)
	exitBtn.LayoutOrder = 2
	exitBtn.Activated:Connect(function() send("OpenExit") end)

	local scanAllBtn = makeButton(floorGrid, "⚡ Скан всех", "3E3320", "FFD66E", 3)
	scanAllBtn.LayoutOrder = 3
	scanAllBtn.Activated:Connect(function() send("AutoScanAll") end)

	local lobbyBtn = makeButton(floorGrid, "🏠 В Лобби", "3B273A", "EEA6FF", 3)
	lobbyBtn.LayoutOrder = 4
	lobbyBtn.Activated:Connect(function() send("ToLobby") end)

	local speedBtn = makeButton(floorGrid, "🏃 Скорость ×2", "262E44", "E2E8F0", 3)
	speedBtn.LayoutOrder = 5
	speedBtn.Activated:Connect(function() send("ToggleSpeed") end)

	local godBtn = makeButton(floorGrid, "🛡️ Бессмертие", "262E44", "E2E8F0", 3)
	godBtn.LayoutOrder = 6
	godBtn.Activated:Connect(function() send("ToggleGod") end)

	local function refreshToggleStates()
		local speedOn = player:GetAttribute("AdminSpeed") == true
		speedBtn.BackgroundColor3 = if speedOn then Color3.fromHex("1E6146") else Color3.fromHex("262E44")
		speedBtn.TextColor3 = if speedOn then Color3.fromHex("72FEDD") else Color3.fromHex("E2E8F0")

		local godOn = player:GetAttribute("AdminGod") == true
		godBtn.BackgroundColor3 = if godOn then Color3.fromHex("1E6146") else Color3.fromHex("262E44")
		godBtn.TextColor3 = if godOn then Color3.fromHex("72FEDD") else Color3.fromHex("E2E8F0")
	end

	player:GetAttributeChangedSignal("AdminSpeed"):Connect(refreshToggleStates)
	player:GetAttributeChangedSignal("AdminGod"):Connect(refreshToggleStates)
	refreshToggleStates()

	local function togglePanel()
		panel.Visible = not panel.Visible
		if panel.Visible then
			refreshToggleStates()
		end
	end

	toggleBtn.Activated:Connect(togglePanel)
	closeBtn.Activated:Connect(function()
		panel.Visible = false
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.F4 then
			togglePanel()
		end
	end)
end
