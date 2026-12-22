if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local ui = require(script.Parent:WaitForChild("Client"):WaitForChild("UI"):WaitForChild("IndexUI"))
local gui = Instance.new("ScreenGui")
gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local panel = Instance.new("Frame", gui)
panel.Position = UDim2.fromOffset(-1800, 0)
local draw = ui.new(panel, function() error("Rendering fired a remote") end)
local state = {
	Index = { Anomalies = { InvertedChair = { Count = 1, Modifiers = { Normal = true } } }, BestFind = {
		AnomalyName = "Inverted chair", AnomalyTier = "Common", Cash = 3600, TotalMult = 36,
		AnomalyMult = 1, ModId = "Giant", ModMult = 2, RoomName = "POOLROOMS", RoomMult = 3,
		ThemeName = "Classic", ThemeMult = 1, KeyMult = 1.5, ComboMult = 2, ComboCount = 4, HazardMult = 1, LocationMult = 2,
	} },
	Daily = { Available = true, Amounts = {100,150,200,250,300,400,750}, Day = 2 },
	Quests = table.create(3, { Title = "Quest", Progress = 1, Goal = 2, Cash = 100 }),
}
for _, size in {Vector2.new(836,700), Vector2.new(740,290), Vector2.new(380,710)} do
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	task.wait()
	draw("Index", state)
	local page = panel.Journal.Pages
	assert(page.BestFind.Multiplier.Text == "×36" and page.BestFind.Equip.Modal)
	assert(page.Grid.InvertedChair.Equip.Modal and page.Grid.Tendrils.Silhouette and not page.Grid.Tendrils:FindFirstChild("Equip"))
	assert(page.Anomalies and page.Modifiers and page.Themes and page.Rooms)
	for _, tile in page.Grid:GetChildren() do
		assert(tile.Position.X.Offset + tile.Size.X.Offset <= page.Grid.Size.X.Offset + 1)
	end
	assert(page.CanvasSize.Y.Offset > page.AbsoluteSize.Y)
	draw("Goals", state)
	assert(page.Quest3.Track.Progress and page.ClaimDaily.Modal and page.Day7 and page.Code.Visible)
	page.Code.Text = "HOTEL500"
	draw("Goals", state)
	assert(page.Code.Text == "HOTEL500")
end
gui:Destroy()
print("[HP35] IndexUI desktop, landscape, portrait and rewards PASS")
