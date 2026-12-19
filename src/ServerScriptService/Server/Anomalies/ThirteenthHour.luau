local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles

return require(script.Parent._TemplateAnomaly)("ThirteenthHour", function(add, parts)
	local face = CF(0,4.2,0)
	local dial = add("Dial", V(0.52,5,5), face*angle(0,math.pi/2,0), "211627", Enum.Material.Metal)
	dial.Shape = Enum.PartType.Cylinder
	parts.Light(dial,10,0.65).Color = Color3.fromHex("FFB144")
	for i = 1,13 do
		local tick = face*angle(0,0,i*math.pi*2/13)
		add("Hour", V(0.15,0.52,0.62), tick*CF(0,2.1,0), if i == 13 then "FF344A" else "FFD382", Enum.Material.Metal)
	end
	for _, side in {-1,1} do
		local center = face*CF(0,0,side*0.32)*angle(0,if side == 1 then 0 else math.pi,0)
		add("Hand",V(0.14,1.8,0.1),center*CF(0,0.9,0),"FF344A",Enum.Material.Metal)
		add("Hand",V(0.18,1.4,0.1),center*angle(0,0,math.pi*2/13)*CF(0,0.7,0),"FFD382",Enum.Material.Metal)
	end
end)
