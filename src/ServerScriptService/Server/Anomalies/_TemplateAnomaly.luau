local parts = require(script.Parent.Parent.Parts)

-- Each module supplies local geometry. The pivot stays on the floor when scaled.
return function(id, build)
	local anomaly = { Id = id }
	function anomaly.Spawn(ctx)
		local model = Instance.new("Model")
		model.Name = id
		model.WorldPivot = ctx.Anchor.CFrame
		local function add(name, size, cf, color, material)
			local p = parts.Block(model, name, size, ctx.Anchor.CFrame * cf, color, material)
			p.CanCollide = false
			p:SetAttribute("TargetAnomalyPart", true)
			return p
		end
		local stop = build(add, parts, ctx.Anchor)
		model.Parent = ctx.RoomModel
		return model, function()
			if stop then stop() end
			model:Destroy()
		end
	end
	return anomaly
end
