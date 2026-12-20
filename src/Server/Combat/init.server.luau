local rStorage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")

-- Folders;
local enemiesFolder = workspace:WaitForChild("Enemies")

-- Path to modules;
local modulesFolder = rStorage:WaitForChild("Modules")
local dataModulesFolder = modulesFolder:WaitForChild("Data")
local enemyDataModulesFolder = dataModulesFolder:WaitForChild("Enemy")
local combatTypes = script:WaitForChild("Types")
local utilModules = script:WaitForChild("Util")

-- Modules;
local enemyStats = require(enemyDataModulesFolder:WaitForChild("EnemyStats"))
local attackWeights = require(utilModules:WaitForChild("AttackWeights"))
local utility = require(utilModules:WaitForChild("Utility"))
local meleeCombat = require(combatTypes:WaitForChild("Melee"))
local rangedCombat = require(combatTypes:WaitForChild("Ranged"))

-- Tables;
local attackPriorityFilters = {
	[0] = 'closest',
	[1] = 'weaker',
	[2] = 'stronger'
}

-- Constants;
local combatCheckInterval = 0.1

-- Helper functions;
local function LoadWeightedAnimations(folder: Folder, animator: Animator): {[AnimationTrack]: number}	
	local weightedTracks = {}
	
	for _, animation: Animation in folder:GetChildren() do
		local track = animator:LoadAnimation(animation)
		local weight = attackWeights[animation.Name] or 1
		
		weightedTracks[track] = weight
	end
	
	return weightedTracks
end

local function GetCharactersInDetector(detector: BasePart, allowEnemies: boolean): {Model}
	local limbsInDetector = workspace:GetPartBoundsInBox(detector.CFrame, detector.Size)
	
	local characters = {}
	for _, limb in limbsInDetector do
		local character = limb.Parent
		if not character then continue end
		
		local humanoid = character:FindFirstChildOfClass('Humanoid')
		if not humanoid or humanoid.Health < 1 then continue end
		if table.find(characters, character) then continue end
		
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
local function InitiateCombat()
	local enemiesAlive = enemiesFolder:GetChildren()	
	if #enemiesAlive == 0 then return end
	if not script:GetAttribute('enabled') then return end
	
	for _, enemy: Model in enemiesAlive do
		if not enemy:GetAttribute('ready') then continue end
		if not utility.CanEnemyBeUsed(enemy) then continue end
		
		local enemyData = enemyStats[enemy.Name]
		local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
		local enemyAnimator = enemyHumanoid:FindFirstChildOfClass('Animator')
		
		if not enemyHumanoid
			or enemyHumanoid.Health < 1
		then continue	end
		
		local enemyAnimations = enemy:FindFirstChild("Animations")
		local attackAnimations = enemyAnimations:FindFirstChild("Attacks")
		local attackTracks = LoadWeightedAnimations(attackAnimations, enemyAnimator)
		local amountOfTracks = 0
		
		for i, v in attackTracks do
			amountOfTracks += 1
		end
		
		if not attackTracks or amountOfTracks == 0 then
			warn(`{enemy.Name} has no attack animations: `)
			warn(attackTracks)
			continue
		end
		
		local attackPriority = attackPriorityFilters[enemyData.chasePriority] or 'recent'
		local isRanged: boolean = enemyData.ranged

		local enemyDetectors = enemy:FindFirstChild('Detectors')
		local combatDetector: BasePart = enemyDetectors:FindFirstChild('Combat')
		local charactersInDetector = GetCharactersInDetector(combatDetector, false)
		
		if not charactersInDetector or #charactersInDetector == 0 then
			--warn(`{enemy.Name} didn't find any characters in its combat detector`)
			continue
		end
		
		local target = GetTarget(enemy, charactersInDetector, attackPriority)
		local chosenTrack = utility.RNG(attackTracks)	
		task.spawn(function()
			if isRanged then
				rangedCombat.HandleRangedCombat(enemy, enemyData, target, chosenTrack)
			else
				meleeCombat.HandleMeleeCombat(enemy, enemyData, target, chosenTrack)
			end
		end)
	end
end

-- Runtime;
while task.wait(combatCheckInterval) do
	InitiateCombat()
end