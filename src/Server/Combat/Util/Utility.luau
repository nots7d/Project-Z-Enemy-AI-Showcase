local utility = {}

function utility.RNG(tableOfChances: {[Instance]: number})
	local totalChance = 0

	for _,chance in tableOfChances do
		totalChance += chance
	end

	local rng = math.random(1, totalChance)

	for option,chance in tableOfChances do
		rng -= chance
		if rng <= 0 then return option end
	end
end

function utility.CanEnemyBeUsed(enemy: Model): boolean
	local enemyValues = enemy:WaitForChild("Values")
	local combatValues = enemyValues:WaitForChild("combatValues")

	local attacking = combatValues:FindFirstChild('attacking')
	local attackCooldown = combatValues:FindFirstChild('attackCooldown')
	local stunned = combatValues:FindFirstChild('stunned')
	local shooting = combatValues:FindFirstChild('shooting')

	if (attacking and attacking.Value)
		or (attackCooldown and attackCooldown.Value)
		or (stunned and stunned.Value) 
		or (shooting and shooting.Value) then
		return false
	end

	return true
end

function utility.GetGameplayValue(target: Model, valueName: string): NumberValue | BoolValue
	local gameplayValuesFolder: Folder = target:FindFirstChild('GameplayValues') or target:FindFirstChild('Values')
	for _, value in gameplayValuesFolder:GetDescendants() do
		if value.Name == valueName then
			return value
		end
	end

	return nil
end

function utility.GetSounds(target: Model, soundNameFilter: string): {Sound}
	local soundsFolder = target:FindFirstChild("Sounds", true)
	local foundSounds = {}

	for _, sound: Sound in soundsFolder:GetDescendants() do
		if not sound:IsA('Sound') then continue end

		if string.find(sound.Name:lower(), soundNameFilter:lower()) then
			table.insert(foundSounds, sound)
		end
	end

	return foundSounds
end

function utility.PlaySound(target: Model, soundNameFlag: string)
	local root = target.PrimaryPart
	local sounds = utility.GetSounds(target, soundNameFlag)
	local sound = sounds[math.random(1, #sounds)]:Clone()

	sound.Parent = root
	sound:Play()
	sound.Ended:Once(function()
		task.wait(0.2)
		sound:Destroy()
	end)
end

function utility.HandleKeyframeEvents(
	track: AnimationTrack, connection: RBXScriptConnection,
	frameNameFlag: string, onFrameReached: () -> nil
)
	if connection and connection.Connected then
		connection:Disconnect()
		connection = nil
	end

	connection = track.KeyframeReached:Connect(function(keyframeName)
		if keyframeName == frameNameFlag then
			print(`The desired keyframe was reached: {frameNameFlag}`)
			onFrameReached()
		end
	end)

	track.Stopped:Once(function()
		if connection and connection.Connected then
			connection:Disconnect()
			connection = nil
		end
	end)
end

return utility