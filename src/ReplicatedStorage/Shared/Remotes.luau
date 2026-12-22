local server = game:GetService("RunService"):IsServer()

local function event(name)
	if server then
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = script
		return remote
	end
	return script:WaitForChild(name)
end

return {
	Action = event("Action"), Update = event("Update"),
	JoinGroup = event("JoinGroup"), Toast = event("Toast"), Scare = event("Scare"),
	Banner = event("Banner"), Payout = event("Payout"),
}
