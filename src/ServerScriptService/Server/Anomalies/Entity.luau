local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("Entity", function(add, parts)
	local pivot = CF(0,4.3,0)*CFrame.Angles(0.35,0.5,0.6)
	local core = add("Core", V(4.5,4.5,4.5), pivot, "150D26")
	parts.Light(core, 13, 0.85).Color = Color3.fromHex("FF096A")
	for i = 0,3 do
		local side = pivot*CFrame.Angles(0,i*math.pi/2,0)
		add("Eye", V(3,1.7,0.2), side*CF(0,0,2.3), "FF136D", Enum.Material.Neon)
		add("Pupil", V(0.65,1.6,0.2), side*CF(0,0,2.45), "121020")
	end
end)
