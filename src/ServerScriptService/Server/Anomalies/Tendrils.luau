local V, CF = Vector3.new, CFrame.new
return require(script.Parent._TemplateAnomaly)("Tendrils", function(add, parts)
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
