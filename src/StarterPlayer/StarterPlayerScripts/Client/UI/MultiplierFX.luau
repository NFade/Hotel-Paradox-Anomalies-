local debris = game:GetService("Debris")
local guiService = game:GetService("GuiService")
local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local soundService = game:GetService("SoundService")
local tweenService = game:GetService("TweenService")
local userInput = game:GetService("UserInputService")

local PING_SOUND = "rbxasset://sounds/electronicpingshort.wav"
local INK = Color3.fromHex("11192C")
local CARD_BG = Color3.fromHex("0E1526")
local WHITE = Color3.fromHex("FFFFFF")
local MINT = Color3.fromHex("72FEDD")
local GOLD = Color3.fromHex("FFCA76")
local CORAL = Color3.fromHex("FF5E6C")
local CYAN = Color3.fromHex("6CE8FF")

local function safeColor(hex, fallback)
	if typeof(hex) == "Color3" then return hex end
	if type(hex) == "string" and hex ~= "" then
		local clean = hex:gsub("^#", "")
		local ok, col = pcall(Color3.fromHex, clean)
		if ok then return col end
	end
	return fallback or GOLD
end

local function contrastText(bg)
	local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
	return if lum > 0.56 then INK else WHITE
end

local function fmtMult(n)
	local v = math.round((tonumber(n) or 1) * 100) / 100
	if math.abs(v - math.round(v)) < 0.005 then
		return string.format("×%d", math.round(v))
	end
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return "×" .. s
end

local function fmtCash(n)
	local v = math.max(0, math.round(tonumber(n) or 0))
	local s = tostring(v)
	return "$" .. s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function playPing(speed, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = PING_SOUND
	sound.PlaybackSpeed = math.clamp(speed or 1, 0.5, 2.2)
	sound.Volume = math.clamp(volume or 0.32, 0.1, 0.45)
	sound.Parent = soundService
	sound:Play()
	debris:AddItem(sound, 1.5)
end

local function topOffset()
	local inset = guiService:GetGuiInset().Y
	return math.max(40, inset) + 140
end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 2
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function textConstraint(parent, maxSize, minSize)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.MinTextSize = minSize or 8
	c.Parent = parent
	return c
end

local function pad(parent, l, r, t, b)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, l or 6)
	p.PaddingRight = UDim.new(0, r or l or 6)
	p.PaddingTop = UDim.new(0, t or 4)
	p.PaddingBottom = UDim.new(0, b or t or 4)
	p.Parent = parent
	return p
end

local function label(parent, name, text, color, font, maxSize, alignX)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Text = text or ""
	l.TextColor3 = color or WHITE
	l.Font = font or Enum.Font.GothamBold
	l.TextScaled = true
	l.TextWrapped = true
	l.TextXAlignment = alignX or Enum.TextXAlignment.Center
	l.Active = false
	l.Parent = parent
	textConstraint(l, maxSize or 20, 8)
	return l
end

local function tw(obj, duration, props, style, dir)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local tween = tweenService:Create(obj, info, props)
	tween:Play()
	return tween
end

local function fadeAll(root, duration)
	for _, desc in root:GetDescendants() do
		if desc:IsA("TextLabel") then
			tw(desc, duration, { TextTransparency = 1 })
			if desc.BackgroundTransparency < 1 then
				tw(desc, duration, { BackgroundTransparency = 1 })
			end
		elseif desc:IsA("Frame") and desc.BackgroundTransparency < 1 then
			tw(desc, duration, { BackgroundTransparency = 1 })
		elseif desc:IsA("UIStroke") then
			tw(desc, duration, { Transparency = 1 })
		end
	end
	if root:IsA("Frame") and root.BackgroundTransparency < 1 then
		tw(root, duration, { BackgroundTransparency = 1 })
	end
end

local function roomBadgeColor(mult)
	if mult >= 5 then return Color3.fromHex("B95CFF") end
	if mult >= 4 then return Color3.fromHex("FF6B3D") end
	if mult >= 3 then return Color3.fromHex("4AE6FF") end
	if mult >= 2 then return Color3.fromHex("FFE066") end
	return MINT
end

local function makeChip(parent, multText, mainText, subText, accent, width, height)
	local chip = Instance.new("Frame")
	chip.Name = "Chip"
	chip.Size = UDim2.fromOffset(width, height)
	chip.BackgroundColor3 = INK
	chip.BackgroundTransparency = 0.08
	chip.Active = false
	chip.Parent = parent
	corner(chip, 10)
	stroke(chip, accent, 2, 0.05)

	local scale = Instance.new("UIScale")
	scale.Scale = 0.35
	scale.Parent = chip

	local bar = Instance.new("Frame")
	bar.Name = "AccentBar"
	bar.Size = UDim2.new(1, -12, 0, 3)
	bar.Position = UDim2.fromOffset(6, 4)
	bar.BackgroundColor3 = accent
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.Parent = chip
	corner(bar, 2)

	local hasSub = type(subText) == "string" and subText ~= ""
	if hasSub then
		local topH = math.floor(height * 0.38)
		local midH = math.max(11, math.floor(height * 0.24))
		local subH = math.max(10, height - 9 - topH - midH - 2)
		local top = label(chip, "Mult", multText, accent, Enum.Font.GothamBlack, topH)
		top.Size = UDim2.new(1, -8, 0, topH)
		top.Position = UDim2.fromOffset(4, 7)

		local mid = label(chip, "Label", mainText, WHITE, Enum.Font.GothamBold, 12)
		mid.Size = UDim2.new(1, -8, 0, midH)
		mid.Position = UDim2.fromOffset(4, 7 + topH)

		local sub = label(chip, "Sub", subText, Color3.fromHex("B9C6E0"), Enum.Font.GothamMedium, 11)
		sub.Size = UDim2.new(1, -8, 0, subH)
		sub.Position = UDim2.fromOffset(4, 8 + topH + midH)
	else
		local topH = math.floor(height * 0.44)
		local midH = math.max(12, height - 8 - topH - 3)
		local top = label(chip, "Mult", multText, accent, Enum.Font.GothamBlack, topH)
		top.Size = UDim2.new(1, -8, 0, topH)
		top.Position = UDim2.fromOffset(4, 8)

		local mid = label(chip, "Label", mainText, WHITE, Enum.Font.GothamBold, 13)
		mid.Size = UDim2.new(1, -8, 0, midH)
		mid.Position = UDim2.fromOffset(4, 8 + topH)
	end

	return chip, scale
end

local function makeFlashEdges(parent, color)
	local holder = Instance.new("Frame")
	holder.Name = "ScanFlash"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.ZIndex = 2
	holder.Parent = parent

	local tint = color:Lerp(WHITE, 0.55)
	local thickness = 0.08
	local specs = {
		{ Size = UDim2.fromScale(1, thickness), Pos = UDim2.fromScale(0, 0), Rot = 90 },
		{ Size = UDim2.fromScale(1, thickness), Pos = UDim2.fromScale(0, 1 - thickness), Rot = 270 },
		{ Size = UDim2.fromScale(thickness, 1), Pos = UDim2.fromScale(0, 0), Rot = 0 },
		{ Size = UDim2.fromScale(thickness, 1), Pos = UDim2.fromScale(1 - thickness, 0), Rot = 180 },
	}
	for _, spec in specs do
		local edge = Instance.new("Frame")
		edge.Size = spec.Size
		edge.Position = spec.Pos
		edge.BackgroundColor3 = tint
		edge.BackgroundTransparency = 0.35
		edge.BorderSizePixel = 0
		edge.Active = false
		edge.Parent = holder
		local grad = Instance.new("UIGradient")
		grad.Rotation = spec.Rot
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = edge
		tw(edge, 0.28, { BackgroundTransparency = 1 })
	end
	debris:AddItem(holder, 0.35)
end

local function getRemote(remotesMod, name)
	local ok, tbl = pcall(require, remotesMod)
	if ok and type(tbl) == "table" and tbl[name] then
		return tbl[name]
	end
	return remotesMod:WaitForChild(name)
end

return function(_hud)
	local player = players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "HotelMultiplierFX"
	gui.DisplayOrder = 8
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local themeToken, themeRoot = 0, nil
	local scanToken, scanRoot = 0, nil
	local keyToken, keyRoot = 0, nil
	local payoutToken, payoutRoot = 0, nil

	local function clearNode(node)
		if node and node.Parent then
			node:Destroy()
		end
	end

	local function showTheme(data)
		themeToken += 1
		local myToken = themeToken
		clearNode(themeRoot)

		local accent = safeColor(data.Color, GOLD)
		local mult = tonumber(data.Mult) or 1
		local titleText = string.upper(tostring(data.Title or "FLOOR"))
		local subText = tostring(data.Subtitle or "")
		local root = Instance.new("Frame")
		root.Name = "ThemeBanner"
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.Active = false
		root.ZIndex = 4
		root.Parent = gui
		themeRoot = root

		if data.Epic then
			root.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
			tw(root, 0.25, { BackgroundTransparency = 0.35 })

			local center = Instance.new("Frame")
			center.Name = "EpicCenter"
			center.AnchorPoint = Vector2.new(0.5, 0.5)
			center.Position = UDim2.fromScale(0.5, 0.44)
			center.Size = UDim2.new(0.92, 0, 0, 150)
			center.BackgroundTransparency = 1
			center.Active = false
			center.Parent = root
			local cap = Instance.new("UISizeConstraint")
			cap.MaxSize = Vector2.new(680, 160)
			cap.Parent = center

			local glow = Instance.new("Frame")
			glow.AnchorPoint = Vector2.new(0.5, 0.5)
			glow.Position = UDim2.fromScale(0.5, 0.5)
			glow.Size = UDim2.new(0, 0, 0, 12)
			glow.BackgroundColor3 = accent
			glow.BackgroundTransparency = 0.72
			glow.BorderSizePixel = 0
			glow.Active = false
			glow.Parent = center
			tw(glow, 0.32, { Size = UDim2.new(1, 0, 0, 12) }, Enum.EasingStyle.Quart)

			local line = Instance.new("Frame")
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Position = UDim2.fromScale(0.5, 0.5)
			line.Size = UDim2.new(0, 0, 0, 3)
			line.BackgroundColor3 = accent
			line.BorderSizePixel = 0
			line.Active = false
			line.Parent = center
			tw(line, 0.28, { Size = UDim2.new(0.94, 0, 0, 3) }, Enum.EasingStyle.Quart)

			local title = label(center, "Title", titleText, WHITE, Enum.Font.GothamBlack, 42)
			title.AnchorPoint = Vector2.new(0.5, 1)
			title.Position = UDim2.new(0.5, 0, 0.5, -14)
			title.Size = UDim2.new(1, -20, 0, 48)
			title.TextStrokeTransparency = 0.55
			title.TextStrokeColor3 = accent
			title.TextTransparency = 1
			tw(title, 0.22, { TextTransparency = 0 })

			local sub = label(center, "Subtitle", subText, accent:Lerp(WHITE, 0.35), Enum.Font.GothamBold, 17)
			sub.AnchorPoint = Vector2.new(0.5, 0)
			sub.Position = UDim2.new(0.5, 0, 0.5, 14)
			sub.Size = UDim2.new(0.9, 0, 0, 22)
			sub.TextTransparency = 1
			tw(sub, 0.26, { TextTransparency = 0 })

			local badge = Instance.new("Frame")
			badge.Name = "MultBadge"
			badge.AnchorPoint = Vector2.new(0.5, 0)
			badge.Position = UDim2.new(0.5, 0, 0.5, 42)
			badge.Size = UDim2.fromOffset(118, 42)
			badge.BackgroundColor3 = accent
			badge.Active = false
			badge.Parent = center
			corner(badge, 12)
			stroke(badge, WHITE, 2, 0.25)

			local bScale = Instance.new("UIScale")
			bScale.Scale = 0.2
			bScale.Parent = badge
			tw(bScale, 0.28, { Scale = 1.08 }, Enum.EasingStyle.Back)

			local bText = label(badge, "Text", fmtMult(mult), contrastText(accent), Enum.Font.GothamBlack, 28)
			bText.Size = UDim2.fromScale(1, 1)

			playPing(0.72, 0.38)
			task.delay(0.08, function()
				if myToken == themeToken then playPing(1.06, 0.40) end
			end)
			task.delay(0.16, function()
				if myToken == themeToken then playPing(1.48, 0.42) end
			end)

			task.spawn(function()
				for i = 1, 3 do
					task.wait(0.32)
					if myToken ~= themeToken then return end
					tw(bScale, 0.16, { Scale = if i % 2 == 1 then 1.15 else 1.0 }, Enum.EasingStyle.Quad)
				end
				task.wait(0.55)
				if myToken ~= themeToken then return end
				fadeAll(root, 0.38)
				task.wait(0.42)
				if myToken == themeToken then clearNode(root) end
			end)
		elseif mult > 1 then
			local targetY = topOffset()
			local card = Instance.new("Frame")
			card.AnchorPoint = Vector2.new(0.5, 0)
			card.Position = UDim2.new(0.5, 0, 0, targetY - 22)
			card.Size = UDim2.new(0.86, 0, 0, 62)
			card.BackgroundColor3 = INK
			card.BackgroundTransparency = 0.08
			card.Active = false
			card.Parent = root
			corner(card, 12)
			stroke(card, accent, 2, 0.05)
			local cap = Instance.new("UISizeConstraint")
			cap.MaxSize = Vector2.new(430, 66)
			cap.Parent = card

			local cScale = Instance.new("UIScale")
			cScale.Scale = 0.85
			cScale.Parent = card
			tw(cScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(card, 0.24, { Position = UDim2.new(0.5, 0, 0, targetY) }, Enum.EasingStyle.Back)

			local stripe = Instance.new("Frame")
			stripe.Size = UDim2.new(0, 6, 1, -12)
			stripe.Position = UDim2.fromOffset(6, 6)
			stripe.BackgroundColor3 = accent
			stripe.BorderSizePixel = 0
			stripe.Active = false
			stripe.Parent = card
			corner(stripe, 4)

			local badge = Instance.new("Frame")
			badge.AnchorPoint = Vector2.new(1, 0.5)
			badge.Position = UDim2.new(1, -10, 0.5, 0)
			badge.Size = UDim2.fromOffset(78, 38)
			badge.BackgroundColor3 = accent
			badge.Active = false
			badge.Parent = card
			corner(badge, 9)
			local bt = label(badge, "Mult", fmtMult(mult), contrastText(accent), Enum.Font.GothamBlack, 24)
			bt.Size = UDim2.fromScale(1, 1)

			local title = label(card, "Title", titleText, WHITE, Enum.Font.GothamBlack, 21, Enum.TextXAlignment.Left)
			title.Position = UDim2.fromOffset(22, 8)
			title.Size = UDim2.new(1, -120, 0, 26)

			local sub = label(card, "Sub", subText, Color3.fromHex("B9C6E0"), Enum.Font.GothamMedium, 13, Enum.TextXAlignment.Left)
			sub.Position = UDim2.fromOffset(22, 34)
			sub.Size = UDim2.new(1, -120, 0, 20)

			playPing(0.95, 0.28)
			task.delay(0.08, function()
				if myToken == themeToken then playPing(1.26, 0.30) end
			end)
			task.delay(1.6, function()
				if myToken ~= themeToken then return end
				tw(card, 0.26, { Position = UDim2.new(0.5, 0, 0, targetY - 14) })
				fadeAll(root, 0.28)
				task.wait(0.32)
				if myToken == themeToken then clearNode(root) end
			end)
		else
			local targetY = topOffset()
			local pill = Instance.new("Frame")
			pill.AnchorPoint = Vector2.new(0.5, 0)
			pill.Position = UDim2.new(0.5, 0, 0, targetY)
			pill.Size = UDim2.new(0.68, 0, 0, 36)
			pill.BackgroundColor3 = INK
			pill.BackgroundTransparency = 1
			pill.Active = false
			pill.Parent = root
			corner(pill, 10)
			local st = stroke(pill, accent, 1.5, 1)
			local cap = Instance.new("UISizeConstraint")
			cap.MaxSize = Vector2.new(290, 38)
			cap.Parent = pill

			local txt = label(pill, "Text", titleText .. "  •  " .. fmtMult(mult), WHITE, Enum.Font.GothamBold, 15)
			txt.Size = UDim2.new(1, -16, 1, 0)
			txt.Position = UDim2.fromOffset(8, 0)
			txt.TextTransparency = 1

			tw(pill, 0.18, { BackgroundTransparency = 0.24 })
			tw(st, 0.18, { Transparency = 0.35 })
			tw(txt, 0.18, { TextTransparency = 0 })
			playPing(1.0, 0.25)

			task.delay(1.2, function()
				if myToken ~= themeToken then return end
				fadeAll(root, 0.28)
				task.wait(0.32)
				if myToken == themeToken then clearNode(root) end
			end)
		end
	end

	local function showScan(data)
		scanToken += 1
		local myToken = scanToken
		clearNode(scanRoot)

		local accent = safeColor(data.Color, MINT)
		makeFlashEdges(gui, accent)

		local root = Instance.new("Frame")
		root.Name = "ScanPopup"
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, topOffset() + 4)
		root.Size = UDim2.new(0.94, 0, 0, 126)
		root.BackgroundTransparency = 1
		root.Active = false
		root.ZIndex = 5
		root.Parent = gui
		scanRoot = root

		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(600, 134)
		cap.Parent = root

		local row = Instance.new("Frame")
		row.Name = "ChipsRow"
		row.Size = UDim2.new(1, 0, 0, 62)
		row.BackgroundTransparency = 1
		row.Active = false
		row.Parent = root

		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 8)
		layout.Parent = row

		local specs = {
			{
				Mult = fmtMult(data.AnomalyMult or 1),
				Main = string.upper(tostring(data.Tier or "ANOMALY")),
				Sub = tostring(data.Name or ""),
				Color = accent,
			},
		}
		if (tonumber(data.ModMult) or 1) > 1 then
			table.insert(specs, {
				Mult = fmtMult(data.ModMult),
				Main = string.upper(tostring(data.ModId or "MOD")),
				Sub = "MODIFIER",
				Color = CYAN,
			})
		end
		if data.Hazard then
			table.insert(specs, {
				Mult = fmtMult(data.HazardMult or 1.5),
				Main = "HAZARD",
				Sub = "RISK BONUS",
				Color = CORAL,
			})
		end

		local chipW = if #specs >= 3 then 104 else 128
		for i, spec in specs do
			task.delay((i - 1) * 0.07, function()
				if myToken ~= scanToken or not root.Parent then return end
				local _, scale = makeChip(row, spec.Mult, spec.Main, spec.Sub, spec.Color, chipW, 60)
				tw(scale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
				playPing(0.95 + i * 0.16, 0.28 + i * 0.02)
			end)
		end

		local roomMult = tonumber(data.RoomMult) or 1
		if roomMult > 1 then
			task.delay(0.28, function()
				if myToken ~= scanToken or not root.Parent then return end
				local rColor = roomBadgeColor(roomMult)
				local roomText = string.format("%s %s!", fmtMult(roomMult), string.upper(tostring(data.RoomName or "ROOM")))

				local badge = Instance.new("Frame")
				badge.Name = "RoomBadge"
				badge.AnchorPoint = Vector2.new(0.5, 0)
				badge.Position = UDim2.new(0.5, 0, 0, 72)
				badge.Size = UDim2.fromOffset(math.clamp(#roomText * 14 + 34, 176, 340), 46)
				badge.BackgroundColor3 = rColor
				badge.Rotation = -2.5
				badge.Active = false
				badge.Parent = root
				corner(badge, 12)
				stroke(badge, WHITE, 2.5, 0.1)

				local bScale = Instance.new("UIScale")
				bScale.Scale = 0.25
				bScale.Parent = badge

				local txt = label(badge, "Text", roomText, contrastText(rColor), Enum.Font.GothamBlack, 26)
				txt.Size = UDim2.new(1, -16, 1, -6)
				txt.Position = UDim2.fromOffset(8, 3)

				tw(bScale, 0.18, { Scale = 1.18 }, Enum.EasingStyle.Back)
				tw(badge, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back)
				task.delay(0.18, function()
					if myToken == scanToken and bScale.Parent then
						tw(bScale, 0.14, { Scale = 1.0 })
					end
				end)

				playPing(1.55, 0.36)
				task.delay(0.07, function()
					if myToken == scanToken then playPing(1.88, 0.34) end
				end)
			end)
		end

		task.delay(1.8, function()
			if myToken ~= scanToken then return end
			fadeAll(root, 0.28)
			task.wait(0.32)
			if myToken == scanToken then clearNode(root) end
		end)
	end

	local function showKey(data)
		keyToken += 1
		local myToken = keyToken
		clearNode(keyRoot)

		local accent = safeColor(data.Color, GOLD)
		local root = Instance.new("Frame")
		root.Name = "KeyPopup"
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, topOffset() + 10)
		root.Size = UDim2.new(0.76, 0, 0, 56)
		root.BackgroundColor3 = INK
		root.BackgroundTransparency = 0.06
		root.Active = false
		root.ZIndex = 6
		root.Parent = gui
		keyRoot = root

		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(330, 60)
		cap.Parent = root
		corner(root, 14)
		stroke(root, accent, 2.5, 0)

		local kScale = Instance.new("UIScale")
		kScale.Scale = 0.35
		kScale.Parent = root
		tw(kScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)

		local title = string.upper(tostring(data.Title or "GOLDEN KEY"))
		local txt = label(root, "Text", string.format("🔑 %s %s", fmtMult(data.Mult or 1.5), title), accent, Enum.Font.GothamBlack, 24)
		txt.Size = UDim2.new(1, -20, 1, -8)
		txt.Position = UDim2.fromOffset(10, 4)

		playPing(1.25, 0.34)
		task.delay(0.09, function()
			if myToken == keyToken then playPing(1.65, 0.38) end
		end)

		task.delay(1.5, function()
			if myToken ~= keyToken then return end
			fadeAll(root, 0.28)
			task.wait(0.32)
			if myToken == keyToken then clearNode(root) end
		end)
	end

	local function showPayout(data)
		payoutToken += 1
		local myToken = payoutToken
		clearNode(payoutRoot)

		local exitType = data.ExitType
		local awaitChoice = data.AwaitChoice == true
		local choiceSerial = data.Serial
		local actionRemote = require(shared:WaitForChild("Remotes")).Action
		hud.PayoutOpen = true
		local isElevator = exitType == "ELEVATOR"
		local isSafe = exitType == "SAFE"
		local accent = if isElevator or isSafe then MINT else GOLD
		local headerStr = if isElevator
			then "EXIT ELEVATOR  •  LOGGED"
			elseif isSafe then "SAFE EXIT  •  CLEAR"
			else "QUARANTINE EXIT  •  LOGGED"
		local defaultHex = if isElevator or isSafe then "72FEDD" else "FFCA76"
		local baseVal = tonumber(data.Base) or 0
		local totalVal = tonumber(data.Total) or baseVal
		local xpVal = math.max(0, math.round(tonumber(data.XP) or 0))
		local steps = if type(data.Steps) == "table" and #data.Steps > 0
			then data.Steps
			else { { Label = "BASE", Mult = 1, Color = defaultHex } }

		local root = Instance.new("Frame")
		root.Name = "PayoutOverlay"
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.Active = false
		root.ZIndex = 10
		root.Parent = gui
		payoutRoot = root

		local card = Instance.new("Frame")
		card.Name = "Card"
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.new(0.92, 0, 0, if awaitChoice then 318 else 264)
		card.BackgroundColor3 = CARD_BG
		card.BackgroundTransparency = 0.05
		card.Active = false
		card.Parent = root
		corner(card, 14)
		stroke(card, accent, 2.5, 0.05)

		local cap = Instance.new("UISizeConstraint")
		cap.MinSize = Vector2.new(280, if awaitChoice then 280 else 236)
		cap.MaxSize = Vector2.new(560, if awaitChoice then 334 else 280)
		cap.Parent = card

		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.fromHex("1A2642"), CARD_BG)
		grad.Parent = card

		local cardScale = Instance.new("UIScale")
		cardScale.Scale = 0.72
		cardScale.Parent = card
		tw(cardScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)

		local body = Instance.new("Frame")
		body.Size = UDim2.fromScale(1, 1)
		body.BackgroundTransparency = 1
		body.Active = false
		body.Parent = card
		pad(body, 12, 12, 10, 10)

		local headerRow = Instance.new("Frame")
		headerRow.Size = UDim2.new(1, 0, 0, 28)
		headerRow.BackgroundTransparency = 1
		headerRow.Active = false
		headerRow.Parent = body

		local header = label(headerRow, "Header", headerStr, accent, Enum.Font.GothamBlack, 18, if xpVal > 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center)
		header.Size = if xpVal > 0 then UDim2.new(1, -98, 1, 0) else UDim2.fromScale(1, 1)

		if xpVal > 0 then
			local xpPill = Instance.new("Frame")
			xpPill.Name = "XPPill"
			xpPill.AnchorPoint = Vector2.new(1, 0.5)
			xpPill.Position = UDim2.fromScale(1, 0.5)
			xpPill.Size = UDim2.fromOffset(90, 26)
			xpPill.BackgroundColor3 = Color3.fromHex("263558")
			xpPill.Active = false
			xpPill.Parent = headerRow
			corner(xpPill, 13)
			stroke(xpPill, MINT, 1.5, 0.25)
			local xpTxt = label(xpPill, "XP", string.format("+%d XP", xpVal), MINT, Enum.Font.GothamBold, 14)
			xpTxt.Size = UDim2.fromScale(1, 1)
		end

		local divider = Instance.new("Frame")
		divider.Position = UDim2.fromOffset(0, 32)
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.BackgroundColor3 = accent
		divider.BackgroundTransparency = 0.65
		divider.BorderSizePixel = 0
		divider.Active = false
		divider.Parent = body

		local strip = Instance.new("Frame")
		strip.Name = "ChipsStrip"
		strip.Position = UDim2.fromOffset(0, 38)
		strip.Size = UDim2.new(1, 0, 1, if awaitChoice then -182 else -124)
		strip.BackgroundTransparency = 1
		strip.Active = false
		strip.Parent = body

		local stripLayout = Instance.new("UIListLayout")
		stripLayout.FillDirection = Enum.FillDirection.Horizontal
		stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		stripLayout.Wraps = true
		stripLayout.Padding = UDim.new(0, 6)
		stripLayout.Parent = strip

		local chipW, chipH = 104, 54
		if #steps >= 7 then
			chipW, chipH = 74, 38
		elseif #steps >= 5 then
			chipW, chipH = 82, 40
		end

		local chips = {}
		for _, step in steps do
			local hasSub = type(step.Sub) == "string" and step.Sub ~= ""
			local c, sc = makeChip(
				strip,
				fmtMult(step.Mult or 1),
				string.upper(tostring(step.Label or "")),
				if chipH >= 46 and hasSub then step.Sub else nil,
				safeColor(step.Color, accent),
				chipW,
				chipH
			)
			c.Visible = false
			table.insert(chips, { Frame = c, Scale = sc, Mult = tonumber(step.Mult) or 1 })
		end

		local bottomOffset = if awaitChoice then -58 else 0
		local caption = label(body, "Caption", "BASE " .. fmtCash(baseVal), Color3.fromHex("98A9CB"), Enum.Font.GothamBold, 13)
		caption.Position = UDim2.new(0, 0, 1, -82 + bottomOffset)
		caption.Size = UDim2.new(1, 0, 0, 16)

		local cash = label(body, "Cash", fmtCash(baseVal), WHITE, Enum.Font.GothamBlack, 48, Enum.TextXAlignment.Center)
		cash.Position = UDim2.new(0, 0, 1, -66 + bottomOffset)
		cash.Size = UDim2.new(1, 0, 0, 48)
		local cashScale = Instance.new("UIScale")
		cashScale.Scale = 1
		cashScale.Parent = cash

		local footer = label(body, "Footer", "Tap card to skip", Color3.fromHex("6E80A4"), Enum.Font.GothamMedium, 12)
		footer.Position = UDim2.new(0, 0, 1, -16 + bottomOffset)
		footer.Size = UDim2.new(1, 0, 0, 16)

		-- Post-exit elevator choice buttons (Next Floor / To Lobby keeping Streak).
		local choiceRow = Instance.new("Frame")
		choiceRow.Name = "ChoiceRow"
		choiceRow.Position = UDim2.new(0, 0, 1, -50)
		choiceRow.Size = UDim2.new(1, 0, 0, 48)
		choiceRow.BackgroundTransparency = 1
		choiceRow.Visible = false
		choiceRow.ZIndex = 25
		choiceRow.Parent = body

		local function makeChoiceBtn(name, pos, size, bg, fg, strokeCol, titleText, keyHint)
			local btn = Instance.new("TextButton")
			btn.Name = name
			btn.Position = pos
			btn.Size = size
			btn.BackgroundColor3 = bg
			btn.TextColor3 = fg
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.TextWrapped = true
			btn.AutoButtonColor = true
			btn.Modal = true
			btn.ZIndex = 26
			btn.Text = if userInput.TouchEnabled or not keyHint then titleText else titleText .. "\n[" .. keyHint .. "]"
			btn.Parent = choiceRow
			corner(btn, 10)
			if strokeCol then stroke(btn, strokeCol, 1.8, 0.15) end
			pad(btn, 6, 6, 4, 4)
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 15
			limit.Parent = btn
			return btn
		end

		local nextBtn = makeChoiceBtn(
			"NextFloorBtn",
			UDim2.fromScale(0, 0),
			UDim2.new(0.5, -5, 1, 0),
			Color3.fromHex("5FF2C4"),
			INK,
			nil,
			"СЛЕДУЮЩИЙ ЭТАЖ",
			"Space / Enter / E"
		)
		local lobbyBtn = makeChoiceBtn(
			"LobbyBtn",
			UDim2.new(0.5, 5, 0, 0),
			UDim2.new(0.5, -5, 1, 0),
			Color3.fromHex("26314A"),
			GOLD,
			GOLD,
			"В ЛОББИ (сохранить Streak)",
			"Q / L"
		)

		local skipBtn = Instance.new("TextButton")
		skipBtn.Name = "SkipButton"
		skipBtn.Size = UDim2.fromScale(1, 1)
		skipBtn.BackgroundTransparency = 1
		skipBtn.Text = ""
		skipBtn.AutoButtonColor = false
		skipBtn.Active = true
		skipBtn.Modal = true
		skipBtn.ZIndex = 20
		skipBtn.Parent = card

		local skipped = false
		local finalized = false
		local dismissStarted = false
		local choiceSent = false
		local inputConn = nil

		local function disconnectInput()
			if inputConn and inputConn.Connected then
				inputConn:Disconnect()
			end
			inputConn = nil
		end

		local function choose(actionName)
			if choiceSent or myToken ~= payoutToken then return end
			choiceSent = true
			disconnectInput()
			hud.PayoutOpen = false
			nextBtn.Active, lobbyBtn.Active = false, false
			fadeAll(root, 0.2)
			task.delay(0.22, function()
				if myToken == payoutToken then clearNode(root) end
			end)
			actionRemote:FireServer(actionName, choiceSerial)
		end

		nextBtn.Activated:Connect(function() choose("NextFloor") end)
		lobbyBtn.Activated:Connect(function() choose("ToLobby") end)

		local function shakeCard(mult)
			local amp = math.clamp(3 + (mult - 1) * 1.35, 4, 8)
			local dir = if math.random(0, 1) == 0 then -1 else 1
			card.Position = UDim2.new(0.5, dir * amp, 0.5, -amp * 0.45)
			card.Rotation = dir * (amp * 0.35)
			tw(card, 0.06, { Position = UDim2.new(0.5, -dir * amp * 0.6, 0.5, amp * 0.35), Rotation = -dir * (amp * 0.2) })
			task.delay(0.06, function()
				if myToken == payoutToken and card.Parent then
					tw(card, 0.09, { Position = UDim2.fromScale(0.5, 0.5), Rotation = 0 })
				end
			end)
		end

		local function finalize(playChime)
			if finalized or myToken ~= payoutToken then return end
			finalized = true
			for _, item in chips do
				item.Frame.Visible = true
				item.Scale.Scale = 1
			end
			caption.Text = "TOTAL PAYOUT"
			caption.TextColor3 = accent
			cash.Text = fmtCash(totalVal)
			cash.TextColor3 = accent
			cashScale.Scale = 1.15
			tw(cashScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
			footer.Text = ""
			skipBtn.Active = false
			skipBtn.Visible = false
			if playChime then
				playPing(math.min(2.0, 0.95 + #chips * 0.14), 0.38)
			end
			if awaitChoice then
				choiceRow.Visible = true
			elseif not dismissStarted then
				dismissStarted = true
				task.delay(1.8, function()
					if myToken ~= payoutToken then return end
					disconnectInput()
					hud.PayoutOpen = false
					fadeAll(root, 0.32)
					task.wait(0.36)
					if myToken == payoutToken then clearNode(root) end
				end)
			end
		end

		skipBtn.Activated:Connect(function()
			if not finalized then
				skipped = true
				finalize(true)
			end
		end)

		root.Destroying:Connect(disconnectInput)
		inputConn = userInput.InputBegan:Connect(function(event, processed)
			if processed or myToken ~= payoutToken or choiceSent then return end
			local kc = event.KeyCode
			if not finalized then
				if kc == Enum.KeyCode.Space or kc == Enum.KeyCode.Return then
					skipped = true
					finalize(true)
				end
			elseif awaitChoice then
				if kc == Enum.KeyCode.Space or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.E then
					choose("NextFloor")
				elseif kc == Enum.KeyCode.Q or kc == Enum.KeyCode.L then
					choose("ToLobby")
				end
			end
		end)

		task.spawn(function()
			task.wait(0.16)
			local running = baseVal
			for i, item in chips do
				if skipped or myToken ~= payoutToken then break end
				item.Frame.Visible = true
				item.Scale.Scale = 0.4
				tw(item.Scale, 0.12, { Scale = 1.12 }, Enum.EasingStyle.Back)
				task.delay(0.12, function()
					if not skipped and myToken == payoutToken and item.Scale.Parent then
						tw(item.Scale, 0.1, { Scale = 1 })
					end
				end)

				local prev = running
				if i == #chips then
					running = totalVal
				else
					running = math.min(totalVal, math.round(running * item.Mult))
				end

				cashScale.Scale = 1.09
				tw(cashScale, 0.14, { Scale = 1 })
				cash.TextColor3 = WHITE:Lerp(accent, i / #chips)
				playPing(math.min(2.0, 0.8 + i * 0.14), math.min(0.44, 0.25 + i * 0.025))
				shakeCard(item.Mult)

				local started = os.clock()
				local countDur = 0.19
				while os.clock() - started < countDur do
					if skipped or myToken ~= payoutToken then break end
					local alpha = math.clamp((os.clock() - started) / countDur, 0, 1)
					cash.Text = fmtCash(prev + (running - prev) * alpha)
					task.wait()
				end
				if skipped or myToken ~= payoutToken then break end
				cash.Text = fmtCash(running)

				local rem = 0.26 - (os.clock() - started)
				if rem > 0 then task.wait(rem) end
			end
			if not skipped and myToken == payoutToken then
				finalize(false)
			end
		end)
	end

	local remotesMod = shared:WaitForChild("Remotes")
	task.spawn(function()
		local banner = getRemote(remotesMod, "Banner")
		banner.OnClientEvent:Connect(function(payload)
			if type(payload) ~= "table" then return end
			if payload.Kind == "Theme" then
				showTheme(payload)
			elseif payload.Kind == "Scan" then
				showScan(payload)
			elseif payload.Kind == "Key" then
				showKey(payload)
			end
		end)
	end)

	task.spawn(function()
		local payout = getRemote(remotesMod, "Payout")
		payout.OnClientEvent:Connect(function(payload)
			if type(payload) ~= "table" then return end
			showPayout(payload)
		end)
	end)
end
