local dService = game:GetService("Debris")

-- Constants;
local retreatConeAngle = math.rad(120)
local retreatConeCenter = retreatConeAngle / 2
local retreatConeStep = math.rad(2)

-- Helper functions;
local function CreateDebugRaycast(midPoint: Vector3, length: number, position: Vector3)
	local debugPart = Instance.new("Part")
	debugPart.Anchored = true
	debugPart.CanCollide = false
	debugPart.CanQuery = false
	debugPart.Size = Vector3.new(0.25, 0.25, length)
	debugPart.CFrame = CFrame.lookAt(midPoint, position)
	debugPart.Color = Color3.fromRGB(255, 111, 113)
	debugPart.Transparency = 0.5
	debugPart.Parent = workspace
	debugPart.CastShadow = false
	dService:AddItem(debugPart, 2)
	
	return debugPart
end

local navigation = {}

function navigation.GetBestRetreatPosition(agent: Model, retreatFrom: BasePart, safeDistance: number): Vector3
	local agentRoot = agent.PrimaryPart
	
	local agentOrigin = agentRoot.Position
	local targetOrigin = retreatFrom.Position
	
	local directionToAgent = (agentOrigin - targetOrigin).Unit
	local parameters = RaycastParams.new()
	
	parameters.FilterDescendantsInstances = {agent}
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	
	local bestPosition = agentOrigin
	local bestDistance = -math.huge
	local bestDebugPart = nil
	
	for angle = -retreatConeCenter, retreatConeCenter, retreatConeStep do
		local rotatedDirection = CFrame.fromAxisAngle(Vector3.yAxis, angle) * directionToAgent
		rotatedDirection = Vector3.new(rotatedDirection.X, 0, rotatedDirection.Z).Unit
		
		local finalizedDirection = rotatedDirection * safeDistance
		local result = workspace:Raycast(agentOrigin, finalizedDirection, parameters)
		
		local candidatePosition = nil
		if result then
			candidatePosition = result.Position
		else
			candidatePosition = agentOrigin + finalizedDirection
		end
		
		local midpoint = (agentOrigin + candidatePosition) / 2
		local partLength = (candidatePosition - agentOrigin).Magnitude
		local debugPart = nil
		
		if workspace:GetAttribute('debugMode') then
			debugPart = CreateDebugRaycast(midpoint, partLength, candidatePosition)
		end
		
		local distance = (candidatePosition - targetOrigin).Magnitude
		if distance > bestDistance then
			bestDistance = distance
			bestPosition = candidatePosition
			bestDebugPart = debugPart
		end
	end
	
	if bestDebugPart then
		bestDebugPart.Color = Color3.fromRGB(161, 255, 146)
		bestDebugPart.Transparency = 0.25
	end
	
	return bestPosition
end

function navigation.GetRandomPositionWithinRange(sourcePart: BasePart, range: number): Vector3
	local sourcePosition = sourcePart.Position
	local randX, randZ = math.random(-range, range), math.random(-range, range)
	
	return Vector3.new(sourcePosition.X + randX, sourcePosition.Y, sourcePosition.Z + randZ)
end

function navigation.GetRandomWanderTerritoryPosition(initial: Vector3, range: number): Vector3
	local theta = math.random() * math.pi * 2
	local radius = math.sqrt(math.random()) * range
	
	local offset = Vector3.new(math.cos(theta) * radius, 0, math.sin(theta) * radius)
	return initial + offset
end

return navigation