--!strict
-- Every number worth tuning lives here. Change one, save, and press Play again.
-- Times are in seconds, distances in studs (a character is about 5 studs tall).

local CombatConfig = {
	Bulwark = {
		MaxHealth = 120,
		WalkSpeed = 16,
		Guard = 15, -- Gloamlings must reach this to deal full damage
		Attribute = 3, -- the Bulwark's Might, added to every roll

		Basic = {
			Damage = 10,
			Cooldown = 1.15, -- a bit slower than one per second
			HitDelay = 0.18, -- from starting the swing to the blade landing
			Reach = 8,
			ArcDegrees = 130,
		},

		ShieldSlam = {
			Damage = 16,
			Cooldown = 8,
			HitDelay = 0.5, -- the big die spins for this long, then the slam lands
			Reach = 11,
			ArcDegrees = 150,
			KnockbackSpeed = 48,
			KnockbackTime = 0.25,
			StunTime = 0.7, -- counted from the hit, so it includes the knockback
			TauntTime = 5, -- enemies hit by the slam chase this player for this long
		},
	},

	Gloamling = {
		MaxHealth = 40,
		WalkSpeed = 11,
		Guard = 12,
		Attribute = 2,
		Damage = 9,
		AttackRange = 5, -- how close it gets before attacking
		StrikeReach = 7, -- step further away than this during the wind-up to dodge
		WindUp = 0.6,
		AttackCooldown = 2,
		NoticeRange = 38,
	},

	Room = {
		EnemyCount = 3,
		NextWaveDelay = 5,
		RespawnTime = 3,
	},

	-- Turning towards a nearby enemy when you attack. Helps most on phones.
	AimAssistRange = 13,

	Dice = {
		OwnSize = 76, -- pixels
		FriendSize = 40,
		EnemySize = 40,
		NaturalTwentyScale = 1.6,
		HoldTime = 0.55,
		FadeTime = 0.35,
		SpinStep = 0.05, -- how often a spinning die changes number
	},

	-- Sounds that should ship with Roblox. Swap in any asset id ("rbxassetid://...").
	Sounds = {
		Swing = "rbxasset://sounds/swordslash.mp3",
		Slam = "rbxasset://sounds/swordlunge.mp3",
		Hit = "rbxasset://sounds/hit.mp3",
		NaturalTwenty = "rbxasset://sounds/electronicpingshort.mp3",
		Hurt = "rbxasset://sounds/collide.mp3",
	},
}

return CombatConfig
