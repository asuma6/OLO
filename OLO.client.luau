local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local mount = require(script:WaitForChild("OLOGui"))
local iconId = script:FindFirstChild("IconId")

mount(playerGui, iconId and iconId.Value)
