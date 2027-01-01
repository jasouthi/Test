--!strict
-- The Gloamling: a small blob of living dark that chases the nearest Warden,
-- rears back, then strikes. Everything it decides happens on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage.Shared.CombatConfig)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local CombatTypes = require(ReplicatedStorage.Shared.CombatTypes)

local CombatFx = ReplicatedStorage.Remotes.CombatFx

local STATS = CombatConfig.Gloamling
local CORPSE_TIME = 0.5

export type Gloamling = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	healthFill: Frame,
	home: Vector3,
	health: number,
	nextAttackAt: number,
	strikeAt: number?,
	strikeTarget: Player?,
	stunnedUntil: number,
	tauntedBy: Player?,
	tauntedUntil: number,
}

local Gloamling = {}

local random = Random.new()
local alive: { Gloamling } = {}

local folder = Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = Workspace

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function livingRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function weldPart(model: Model, root: BasePart, name: string, size: Vector3, offset: Vector3, material: Enum.Material, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = size
	part.Material = material
	part.Color = color
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(offset)
	part.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	return part
end

local function addHealthBar(model: Model, root: BasePart): Frame
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Adornee = root
	gui.Size = UDim2.fromOffset(64, 8)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 90
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(25, 20, 32)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(176, 92, 230)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = model
	return fill
end

local function setHealth(self: Gloamling, health: number)
	self.health = math.clamp(health, 0, STATS.MaxHealth)
	self.healthFill.Size = UDim2.fromScale(self.health / STATS.MaxHealth, 1)
	self.model:SetAttribute("Health", self.health) -- players' screens read this for aim assist
end

function Gloamling.spawn(floorPosition: Vector3)
	local model = Instance.new("Model")
	model.Name = "Gloamling"

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency = 1
	root.CFrame = CFrame.new(floorPosition + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, math.pi, 0)
	root.Parent = model
	model.PrimaryPart = root

	weldPart(model, root, "Body", Vector3.new(3, 3, 3), Vector3.zero, Enum.Material.SmoothPlastic, Color3.fromRGB(42, 26, 62))
	for _, side in { -1, 1 } do
		weldPart(model, root, "Eye", Vector3.new(0.5, 0.5, 0.5), Vector3.new(side * 0.55, 0.45, -1.25), Enum.Material.Neon, Color3.fromRGB(190, 255, 240))
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15 -- makes HipHeight the gap under the root
	humanoid.RequiresNeck = false
	humanoid.HipHeight = 0.5
	humanoid.WalkSpeed = STATS.WalkSpeed
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model

	local now = os.clock()
	local self: Gloamling = {
		model = model,
		root = root,
		humanoid = humanoid,
		healthFill = addHealthBar(model, root),
		home = floorPosition,
		health = STATS.MaxHealth,
		-- Different first delays stop the group from striking in unison.
		nextAttackAt = now + random:NextNumber(0, STATS.AttackCooldown),
		strikeAt = nil,
		strikeTarget = nil,
		stunnedUntil = 0,
		tauntedBy = nil,
		tauntedUntil = 0,
	}
	setHealth(self, STATS.MaxHealth)

	model.Parent = folder
	root:SetNetworkOwner(nil) -- keep movement on the server, out of players' control
	table.insert(alive, self)
end

function Gloamling.getAlive(): { Gloamling }
	return table.clone(alive)
end

function Gloamling.damage(self: Gloamling, amount: number)
	if self.health <= 0 then
		return
	end
	setHealth(self, self.health - amount)
	if self.health <= 0 then
		local index = table.find(alive, self)
		if index then
			table.remove(alive, index)
		end
		self.humanoid.WalkSpeed = 0
		task.delay(CORPSE_TIME, function()
			self.model:Destroy()
		end)
	end
end

-- Shield Slam's push: throws it back, cancels its attack and makes it chase `player`.
function Gloamling.slam(self: Gloamling, player: Player, direction: Vector3)
	if self.health <= 0 then
		return
	end
	local slam = CombatConfig.Bulwark.ShieldSlam
	local now = os.clock()
	self.stunnedUntil = now + slam.StunTime
	self.strikeAt = nil
	self.tauntedBy = player
	self.tauntedUntil = now + slam.TauntTime
	self.humanoid.WalkSpeed = 0 -- stepAll gives it back once the stun ends

	local attachment = Instance.new("Attachment")
	attachment.Parent = self.root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane -- leaves falling to gravity
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.PlaneVelocity = Vector2.new(direction.X, direction.Z) * slam.KnockbackSpeed
	push.MaxForce = math.huge
	push.Parent = attachment
	task.delay(slam.KnockbackTime, function()
		attachment:Destroy()
	end)
end

local function chooseTarget(self: Gloamling, now: number): (Player?, BasePart?)
	local taunter = self.tauntedBy
	if taunter and now < self.tauntedUntil and taunter.Parent then
		local root = livingRoot(taunter)
		if root then
			return taunter, root
		end
	end
	local bestPlayer: Player?, bestRoot: BasePart? = nil, nil
	local bestDistance = STATS.NoticeRange
	for _, player in Players:GetPlayers() do
		local root = livingRoot(player)
		if root then
			local distance = flat(root.Position - self.root.Position).Magnitude
			if distance < bestDistance then
				bestPlayer, bestRoot, bestDistance = player, root, distance
			end
		end
	end
	return bestPlayer, bestRoot
end

local function strike(self: Gloamling, victim: Player)
	local root = livingRoot(victim)
	local character = victim.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end

	local message: CombatTypes.EnemyRoll = {
		kind = "EnemyRoll",
		enemy = self.model,
		victim = victim,
		position = root.Position,
		die = nil,
		outcome = nil,
		damage = 0,
	}
	local offset = root.Position - self.root.Position
	if flat(offset).Magnitude <= STATS.StrikeReach and math.abs(offset.Y) <= STATS.StrikeReach then
		local die = random:NextInteger(1, CombatRules.DieSides)
		local outcome, damage = CombatRules.resolve(die, STATS.Attribute, CombatConfig.Bulwark.Guard, STATS.Damage)
		message.die, message.outcome, message.damage = die, outcome, damage
		humanoid:TakeDamage(damage)
	end
	CombatFx:FireAllClients(message)
end

-- One decision for every living Gloamling. Called several times a second.
function Gloamling.stepAll()
	local now = os.clock()
	for _, self in Gloamling.getAlive() do
		if now < self.stunnedUntil then
			continue
		end
		self.humanoid.WalkSpeed = STATS.WalkSpeed

		if self.strikeAt then
			if now >= self.strikeAt then
				self.strikeAt = nil
				self.nextAttackAt = now + STATS.AttackCooldown
				if self.strikeTarget then
					strike(self, self.strikeTarget)
				end
			end
			continue
		end

		local target, targetRoot = chooseTarget(self, now)
		if not target or not targetRoot then
			-- Nobody to fight: go home and recover.
			self.humanoid:MoveTo(self.home)
			if self.health < STATS.MaxHealth then
				setHealth(self, STATS.MaxHealth)
			end
			continue
		end

		local position = self.root.Position
		local offset = flat(targetRoot.Position - position)
		if offset.Magnitude > STATS.AttackRange then
			self.humanoid:MoveTo(targetRoot.Position)
			continue
		end

		self.humanoid:MoveTo(position)
		if offset.Magnitude > 0.5 then
			self.root.CFrame = CFrame.lookAt(position, position + offset)
		end
		if now >= self.nextAttackAt then
			self.strikeAt = now + STATS.WindUp
			self.strikeTarget = target
			local message: CombatTypes.EnemyWindUp = { kind = "EnemyWindUp", enemy = self.model, duration = STATS.WindUp }
			CombatFx:FireAllClients(message)
		end
	end
end

return Gloamling
