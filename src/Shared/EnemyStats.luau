--[[ Atlas of behaviors;
 0: Passive-Aggressive (will run from the player on low health)
 1: Aggressive (will attack regardless of health)
 2: Defensive (will avoid offense)
]]

--[[ Atlas of death events;
 0: None
 1: Explosion
 2: Buff enemies in a specified radius
 3: Leave a damaging pool behind
]]

--[[ Atlas of chase priorities:
0: Targets closest
1: Targets weakest
2: Targets strongest
3: Targets most recent attacker or closest if there is no recent attacker in detection box or at all
]]

--[[ Atlas of wander behaviors;
0: Normal (regularly walks from point A to point B, boundless)
1: Territorial (walks from point A to point B inside a territory that it will not abandon)
2: Curious (wanders to loot, dead bodies and nearby sounds)
]]


local enemyStats = {
	-- melee
	Shambler = {
		-- speeds
		chaseSpeed = 14,
		wanderSpeed = 8,
		crippledSpeed = 8,
		
		-- health
		health = 80,
		siphon = 15,
		criticalHealth = 20,
		
		-- attributes
		mass = 50,
		visibility = 96,
		
		-- damage
		damageValues = {
			['combo'] = 14,
			['heavy'] = 28
		},
		
		-- attack
		ranged = false,
		attackRange = 4,
		attackRadius = 7,
		
		-- attack types
		comboMarkers = {
			"direct",
			"radius"
		},
		
		heavyMarkers = {
			"direct"
		},
		
		attackCooldown = 1,
		
		-- special abilities
		specialAttack = {
			has = false,
		},
		hasIndependentLogic = false,
		
		-- death events and behaviors
		deathEvent = 0,
		behavior = 1,
		chasePriority = 0,
		
		-- wandering behavior
		canWander = true,
		wanderBehavior = 0,
		wanderRange = 50, -- in studs
		
		-- kill rewards
		xpForKill = 50,
		bondsForKill = 30,
		
		-- combat booleans
		canBeParried = true,
		canBeShoved = true,
		canBeStunned = true,
		canDodge = false,
		canShove = true,
		
		-- combat values
		combatValues = {
			attackCooldown = false,
			attacking = false,
			stunned = false,
			damageResistance = 1,
			damageTweak = 1,
		},
		
		-- ability values
		abilityValues = {
			specialAbilityCharge = 0
		},
		
		-- effect values
		effectValues = {
			fractureChance = 1.15,
			crippleChance = 1.2,
			bleedChance = 1.2,
			arteryBleedChance = 1.2,
			blindChance = 1.05,
			stunChance = 0,
			staggerChance = 0,
		},	
		
		-- spawn cost and difficulty threshold
		spawnCost = 8,
		difficultyThreshold = 0
	},
	
	-------------------------------------------------
	
	Widow = {
		-- speeds
		chaseSpeed = 16,
		wanderSpeed = 10,
		crippledSpeed = 8,

		-- health
		health = 60,
		siphon = 10,
		criticalHealth = 20,
		
		-- attributes
		mass = 30,
		visibility = 102,

		-- damage
		damageValues = {
			['combo'] = 11,
			['heavy'] = 22,
		},
		
		-- attack
		ranged = false,
		attackRange = 4,
		attackRadius = 7,

		-- attack types
		comboMarkers = {
			"direct",
			"radius"
		},

		heavyMarkers = {
			"direct"
		},

		attackCooldown = 0.8,

		-- special abilities
		specialAttack = {
			has = true,
			useCriteria = 100,
		},
		hasIndependentLogic = false,

		-- death events and behaviors
		deathEvent = 3,
		behavior = 0,
		chasePriority = 0,

		-- wandering behavior
		canWander = true,
		wanderBehavior = 0,
		wanderRange = 80, -- in studs

		-- kill rewards
		xpForKill = 40,
		bondsForKill = 30,

		-- combat booleans
		canBeParried = true,
		canBeShoved = true,
		canBeStunned = true,
		canDodge = false,
		canShove = false,
		
		-- combat values
		combatValues = {
			attackCooldown = false,
			attacking = false,
			stunned = false,
			damageResistance = 1,
			damageTweak = 1,
		},

		-- ability values
		abilityValues = {
			specialAbilityCharge = 0
		},

		-- effect values
		effectValues = {
			fractureChance = 1.1,
			crippleChance = 1.2,
			bleedChance = 1.3,
			arteryBleedChance = 1.2,
			blindChance = 0,
			stunChance = 0,
			staggerChance = 0,
		},	

		-- spawn cost and difficulty threshold
		spawnCost = 7,
		difficultyThreshold = 1
	},
	
	----------------------------------------------------------
	----------------------------------------------------------
	----------------------------------------------------------
	
	-- ranged
	Spitter = {
		-- speeds
		chaseSpeed = 13,
		wanderSpeed = 8,
		crippledSpeed = 6,

		-- health
		health = 50,
		siphon = 0,
		criticalHealth = 25,

		-- attributes
		mass = 20,
		visibility = 78,
		safeDistance = 30,

		-- damage
		ranged = true,
		firerate = 20,
		
		-- special attack
		specialAttack = {
			has = false
		},
		
		-- ranged attributes
		rangedAttributes = {
			shotType = 'projectile',
			range = 64,
			
			projectileAttributes = {
				dealsDamage = false,
				explosive = false,
				homing = false,
				count = 1,
				speed = 50,
				lifetime = 3,
				spread = {
					x = Vector3.zero,
					y = Vector3.zero
				},
				
				onImpact = 'Pool',
				poolType = 'acid',
				poolCount = 2,
				poolSize = 9,
				assigned = 'ZetaSpit_Purple'
			},
			
			hasMeleeAttack = false
		},

		-- death events and behaviors
		deathEvent = 0,
		behavior = 2,
		chasePriority = 2,
		pathfindCooldown = 4,

		-- wandering behavior
		canWander = false,
		wanderBehavior = 0,
		wanderRange = 80, -- in studs

		-- kill rewards
		xpForKill = 50,
		bondsForKill = 25,

		-- combat booleans
		canBeParried = false,
		canBeShoved = true,
		canBeStunned = true,
		canDodge = false,
		canShove = false,

		-- combat values
		combatValues = {
			attackCooldown = false,
			attacking = false,
			shooting = false,
			stunned = false,
			damageResistance = 1,
			damageTweak = 1,
		},

		-- ability values
		abilityValues = {
			specialAbilityCharge = 0
		},

		-- effect values
		effectValues = {
			fractureChance = 0,
			crippleChance = 0,
			bleedChance = 0,
			arteryBleedChance = 0,
			blindChance = 0,
			stunChance = 0,
			staggerChance = 0,
		},	

		-- spawn cost and difficulty threshold
		spawnCost = 9,
		difficultyThreshold = 2
	},
	
	----------------------------------------------
	Lerper = {
		-- speeds
		chaseSpeed = 15,
		wanderSpeed = 8,
		crippledSpeed = 6,

		-- health
		health = 100,
		siphon = 0,
		criticalHealth = 25,

		-- attributes
		mass = 60,
		visibility = 90,
		safeDistance = 18,

		-- damage
		ranged = true,
		firerate = 20,

		-- special attack
		specialAttack = {
			has = false
		},

		-- ranged attributes
		rangedAttributes = {
			shotType = 'hitscan',
			range = 78,

			hitscanAttributes = {
				damage = 23,
				explosive = false,
				penetrate = false,
				
				spread = {
					x = Vector3.new(9, 0, 3),
					y = Vector3.zero
				}
			},

			hasMeleeAttack = false
		},

		-- death events and behaviors
		deathEvent = 0,
		behavior = 2,
		chasePriority = 1,
		pathfindCooldown = 3,

		-- wandering behavior
		canWander = true,
		wanderBehavior = 0,
		wanderRange = 80, -- in studs

		-- kill rewards
		xpForKill = 75,
		bondsForKill = 40,

		-- combat booleans
		canBeParried = false,
		canBeShoved = true,
		canBeStunned = true,
		canDodge = false,
		canShove = false,

		-- combat values
		combatValues = {
			attackCooldown = false,
			attacking = false,
			shooting = false,
			stunned = false,
			damageResistance = 1,
			damageTweak = 1,
		},

		-- ability values
		abilityValues = {
			specialAbilityCharge = 0
		},

		-- effect values
		effectValues = {
			fractureChance = 1.2,
			crippleChance = 1.1,
			bleedChance = 1.15,
			arteryBleedChance = 0,
			blindChance = 1.05,
			stunChance = 0,
			staggerChance = 0,
		},	

		-- spawn cost and difficulty threshold
		spawnCost = 10,
		difficultyThreshold = 3
	}
}

return enemyStats
