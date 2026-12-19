local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("Tendrils", function(add, parts, anchor)
	local kind = anchor:GetAttribute("Kind")
	if kind == "Wardrobe" then
		add("Nest",V(1.7,1.35,0.86),CF(0,2.4,0),"140F1A").Shape = Enum.PartType.Ball
		for _, x in {-0.34,0.34} do
			add("Eye",V(0.28,0.23,0.16),CF(x,2.6,-0.43),"FD3E9F",Enum.Material.Neon)
			add("Root",V(0.19,2.65,0.25),CF(x*1.6,1.55,0)*CFrame.Angles(0,0,x*0.55),"2B172B")
		end
		return
	elseif anchor:GetAttribute("Hidden") then
		-- Compact growth fits beneath furniture and hangs from inverted ceiling anchors.
		local height = if kind == "BehindDoor" then 1.55 else 0.9
		for i = 0,5 do
			local radial = CFrame.Angles(0,i*math.pi/3,0)
			add("Root",V(0.18,height,0.24),radial*CF(0.28,height/2,0)*CFrame.Angles(0,0,-0.35),"291726")
			add("Spore",V(0.24,0.2,0.26),radial*CF(0.43,height-0.09,0),"D93281",Enum.Material.Neon)
		end
		return
	end
	for i=0,4 do
		local base = CFrame.Angles(0,i*math.pi*0.4,0)
		for j=0,4 do
			local x = 0.6 + 0.22*j + 0.28*math.sin(j+i)
			local p = add("Tendril",V(0.7,1.35,0.7),base*CF(x,0.55+j,0)*CFrame.Angles(0,0,-0.3*math.cos(j+i)),
				if j==4 then "FD3E9F" else "21102E",if j==4 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
			if i==0 and j==4 then parts.Light(p,11,1.4) end
		end
	end
end)
