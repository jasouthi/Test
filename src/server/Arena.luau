--!strict
-- Builds the combat room from plain parts when the server starts.

local Workspace = game:GetService("Workspace")

local SIZE = 80
local WALL_HEIGHT = 16

local Arena = {}

Arena.FloorY = 1
Arena.EnemySpawns = {
	Vector3.new(0, Arena.FloorY, -20),
	Vector3.new(-14, Arena.FloorY, -14),
	Vector3.new(14, Arena.FloorY, -14),
	Vector3.new(-22, Arena.FloorY, -26),
	Vector3.new(22, Arena.FloorY, -26),
}

local function addPart(parent: Instance, name: string, size: Vector3, position: Vector3, material: Enum.Material, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Material = material
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function addLantern(parent: Instance, x: number, z: number)
	local iron = Color3.fromRGB(45, 42, 48)
	addPart(parent, "LanternPost", Vector3.new(1, 9, 1), Vector3.new(x, Arena.FloorY + 4.5, z), Enum.Material.Metal, iron)
	local glass = addPart(
		parent,
		"LanternGlass",
		Vector3.new(2, 2, 2),
		Vector3.new(x, Arena.FloorY + 10, z),
		Enum.Material.Neon,
		Color3.fromRGB(255, 190, 90)
	)
	local light = Instance.new("PointLight")
	light.Color = glass.Color
	light.Range = 45
	light.Brightness = 2
	light.Parent = glass
end

function Arena.build()
	local room = Instance.new("Folder")
	room.Name = "CombatRoom"

	local stone = Color3.fromRGB(92, 90, 104)
	local half = SIZE / 2
	local wallY = Arena.FloorY + WALL_HEIGHT / 2

	addPart(room, "Floor", Vector3.new(SIZE, 1, SIZE), Vector3.new(0, Arena.FloorY - 0.5, 0), Enum.Material.Cobblestone, stone)
	for _, side in { -1, 1 } do
		addPart(room, "Wall", Vector3.new(SIZE + 4, WALL_HEIGHT, 2), Vector3.new(0, wallY, side * (half + 1)), Enum.Material.Slate, stone)
		addPart(room, "Wall", Vector3.new(2, WALL_HEIGHT, SIZE), Vector3.new(side * (half + 1), wallY, 0), Enum.Material.Slate, stone)
		for _, other in { -1, 1 } do
			addLantern(room, side * (half - 4), other * (half - 4))
		end
	end

	room.Parent = Workspace
end

return Arena
