-- services
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")

-- main objects
local goalkeeper = script.Parent
local humanoid = goalkeeper:WaitForChild("Humanoid")
local root = goalkeeper:WaitForChild("HumanoidRootPart")
local hitbox = goalkeeper:WaitForChild("hitbox")

-- animations
local diveRight = humanoid:LoadAnimation(script:WaitForChild("rightdive"))
local diveLeft = humanoid:LoadAnimation(script:WaitForChild("leftdive"))
local pickupAnim = humanoid:LoadAnimation(script:WaitForChild("pickup"))
local blockAnim = humanoid:LoadAnimation(script:WaitForChild("block"))

-- positions and teams
local gkStayPosition = workspace:WaitForChild("gkstay").Position
local redTeam = Teams:FindFirstChild("Red")

-- state control
local busy = false

-- ball reference
local ball = workspace:WaitForChild("Ball")

-- utility


-- make the goalkeeper always face the ball so he can catch the ball
local function alignWithBall()
	local lookAt = Vector3.new(ball.Position.X, root.Position.Y, ball.Position.Z)
	root.CFrame = CFrame.lookAt(root.Position, lookAt)
end

-- apply a modern physics impulse to the ball (better than vectorforce spam)
local function applyArc(targetPosition)
	local direction = (targetPosition - ball.Position).Unit
	local impulse = (direction * 60) + Vector3.new(0, 40, 0)
	ball:ApplyImpulse(impulse * ball.AssemblyMass)
end

-- find a random teammate to throw the ball to
local function getRandomTeammate()
	local list = {}

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Team == redTeam then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				table.insert(list, hrp)
			end
		end
	end

	if #list > 0 then
		return list[math.random(1, #list)]
	end
end


-- instant actions

-- pick up slow balls
local function pickupBall()
	if busy then return end
	busy = true

	alignWithBall()
	pickupAnim:Play()

	task.wait(0.5)

	ball.Anchored = true
	ball.CFrame = root.CFrame * CFrame.new(0, 1, -2)

	task.wait(1)

	ball.Anchored = false

	local teammate = getRandomTeammate()
	if teammate then
		applyArc(teammate.Position)
	else
		applyArc(root.Position + Vector3.new(0, 5, -10))
	end

	task.delay(2, function()
		busy = false
	end)
end

-- basic block for medium shots
local function blockBall()
	if busy then return end
	busy = true

	alignWithBall()
	blockAnim:Play()

	task.wait(0.2)
	applyArc(root.Position + Vector3.new(0, 3, -8))

	task.delay(2, function()
		busy = false
	end)
end

-- dive left or right for fast shots
local function diveBall(direction)
	if busy then return end
	busy = true

	alignWithBall()

	if direction.X > 0 then
		diveRight:Play()
	else
		diveLeft:Play()
	end

	local divePosition = root.Position + (direction * 6)
	humanoid:MoveTo(divePosition)

	task.wait(0.4)
	applyArc(divePosition + Vector3.new(0, 2, 0))

	task.delay(2.5, function()
		busy = false
	end)
end


-- goofy movement


-- return to default goalkeeper position
local function returnToPosition()
	if busy then return end

	local distance = (root.Position - gkStayPosition).Magnitude
	if distance > 4 then
		humanoid:MoveTo(gkStayPosition)
	end
end

-- decision system


-- decide what to do based on ball speed and position
local function handleBall()
	if busy then return end

	local distance = (ball.Position - root.Position).Magnitude
	if distance > 12 then return end

	local velocity = ball.AssemblyLinearVelocity.Magnitude
	local direction = (ball.Position - root.Position).Unit

	-- very close
	if distance < 2 then
		pickupBall()
		return
	end

	-- slow ball
	if velocity < 20 then
		pickupBall()

	-- medium speed
	elseif velocity < 60 then
		if math.abs(direction.X) < 0.4 then
			blockBall()
		else
			diveBall(direction)
		end

	-- fast shot
	else
		diveBall(direction)
	end
end

-- events stuff


-- react when ball hits the hitbox
hitbox.Touched:Connect(function(hit)
	if hit == ball then
		handleBall()
	end
end)

-- modern update loop
RunService.Heartbeat:Connect(function()
	handleBall()
end)

-- idle behavior loop
task.spawn(function()
	while true do
		task.wait(2)
		returnToPosition()
	end
end)