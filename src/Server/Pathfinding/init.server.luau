local players = game:GetService("Players")
local dService = game:GetService("Debris")
local rStorage = game:GetService("ReplicatedStorage")

-- Path to modules;
local modulesFolder = rStorage:WaitForChild("Modules")
local dataModulesFolder = modulesFolder:WaitForChild("Data")
local enemyDataModulesFolder = dataModulesFolder:WaitForChild("Enemy")

-- Modules;
local simplePath = require(script:WaitForChild("SimplePath"))
local enemyStats = require(enemyDataModulesFolder:WaitForChild("EnemyStats"))
local navigation = require(script:WaitForChild("Navigation"))

-- Folders;
local enemiesFolder = workspace:WaitForChild("Enemies")

-- Tables;
local chasePriorityFilters = {
	[0] = 'closest',
	[1] = 'weaker',
	[2] = 'stronger'
}

-- Constants;
local pathfindingInterval = 0.25
local pathfindPartLifetime = 7
local visualizePaths = true

local distanceCooldownTime = 4
local fleeCooldownTime = 3

-- Helper functions;
local function CreatePathfindPart(at: Vector3)
	local pathfindPart = Instance.new("Part")
	
	pathfindPart.Anchored = true
	pathfindPart.CanCollide = false
	pathfindPart.CanQuery = false
	pathfindPart.Transparency = 1
	pathfindPart.Size = Vector3.new(2,2,2)
	pathfindPart.Parent = workspace.PathfindParts
	pathfindPart.Position = at
	
	dService:AddItem(pathfindPart, pathfindPartLifetime)
	
	return pathfindPart
end

local function CanEnemyBeUsed(enemy: Model): boolean
	local enemyData = enemyStats[enemy.Name]
	local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
	
	local enemyValues: Folder = enemy.Values
	local enemySignals: Folder = enemyValues.signals
	local combatValues: Folder = enemyValues.combatValues
	
	local chasing: BoolValue = enemySignals.chasing
	local wandering: BoolValue = enemySignals.wandering
	local fleeing: BoolValue = enemySignals.fleeing
	local stunned: BoolValue = combatValues.stunned
	
	if enemyHumanoid and enemyHumanoid.Health < 1 or enemyHumanoid:GetState() == Enum.HumanoidStateType.Dead then return false end
	if enemyData.hasIndependentLogic then return false end
	if not enemy:GetAttribute('ready') then return false end
	if stunned.Value then return false end
	
	return true
end

local function GetCharactersInDetector(detector: BasePart, allowEnemies: boolean): {Model}
	local characters = {}
	local partsInDetector = workspace:GetPartBoundsInBox(detector.CFrame, detector.Size)
	
	for _, limb in partsInDetector do
		local character = limb.Parent		
		if not character then continue end
		
		local humanoid = character:FindFirstChildOfClass('Humanoid')		
		if not humanoid or humanoid.Health < 1 then continue end
		
		local player = players:GetPlayerFromCharacter(character)
		if player then
			table.insert(characters, character)
		else
			if allowEnemies then
				table.insert(characters, character)
			end
		end
	end
	
	return characters
end

local function GetTarget(enemy: Model, charactersDetected: {Model}, filter: string): Model
	local target: Model = nil
	local previousHealth = 0
	
	local enemyRoot = enemy.PrimaryPart
	local recentAttacker: string? = enemy:GetAttribute('recentAttacker')
	
	for _, character in charactersDetected do
		local humanoid = character:FindFirstChildOfClass('Humanoid')
		
		if filter == 'closest' then
			if not target then
				if humanoid.Health > 1 then
					target = character
				end
			else
				local distanceToTarget = (target.HumanoidRootPart.Position - enemyRoot.Position).Magnitude
				local distanceToCharacter = (character.HumanoidRootPart.Position - enemyRoot.Position).Magnitude
				
				if (distanceToCharacter < distanceToTarget) and humanoid.Health > 1 then
					target = character
				end
			end
		elseif filter == 'weaker' then
			if target then
				if humanoid.Health < previousHealth and humanoid.Health > 1 then
					target = character
					previousHealth = math.floor(humanoid.Health)
				end
			else
				target = character
				previousHealth = math.floor(humanoid.Health)
			end
		elseif filter == 'stronger' then
			if target then
				if humanoid.Health > previousHealth and humanoid.Health > 1 then
					target = character
					previousHealth = math.floor(humanoid.Health)
				end
			else
				target = character
				previousHealth = math.floor(humanoid.Health)
			end
		elseif filter == 'recent' then
			if not recentAttacker then
				target = GetTarget(enemy, charactersDetected, 'closest')
				break
			else
				if character.Name == recentAttacker and humanoid.Health > 1 then
					target = character
					break
				end
			end
		end
	end
	
	return target
end

-- Main functions;
local function HandleWanderPathfinding(
	enemy: Model, wanderSpeed: number,
	wanderBehavior: number, wanderRange: number
)
	local enemyRoot = enemy.PrimaryPart
	local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
	
	local enemyValues: Folder = enemy.Values
	local enemySignals: Folder = enemyValues.signals
	local enemyPathfinding: Folder = enemyValues.pathfinding
	local wandering: BoolValue = enemySignals.wandering
	local wanderCooldown: BoolValue = enemyPathfinding.wanderCooldown
	
	if wandering.Value then return end
	if wanderCooldown.Value then return end
	
	enemyHumanoid.WalkSpeed = wanderSpeed	
	local initialWanderPosition: Vector3? = enemy:GetAttribute('initialWanderPosition')
	
	-- random, boundless wander
	if wanderBehavior == 0 then
		local wanderPosition = navigation.GetRandomPositionWithinRange(enemyRoot, wanderRange)
		local pathfindPart = CreatePathfindPart(wanderPosition)
		
		local path = simplePath.new(enemy)
		path.Visualize = workspace:GetAttribute('debugMode')
		
		path:Run(pathfindPart)
		wandering.Value = true
		
		while path._status == 'Active' do
			task.wait()
		end
		
		wandering.Value = false
		local randomCooldown = math.random(5, 15)
		task.wait(randomCooldown)

		wanderCooldown.Value = false
		
		-- wandering within a specific territoty
	elseif wanderBehavior == 1 then
		if not initialWanderPosition then
			enemy:SetAttribute('initialWanderPosition', enemyRoot.Position)
			initialWanderPosition = enemyRoot.Position
		end
		
		local wanderPosition = navigation.GetRandomWanderTerritoryPosition(initialWanderPosition, wanderRange)
		local pathfindPart = CreatePathfindPart(wanderPosition)
		
		local path = simplePath.new(enemy)
		path.Visualize = workspace:GetAttribute('debugMode')
		
		path:Run(pathfindPart)
		wandering.Value = true
		
		while path._status == 'Active' do
			task.wait()
		end
		
		wandering.Value = false
		local randomCooldown = math.random(5, 15)
		task.wait(randomCooldown)
		
		wanderCooldown.Value = false
		
	elseif wanderBehavior == 2 then
		
	end
end

local function HandleCombatPathfinding(
	enemy: Model, charactersDetected: {Model},
	behavior: number, priority: number,
	criticalHealth: number, speeds: {number},
	safeDistance: number?
)
	local enemyRoot = enemy.PrimaryPart
	local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
	
	local enemyValues: Folder = enemy.Values
	local enemySignals: Folder = enemyValues.signals
	local enemyCombatValues: Folder = enemyValues.combatValues
	local enemyPathfinding: Folder = enemyValues.pathfinding
	
	local attacking: BoolValue = enemyCombatValues:FindFirstChild('attacking')
	local shooting: BoolValue = enemyCombatValues:FindFirstChild('shooting')
	
	local distanceCooldown: BoolValue = enemyPathfinding.distanceCooldown
	local fleeCooldown: BoolValue = enemyPathfinding.fleeCooldown
	local chasing: BoolValue = enemySignals.chasing
	
	local chaseSpeed = speeds[1]
	local crippledSpeed = speeds[2]
	local assignedFilter = chasePriorityFilters[priority] or 'recent'
	
	local target = GetTarget(enemy, charactersDetected, assignedFilter)

	-- if the enemy is set to flee, or if the enemy is set to chase but is below critical health, then flee from the target
	if behavior == 2 or (behavior == 0 and enemyHumanoid.Health <= criticalHealth) then
		if distanceCooldown.Value or fleeCooldown.Value then return end
		if (attacking and attacking.Value) or (shooting and shooting.Value) then return end
		
		if enemyHumanoid.Health <= criticalHealth then
			enemyHumanoid.WalkSpeed = crippledSpeed
		else
			enemyHumanoid.WalkSpeed = chaseSpeed
		end
		
		distanceCooldown.Value = true
		fleeCooldown.Value = true
		
		task.delay(distanceCooldownTime, function()
			distanceCooldown.Value = false
		end)
		task.delay(fleeCooldownTime, function()
			fleeCooldown.Value = false
		end)
		
		local retreatPosition = navigation.GetBestRetreatPosition(enemy, target.PrimaryPart, safeDistance)
		local pathfindPart = CreatePathfindPart(retreatPosition)
		
		local path = simplePath.new(enemy)
		
		path.Visualize = workspace:GetAttribute('debugMode')
		path:Run(pathfindPart)
		
		chasing.Value = true		
		while path._status == 'Active' do
			task.wait()
		end
		
		chasing.Value = false

		-- chase player
	else
		local pathfindPosition = target.PrimaryPart.CFrame * CFrame.new(0, 0, 3) -- 3 studs infront
		local pathfindPart = CreatePathfindPart(pathfindPosition.Position)
		local path = simplePath.new(enemy)
		
		path.Visualize = workspace:GetAttribute('debugMode')
		path:Run(pathfindPart)
		enemyHumanoid.WalkSpeed = chaseSpeed
		
		chasing.Value = true
		while path._status == 'Active' do
			task.wait()
		end
		
		chasing.Value = false
	end
end

local function InitiatePathfinding()
	local enemiesAlive = enemiesFolder:GetChildren()
	
	if #enemiesAlive < 1 then return end
	if not script:GetAttribute('enabled') then return end
	
	for _, enemy: Model in enemiesAlive do
		local enemyData = enemyStats[enemy.Name]
		local enemyRoot = enemy.PrimaryPart
		local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
		
		if not CanEnemyBeUsed(enemy) then continue end
		
		local detectors: Folder = enemy.Detectors
		local playerDetector: BasePart = detectors.Player		
		local charactersInDetector = GetCharactersInDetector(playerDetector, false)
		
		local behavior: number = enemyData.behavior
		local chasePriority: number = enemyData.chasePriority
		local criticalHealth: number = enemyData.criticalHealth		
		local canWander: boolean = enemyData.canWander
		
		local chaseSpeed: number = enemyData.chaseSpeed
		local wanderSpeed: number = enemyData.wanderSpeed
		local crippledSpeed: number = enemyData.crippledSpeed
		local safeDistance: number = enemyData.safeDistance or 5
		
		if charactersInDetector and #charactersInDetector > 0 then
			task.spawn(
				HandleCombatPathfinding, -- function
				enemy, charactersInDetector,
				behavior, chasePriority,
				criticalHealth, {chaseSpeed, crippledSpeed},
				safeDistance
				)
		else
			if not canWander then continue end
			
			local wanderBehavior: number = enemyData.wanderBehavior
			local wanderRange: number = enemyData.wanderRange
			
			task.spawn(
				HandleWanderPathfinding, -- function
				enemy, wanderSpeed,
				wanderBehavior, wanderRange
			)
		end
	end
end

-- Runtime;
while task.wait(pathfindingInterval) do
	InitiatePathfinding()
end