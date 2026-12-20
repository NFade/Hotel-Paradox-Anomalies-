local shared = game:GetService("ReplicatedStorage").Shared
local remote = require(shared.Remotes)
local shop = require(shared.Configs.ShopConfig)
local mint, gold, ink = "62FFDA","FFCB80","151A2D"

return function(hud, box, bar)
	local gui = hud.Gui
	local function button(parent, name, size, pos, color)
		local b = box(parent,name,size,pos,color,ink,15,true)
		b.Visible = false
		return b
	end
	local function product(parent, id, size, pos, color)
		local b = button(parent,id,size,pos,color)
		b.Text = shop[id].Label.."  "..shop[id].Price.." R$"
		b.Activated:Connect(function()
			remote.Action:FireServer("Mock",id,hud.State.Serial,b:GetAttribute("Slot"))
		end)
		return b
	end
	local extract = button(bar,"Extract",UDim2.new(0.26,0,0,38),UDim2.fromOffset(0,44),gold)
	extract.TextSize = 14
	local hint = product(bar,"Hint",UDim2.new(0.24,0,0,38),UDim2.new(0.76,0,0,44),gold)
	hint.Text = "TEST  "..hint.Text
	local instant = product(bar,"Instant",UDim2.new(0.24,0,0,38),UDim2.new(0.76,0,0,44),gold)
	instant.Text = "TEST  "..instant.Text
	extract.Activated:Connect(function()
		remote.Action:FireServer("Extract",hud.State.Serial)
	end)
	local offer = Instance.new("Frame")
	offer.Name = "RetryOffer"
	offer.BackgroundColor3 = Color3.fromHex(ink)
	offer.Size = UDim2.new(0.82,0,0,102)
	offer.AnchorPoint,offer.Position = Vector2.new(0.5,0.5),UDim2.fromScale(0.5,0.53)
	offer.Visible,offer.Active,offer.Parent = false,true,gui
	hud.RetryOffer = offer
	local offerModal = Instance.new("TextButton")
	offerModal.Name = "ModalUnlock"
	offerModal.Size, offerModal.BackgroundTransparency, offerModal.Text = UDim2.fromScale(1,1), 1, ""
	offerModal.AutoButtonColor, offerModal.Modal, offerModal.ZIndex = false, true, 0
	offerModal.Parent = offer
	Instance.new("UICorner",offer)
	Instance.new("UISizeConstraint",offer).MaxSize = Vector2.new(460,102)
	local timer = box(offer,"Countdown",UDim2.new(1,-12,0,35),UDim2.fromOffset(6,5),ink,"FFFFFF",16)
	local retry = product(offer,"Retry",UDim2.new(0.5,-9,0,48),UDim2.fromOffset(6,45),mint)
	retry.Modal = true
	local pass = product(offer,"Extra",UDim2.new(0.5,-9,0,48),UDim2.new(0.5,3,0,45),gold)
	pass.Modal = true
	local function refresh()
		local s = hud.State
		if not s.Index then return end
		local now = workspace:GetServerTimeNow()
		local pending = s.Retry and s.Retry > now
		offer.Visible = not not pending
		if pending then
			hud.Panel.Visible = false
			if hud.CursorUnlock then hud.CursorUnlock.Visible = false end
			timer.Text = string.format("Промах  •  %.1f с  •  TEST без списания",s.Retry-now)
			retry.Visible,pass.Visible = not s.UsedRetry,not s.Pass and s.Mode ~= "Preview"
		end
		local inRoom = s.Location ~= nil and not pending and not hud.Panel.Visible
		extract.Visible = inRoom and s.Number ~= nil and s.Mode ~= "Preview"
		extract.Text = (if s.Extract then "✓ " else "○ ").."В лобби после комнаты"
		extract.BackgroundColor3 = Color3.fromHex(if s.Extract then mint else "D6DCEA")
		hint.Visible = inRoom and s.Mock and not s.Complete and not s.Hint and s.Shots > 0
		local active
		for slot, finish in s.Timers do
			if finish > now then active = slot end
		end
		instant.Visible = not s.Location and s.Mock and active ~= nil and not hud.Panel.Visible
		instant:SetAttribute("Slot",active)
	end
	task.spawn(function()
		while gui.Parent do
			refresh()
			task.wait(0.08)
		end
	end)
end
