local dService = game:GetService("Debris")

-- Tables;
local validLimbs = {
	'Head',
	'Torso',
	'Left Arm',
	'Right Arm',
	'Left Leg',
	'Right Leg'
}

-- Helper functions;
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

local function CreateDebugRadiusBox(cframe: CFrame, size: Vector3)
	local debugPart = Instance.new("Part")
	debugPart.Anchored = true
	debugPart.CanCollide = false
	debugPart.CanQuery = false
	debugPart.Size = size
	debugPart.CFrame = cframe
	debugPart.Color = Color3.fromRGB(255, 89, 92)
	debugPart.Transparency = 0.5
	debugPart.Parent = workspace
	debugPart.CastShadow = false
	dService:AddItem(debugPart, 2)
end

-- Runtime;
local damage = {}

function damage.GetDamagePostTweaks(
	enemy: Model, target: Model,
	baseDamage: number, isMelee: boolean
): number
	local enemyValues: Folder = enemy.Values
	local targetValues: Folder = target.GameplayValues

	local enemyDamageTweak: NumberValue = enemyValues:FindFirstChild('damageTweak', true)
	local targetDamageResistance: NumberValue = targetValues:FindFirstChild('damageResistance', true)
	local finalDamage = baseDamage

	if isMelee then
		finalDamage *= enemyDamageTweak.Value
	end

	finalDamage = math.round(finalDamage / targetDamageResistance.Value)
	return finalDamage
end

function damage.HitscanAttack(
	enemy: Model, enemyData: {[any]: any},
	target: Model, baseDamage: number, 
	range: number, spread: Vector3,
	isMelee: boolean
)
	local enemyRoot = enemy.PrimaryPart
	local targetRoot = target.PrimaryPart
	
	local randomX = math.rad(math.random(-spread.X, spread.X) / 1)
	local randomY = math.rad(math.random(-spread.Y, spread.Y) / 1)
	
	local origin = enemyRoot.Position
	local direction = (targetRoot.Position - enemyRoot.Position).Unit
	local finalizedDirection = (CFrame.new(Vector3.zero, direction) * CFrame.Angles(randomX, randomY, 0)).LookVector * range
	
	local parameters = RaycastParams.new()
	parameters.FilterDescendantsInstances = {enemy}
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	
	local debugPosition = nil	
	local result = workspace:Raycast(origin, finalizedDirection, parameters)
	
	if result then
		debugPosition = result.Position
		
		local limb = result.Instance
		local hitCharacter = limb.Parent
		if not hitCharacter then return end
		
		local targetHumanoid = hitCharacter:FindFirstChildOfClass('Humanoid')
		if not targetHumanoid or targetHumanoid.Health < 1 then return end
		
		local damageToDeal = damage.GetDamagePostTweaks(enemy, target, baseDamage, isMelee)
		targetHumanoid:TakeDamage(damageToDeal)
	else
		debugPosition = origin + finalizedDirection
	end
	
	local midpoint = (origin + debugPosition) / 2
	local partLength = (debugPosition - origin).Magnitude
	local debugPart = nil

	if workspace:GetAttribute('debugMode') then
		debugPart = CreateDebugRaycast(midpoint, partLength, debugPosition)
	end
end

function damage.RadiusAttack(
	enemy: Model, target: Model,
	baseDamage: number, scannedParts: {BasePart},
	cframe: CFrame, size: Vector3
)
	if workspace:GetAttribute('debugMode') then
		CreateDebugRadiusBox(cframe, size)
	end
	
	local characters = {}
	for _, limb in scannedParts do
		local character = limb.Parent
		if not character then continue end
		
		local humanoid = character:FindFirstChildOfClass('Humanoid')
		if not humanoid or humanoid.Health < 1 then continue end
		if limb:IsDescendantOf(enemy) then continue end
		if table.find(characters, character) then continue end
		
		local damageToDeal = damage.GetDamagePostTweaks(enemy, character, baseDamage, true)
		humanoid:TakeDamage(damageToDeal)
		
		table.insert(characters, character)
	end
	
	table.clear(characters)
end

return damage