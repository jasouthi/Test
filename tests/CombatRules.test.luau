-- Checks the dice and hit rules outside Studio. Needs Lune
-- (https://github.com/lune-org/lune). From the project folder:
--   lune run tests/CombatRules.test.luau

local CombatRules = require("../src/shared/CombatRules")

local function expect(name: string, actual: any, wanted: any)
	if actual ~= wanted then
		error(`{name}: expected {wanted}, got {actual}`, 2)
	end
end

-- Might 3 against Guard 12: a 9 reaches it, an 8 does not.
local outcome, damage = CombatRules.resolve(9, 3, 12, 10)
expect("reaching Guard", outcome, "Full")
expect("full damage", damage, 10)
outcome, damage = CombatRules.resolve(8, 3, 12, 10)
expect("below Guard", outcome, "Half")
expect("half damage", damage, 5)
outcome, damage = CombatRules.resolve(20, 3, 12, 10)
expect("natural 20", outcome, "NaturalTwenty")
expect("double damage", damage, 20)
outcome, damage = CombatRules.resolve(20, 0, 99, 10)
expect("natural 20 beats any Guard", damage, 20)
outcome, damage = CombatRules.resolve(1, 0, 12, 9)
expect("odd halves round up", damage, 5)

-- Facing -Z with reach 8 and a 130 degree arc.
expect("in front", CombatRules.inArc(0, -5, 0, -1, 8, 130), true)
expect("too far", CombatRules.inArc(0, -9, 0, -1, 8, 130), false)
expect("behind", CombatRules.inArc(0, 5, 0, -1, 8, 130), false)
expect("60 degrees aside", CombatRules.inArc(math.sin(math.rad(60)) * 5, -math.cos(math.rad(60)) * 5, 0, -1, 8, 130), true)
expect("70 degrees aside", CombatRules.inArc(math.sin(math.rad(70)) * 5, -math.cos(math.rad(70)) * 5, 0, -1, 8, 130), false)

-- Always asking as early as allowed must not add up to extra attacks.
expect("too soon", CombatRules.useCooldown(10, 10.5, 1, 0.1), nil)
local now, readyAt, attacks = 0, 0, 0
while now < 100 do
	local nextReady = CombatRules.useCooldown(now, readyAt, 1, 0.1)
	if nextReady then
		attacks += 1
		readyAt = nextReady
	end
	now += 0.01
end
expect("about one attack per second", attacks <= 101, true)

print("CombatRules: all checks passed")
