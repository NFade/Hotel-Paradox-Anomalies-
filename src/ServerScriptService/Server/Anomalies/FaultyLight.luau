local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("FaultyLight", function(add, parts)
	add("Stand", V(0.4,5,0.4), CF(0,2.5,0), "E29452")
	local sign = add("Warning", V(5,2.5,0.4), CF(0,3,0)*CFrame.Angles(0,math.pi,0), "2C112C")
	parts.Label(sign, "FAULT  !", "FF9268")
	local lamp = add("Lamp", V(4,1.3,1), CF(0,5.6,0), "D47966", Enum.Material.Neon)
	local light = parts.Light(lamp, 14, 1.1)
	local tween = game:GetService("TweenService"):Create(light, TweenInfo.new(0.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true), {Brightness = 0})
	tween:Play()
	return function() tween:Cancel() end
end)
