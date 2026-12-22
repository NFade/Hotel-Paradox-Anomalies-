local catalog = require(game:GetService("ReplicatedStorage").Shared.Configs.IndexCatalog)

return function(player, data, count, inLobby)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then return end
	local gui = head:FindFirstChild("HotelBadge")
	if not inLobby then
		if gui then gui:Destroy() end
		return
	end
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name, gui.Size = "HotelBadge", UDim2.fromOffset(216, 47)
		gui.StudsOffsetWorldSpace, gui.MaxDistance = Vector3.new(0, 3.2, 0), 54
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Name, label.Size = "Title", UDim2.fromScale(1, 1)
		label.BackgroundColor3, label.BackgroundTransparency = Color3.fromHex("101829"), 0.18
		label.Font, label.TextScaled = Enum.Font.GothamBold, true
		Instance.new("UICorner", label)
		Instance.new("UITextSizeConstraint", label).MaxTextSize = 16
		label.Parent, gui.Parent = gui, head
	end
	local index = data.Index
	local title, color = catalog.Badge(index, index.EquippedShowcaseId)
	gui.Title.Text = string.format("[P%d]   INDEX   %d / %d\n%s", data.Prestige, count, catalog.Total, title or "Исследователь")
	gui.Title.TextColor3 = Color3.fromHex(color or "B9C9E7")
end
