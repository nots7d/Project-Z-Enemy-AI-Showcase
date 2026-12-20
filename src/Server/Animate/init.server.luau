local hService = game:GetService("HttpService")

-- Enemies alive;
local enemiesFolder = workspace:WaitForChild("Enemies")

-- Modules;
local utility = require(script:WaitForChild("Utility"))

-- Tables;
local previousAnimationsPlayed = {}

-- Main functions;
local function OnStateChanged(enemy: Model, animator: Animator, stateName: string, animationFolder: Folder, active: boolean)
	--print('State changed')	
	if not active then
		--print('The state is false, returning')
		return
	end

	local uniqueId: string = enemy:GetAttribute('id')
	local previousAnimationData = previousAnimationsPlayed[uniqueId]
	local previousAnimationInstance: Animation = previousAnimationData.animation
	local previousAnimationTrack: AnimationTrack = previousAnimationData.track

	local function PlayRandom()
		local randomAnimation = utility.GetRandomAnimation(animationFolder)
		--print(randomAnimation.Name)
		local randomTrack = animator:LoadAnimation(randomAnimation)

		randomTrack:Play()
		previousAnimationsPlayed[uniqueId].track = randomTrack
		previousAnimationsPlayed[uniqueId].animation = randomAnimation
		previousAnimationsPlayed[uniqueId].primary = (randomAnimation:GetAttribute('primary') and randomAnimation:GetAttribute('primary') == true)
		--print('Random animation played')
	end
	
	local function PlayPrimaryAfterNonPrimary()
		if not active then
			print('Unable to play primary animation now, state is false')
			return
		end
		
		previousAnimationData = previousAnimationsPlayed[uniqueId]
		previousAnimationInstance = previousAnimationData.animation
		previousAnimationTrack = previousAnimationData.track
		local primary = previousAnimationData.primary
		
		if primary then
			previousAnimationTrack:Play()
		else
			local primaryAnimation = utility.GetPrimaryAnimation(animationFolder)
			local primaryTrack = animator:LoadAnimation(primaryAnimation)
			
			primaryTrack:Play()
			previousAnimationsPlayed[uniqueId].track = primaryTrack
			previousAnimationsPlayed[uniqueId].animation = primaryAnimation
			previousAnimationsPlayed[uniqueId].primary = true
		end
		
		--print(`Animation played: {previousAnimationsPlayed[uniqueId].track} | Primary: {previousAnimationsPlayed[uniqueId].primary}`)
	end

	if previousAnimationInstance:IsDescendantOf(animationFolder) then
		--print(`Animation is of the same category: {animationFolder}`)
		
		if previousAnimationData.primary then
			previousAnimationTrack:Play()
		else
			PlayRandom()
			
			previousAnimationsPlayed[uniqueId].track.Stopped:Once(function()
				if not active then
					--print('Unable to play primary animation now, state is false')
					return
				end
				PlayPrimaryAfterNonPrimary()
			end)
		end
	else
		--print(`Animation is not of the same category: {animationFolder}`)
		PlayRandom()
		previousAnimationsPlayed[uniqueId].track.Stopped:Once(function()
			if not active then
				--print('Unable to play primary animation now, state is false')
				return
			end
			PlayPrimaryAfterNonPrimary()
		end)
	end
end

local function OnEnemySpawned(enemy: Model)
	if not enemy:IsA('Model') then return end

	local enemyHumanoid, enemyAnimator = utility.GetHumanoidAndAnimator(enemy)
	if not enemyHumanoid or not enemyAnimator then return end

	local uniqueEnemyId = hService:GenerateGUID(false)
	enemy:SetAttribute('id', uniqueEnemyId)

	local enemyAnimations, enemyDetectors, enemyScripts, enemySounds = utility.GetFirstLayerFolders(enemy)
	--print(`Enemy folders: {tostring(enemyAnimations.Name)}, {tostring(enemyDetectors.Name)}, {tostring(enemyScripts.Name)}, {tostring(enemySounds.Name)}`)

	if not enemyAnimations or not enemyDetectors or not enemyScripts or not enemySounds then return end
	if enemyScripts:FindFirstChild('Animate') then
		print(`{enemy.Name} has an individual Animate script`)
		return
	end

	-- attacking isn't handled here, because it's handled in the combat script

	local stateBools: {[string]: BoolValue} = {
		wandering = utility.GetGameplayValue(enemy, 'wandering'),
		chasing = utility.GetGameplayValue(enemy, 'chasing'),
		idling = utility.GetGameplayValue(enemy, 'idling'),
		stunned = utility.GetGameplayValue(enemy, 'stunned'),
		fleeing = utility.GetGameplayValue(enemy, 'fleeing'),
		startled = utility.GetGameplayValue(enemy, 'startled'),
	}

	local animationFoldersByState: {[string]: Folder} = {
		chasing = enemyAnimations.Chases,
		idling = enemyAnimations.Idles,
		wandering = enemyAnimations.Wanders
	}

	local primaryIdleAnimation = utility.GetPrimaryAnimation(animationFoldersByState.idling)
	if not primaryIdleAnimation then
		warn(`{enemy.Name} has no primary animation set!`)
		return
	end

	local primaryIdleTrack = enemyAnimator:LoadAnimation(primaryIdleAnimation)
	primaryIdleTrack:Play() -- play the primary idle track whenever the enemy spawns, to prevent t-posing from happening

	previousAnimationsPlayed[uniqueEnemyId] = {
		track = primaryIdleTrack,
		animation = primaryIdleAnimation,
		primary = true
	}

	enemy:SetAttribute('ready', true)
	for stateName, boolValue in stateBools do
		boolValue.Changed:Connect(function(active)
			local folder = animationFoldersByState[stateName]
			OnStateChanged(enemy, enemyAnimator, stateName, folder, active)
		end)
	end
end

-- Runtime;
enemiesFolder.ChildAdded:Connect(OnEnemySpawned)