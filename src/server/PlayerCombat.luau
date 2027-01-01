--!strict
-- Handles players' attacks. A player's device only says "I attacked, facing this
-- way". The server checks the timing, finds who was hit and rolls the die.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Shared.CombatConfig)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local CombatTypes = require(ReplicatedStorage.Shared.CombatTypes)
local Gloamling = require(script.Parent.Gloamling)

local CombatAction = ReplicatedStorage.Remotes.CombatAction
local CombatFx = ReplicatedStorage.Remotes.CombatFx

local STATS = CombatConfig.Bulwark
local MAX_HEIGHT_DIFFERENCE = 8
local NETWORK_GRACE = 0.15

type Target = { enemy: Gloamling.Gloamling, offset: Vector3, distance: number }

local PlayerCombat = {}

local random = Random.new()
local readyAt: { [Player]: { Basic: number, ShieldSlam: number, Busy: number } } = {}

local function getFighter(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Anything can arrive from a player's device, so accept only a usable direction.
local function readDirection(value: unknown): Vector3?
	if typeof(value) ~= "Vector3" then
		return nil
	end
	local direction = Vector3.new(value.X, 0, value.Z)
	local length = direction.Magnitude
	if length > 0.01 and length < 1000 then -- also false for not-a-number
		return direction / length
	end
	return nil
end

local function findTargets(root: BasePart, facing: Vector3, reach: number, arcDegrees: number): { Target }
	local targets: { Target } = {}
	for _, enemy in Gloamling.getAlive() do
		local offset = enemy.root.Position - root.Position
		if
			math.abs(offset.Y) <= MAX_HEIGHT_DIFFERENCE
			and CombatRules.inArc(offset.X, offset.Z, facing.X, facing.Z, reach, arcDegrees)
		then
			table.insert(targets, { enemy = enemy, offset = offset, distance = offset.Magnitude })
		end
	end
	table.sort(targets, function(a, b)
		return a.distance < b.distance
	end)
	return targets
end

local function land(player: Player, action: CombatTypes.Action, facing: Vector3)
	local root = getFighter(player)
	if not root then
		return -- died or left during the swing
	end
	local stats = if action == "Basic" then STATS.Basic else STATS.ShieldSlam
	local targets = findTargets(root, facing, stats.Reach, stats.ArcDegrees)

	local die: number? = nil
	local hits: { CombatTypes.Hit } = {}
	if #targets > 0 then
		-- One roll per attack. Shield Slam compares it with each enemy's Guard.
		local rolled = random:NextInteger(1, CombatRules.DieSides)
		die = rolled
		local count = if action == "Basic" then 1 else #targets
		for index = 1, count do
			local target = targets[index]
			local enemy = target.enemy
			local outcome, damage = CombatRules.resolve(rolled, STATS.Attribute, CombatConfig.Gloamling.Guard, stats.Damage)
			table.insert(hits, { enemy = enemy.model, position = enemy.root.Position, outcome = outcome, damage = damage })
			Gloamling.damage(enemy, damage)
			if action == "ShieldSlam" then
				local away = Vector3.new(target.offset.X, 0, target.offset.Z)
				Gloamling.slam(enemy, player, if away.Magnitude > 0.5 then away.Unit else facing)
			end
		end
	end

	local message: CombatTypes.Roll = { kind = "Roll", player = player, action = action, die = die, hits = hits }
	CombatFx:FireAllClients(message)
end

local function onAction(player: Player, action: unknown, rawDirection: unknown)
	local ready = readyAt[player]
	local facing = readDirection(rawDirection)
	if not ready or not facing or not getFighter(player) then
		return
	end
	if action ~= "Basic" and action ~= "ShieldSlam" then
		return
	end
	local checked: CombatTypes.Action = action
	local stats = if checked == "Basic" then STATS.Basic else STATS.ShieldSlam

	local now = os.clock()
	if now < ready.Busy - NETWORK_GRACE then
		return -- still in the middle of another attack
	end
	local nextReady = CombatRules.useCooldown(now, ready[checked], stats.Cooldown, NETWORK_GRACE)
	if not nextReady then
		return
	end
	ready[checked] = nextReady
	ready.Busy = now + stats.HitDelay

	local message: CombatTypes.Swing = { kind = "Swing", player = player, action = checked }
	CombatFx:FireAllClients(message)
	task.delay(stats.HitDelay, land, player, checked, facing)
end

function PlayerCombat.start()
	local function add(player: Player)
		readyAt[player] = { Basic = 0, ShieldSlam = 0, Busy = 0 }
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
	end)
	CombatAction.OnServerEvent:Connect(onAction)
end

return PlayerCombat
