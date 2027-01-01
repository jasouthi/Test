--!strict
-- Turns a freshly spawned character into the Bulwark: stats, sword and shield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Shared.CombatConfig)

local Bulwark = {}

local function addGearPart(parent: Instance, name: string, size: Vector3, material: Enum.Material, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Material = material
	part.Color = color
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.Parent = parent
	return part
end

-- offset is where the part sits relative to the hand
local function weldTo(hand: BasePart, part: BasePart, offset: CFrame)
	part.CFrame = hand.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
end

-- Newer avatars have hands; older blocky ones only have whole arms.
local function findHand(character: Model, side: "Right" | "Left"): (BasePart?, CFrame)
	local hand = character:WaitForChild(`{side}Hand`, 3)
	if hand and hand:IsA("BasePart") then
		return hand, CFrame.identity
	end
	local arm = character:FindFirstChild(`{side} Arm`)
	if arm and arm:IsA("BasePart") then
		return arm, CFrame.new(0, -0.9, 0)
	end
	return nil, CFrame.identity
end

function Bulwark.equip(character: Model)
	local stats = CombatConfig.Bulwark
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.MaxHealth = stats.MaxHealth
	humanoid.Health = stats.MaxHealth
	humanoid.WalkSpeed = stats.WalkSpeed

	local gear = Instance.new("Folder")
	gear.Name = "BulwarkGear"
	gear.Parent = character

	local steel = Color3.fromRGB(190, 196, 210)
	local gold = Color3.fromRGB(214, 168, 72)

	-- With the arm hanging down the blade points forward; raised, it points up.
	local rightHand, rightOffset = findHand(character, "Right")
	if rightHand then
		local grip = addGearPart(gear, "SwordGrip", Vector3.new(0.3, 0.3, 1.1), Enum.Material.Wood, Color3.fromRGB(90, 58, 36))
		weldTo(rightHand, grip, rightOffset)
		local guard = addGearPart(gear, "SwordGuard", Vector3.new(0.3, 1.3, 0.25), Enum.Material.Metal, gold)
		weldTo(rightHand, guard, rightOffset * CFrame.new(0, 0, -0.65))
		local blade = addGearPart(gear, "SwordBlade", Vector3.new(0.15, 0.55, 3.4), Enum.Material.Metal, steel)
		weldTo(rightHand, blade, rightOffset * CFrame.new(0, 0, -2.45))

		local near = Instance.new("Attachment")
		near.Position = Vector3.new(0, 0, 1.2)
		near.Parent = blade
		local tip = Instance.new("Attachment")
		tip.Position = Vector3.new(0, 0, -1.7)
		tip.Parent = blade
		local trail = Instance.new("Trail")
		trail.Name = "SwingTrail"
		trail.Attachment0 = near
		trail.Attachment1 = tip
		trail.Lifetime = 0.15
		trail.LightEmission = 0.6
		trail.Transparency = NumberSequence.new(0.4, 1)
		trail.Enabled = false -- each player's screen turns it on during a swing
		trail.Parent = blade
	end

	local leftHand, leftOffset = findHand(character, "Left")
	if leftHand then
		local face = addGearPart(gear, "Shield", Vector3.new(0.3, 3, 2.4), Enum.Material.Metal, Color3.fromRGB(58, 84, 140))
		weldTo(leftHand, face, leftOffset * CFrame.new(-0.6, 0.4, 0))
		local boss = addGearPart(gear, "ShieldBoss", Vector3.new(0.3, 1, 1), Enum.Material.Metal, gold)
		weldTo(leftHand, boss, leftOffset * CFrame.new(-0.8, 0.4, 0))
	end
end

return Bulwark
