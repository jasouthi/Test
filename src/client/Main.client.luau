--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- The client can start before everything has replicated, so wait for the modules.
local CombatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local CombatTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatTypes"))
local SyncCheck = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SyncCheck"))
local CombatEffects = require(script.Parent:WaitForChild("CombatEffects"))
local DiceDisplay = require(script.Parent:WaitForChild("DiceDisplay"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local CombatAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CombatAction") :: RemoteEvent
local CombatFx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CombatFx") :: RemoteEvent

local STATS = CombatConfig.Bulwark
local DICE = CombatConfig.Dice
local ABOVE_ENEMY = Vector3.new(0, 4.5, 0)
local ABOVE_PLAYER = 5
local SERVER_REPLY_TIMEOUT = 1

local localPlayer = Players.LocalPlayer

print(SyncCheck.message("Client"))

local function getFighter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, humanoid, root
	end
	return nil, nil, nil
end

-- Attacking ------------------------------------------------------------------

local readyAt = { Basic = 0, ShieldSlam = 0 }
local busyUntil = 0
local attackId = 0
-- The latest attack of each kind that the server has not accepted yet.
local unconfirmed: { [CombatTypes.Action]: number? } = {}
local spinning: { [Player]: DiceDisplay.SpinningDie } = {}

-- The way to attack: towards the nearest Gloamling close by, otherwise straight ahead.
local function aim(root: BasePart): Vector3
	local nearest: Vector3? = nil
	local nearestDistance = CombatConfig.AimAssistRange
	local enemies = Workspace:FindFirstChild("Enemies")
	if enemies then
		for _, enemy in enemies:GetChildren() do
			local health = enemy:GetAttribute("Health")
			local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")
			if type(health) == "number" and health > 0 and enemyRoot and enemyRoot:IsA("BasePart") then
				local offset = enemyRoot.Position - root.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				if flat.Magnitude < nearestDistance and flat.Magnitude > 0.5 then
					nearest, nearestDistance = flat.Unit, flat.Magnitude
				end
			end
		end
	end
	if nearest then
		return nearest
	end
	local look = root.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z)
end

local function showSwing(player: Player, action: CombatTypes.Action)
	local character, _, root = getFighter(player)
	if not character or not root then
		return
	end
	CombatEffects.swing(character, action)
	local own = player == localPlayer
	if action == "ShieldSlam" then
		CombatEffects.sound("Slam", if own then 0.5 else 0.2)
		local size = if own then DICE.OwnSize else DICE.FriendSize
		spinning[player] = DiceDisplay.spin(root, ABOVE_PLAYER, size, STATS.ShieldSlam.HitDelay + SERVER_REPLY_TIMEOUT)
	else
		CombatEffects.sound("Swing", if own then 0.4 else 0.15, 0.95 + math.random() * 0.1)
	end
end

local function attack(action: CombatTypes.Action)
	local now = os.clock()
	local _, _, root = getFighter(localPlayer)
	if not root or now < readyAt[action] or now < busyUntil then
		return
	end
	local stats = if action == "Basic" then STATS.Basic else STATS.ShieldSlam
	readyAt[action] = now + stats.Cooldown
	busyUntil = now + stats.HitDelay
	Hud.setCooldown(action, now, readyAt[action])

	local direction = aim(root)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
	attackId += 1
	local id = attackId
	unconfirmed[action] = id
	CombatAction:FireServer(action, direction)
	-- Swing at once instead of waiting for the server, so attacking feels instant.
	showSwing(localPlayer, action)

	task.delay(SERVER_REPLY_TIMEOUT, function()
		-- The server never accepted it, so don't make the player wait out the cooldown.
		if unconfirmed[action] == id then
			readyAt[action] = 0
			Hud.setCooldown(action, 0, 0)
		end
	end)
end

local holding = { Mouse = false, Button = false }

UserInputService.InputBegan:Connect(function(input, handledByInterface)
	if handledByInterface then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding.Mouse = true
	elseif input.KeyCode == Enum.KeyCode.Q then
		attack("ShieldSlam")
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding.Mouse = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	holding.Mouse = false
	holding.Button = false
end)
Hud.onButton("Basic", function()
	holding.Button = true
	attack("Basic") -- a quick tap can end before the next frame
end, function()
	holding.Button = false
end)
Hud.onButton("ShieldSlam", function()
	attack("ShieldSlam")
end, function() end)

-- Holding the button keeps swinging.
RunService.Heartbeat:Connect(function()
	if holding.Mouse or holding.Button then
		attack("Basic")
	end
end)

-- Showing what the server decided ---------------------------------------------

local function describe(hit: CombatTypes.Hit): string
	if hit.outcome == "NaturalTwenty" then
		return `{hit.damage} CRITICAL!`
	elseif hit.outcome == "Half" then
		return `{hit.damage} half`
	end
	return tostring(hit.damage)
end

local function onRoll(roll: CombatTypes.Roll)
	local own = roll.player == localPlayer
	local size = if own then DICE.OwnSize else DICE.FriendSize
	local _, humanoid, root = getFighter(roll.player)
	local natural = roll.die == 20

	for _, hit in roll.hits do
		if hit.enemy then
			CombatEffects.flash(hit.enemy, Color3.new(1, 1, 1), 0.18)
		end
	end

	if roll.action == "ShieldSlam" then
		local die = spinning[roll.player]
		spinning[roll.player] = nil
		if die then
			if roll.die then
				die.land(roll.die, if natural then "NaturalTwenty" else "Full", if natural then "NATURAL 20!" else "")
			else
				die.land(nil, "Miss", "No one in reach")
			end
		end
		for _, hit in roll.hits do
			DiceDisplay.showText(hit.position + ABOVE_ENEMY, size, describe(hit), hit.outcome)
		end
		if root then
			CombatEffects.shockwave(root.Position - Vector3.new(0, 2.6, 0), STATS.ShieldSlam.Reach)
		end
	else
		local hit = roll.hits[1]
		if hit and roll.die then
			DiceDisplay.show(hit.position + ABOVE_ENEMY, size, roll.die, hit.outcome, describe(hit))
		end
	end

	if #roll.hits > 0 then
		CombatEffects.sound("Hit", if own then 0.5 else 0.2)
		if natural then
			CombatEffects.sound("NaturalTwenty", if own then 0.8 else 0.3)
		end
		if own and humanoid and (natural or roll.action == "ShieldSlam") then
			CombatEffects.shake(humanoid, if natural then 1.2 else 0.7)
		end
	end
end

local function onEnemyRoll(roll: CombatTypes.EnemyRoll)
	local own = roll.victim == localPlayer
	local position = roll.position + Vector3.new(0, ABOVE_PLAYER, 0)
	if not roll.die then
		if own then
			DiceDisplay.showText(position, DICE.EnemySize, "Dodged!", "Full")
		end
		return
	end
	-- A friend being hit is only worth a die when it is a natural 20.
	if not own and roll.outcome ~= "NaturalTwenty" then
		return
	end
	DiceDisplay.show(position, DICE.EnemySize, roll.die, "Enemy", `-{roll.damage}`)
	local character, humanoid = getFighter(roll.victim)
	if character then
		CombatEffects.flash(character, Color3.fromRGB(255, 70, 70), 0.2)
	end
	if own then
		CombatEffects.sound("Hurt", 0.5)
		if humanoid then
			CombatEffects.shake(humanoid, 0.5)
		end
	end
end

CombatFx.OnClientEvent:Connect(function(fx: CombatTypes.Fx)
	if fx.kind == "Swing" then
		if fx.player == localPlayer then
			unconfirmed[fx.action] = nil
		else
			showSwing(fx.player, fx.action)
		end
	elseif fx.kind == "Roll" then
		onRoll(fx)
	elseif fx.kind == "EnemyWindUp" then
		if fx.enemy then
			CombatEffects.enemyWindUp(fx.enemy, fx.duration)
		end
	elseif fx.kind == "EnemyRoll" then
		onEnemyRoll(fx)
	elseif fx.kind == "RoomCleared" then
		Hud.say(`Room cleared! More Gloamlings in {fx.nextWaveIn} seconds`, fx.nextWaveIn)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	spinning[player] = nil
end)
