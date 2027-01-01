--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(script.Parent.Arena)
local Bulwark = require(script.Parent.Bulwark)
local CombatConfig = require(ReplicatedStorage.Shared.CombatConfig)
local CombatTypes = require(ReplicatedStorage.Shared.CombatTypes)
local Gloamling = require(script.Parent.Gloamling)
local PlayerCombat = require(script.Parent.PlayerCombat)
local SyncCheck = require(ReplicatedStorage.Shared.SyncCheck)

local CombatFx = ReplicatedStorage.Remotes.CombatFx

local ENEMY_STEP = 0.1

print(SyncCheck.message("Server"))

Arena.build()
Players.RespawnTime = CombatConfig.Room.RespawnTime

local function addPlayer(player: Player)
	player.CharacterAdded:Connect(Bulwark.equip)
	if player.Character then
		Bulwark.equip(player.Character)
	end
end
Players.PlayerAdded:Connect(addPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

PlayerCombat.start()

local function spawnWave()
	for index = 1, CombatConfig.Room.EnemyCount do
		local spot = Arena.EnemySpawns[(index - 1) % #Arena.EnemySpawns + 1]
		Gloamling.spawn(spot)
	end
end

-- The room never ends: clear it and another group arrives, so you can keep testing.
while true do
	spawnWave()
	while #Gloamling.getAlive() > 0 do
		task.wait(ENEMY_STEP)
		Gloamling.stepAll()
	end
	local delayTime = CombatConfig.Room.NextWaveDelay
	local message: CombatTypes.RoomCleared = { kind = "RoomCleared", nextWaveIn = delayTime }
	CombatFx:FireAllClients(message)
	task.wait(delayTime)
end
