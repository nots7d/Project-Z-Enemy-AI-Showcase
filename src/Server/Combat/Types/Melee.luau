local handler = script.Parent.Parent
local utilScriptsFolder = handler:WaitForChild("Util")

-- Modules;
local utility = require(utilScriptsFolder:WaitForChild("Utility"))
local damage = require(utilScriptsFolder:WaitForChild("Damage"))

return {
	HandleMeleeCombat = function(enemy: Model, enemyData: {[any]: any}, target: Model, attack: AnimationTrack)		
		local enemyRoot = enemy.PrimaryPart
		local targetRoot = target.PrimaryPart	
		local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
		local targetHumanoid = target:FindFirstChildOfClass('Humanoid')

		local attacking: BoolValue = utility.GetGameplayValue(enemy, 'attacking')
		local attackCooldown: BoolValue = utility.GetGameplayValue(enemy, 'attackCooldown')

		local attackRange: number = enemyData.attackRange
		local attackRadius: number? = enemyData.attackRadius
		local attackCooldownTime: number = enemyData.attackCooldown
		
		local attackFrameReachedConn: RBXScriptConnection = nil

		local nameFilter = string.format("%sMarkers", attack.Name:lower())
		local attackMarkers = enemyData[nameFilter]

		if not attackMarkers then
			warn(`No attack markers of name {nameFilter} have been found for {enemy.Name} in data`)
			return
		end
		
		attack.Priority = Enum.AnimationPriority.Action4
		
		local currentMarker = 1
		local attackSounds = utility.GetSounds(enemy, 'attack')
		
		local function OnAttackFrameReached()
			local attackType = attackMarkers[currentMarker] or attackMarkers[1]
			local randomIndex = math.random(1, #attackSounds)
			local chosenSound = attackSounds[randomIndex]:Clone()

			chosenSound.Parent = enemyRoot
			chosenSound:Play()
			chosenSound.Ended:Once(function()
				task.wait(0.2)
				chosenSound:Destroy()
			end)

			local damageToDeal: number = enemyData.damageValues[attack.Name:lower()] or 3
			--print(`Damage to deal is {damageToDeal}`)

			if attackType == 'direct' then
				damage.HitscanAttack(enemy, enemyData, target, damageToDeal, attackRange, Vector3.zero, true)
			elseif attackType == 'radius' then
				local attackDirection = enemyRoot.CFrame.LookVector
				local attackPosition = enemyRoot.Position + (attackDirection * attackRange)

				local attackCFrame = CFrame.new(attackPosition)
				local attackSize = Vector3.new(attackRadius, attackRadius, attackRadius)
				local scannedParts = workspace:GetPartBoundsInBox(attackCFrame, attackSize)

				damage.RadiusAttack(enemy, target, damageToDeal, scannedParts, attackCFrame, attackSize)
			end
			
			currentMarker += 1
		end
		
		utility.HandleKeyframeEvents(attack, attackFrameReachedConn, 'attack', OnAttackFrameReached)
		attack:Play()
		
		attacking.Value = true
		attackCooldown.Value = true
		
		attack.Stopped:Once(function()
			attacking.Value = false
			task.wait(1)
			attackCooldown.Value = false
		end)
	end
}