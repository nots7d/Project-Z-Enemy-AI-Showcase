local map = {
	-- combat values
	attackCooldown = "combatValues",
	attacking = "combatValues",
	shooting = "combatValues",
	stunned = "combatValues",
	damageResistance = "combatValues",
	damageTweak = "combatValues",
	
	-- ability values
	specialAbilityCharge = "abilityValues",
	
	-- effect values
	fractureChance = "effectValues",
	crippleChance = "effectValues",
	bleedChance = "effectValues",
	arteryBleedChance = "effectValues",
	stunChance = "effectValues",
	staggerChance = "effectValues",
	blindChance = "effectValues",
	
	-- signals
	wandering = "signals",
	chasing = "signals",
	fleeing = "signals",
	startled = "signals",
	idling = "signals",
	reached = "signals",
	
	-- pathfinding
	chaseCooldown = "pathfinding",
	distanceCooldown = "pathfinding",
	fleeCooldown = "pathfinding",
	wanderCooldown = "pathfinding",
}

return map
