-- Pure data for enemy kinds. Add new enemies here + a spawn effect that uses them.
return {
	swordsman = {
		id = "swordsman",
		name = "Swordsman",
		health = 60,
		speed = 14,
		damage = 12,
		range = 5, -- melee range
		cooldown = 1.2,
		score = 100,
		color = Color3.fromRGB(180, 60, 60),
	},
	archer = {
		id = "archer",
		name = "Archer",
		health = 40,
		speed = 12,
		damage = 8,
		range = 32, -- keeps distance-ish, fires projectiles
		cooldown = 2.0,
		projectileSpeed = 70,
		score = 120,
		color = Color3.fromRGB(80, 160, 80),
	},
	bomber = {
		id = "bomber",
		name = "Bomber",
		health = 50,
		speed = 16,
		damage = 25,
		range = 4,
		cooldown = 2.5,
		explosionRadius = 10,
		score = 150,
		color = Color3.fromRGB(70, 70, 180),
	},
}
