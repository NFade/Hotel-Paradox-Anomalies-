local catalog = require(game:GetService("ReplicatedStorage").Shared.Configs.IndexCatalog)
local mult = catalog.Mult
local ink, card, edge, muted, white, mint, gold = "0D1526", "1D2A42", "354865", "B4C4DE", "F1F6FF", "79EBD1", "FFD489"
local offset = UDim2.fromOffset
local IndexUI = {}

local function element(parent, class, name, x, y, w, h, bg)
	local obj = Instance.new(class)
	obj.Name, obj.Position, obj.Size = name, offset(x,y), offset(w,h)
	obj.BorderSizePixel = 0
	if bg then
		obj.BackgroundColor3 = Color3.fromHex(bg)
		Instance.new("UICorner", obj).CornerRadius = UDim.new(0, 8)
	else
		obj.BackgroundTransparency = 1
	end
	obj.Parent = parent
	return obj
end

local function label(parent, name, text, x, y, w, h, color, size, center)
	local obj = element(parent, "TextLabel", name, x, y, w, h)
	obj.Text, obj.TextColor3 = text, Color3.fromHex(color)
	obj.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	obj.TextWrapped, obj.TextScaled, obj.Font = true, true, Enum.Font.GothamBold
	Instance.new("UITextSizeConstraint", obj).MaxTextSize = size
	return obj
end

local function button(parent, name, title, x, y, w, h, bg, callback)
	local obj = element(parent, "TextButton", name, x, y, w, h, bg)
	obj.Text, obj.Modal, obj.Active, obj.AutoButtonColor = "", true, callback ~= nil, callback ~= nil
	label(obj, "Label", title, 4, 3, w-8, h-6, if bg == mint or bg == gold then ink else white, 15, true)
	if callback then obj.Activated:Connect(callback) end
	return obj
end

local function bar(parent, x, y, w, fraction, color)
	local track = element(parent, "Frame", "Track", x, y, w, 6, edge)
	element(track, "Frame", "Progress", 0, 0, math.floor(w*fraction), 6, color)
end

local function equip(parent, index, key, x, y, width, send)
	local active = index.EquippedShowcaseId == key
	button(parent, "Equip", if active then "✓ На бейдже" else "На бейдж", x, y, width, 36,
		if active then edge else mint, if active then nil else function() send("EquipBadge", key) end)
end

local function hero(parent, index, w, send)
	local best = index.BestFind
	local narrow = w < 500
	local h = if not best then 98 elseif narrow then 242 else 177
	local frame = element(parent, "Frame", "BestFind", 0, 0, w, h, "302937")
	local gradient = Instance.new("UIGradient", frame)
	gradient.Color = ColorSequence.new(Color3.fromHex("FFF1C6"), Color3.fromHex("879BDC"))
	label(frame, "Heading", "🏆   ЛУЧШИЙ УЛОВ", 14, 8, w-28, 22, gold, 15)
	if not best then
		label(frame, "Empty", "Сними первую аномалию, чтобы установить рекорд", 14, 33, w-28, 50, white, 19)
		return h
	end
	local bw = if narrow then 103 else 135
	label(frame, "Multiplier", mult(best.TotalMult), 14, 31, w-bw-38, 42, gold, 36)
	equip(frame, index, "Best", w-bw-12, 31, bw, send)
	label(frame, "Name", best.AnomalyName .. "    •    " .. best.AnomalyTier .. "    •    $" .. best.Cash,
		14, 75, w-28, 24, white, 18)
	local factors = {
		"Аномалия " .. mult(best.AnomalyMult), best.ModId .. " " .. mult(best.ModMult),
		best.ThemeName .. " " .. mult(best.ThemeMult), best.RoomName .. " " .. mult(best.RoomMult),
		"Локация " .. mult(best.LocationMult or 1), "Золотой ключ " .. mult(best.KeyMult),
		"Hazard " .. mult(best.HazardMult), "Multi-Scan (" .. best.ComboCount .. ") " .. mult(best.ComboMult),
	}
	local cols = if narrow then 2 else 4
	local cw = (w-24)/cols
	for i, text in factors do
		label(frame, "Factor"..i, text, 12+(i-1)%cols*cw, 104+math.floor((i-1)/cols)*32, cw-5, 30, muted, 14)
	end
	return h
end

local function drawCard(parent, entry, index, x, y, w, send)
	local record = index[entry.Tab][entry.Id]
	local color = if record then entry.Color else "8193AE"
	local tile = element(parent, "Frame", entry.Id, x, y, w, 163, if record then card else "141D30")
	element(tile, "Frame", "Stripe", 9, 8, 24, 5, color)
	label(tile, "Tier", entry.Tier, 40, 2, w-48, 19, color, 12)
	if not record then
		label(tile, "Silhouette", "🔒   ???", 6, 27, w-12, 49, "657897", 24, true)
		label(tile, "Condition", entry.Hint, 9, 81, w-18, 60, muted, 14, true)
		return
	end
	label(tile, "Name", entry.Name, 10, 22, w-20, 39, color, 18)
	label(tile, "Count", "Найдено " .. record.Count .. "   •   " .. mult(entry.Mult), 10, 62, w-20, 20, white, 14)
	local mods = {}
	for id in record.Modifiers or {} do table.insert(mods, id) end
	table.sort(mods)
	local details = if entry.Tab == "Modifiers" then "Модификатор" else table.concat(mods, " · ")
	label(tile, "Modifiers", details, 10, 83, w-20, 33, muted, 13)
	equip(tile, index, entry.Key, 8, 119, w-16, send)
end

local function collection(scroll, state, w, tab, choose, send)
	local index = state.Index
	local y = hero(scroll, index, w, send) + 10
	local n = if w < 500 then 2 else 4
	local tw = (w+6)/n
	for i, key in catalog.Tabs do
		button(scroll, key, catalog.Names[key], (i-1)%n*tw, y+math.floor((i-1)/n)*44, tw-6, 38,
			if key == tab then mint else card, function() choose(key) end)
	end
	y += 44 * (4/n) + 4
	local entries = catalog.Entries[tab]
	local cols = math.clamp(math.floor((w+8)/170), 1, 4)
	local cw = (w+8)/cols
	local rows = math.ceil(#entries/cols)
	local grid = element(scroll, "Frame", "Grid", 0, y, w, rows*171)
	for i, entry in entries do
		drawCard(grid, entry, index, (i-1)%cols*cw, math.floor((i-1)/cols)*171, cw-8, send)
	end
	y += rows*171
	local count, sets, counts = catalog.Progress(index)
	local bonuses = element(scroll, "Frame", "Bonuses", 0, y, w, 168, card)
	local percent = math.round(100*(math.floor(count/5)*0.1 + sets*catalog.SetBonus))
	label(bonuses, "Heading", "БОНУСЫ INDEX    +"..percent.."% LUCK", 12, 7, w-24, 24, mint, 16)
	label(bonuses, "Milestones", "+10% за каждые 5 записей   •   +"..(math.floor(count/5)*10).."%", 12, 33, w-24, 24, white, 14)
	for i, key in catalog.Tabs do
		local total = #catalog.Entries[key]
		local text = catalog.Names[key].."   "..counts[key].."/"..total.."     +"..math.round(100*catalog.SetBonus).."% за сет"
		label(bonuses, key, text, 12, 60+(i-1)*25, w-24, 22, if counts[key]==total then mint else muted, 14)
	end
	return y+178
end

local function goals(scroll, state, w, send, input)
	local y = 0
	for i, quest in state.Quests do
		local row = element(scroll, "Frame", "Quest"..i, 0, y, w, 73, card)
		local ready = quest.Progress == quest.Goal
		label(row, "Title", quest.Title, 10, 4, w-126, 40, white, 16)
		bar(row, 10, 51, w-170, quest.Progress/quest.Goal, mint)
		label(row, "Count", quest.Progress.."/"..quest.Goal, w-150, 43, 41, 22, muted, 14)
		button(row, "Claim", (if ready then "Забрать " else "").."$"..quest.Cash, w-107, 12, 98, 49,
			if ready then mint else edge, if ready then function() send("ClaimQuest", quest.Id) end else nil)
		y += 80
	end
	local daily = state.Daily
	label(scroll, "Daily", "ЕЖЕДНЕВНЫЕ НАГРАДЫ   •   00:00 UTC", 0, y, w, 26, gold, 15)
	local cw = (w+4)/7
	for i, amount in daily.Amounts do
		local color = if i < daily.Day or (i == daily.Day and not daily.Available) then mint elseif i == daily.Day then gold else card
		local day = element(scroll, "Frame", "Day"..i, (i-1)*cw, y+31, cw-4, 57, color)
		label(day, "Amount", i.."\n$"..amount, 1, 4, cw-6, 49, if color == card then muted else ink, 15, true)
	end
	button(scroll, "ClaimDaily", if daily.Available then "День "..daily.Day.."   •   Получить $"..daily.Amounts[daily.Day] else "✓ Сегодня получено",
		0, y+96, w, 40, if daily.Available then gold else edge, if daily.Available then function() send("ClaimDaily") end else nil)
	input.Size, input.Position, input.Visible = offset(w-120, 44), offset(0, y+154), true
	button(scroll, "Redeem", "Применить", w-112, y+154, 112, 44, mint, function() send("Code", input.Text) end)
	return y+210
end

function IndexUI.new(panel, send)
	local root = element(panel, "Frame", "Journal", 8, 43, 1, 1, ink)
	root.Size, root.Visible = UDim2.new(1,-16,1,-51), false
	local scroll = element(root, "ScrollingFrame", "Pages", 0, 0, 1, 1)
	scroll.ScrollingDirection, scroll.ScrollBarThickness = Enum.ScrollingDirection.Y, 4
	scroll.ScrollBarImageColor3 = Color3.fromHex(mint)
	local input = element(scroll, "TextBox", "Code", 0, 0, 1, 1, card)
	input.Font, input.TextSize, input.TextColor3 = Enum.Font.GothamBold, 16, Color3.fromHex(white)
	input.Text, input.PlaceholderText, input.ClearTextOnFocus = "", "Промокод", false
	local progress = element(root, "Frame", "Summary", 0, 0, 1, 1)
	local tab, current, mode = "Anomalies", nil, nil
	local function redraw()
		if not root.Visible or not panel.Visible or not current then return end
		local w = math.floor(root.AbsoluteSize.X)-8
		if w < 200 then return end
		for _, child in scroll:GetChildren() do
			if child ~= input then child:Destroy() end
		end
		input.Visible = mode == "Goals"
		progress:ClearAllChildren()
		local height
		if mode == "Index" then
			local count = catalog.Progress(current.Index)
			local f = count/catalog.Total
			label(progress, "Count", string.format("%d / %d  •  %d%%", count, catalog.Total, math.floor(f*100)), 3, 0, 126, 23, mint, 15)
			bar(progress, 133, 9, w-135, f, mint)
			scroll.Position, scroll.Size = offset(0,30), UDim2.new(1,0,1,-30)
			height = collection(scroll, current, w, tab, function(key)
				tab = key
				redraw()
			end, send)
		else
			scroll.Position, scroll.Size = offset(0,0), UDim2.fromScale(1,1)
			height = goals(scroll, current, w, send, input)
		end
		scroll.CanvasSize = offset(0, height)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	return function(which, state)
		if mode ~= which or not panel.Visible then scroll.CanvasPosition = Vector2.zero end
		mode, current = which, state
		root.Visible = mode == "Index" or mode == "Goals"
		redraw()
	end
end

return IndexUI
