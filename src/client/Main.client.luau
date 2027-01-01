--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- The client can start before everything has replicated, so wait for the module.
local SyncCheck = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SyncCheck"))

print(SyncCheck.message("Client"))
