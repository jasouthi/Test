--!strict
-- The two attack buttons (tap on phones, or click), their cooldowns, and the
-- message at the top of the screen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

type Button = {
	frame: TextButton,
	shade: Frame,
	timer: TextLabel,
	startedAt: number,
	readyAt: number,
}

local Hud = {}

local gui = Instance.new("ScreenGui")
gui.Name = "CombatHud"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local message = Instance.new("TextLabel")
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0, 24)
message.Size = UDim2.fromOffset(440, 36)
message.BackgroundTransparency = 1
message.Font = Enum.Font.GothamBold
message.TextColor3 = Color3.fromRGB(255, 220, 150)
message.TextStrokeTransparency = 0.5
message.TextSize = 24
message.Text = ""
message.Parent = gui

local function createButton(name: string, text: string, size: number): Button
	local frame = Instance.new("TextButton")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = Color3.fromRGB(38, 48, 78)
	frame.BackgroundTransparency = 0.2
	frame.AutoButtonColor = false
	frame.ClipsDescendants = true
	frame.Font = Enum.Font.GothamBold
	frame.TextColor3 = Color3.new(1, 1, 1)
	frame.TextSize = 14
	frame.TextWrapped = true
	frame.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = frame
	local shade = Instance.new("Frame")
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.Size = UDim2.fromScale(1, 0)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.Parent = frame
	local timer = Instance.new("TextLabel")
	timer.Size = UDim2.fromScale(1, 1)
	timer.BackgroundTransparency = 1
	timer.Font = Enum.Font.GothamBlack
	timer.TextColor3 = Color3.new(1, 1, 1)
	timer.TextStrokeTransparency = 0.3
	timer.TextSize = 26
	timer.Text = ""
	timer.ZIndex = 2
	timer.Parent = frame
	frame.Parent = gui
	return { frame = frame, shade = shade, timer = timer, startedAt = 0, readyAt = 0 }
end

local attack = createButton("Attack", "", 84)
local slam = createButton("ShieldSlam", "", 72)

-- Phones: beside Roblox's jump button. Computers: bottom middle, with the keys named.
local function layout()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if touch then
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(800, 400)
		-- Roblox uses a smaller jump button on small screens.
		local jumpLeft = if math.min(viewport.X, viewport.Y) <= 500 then 105 else 185
		attack.frame.Position = UDim2.new(1, -jumpLeft - 50, 1, -60)
		slam.frame.Position = UDim2.new(1, -jumpLeft - 20, 1, -150)
		attack.frame.Text = "Attack"
		slam.frame.Text = "Shield Slam"
	else
		attack.frame.Position = UDim2.new(0.5, -46, 1, -60)
		slam.frame.Position = UDim2.new(0.5, 42, 1, -60)
		attack.frame.Text = "Attack\n[Click]"
		slam.frame.Text = "Shield Slam\n[Q]"
	end
end
layout()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	layout()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, button in { attack, slam } do
		local left = button.readyAt - now
		local total = button.readyAt - button.startedAt
		button.shade.Size = UDim2.fromScale(1, if left > 0 and total > 0 then left / total else 0)
		button.timer.Text = if button == slam and left > 0 then tostring(math.ceil(left)) else ""
	end
end)

function Hud.setCooldown(action: "Basic" | "ShieldSlam", startedAt: number, readyAt: number)
	local button = if action == "Basic" then attack else slam
	button.startedAt = startedAt
	button.readyAt = readyAt
end

-- Calls back when a button is pressed and when that same finger or click lets go.
function Hud.onButton(action: "Basic" | "ShieldSlam", pressed: () -> (), released: () -> ())
	local button = if action == "Basic" then attack else slam
	local held: InputObject? = nil
	button.frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			held = input
			pressed()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local sameMouse = held
			and held.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if held and (input == held or sameMouse) then
			held = nil
			released()
		end
	end)
end

local messageId = 0

function Hud.say(text: string, duration: number)
	messageId += 1
	local id = messageId
	message.Text = text
	task.delay(duration, function()
		if id == messageId then
			message.Text = ""
		end
	end)
end

return Hud
