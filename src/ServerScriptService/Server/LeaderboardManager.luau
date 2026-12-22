local Players = game:GetService("Players")
local storage = game:GetService("DataStoreService")
local catalog = require(game:GetService("ReplicatedStorage").Shared.Configs.IndexCatalog)
local badge = require(script.Parent.OverheadBadge)
local Boards = {}
local boards = {
	{ Name = "IndexBoard", Header = "INDEX", Key = "Index" },
	{ Name = "BestBoard", Header = "ЛУЧШИЙ УЛОВ   /   PRESTIGE", Key = "Best" },
}
local live, pending, names = {}, {}, {}
local canSave

local function stat(parent, class, name, value)
	local obj = parent:FindFirstChild(name) or Instance.new(class)
	obj.Name, obj.Value, obj.Parent = name, value, parent
end

-- OrderedDataStore takes integers. The low three digits break ties by Prestige.
local function score(best, prestige)
	return math.round(best * 1000) * 1000 + math.min(prestige, 999)
end

function Boards.Rows(board, localRows, globalRows)
	local merged, rows = {}, {}
	for _, row in globalRows or {} do merged[row.Id] = row end
	for id, row in localRows do
		if not merged[id] or row[board] >= merged[id][board] then merged[id] = row end
	end
	for _, row in merged do table.insert(rows, row) end
	table.sort(rows, function(a, b)
		if a[board] == b[board] then return a.Id < b.Id end
		return a[board] > b[board]
	end)
	return rows
end

local function render(board)
	if not board.Label then return end
	local lines = { board.Header .. (if board.Global then "   •   TOP 5" else "   •   СЕРВЕР") }
	for rank, row in Boards.Rows(board.Key, live, board.Global) do
		if rank > 5 then break end
		local value = if board.Key == "Index" then row.Index .. " / " .. catalog.Total
			else catalog.Mult(math.floor(row.Best / 1000) / 1000) .. "   P" .. row.Best % 1000
		table.insert(lines, string.format("%02d    %s     %s", rank, row.Name, value))
	end
	board.Label.Text = table.concat(lines, "\n")
end

function Boards.Update(player, data, inLobby)
	local count = catalog.Progress(data.Index)
	local best = if data.Index.BestFind then data.Index.BestFind.TotalMult else 0
	local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	stats.Name = "leaderstats"
	stat(stats, "IntValue", "Prestige", data.Prestige)
	stat(stats, "IntValue", "Index", count)
	stat(stats, "StringValue", "Best", catalog.Mult(best))
	stats.Parent = player
	badge(player, data, count, inLobby)
	local id, value = player.UserId, score(best, data.Prestige)
	local old = live[id]
	if old and old.Index == count and old.Best == value then return end
	local row = { Id = id, Name = player.Name, Index = count, Best = value }
	live[id], names[id] = row, player.Name
	if id > 0 then pending[id] = row end
	for _, board in boards do render(board) end
end

local function storeFor(board)
	if not board.Store then
		local prefix = if game:GetService("RunService"):IsStudio() then "HotelStudio_" else "Hotel_"
		board.Store = storage:GetOrderedDataStore(prefix .. board.Key .. "_v35")
	end
	return board.Store
end

local function flush(id, row)
	if not canSave() then return end
	local ok = pcall(function()
		for _, board in boards do
			storeFor(board):UpdateAsync(tostring(id), function(old)
				return math.max(old or 0, row[board.Key])
			end)
		end
	end)
	if ok and pending[id] == row then pending[id] = nil end
end

function Boards.ReadTop(hasAccess, read)
	if not hasAccess then return nil end
	local ok, result = pcall(read)
	return if ok then result else nil
end

local function refresh(board)
	board.Global = Boards.ReadTop(canSave(), function()
		local top = storeFor(board):GetSortedAsync(false, 5):GetCurrentPage()
		local rows = {}
		for _, item in top do
			local id = tonumber(item.key)
			if not names[id] then names[id] = Players:GetNameFromUserIdAsync(id) end
			table.insert(rows, { Id = id, Name = names[id], [board.Key] = item.value })
		end
		return rows
	end)
	render(board)
end

function Boards.Start(lobby, hasAccess)
	canSave = hasAccess
	for _, board in boards do
		board.Label = lobby[board.Name].Sign.Title
		render(board)
	end
	Players.PlayerRemoving:Connect(function(player)
		local id = player.UserId
		live[id] = nil
		for _, board in boards do render(board) end
		if pending[id] then flush(id, pending[id]) end
	end)
	game:BindToClose(function()
		for id, row in pending do flush(id, row) end
	end)
	task.spawn(function()
		task.wait(8)
		while true do
			for id, row in pending do flush(id, row) end
			for _, board in boards do refresh(board) end
			task.wait(60)
		end
	end)
end

return Boards
