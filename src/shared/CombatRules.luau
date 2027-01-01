--!strict
-- The dice and hit rules, with no Roblox objects involved, so they can be tested
-- outside Studio (see tests/CombatRules.test.luau).

export type Outcome = "Half" | "Full" | "NaturalTwenty"

local CombatRules = {}

CombatRules.DieSides = 20

-- die + attribute reaching guard deals full damage, lower deals half, and a
-- natural 20 always deals double.
function CombatRules.resolve(die: number, attribute: number, guard: number, damage: number): (Outcome, number)
	if die == CombatRules.DieSides then
		return "NaturalTwenty", damage * 2
	elseif die + attribute >= guard then
		return "Full", damage
	end
	return "Half", math.max(1, math.ceil(damage / 2))
end

-- Is a point (dx, dz away) within reach and inside the arc around the facing
-- direction (fx, fz, length 1)?
function CombatRules.inArc(dx: number, dz: number, fx: number, fz: number, reach: number, arcDegrees: number): boolean
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > reach then
		return false
	elseif distance < 1 then
		return true -- standing on top of it, where direction means nothing
	end
	return (dx * fx + dz * fz) / distance >= math.cos(math.rad(arcDegrees / 2))
end

-- Cooldown check that forgives uneven network timing. A request may arrive up to
-- `grace` early, but the next one is still counted from when this one was due, so
-- sending early never adds up to attacking faster. Returns the next ready time,
-- or nil if it is too soon.
function CombatRules.useCooldown(now: number, readyAt: number, cooldown: number, grace: number): number?
	if now < readyAt - grace then
		return nil
	end
	return math.max(now, readyAt) + cooldown
end

return CombatRules
