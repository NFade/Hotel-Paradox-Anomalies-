local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("ExtraDoor", function(add, parts)
	local door = add("Door", V(4.5,8,0.6), CF(0,4,0)*CFrame.Angles(0,math.pi,0), "36155E")
	parts.Label(door, "0 0 0", "FFE2AB")
	for _, x in {-2.3,2.3} do
		add("Jamb", V(0.25,8,0.7), CF(x,4,0), "966DA2", Enum.Material.Metal)
	end
	add("Knob", V(0.5,0.5,0.5), CF(1.5,3.5,0.5), "FFD467").Shape = Enum.PartType.Ball
end)
