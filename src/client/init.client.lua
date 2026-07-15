--!strict
local Client = script.Parent

local HUDController = require(Client:WaitForChild("HUDController") :: ModuleScript)
local NotificationController = require(Client:WaitForChild("NotificationController") :: ModuleScript)
local StaminaController = require(Client:WaitForChild("StaminaController") :: ModuleScript)

HUDController.Start()
NotificationController.Start()
StaminaController.Start()

print("Client controllers successfully initialized.")
