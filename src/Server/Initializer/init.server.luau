local rStorage = game:GetService("ReplicatedStorage")

-- Enemy storage;
local gameAssets = rStorage:WaitForChild("GameAssets")
local enemyStorage = gameAssets:WaitForChild("Enemies")

-- Enemies alive;
local enemiesAliveFolder = workspace:WaitForChild("Enemies")

-- Path to modules;
local modulesFolder = rStorage:WaitForChild("Modules")
local dataModulesFolder = modulesFolder:WaitForChild("Data")
local enemyDataModulesFolder = dataModulesFolder:WaitForChild("Enemy")

-- Modules;
local enemyStats = require(enemyDataModulesFolder:WaitForChild("EnemyStats"))
local valueMap = require(script:WaitForChild("ValueMap"))

-- Tables;
local folderNames = {
	"combatValues",
	"abilityValues",
	"effectValues",
	"signals",
	"pathfinding"
}

-- Helper functions;
local function PopulateFoldersWithValues(folders: {Folder}, values: {string: number})
	for name, value in values do
		local folderAssigned: Folder = valueMap[name]

		if not folderAssigned then
			warn("Folder was not assigned for " .. name)
			continue
		end

		local targetFolder
		for _, folder in folders do
			if folder.Name == folderAssigned then
				targetFolder = folder
				break
			end
		end

		local valueInstance
		if typeof(value) == "string" then
			valueInstance = Instance.new("StringValue")
		elseif typeof(value) == "number" then
			valueInstance = Instance.new("NumberValue")
		elseif typeof(value) == "boolean" then
			valueInstance = Instance.new("BoolValue")
		else
			warn(`Data type for {name} is unsupported!`)
			warn(`{name}'s data typa is: {tostring(typeof(value))}`)
		end

		valueInstance.Parent = targetFolder
		valueInstance.Name = name
		valueInstance.Value = value
	end
end

local function AddGameplayValues(enemy: Model, enemyData: {[string]: any})
	local combatValues: {[string]: number} = enemyData.combatValues
	local abilityValues: {[string]: number} = enemyData.abilityValues
	local effectValues: {[string]: number} = enemyData.effectValues
	local signalValues = {
		wandering = false,
		chasing = false,
		fleeing = false,
		startled = false,
		idling = false,
	}
	local pathfindingValues = {
		chaseCooldown = false,
		distanceCooldown = false,
		fleeCooldown = false,
		wanderCooldown = false,
	}

	local gameplayValues = Instance.new("Folder")	
	gameplayValues.Name = "Values"
	gameplayValues.Parent = enemy

	local folders = {}

	for _, name in folderNames do
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = gameplayValues
		table.insert(folders, folder)
	end

	PopulateFoldersWithValues(folders, combatValues)
	PopulateFoldersWithValues(folders, abilityValues)
	PopulateFoldersWithValues(folders, effectValues)
	PopulateFoldersWithValues(folders, signalValues)
	PopulateFoldersWithValues(folders, pathfindingValues)
	
	print(`Gameplay values for {enemy.Name} initalized`)
end

-- Main functions;
local function Runtime()
	for _, enemy: Model in enemyStorage:GetDescendants() do
		if not enemy:IsA('Model') then continue end

		local enemyData = enemyStats[enemy.Name]
		if not enemyData then
			warn(`{enemy.Name} does not have any data set`)
			continue
		end

		local humanoid = enemy:FindFirstChildOfClass('Humanoid') 
		local sounds = enemy:FindFirstChild('Sounds')
		local detectors = enemy:FindFirstChild('Detectors')

		-- make enemy details invisible, and set up the humanoid properties
		humanoid.DisplayName = ''
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		
		humanoid.JumpPower = 22
		humanoid.UseJumpPower = true

		humanoid.MaxHealth = enemyData.health
		humanoid.Health = humanoid.MaxHealth
		humanoid.WalkSpeed = enemyData.wanderSpeed or enemyData.chaseSpeed

		print(`Humanoid for {enemy.Name} initialized`)
		for _, sound: Sound in sounds:GetDescendants() do
			if sound:IsA('Folder') then continue end

			sound.RollOffMaxDistance = enemyData.visibility or 100
		end
		print(`Sounds for {enemy.Name} initialized`)
		for _, detector: BasePart in detectors:GetChildren() do
			if not detector:IsA('BasePart') then continue end			
			detector.Transparency = 1
		end
		
		local rangedAttributes = enemyData.rangedAttributes
		if rangedAttributes then
			local sizeOnAxis = rangedAttributes.range
			detectors.Combat.Size = Vector3.new(sizeOnAxis, sizeOnAxis, sizeOnAxis)
		else
			local sizeOnAxis = (enemyData.visibility * 0.75)
			detectors.Player.Size = Vector3.new(sizeOnAxis, sizeOnAxis, sizeOnAxis)
		end
		
		AddGameplayValues(enemy, enemyData)
	end
end

local function OnEnemySpawned(enemy: Model)
	enemy.PrimaryPart.Anchored = false
	
	if workspace:GetAttribute('debugMode') then
		for _, detector: BasePart in enemy.Detectors:GetChildren() do
			detector.Transparency = 0.75
			detector.CastShadow = false
		end
	end
end

-- Runtime;
Runtime()
enemiesAliveFolder.ChildAdded:Connect(OnEnemySpawned)