--!strict
-- Draws the 20-sided dice and damage numbers that float over the fight.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local CombatRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatRules"))

local DICE = CombatConfig.Dice
local CANVAS = 3 -- the drawing area is this many times wider than the die

export type Look = "Half" | "Full" | "NaturalTwenty" | "Enemy" | "Miss"

type Style = { fill: Color3, text: Color3 }

type Die = {
	anchor: Attachment,
	gui: BillboardGui,
	scale: UIScale,
	hexagon: Frame,
	sides: { Frame },
	number: TextLabel,
	caption: TextLabel,
}

export type SpinningDie = {
	land: (die: number?, look: Look, caption: string) -> (),
}

local STYLES: { [Look]: Style } = {
	Half = { fill = Color3.fromRGB(104, 108, 124), text = Color3.fromRGB(235, 235, 240) },
	Full = { fill = Color3.fromRGB(44, 92, 190), text = Color3.fromRGB(255, 255, 255) },
	NaturalTwenty = { fill = Color3.fromRGB(255, 196, 40), text = Color3.fromRGB(60, 30, 0) },
	Enemy = { fill = Color3.fromRGB(150, 38, 62), text = Color3.fromRGB(255, 235, 235) },
	Miss = { fill = Color3.fromRGB(60, 60, 70), text = Color3.fromRGB(200, 200, 210) },
}

local DiceDisplay = {}

local random = Random.new()
local screen = Players.LocalPlayer:WaitForChild("PlayerGui")

local function addLabel(parent: Instance, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = ""
	label.TextStrokeTransparency = 0.4
	label.Parent = parent
	return label
end

-- The die stays at the spot where it appeared, even if the enemy is gone.
local function createDie(position: Vector3, size: number): Die
	local anchor = Instance.new("Attachment")
	anchor.Name = "DiceAnchor"
	anchor.Parent = Workspace.Terrain
	anchor.WorldPosition = position

	local gui = Instance.new("BillboardGui")
	gui.Name = "Die"
	gui.Adornee = anchor
	gui.Size = UDim2.fromOffset(size * CANVAS, size * CANVAS)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false

	local content = Instance.new("Frame")
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromScale(1 / CANVAS, 1 / CANVAS)
	content.BackgroundTransparency = 1
	content.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = content

	local hexagon = Instance.new("Frame")
	hexagon.AnchorPoint = Vector2.new(0.5, 0.5)
	hexagon.Position = UDim2.fromScale(0.5, 0.5)
	hexagon.Size = UDim2.fromScale(1, 1)
	hexagon.BackgroundTransparency = 1
	hexagon.Parent = content
	-- Three rectangles turned 60 degrees apart make a hexagon, a d20's outline.
	local sides = {}
	for index = 0, 2 do
		local side = Instance.new("Frame")
		side.AnchorPoint = Vector2.new(0.5, 0.5)
		side.Position = UDim2.fromScale(0.5, 0.5)
		side.Size = UDim2.fromScale(0.5, 0.866)
		side.Rotation = index * 60
		side.BorderSizePixel = 0
		side.Parent = hexagon
		table.insert(sides, side)
	end

	local number = addLabel(content, UDim2.fromScale(0.62, 0.52), UDim2.fromScale(0.5, 0.5))
	number.ZIndex = 2
	local caption = addLabel(content, UDim2.fromScale(2.2, 0.38), UDim2.fromScale(0.5, 1.2))
	caption.ZIndex = 2
	caption.TextColor3 = Color3.new(1, 1, 1)

	gui.Parent = screen
	return { anchor = anchor, gui = gui, scale = scale, hexagon = hexagon, sides = sides, number = number, caption = caption }
end

local function paint(die: Die, look: Look)
	local style = STYLES[look]
	for _, side in die.sides do
		side.BackgroundColor3 = style.fill
	end
	die.number.TextColor3 = style.text
end

local function destroyDie(die: Die)
	die.gui:Destroy()
	die.anchor:Destroy()
end

local function fadeOut(die: Die)
	local info = TweenInfo.new(DICE.FadeTime)
	for _, side in die.sides do
		TweenService:Create(side, info, { BackgroundTransparency = 1 }):Play()
	end
	for _, label in { die.number, die.caption } do
		TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
	TweenService:Create(die.anchor, info, { Position = die.anchor.Position + Vector3.yAxis }):Play()
	task.delay(DICE.FadeTime, destroyDie, die)
end

-- A hexagon that grows and fades behind a natural 20.
local function burst(die: Die)
	local ring = die.hexagon:Clone()
	ring.ZIndex = 0
	ring.Parent = die.hexagon.Parent
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = UDim2.fromScale(2.2, 2.2), Rotation = 60 }):Play()
	for _, side in ring:GetChildren() do
		if side:IsA("Frame") then
			side.BackgroundTransparency = 0.35
			TweenService:Create(side, info, { BackgroundTransparency = 1 }):Play()
		end
	end
	task.delay(0.45, function()
		ring:Destroy()
	end)
end

local function reveal(die: Die, value: number?, look: Look, caption: string)
	paint(die, look)
	die.hexagon.Rotation = 0
	die.number.Text = if value then tostring(value) else "-"
	die.caption.Text = caption
	local finalScale = if look == "NaturalTwenty" then DICE.NaturalTwentyScale else 1
	die.scale.Scale = finalScale * 1.35
	local pop = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(die.scale, pop, { Scale = finalScale }):Play()
	if look == "NaturalTwenty" then
		burst(die)
	end
	task.delay(DICE.HoldTime, fadeOut, die)
end

-- A roll that appears already landed.
function DiceDisplay.show(position: Vector3, size: number, value: number, look: Look, caption: string)
	reveal(createDie(position, size), value, look, caption)
end

-- Just the words, for extra enemies hit by one roll and for dodges.
function DiceDisplay.showText(position: Vector3, size: number, text: string, look: Look)
	local die = createDie(position, size)
	for _, side in die.sides do
		side.Visible = false
	end
	die.caption.Position = UDim2.fromScale(0.5, 0.5)
	die.caption.Text = text
	die.caption.TextColor3 = if look == "NaturalTwenty" then STYLES.NaturalTwenty.fill else STYLES[look].text
	task.delay(DICE.HoldTime, fadeOut, die)
end

-- A die that follows `target` and spins until the server's roll arrives.
function DiceDisplay.spin(target: BasePart, height: number, size: number, timeout: number): SpinningDie
	local lift = Vector3.new(0, height, 0)
	local die = createDie(target.Position + lift, size)
	paint(die, "Full")
	local landed = false

	task.spawn(function()
		local stopAt = os.clock() + timeout
		while not landed do
			if os.clock() > stopAt then
				landed = true -- no result came, for example because the player fell mid-swing
				destroyDie(die)
				return
			end
			die.anchor.WorldPosition = target.Position + lift
			die.number.Text = tostring(random:NextInteger(1, CombatRules.DieSides))
			die.hexagon.Rotation += 35
			task.wait(DICE.SpinStep)
		end
	end)

	return {
		land = function(value: number?, look: Look, caption: string)
			if not landed then
				landed = true
				reveal(die, value, look, caption)
			end
		end,
	}
end

return DiceDisplay
