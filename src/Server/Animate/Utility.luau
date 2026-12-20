return {
	GetHumanoidAndAnimator = function(enemy: Model): (Humanoid, Animator)
		local enemyHumanoid = enemy:FindFirstChildOfClass('Humanoid')
		if not enemyHumanoid then
			warn(`{enemy.Name} does not have a Humanoid`)
			return nil, nil
		end
		local enemyAnimator = enemyHumanoid:FindFirstChildOfClass('Animator')
		if not enemyAnimator then
			warn(`{enemy.Name} does not have an Animator`)
			return enemyHumanoid, nil
		end

		return enemyHumanoid, enemyAnimator
	end,

	GetFirstLayerFolders = function(enemy: Model)
		local enemyAnimations: Folder? = enemy:FindFirstChild('Animations')
		local enemyDetectors: Folder? = enemy:FindFirstChild('Detectors')
		local enemyScripts: Folder? = enemy:FindFirstChild('Scripts')
		local enemySounds: Folder? = enemy:FindFirstChild('Sounds')

		return enemyAnimations, enemyDetectors, enemyScripts, enemySounds
	end,
	
	GetGameplayValue = function(enemy: Model, valueName: string)
		local gameplayValues: Folder = enemy:FindFirstChild('Values') or enemy:FindFirstChild('GameplayValues')
		for _, value in gameplayValues:GetDescendants() do
			if value.Name == valueName then
				return value
			end
		end
		
		return nil
	end,
	
	GetPrimaryAnimation = function(folder: Folder)
		for _, animation: Animation in folder:GetChildren() do
			if animation:GetAttribute('primary') and animation:GetAttribute('primary') == true then
				return animation
			end
		end
		
		return nil
	end,
	
	GetRandomAnimation = function(folder: Folder)
		local attempts = 0
		local function GetRandom(): Animation
			local amount = #folder:GetChildren()
			local randomIndex = math.random(1, amount)
			local randomAnimation = folder:GetChildren()[randomIndex]
			
			return randomAnimation
		end
		
		local randomAnimation = GetRandom()
		if randomAnimation:GetAttribute('primary') and randomAnimation:GetAttribute('primary') == true then
			while randomAnimation:GetAttribute('primary') and randomAnimation:GetAttribute('primary') == true and attempts < 3 do
				randomAnimation = GetRandom()
				attempts += 1
				task.wait()
			end
		end
		
		return randomAnimation
	end,
}