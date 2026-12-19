local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("Ghost", function(add, parts)
	local function glow(size, cf)
		local p = add("Mist", size, cf, "93C7C2", Enum.Material.SmoothPlastic)
		p.Transparency = 0.3
		return p
	end
	local head = glow(V(2.4,2.4,2.4), CF(0,6.2,0))
	head.Shape = Enum.PartType.Ball
	parts.Light(head, 12, 0.85)
	glow(V(2.9,4,1.5), CF(0,3.2,0))
	for _, x in {-1,1} do
		glow(V(0.7,3.5,0.8), CF(1.95*x,3.9,0)*CFrame.Angles(0,0,x*0.25))
		add("Eye", V(0.4,0.7,0.35), CF(x*0.5,6.2,1.05), "152330")
	end
end)
