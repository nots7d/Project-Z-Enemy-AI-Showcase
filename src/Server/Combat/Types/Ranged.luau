local rStorage = game:GetService("ReplicatedStorage")
local dService = game:GetService("Debris")
local players = game:GetService("Players")

-- Path to projectiles;
local gameAssets = rStorage:WaitForChild("GameAssets")
local projectilesFolder = gameAssets:WaitForChild("Projectiles")
local enemyProjectiles = projectilesFolder:WaitForChild("Enemy")

-- Path to modules;
local handler = script.Parent.Parent
local utilScriptsFolder = handler:WaitForChild("Util")

local modulesFolder = rStorage:WaitForChild("Modules")
local functionalityModules = modulesFolder:WaitForChild("Functionality")
local impactModules = functionalityModules:WaitForChild("Impacts")

-- Modules;
local utility = require(utilScriptsFolder:WaitForChild("Utility"))
local damageModule = require(utilScriptsFolder:WaitForChild("Damage"))
local projectileModule = require(impactModules:WaitForChild("Projectiles"))

-- Constants;
local cooldownBetweenShots = 0.1
local lerpInterval = 0.005
local distanceForProjectileDetonation = 3

-- Helper functions;
local function ResetAttackState(enemy: Model)
	local enemyValues: Folder = enemy.Values or enemy.GameplayValues
	local combatValues: Folder = enemyValues.combatValues
	
	local shooting: BoolValue = combatValues:FindFirstChild('shooting')
	local attacking: BoolValue = combatValues:FindFirstChild('attacking')
	
	if shooting then shooting.Value = false end
	if attacking then attacking.Value = false end
end

local function CreateDebugRaycast(midPoint: Vector3, length: number, position: Vector3): BasePart
	local debugPart = Instance.new("Part")
	debugPart.Anchored = true
	debugPart.CanCollide = false
	debugPart.CanQuery = false
	debugPart.Size = Vector3.new(0.25, 0.25, length)
	debugPart.CFrame = CFrame.lookAt(midPoint, position)
	debugPart.Color = Color3.fromRGB(219, 134, 255)
	debugPart.Transparency = 0.5
	debugPart.Parent = workspace
	debugPart.CastShadow = false
	dService:AddItem(debugPart, 2)

	return debugPart
end

local function PlaySound(target: Model, soundNameFlag: string)
	local root = target.PrimaryPart
	local sounds = utility.GetSounds(target, soundNameFlag)
	if not sounds or #sounds == 0 then return end
	local sound = sounds[math.random(1, #sounds)]:Clone()

	sound.Parent = root
	sound:Play()
	sound.Ended:Once(function()
		task.wait(0.2)
		sound:Destroy()
	end)
end

local function GetProjectile(name: string): BasePart
	return enemyProjectiles:FindFirstChild(name)
end

return {
	HandleRangedCombat = function(enemy: Model, enemyData: {[any]: any}, target: Model, attack: AnimationTrack)
		local enemyRoot = enemy.PrimaryPart
		local targetRoot = target.PrimaryPart	
		local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
		local targetHumanoid = target:FindFirstChildOfClass('Humanoid')		
		
		local shootFrameReachedConn: RBXScriptConnection = nil
		local buildupFrameReachedConn: RBXScriptConnection = nil
		
		local shooting = utility.GetGameplayValue(enemy, 'shooting')
		local attacking = utility.GetGameplayValue(enemy, 'attacking')
		
		local firerate = (60 / enemyData.firerate)
		local rangedAttributes = enemyData.rangedAttributes		
		local range = rangedAttributes.range
		
		local shotType = rangedAttributes.shotType
		local hasMeleeAttack = enemyData.hasMeleeAttack
		
		local function OnBuildupFrameReached()
			local lookAt = Vector3.new(targetRoot.Position.X, enemyRoot.Position.Y, targetRoot.Position.Z)
			local desiredCFrame = CFrame.lookAt(enemyRoot.Position, lookAt)
			
			local duration = 0.7
			local elapsed = 0
			local alpha = 0.2
			
			PlaySound(enemy, 'BuildUp')		
			task.spawn(function()
				while (elapsed < duration) and enemyHumanoid.Health > 1 do
					enemyRoot.CFrame = enemyRoot.CFrame:Lerp(desiredCFrame, alpha)

					task.wait(lerpInterval)
					elapsed += lerpInterval
				end
			end)
		end
		
		local function OnShootFrameReached()
			local sightOrigin = enemyRoot.Position
			local sightDirectionToTarget = (targetRoot.Position - enemyRoot.Position).Unit
			local finalizedRaycastDirection = sightDirectionToTarget * range
			
			local parameters = RaycastParams.new()
			parameters.FilterDescendantsInstances = {enemy}
			parameters.FilterType = Enum.RaycastFilterType.Exclude
			
			local lineOfSight = workspace:Raycast(
				sightOrigin, finalizedRaycastDirection, parameters
			)
			
			if not lineOfSight then
				warn(`{enemy.Name} is unable to fire at {target.Name} due to no line of sight.`)
				ResetAttackState(enemy)
				return
			end
			
			local hitInstance = lineOfSight.Instance
			if not hitInstance:IsDescendantOf(target) then
				warn(`{enemy.Name} is unable to fire at {target.Name} due to no line of sight.`)
				ResetAttackState(enemy)
				return
			end
			
			PlaySound(enemy, 'Shoot')
			if hasMeleeAttack then
				-- add melee attack support in the future
			end

			if shotType == 'hitscan' then
				local hitscanAttributes = rangedAttributes.hitscanAttributes	
				
				local damage: number = hitscanAttributes.damage		
				local explosive: boolean = hitscanAttributes.explosive
				local penetrate: boolean = hitscanAttributes.penetrate
				local spread: {[any]: Vector3} = hitscanAttributes.spread
				
				local shotSource: Attachment | BasePart = enemy:FindFirstChild('ProjectileSource', true) or enemyRoot
				local shotOrigin = shotSource.Position
				local direction = (targetRoot.Position - shotOrigin).Unit
				local finalizedShotDirection = direction * range		
				if spread then
					local randX = math.random() * (spread.x.Y - spread.x.X) + spread.y.X
					local randY = math.random() * (spread.y.Y - spread.y.X) + spread.y.X
					
					local baseCFrame = CFrame.lookAt(shotOrigin, shotOrigin + direction)
					local spreadCFrame = baseCFrame * CFrame.Angles(math.rad(randY), math.rad(randX), 0)

					finalizedShotDirection = spreadCFrame.LookVector * range
				end
				
				local shot = workspace:Raycast(shotOrigin, finalizedShotDirection, parameters)
				local debugPosition = if shot then shot.Position else shotOrigin + finalizedShotDirection
				
				if shot then
					local limb = shot.Instance
					local pos = shot.Position
					
					local character = limb.Parent
					if not character then warn('No character') return end
					if not players:GetPlayerFromCharacter(character) then return end
					
					local humanoid = character:FindFirstChildOfClass('Humanoid')
					if not humanoid or humanoid.Health < 1 then return end
					
					local damagePostResistance = damageModule.GetDamagePostTweaks(enemy, character, damage, false)
					humanoid:TakeDamage(damagePostResistance)
					
					-- add support for explosions and penetration		
				end
				
				local midpoint = (shotOrigin + debugPosition) / 2
				local partLength = (debugPosition - shotOrigin).Magnitude
				local debugPart = nil
				if workspace:GetAttribute('debugMode') then
					debugPart = CreateDebugRaycast(midpoint, partLength, debugPosition)
				end
				
			elseif shotType == 'projectile' then
				--print(`{enemy.Name}'s shot type is projectile.`)
				local projectileAttributes = rangedAttributes.projectileAttributes

				local dealsDamage: boolean = projectileAttributes.dealsDamage
				local homing: boolean = projectileAttributes.homing
				local explosive: boolean = projectileAttributes.explosive

				local count: number = projectileAttributes.count
				local speed: number = projectileAttributes.speed
				local lifetime: number = projectileAttributes.lifetime
				local spread: {[any]: Vector3} = projectileAttributes.spread
				local assignedProjectile: string = projectileAttributes.assigned
				
				local projectileSource: Attachment | BasePart = enemy:FindFirstChild('ProjectileSource', true) or enemyRoot	
				for i = 1, count, 1 do
					--print(`Projectile {i} fired by {enemy.Name}`)
					local projectile = GetProjectile(assignedProjectile):Clone()
					
					projectile.CFrame = projectileSource.WorldCFrame or projectileSource.CFrame
					projectile.Parent = workspace
					
					local velocityDirection = (targetRoot.Position - projectile.Position).Unit					
					if spread then
						local randX = math.random() * (spread.x.Y - spread.x.X) + spread.y.X
						local randY = math.random() * (spread.y.Y - spread.y.X) + spread.y.X
						local offset = Vector3.new(randX, randY, 0)
						
						velocityDirection = (CFrame.lookAt(Vector3.zero, velocityDirection) * CFrame.new(offset)).LookVector
					end
					
					task.spawn(function()
						local timeAlive = 0
						
						while projectile and (timeAlive <= lifetime) do
							--print(`Lerping {enemy.Name}'s projectile`)
							if homing and targetHumanoid.Health > 1 then
								local desiredDirection = (targetRoot.Position - projectile.Position).Unit
								velocityDirection = velocityDirection:Lerp(desiredDirection, 0.05)
							end
							
							local stepDistance = speed * lerpInterval
							local newPosition = projectile.Position + (velocityDirection * stepDistance)
							local distanceToTarget = (projectile.Position - targetRoot.Position).Magnitude
							
							if distanceToTarget <= distanceForProjectileDetonation then
								break
							end
							
							projectile.CFrame = CFrame.new(newPosition, newPosition + velocityDirection)
							timeAlive += lerpInterval
							task.wait(lerpInterval)
						end
						
						projectileModule.DetonateProjectile(projectile, projectileAttributes)
					end)
				end
			end
		end
		
		utility.HandleKeyframeEvents(attack, shootFrameReachedConn, 'shoot', OnShootFrameReached)
		utility.HandleKeyframeEvents(attack, buildupFrameReachedConn, 'buildUp', OnBuildupFrameReached)
		
		if attacking then attacking.Value = true end
		if shooting then shooting.Value = true end
		
		attack:Play()
		
		print(`{enemy.Name}'s animation for a ranged attack has been played.`)
		task.delay(firerate, function()
			if attacking then attacking.Value = false end
			if shooting then shooting.Value = false end
		end)
	end
}