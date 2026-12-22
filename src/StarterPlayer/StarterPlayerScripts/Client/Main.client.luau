local client = script.Parent
local hud = require(client:WaitForChild("UI"):WaitForChild("HUDController")).Start()
require(client:WaitForChild("UI"):WaitForChild("MultiplierFX"))(hud)
require(client:WaitForChild("ScannerController")).Start(hud)
require(client:WaitForChild("Flashlight"))(hud)
require(client:WaitForChild("ThemeClient"))(hud)
require(client:WaitForChild("FirstPersonViewmodel"))(hud)
task.spawn(require(client:WaitForChild("VaultDoorVisuals")), hud)
require(client:WaitForChild("UI"):WaitForChild("AdminPanel"))(hud)
