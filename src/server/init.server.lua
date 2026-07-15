--!strict
local Server = script.Parent

local TimeManager = require(Server:WaitForChild("TimeManager") :: ModuleScript)
local SurvivalManager = require(Server:WaitForChild("SurvivalManager") :: ModuleScript)
local RainManager = require(Server:WaitForChild("RainManager") :: ModuleScript)

TimeManager.Start()
SurvivalManager.Start()
RainManager.Start()

print("Server managers successfully initialized.")
