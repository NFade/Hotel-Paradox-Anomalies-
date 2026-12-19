local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("InvertedChair", function(add)
	add("Seat", V(4,0.8,4), CF(0,4.4,0), "B98754", Enum.Material.Wood)
	add("Backrest", V(4,4,0.6), CF(0,2,1.7), "844538", Enum.Material.Wood)
	for _, x in {-1.65,1.65} do
		for _, z in {-1.65,1.65} do
			add("Leg", V(0.45,3,0.45), CF(x,6.3,z), "B28045", Enum.Material.Wood)
		end
	end
end)
