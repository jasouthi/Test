--!strict
-- The messages the server sends to every player's screen about the fight.

local CombatRules = require(script.Parent.CombatRules)

export type Action = "Basic" | "ShieldSlam"

export type Hit = {
	enemy: Model?, -- nil on a screen that no longer has (or never had) that enemy
	position: Vector3,
	outcome: CombatRules.Outcome,
	damage: number,
}

-- A player started an attack. The result follows in a Roll.
export type Swing = { kind: "Swing", player: Player, action: Action }
-- The attack landed. `die` is nil when nothing was in reach, so nothing was rolled.
export type Roll = { kind: "Roll", player: Player, action: Action, die: number?, hits: { Hit } }
export type EnemyWindUp = { kind: "EnemyWindUp", enemy: Model?, duration: number }
-- `die` is nil when the victim got out of reach in time.
export type EnemyRoll = {
	kind: "EnemyRoll",
	enemy: Model?,
	victim: Player,
	position: Vector3,
	die: number?,
	outcome: CombatRules.Outcome?,
	damage: number,
}
export type RoomCleared = { kind: "RoomCleared", nextWaveIn: number }

export type Fx = Swing | Roll | EnemyWindUp | EnemyRoll | RoomCleared

return {}
