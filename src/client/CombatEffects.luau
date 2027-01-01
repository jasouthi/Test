--!strict
-- Swings, sounds, flashes and shakes. Only for show: nothing here changes the fight.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local CombatTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatTypes"))

type Joint = Motor6D | AnimationConstraint
type Pose = { joint: Joint, startedAt: number, action: CombatTypes.Action, trail: Trail? }

local FOLLOW_THROUGH = 0.12
local RECOVER = 0.2

local RAISED = CFrame.Angles(math.rad(165), 0, 0)
local LOWERED = CFrame.Angles(math.rad(25), math.rad(25), 0)
-- Arm across the chest, shield facing forward.
local BRACED = CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(75), 0, 0)
local BASHED = CFrame.new(0, 0, -0.7) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(95), 0, 0)

local CombatEffects = {}

local poses: { [Model]: Pose } = {}

local function findShoulder(character: Model, side: "Right" | "Left"): Joint?
	local arm = character:FindFirstChild(`{side}UpperArm`)
	local joint = arm and arm:FindFirstChild(`{side}Shoulder`)
	if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
		return joint
	end
	return nil -- an older blocky avatar: the attack still works, without the arm swing
end

local function ease(from: number, to: number, value: number): number
	local progress = math.clamp((value - from) / (to - from), 0, 1)
	return progress * progress * (3 - 2 * progress)
end

local function setTrail(pose: Pose, enabled: boolean)
	if pose.trail then
		pose.trail.Enabled = enabled
	end
end

function CombatEffects.swing(character: Model, action: CombatTypes.Action)
	local old = poses[character]
	if old then
		setTrail(old, false)
		poses[character] = nil
	end
	local joint = findShoulder(character, if action == "Basic" then "Right" else "Left")
	if not joint then
		return
	end
	local found = if action == "Basic" then character:FindFirstChild("SwingTrail", true) else nil
	local trail = if found and found:IsA("Trail") then found else nil
	local pose: Pose = { joint = joint, startedAt = os.clock(), action = action, trail = trail }
	setTrail(pose, true)
	poses[character] = pose
end

-- Roblox's own animations set the joints each frame just before PreSimulation, so
-- blending here puts the swing on top of walking and idling.
RunService.PreSimulation:Connect(function()
	for character, pose in poses do
		local stats = CombatConfig.Bulwark[pose.action]
		local elapsed = os.clock() - pose.startedAt
		local hit = stats.HitDelay
		local finish = hit + FOLLOW_THROUGH + RECOVER
		if elapsed >= finish or not pose.joint:IsDescendantOf(Workspace) then
			setTrail(pose, false)
			poses[character] = nil
			continue
		end

		local ready, struck = RAISED, LOWERED
		if pose.action == "ShieldSlam" then
			ready, struck = BRACED, BASHED
		end
		local target = ready:Lerp(struck, ease(hit * 0.55, hit + FOLLOW_THROUGH * 0.5, elapsed))
		local weight = ease(0, hit * 0.45, elapsed) * (1 - ease(hit + FOLLOW_THROUGH, finish, elapsed))
		pose.joint.Transform = pose.joint.Transform:Lerp(target, weight)
	end
end)

function CombatEffects.sound(name: string, volume: number, speed: number?)
	local id = (CombatConfig.Sounds :: { [string]: string })[name]
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
end

function CombatEffects.flash(model: Model, color: Color3, duration: number)
	local highlight = Instance.new("Highlight")
	highlight.Adornee = model
	highlight.FillColor = color
	highlight.FillTransparency = 0.15
	highlight.OutlineTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	TweenService:Create(highlight, TweenInfo.new(duration), { FillTransparency = 1 }):Play()
	task.delay(duration, function()
		highlight:Destroy()
	end)
end

-- The Gloamling swells and reddens while it rears back, as a warning to step away.
function CombatEffects.enemyWindUp(enemy: Model, duration: number)
	local body = enemy:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return
	end
	local calmSize, calmColor = Vector3.new(3, 3, 3), Color3.fromRGB(42, 26, 62)
	TweenService
		:Create(body, TweenInfo.new(duration * 0.9), { Size = Vector3.new(3.9, 3.9, 3.9), Color = Color3.fromRGB(200, 50, 60) })
		:Play()
	task.delay(duration, function()
		if body.Parent then -- it may have been defeated meanwhile
			TweenService:Create(body, TweenInfo.new(0.15), { Size = calmSize, Color = calmColor }):Play()
		end
	end)
end

-- A ring on the floor showing where the slam landed.
function CombatEffects.shockwave(position: Vector3, reach: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(120, 170, 255)
	ring.Transparency = 0.45
	ring.Size = Vector3.new(0.2, 2, 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)) -- lay the cylinder flat
	ring.Parent = Workspace
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = Vector3.new(0.2, reach * 2, reach * 2), Transparency = 1 }):Play()
	task.delay(0.3, function()
		ring:Destroy()
	end)
end

local shakeId = 0

function CombatEffects.shake(humanoid: Humanoid, strength: number)
	shakeId += 1
	local id = shakeId
	task.spawn(function()
		local duration = 0.22
		local startedAt = os.clock()
		while id == shakeId do
			local left = 1 - (os.clock() - startedAt) / duration
			if left <= 0 then
				humanoid.CameraOffset = Vector3.zero
				return
			end
			local amount = strength * left
			humanoid.CameraOffset =
				Vector3.new((math.random() - 0.5) * amount, (math.random() - 0.5) * amount, (math.random() - 0.5) * amount)
			RunService.RenderStepped:Wait()
		end
	end)
end

return CombatEffects
