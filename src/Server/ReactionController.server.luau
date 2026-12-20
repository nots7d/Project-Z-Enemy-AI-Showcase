local sStorage = game:GetService("ServerStorage")
local rStorage = game:GetService("ReplicatedStorage")
local sScriptService = game:GetService("ServerScriptService")
local tService = game:GetService("TweenService")

-- Path to events;
local bindableEvents = sStorage:WaitForChild("BindableEvents")
local enemyEvents = bindableEvents:WaitForChild("Enemy")

local eventsFolder = rStorage:WaitForChild("Events")
local toClient = eventsFolder:WaitForChild("ToClient")
local visualEvents = toClient:WaitForChild("Visual")

-- Events;
local stunEnemy = enemyEvents:WaitForChild("Stun")
local knockbackEnemy = enemyEvents:WaitForChild("Knockback")
local damageNotif = visualEvents:WaitForChild("DamageNumber")

-- Path to modules;
local enemyScripts = script.Parent
local replicatedModulesFolder = rStorage:WaitForChild("Modules")
local replicatedDataModules = replicatedModulesFolder:WaitForChild("Data")
local replicatedWeaponModules = replicatedDataModules:WaitForChild("Weapon")
local replicatedEnemyModules = replicatedDataModules:WaitForChild("Enemy")
local weaponScripts = sScriptService:WaitForChild("Weapons")
local weaponModules = weaponScripts:WaitForChild("Modules")

-- Modules;
local enemyStats = require(replicatedEnemyModules:WaitForChild("EnemyStats"))
local weaponStats = require(replicatedWeaponModules:WaitForChild("WeaponStats"))
local damager = require(weaponModules:WaitForChild("Damager"))

-- Path to placeholders;
local gameAssets = rStorage:WaitForChild("GameAssets")
local animations = gameAssets:WaitForChild("Animations")
local enemyAnimationsPlaceholder = animations:WaitForChild("Enemies")
local stunAnimationsPlaceholder = enemyAnimationsPlaceholder:WaitForChild("Stuns")

-- Tables;
local stunnedEnemies = {}
local lastStunTimes = {}

-- Helper functions;
local function GetPlaceholderAnimations(): {Animation}
	local stuns = {}
	for _, animation: Animation in stunAnimationsPlaceholder:GetChildren() do
		table.insert(stuns, animation)
	end
	
	return stuns
end

local function GetAnimations(rootFolder: Folder, animationCategory: string?): {Animation}
	local animations = {}
	if animationCategory then
		local subfolder = rootFolder:FindFirstChild(animationCategory)
		if not subfolder then warn(`No animation category {animationCategory} found.`) return nil end
		
		for _, animation: Animation in subfolder:GetChildren() do
			if not animation:IsA("Animation") then continue end
			table.insert(animations, animation)
		end
	else
		for _, animation: Animation in rootFolder:GetDescendants() do
			if not animation:IsA("Animation") then continue end		
			table.insert(animations, animation)
		end
	end
	
	return animations
end

local function GetSounds(folder: Folder, nameFlag: string): {Sound}
	local sounds: {Sound} = folder:GetChildren()
	local validSounds = {}
	
	for _, sound in sounds do
		if string.find(sound.Name, nameFlag) then
			table.insert(validSounds, sound)
		end
	end
	
	return validSounds
end

local function StopAllAnimations(animator: Animator)
	for _, track: AnimationTrack in animator:GetPlayingAnimationTracks() do
		track:Stop()
	end
end

-- Main functions;
local function OnStunEvent(
	enemiesToStun: {Model}, player: Player,
	stunTime: number, stunDamage: number?,
	stunType: string?, accountResistance: boolean,
	onStun: () -> ()?, onUnstun: () -> ()?
)
	local playerCharacter = player.Character
	local playerHumanoid = playerCharacter:FindFirstChildOfClass("Humanoid")
	local playerWeapon = playerCharacter:FindFirstChildOfClass("Tool")
	
	-- go through the hitbox and stun every enemy possible
	for _, enemy in enemiesToStun do
		if table.find(stunnedEnemies, enemy) then continue end
		
		local enemyData = enemyStats[enemy.Name]
		if not enemyData.canBeStunned then continue end
		
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		local enemyAnimator = enemyHumanoid:FindFirstChildOfClass("Animator")
		local enemyRoot = enemy.PrimaryPart
		
		if enemyHumanoid.Health < 1 then continue end
		local enemyGameplayValues: Folder = enemy:FindFirstChild("Values") or enemy:FindFirstChild("GameplayValues")
		local combatValues: Folder = enemyGameplayValues:FindFirstChild("combatValues")
		
		local stunned: BoolValue = combatValues:FindFirstChild("stunned")
		local attacking: BoolValue = combatValues:FindFirstChild("attacking")
		local shooting: BoolValue = combatValues:FindFirstChild("shooting")
		
		local damageResistance: NumberValue = combatValues:FindFirstChild("damageResistance")
		
		local enemySounds: Folder = enemy:FindFirstChild("Sounds")
		local combatSounds: Folder = enemySounds:FindFirstChild("Combat")
		
		local enemyAnimations: Folder = enemy:FindFirstChild("Animations")
		local stunAnimations: Folder = enemyAnimations:FindFirstChild("Stuns")
		
		StopAllAnimations(enemyAnimator)
		
		-- get enemy stun animation and play it
		local animations = GetAnimations(stunAnimations, stunType)
		local sounds = GetSounds(combatSounds, "Stunned")
		local stunSound = sounds[math.random(1, #sounds)]:Clone()
		
		if animations and #animations > 0 then
			local stunAnimation: Animation = animations[math.random(1, #animations)]
			local stunTrack = enemyAnimator:LoadAnimation(stunAnimation)
			
			while stunTrack.Length < 0.1 do
				task.wait()
			end

			local adjustedTrackSpeed = stunTrack.Length / stunTime
			stunTrack:Play()
			stunTrack:AdjustSpeed(adjustedTrackSpeed)
			stunSound:Play()
		end
		
		-- actuallyk stun the enemy
		table.insert(stunnedEnemies, enemy)
		print(`{enemy.Name} stunned`)
		
		stunned.Value = true
		enemyHumanoid.WalkSpeed = 0		
		
		if attacking then attacking.Value = false end
		if shooting then shooting.Value = false end
		
		if accountResistance then stunTime = stunTime / damageResistance.Value end
		
		if onStun then onStun() end
		if stunDamage then damager.DamageEnemies({enemy}, stunDamage, playerCharacter, accountResistance) end
		task.delay(stunTime, function()
			enemyHumanoid.WalkSpeed = enemyData.chaseSpeed
			stunned.Value = false
			print(`{enemy.Name} unstunned`)
			
			table.remove(stunnedEnemies, table.find(stunnedEnemies, enemy))
			if onUnstun then onUnstun() end
		end)
	end
end

local function OnKnockbackEvent(
	enemiesToKnockback: {Model}, player: Player,
	knockbackLength: number, knockbackPower: number,
	direction: Vector3 | string, accountMass: boolean,
	onKnockback: () -> ()?, onKnockbackFinished: () -> ()?
)
	local playerCharacter = player.Character
	if not playerCharacter then return end
	
	local playerRoot = playerCharacter.PrimaryPart
	local playerHumanoid: Humanoid = playerCharacter:FindFirstChildOfClass("Humanoid")
	if playerHumanoid.Health < 1 then return end
	
	-- go through the hitbox and knockback every enemy possible
	for _, enemy in enemiesToKnockback do
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		local enemyAnimator = enemyHumanoid:FindFirstChildOfClass("Animator")
		local enemyRoot = enemy.PrimaryPart
		
		if enemyHumanoid.Health < 1 then continue end
		local enemyData = enemyStats[enemy.Name]
		local enemyMass: number = enemyData.mass
		
		local finalKnockbackPower = if accountMass then knockbackPower / enemyMass else knockbackPower
		local finalDirection = if typeof(direction) == "Vector3" then direction.Unit
			else (enemyRoot.Position - playerRoot.Position).Unit
		
		local force = finalDirection * finalKnockbackPower
		if onKnockback then onKnockback() end
		
		local velocityAttachment = Instance.new("Attachment")
		velocityAttachment.Parent = enemyRoot
		velocityAttachment.CFrame = CFrame.lookAt(Vector3.zero, finalDirection)
		
		local linearVelocity = Instance.new("LinearVelocity")
		linearVelocity.Name = "KnockbackVelocity"
		linearVelocity.MaxForce = math.huge
		linearVelocity.Attachment0 = velocityAttachment
		linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
		linearVelocity.Parent = velocityAttachment
		
		if typeof(direction) == "Vector3" then
			finalDirection = direction.Unit
			velocityAttachment.CFrame = CFrame.lookAt(Vector3.zero, finalDirection)
			linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
			linearVelocity.VectorVelocity = velocityAttachment.CFrame:VectorToObjectSpace(force)
		else
			finalDirection = (enemyRoot.Position - playerRoot.Position).Unit
			velocityAttachment.CFrame = CFrame.new() 
			linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
			linearVelocity.VectorVelocity = force 
		end
		
		local tweenInfo = TweenInfo.new(knockbackLength, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
		local tweenGoal = {VectorVelocity = Vector3.zero}		
		local brakeTween = tService:Create(linearVelocity, tweenInfo, tweenGoal)
		
		brakeTween:Play()
		brakeTween.Completed:Once(function()
			velocityAttachment:Destroy()
			linearVelocity:Destroy()
			if onKnockbackFinished then onKnockbackFinished() end
		end)
	end
end

-- Runtime;
stunEnemy.Event:Connect(OnStunEvent)
knockbackEnemy.Event:Connect(OnKnockbackEvent)