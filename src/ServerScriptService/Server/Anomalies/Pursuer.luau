local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("Pursuer", function(add, parts)
	add("Coat",V(2.4,4.2,1.7),CF(0,2.4,0),"1D1220")
	local head = add("Mask",V(2.1,2.3,1.8),CF(0,5.6,0),"F0D8B8")
	parts.Light(head,8,0.48).Color = Color3.fromHex("FF1239")
	add("Cap",V(2.6,0.65,2.2),CF(0,6.9,0),"8B1835")
	for _, s in {-1,1} do
		add("Claw",V(0.45,4.6,0.6),CF(1.45*s,2.5,0.3),"341431")
		add("Eye",V(0.65,0.32,0.2),CF(0.47*s,5.9,0.91),"FF1549",Enum.Material.Neon)
	end
	add("Mouth",V(1.4,0.7,0.16),CF(0,5.1,0.91),"180F18")
end)
