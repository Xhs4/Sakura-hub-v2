local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.ES9C_Unload) == "function" then
	pcall(env.ES9C_Unload)
end

local LOGO_ID = 124259590827822
local DEFAULT_COLOR = Color3.fromRGB(165, 80, 255)
local LOW_HP_COLOR = Color3.fromRGB(255, 60, 60)
local HIGH_HP_COLOR = Color3.fromRGB(60, 255, 110)
local AIM_BIND_NAME = "ES9C_Aim"

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local moveMouse = nil
if typeof(mousemoverel) == "function" then
	moveMouse = mousemoverel
end

local speedEnabled = false
local jumpEnabled = false
local walkSpeed = 16
local jumpPower = 50

local flyWanted = false
local flying = false
local flySpeed = 50

local ghostTransparency = false
local ghostNoCollide = false
local ghostHideName = false
local ghostHideAccessories = false

local aimbotEnabled = false
local silentAimEnabled = false
local aimbotFOV = 150
local aimbotPart = "Head"
local aimbotSmooth = 0.35
local aimbotTeamCheck = true
local aimbotWallCheck = true
local aimActivation = isMobile and "Siempre" or "Q"
local showFov = true
local aimMethod = "Auto"
local aimSticky = true
local aimPrediction = 0

local espEnabled = false
local espTeamCheck = true
local espShowBox = true
local espShowName = true
local espShowHealth = true
local espShowDist = true
local espShowTracer = true
local espMaxDistance = 2000
local espShowChams = false

local hitboxEnabled = false
local hitboxPart = "HumanoidRootPart"
local hitboxSize = 10
local hitboxTransparency = 0.7
local hitboxTeamCheck = true
local hitboxShowColor = true
local hitboxOriginals = {}

local function getOriginalSize(part)
	local saved = hitboxOriginals[part]
	if saved then
		return saved.Size
	end
	return part.Size
end

local connections = {}
local Rayfield = nil

local function track(connection)
	table.insert(connections, connection)
	return connection
end

local function notify(title, content)
	if Rayfield then
		pcall(function()
			Rayfield:Notify({ Title = title, Content = content, Duration = 4 })
		end)
	end
end

local overlayGui = nil

local function getOverlayGui()
	if overlayGui and overlayGui.Parent then
		return overlayGui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "ES9C_Overlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 50
	if typeof(gethui) == "function" then
		pcall(function() gui.Parent = gethui() end)
	end
	if not gui.Parent then
		pcall(function() gui.Parent = CoreGui end)
	end
	if not gui.Parent then
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	overlayGui = gui
	return gui
end

local function getCharacterParts()
	local char = player.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum and root then
		return hum, root, char
	end
	return nil
end

local statsHumanoid = nil
local defaultWalkSpeed = 16
local defaultJumpPower = 50
local defaultJumpHeight = 7.2
local defaultUseJumpPower = true

local function captureDefaults(hum)
	statsHumanoid = hum
	defaultWalkSpeed = hum.WalkSpeed
	defaultJumpPower = hum.JumpPower
	defaultJumpHeight = hum.JumpHeight
	defaultUseJumpPower = hum.UseJumpPower
end

local function enforceStats()
	local hum = getCharacterParts()
	if not hum or hum ~= statsHumanoid then return end
	if speedEnabled and hum.WalkSpeed ~= walkSpeed then
		hum.WalkSpeed = walkSpeed
	end
	if jumpEnabled then
		if not hum.UseJumpPower then
			hum.UseJumpPower = true
		end
		if hum.JumpPower ~= jumpPower then
			hum.JumpPower = jumpPower
		end
	end
end

local function restoreSpeed()
	local hum = getCharacterParts()
	if hum and hum == statsHumanoid then
		hum.WalkSpeed = defaultWalkSpeed
	end
end

local function restoreJump()
	local hum = getCharacterParts()
	if hum and hum == statsHumanoid then
		hum.UseJumpPower = defaultUseJumpPower
		hum.JumpPower = defaultJumpPower
		hum.JumpHeight = defaultJumpHeight
	end
end

local originalTransparency = setmetatable({}, { __mode = "k" })
local originalBillboard = setmetatable({}, { __mode = "k" })
local originalDisplay = setmetatable({}, { __mode = "k" })
local noclipParts = setmetatable({}, { __mode = "k" })

local function isAccessoryPart(obj)
	return obj:FindFirstAncestorOfClass("Accessory") ~= nil
end

local function applyGhostTo(obj)
	if obj:IsA("BasePart") or obj:IsA("Decal") or obj:IsA("Texture") then
		if obj.Name == "HumanoidRootPart" then return end
		local hide = ghostTransparency or (ghostHideAccessories and isAccessoryPart(obj))
		if hide then
			if originalTransparency[obj] == nil then
				originalTransparency[obj] = obj.Transparency
			end
			obj.Transparency = 1
		elseif originalTransparency[obj] ~= nil then
			obj.Transparency = originalTransparency[obj]
			originalTransparency[obj] = nil
		end
	elseif obj:IsA("BillboardGui") then
		if ghostHideName then
			if originalBillboard[obj] == nil then
				originalBillboard[obj] = obj.Enabled
			end
			obj.Enabled = false
		elseif originalBillboard[obj] ~= nil then
			obj.Enabled = originalBillboard[obj]
			originalBillboard[obj] = nil
		end
	end
end

local function applyGhostName(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if ghostHideName then
		if originalDisplay[hum] == nil then
			originalDisplay[hum] = hum.DisplayDistanceType
		end
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	elseif originalDisplay[hum] ~= nil then
		hum.DisplayDistanceType = originalDisplay[hum]
		originalDisplay[hum] = nil
	end
end

local function updateGhost()
	local char = player.Character
	if not char then return end
	for _, obj in ipairs(char:GetDescendants()) do
		applyGhostTo(obj)
	end
	applyGhostName(char)
end

local function restoreNoclip()
	for part in pairs(noclipParts) do
		if part.Parent then
			part.CanCollide = true
		end
	end
	table.clear(noclipParts)
end

local flyConnection, flyVelocity, flyGyro, flyAttachment
local flyButtons = nil
local touchUp, touchDown = false, false

local function destroyFlyButtons()
	if flyButtons then
		flyButtons:Destroy()
		flyButtons = nil
	end
	touchUp, touchDown = false, false
end

local function createFlyButtons()
	if not isMobile or flyButtons then return end
	local holder = Instance.new("Frame")
	holder.Name = "ES9C_FlyButtons"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -20, 0.5, 0)
	holder.Size = UDim2.fromOffset(70, 150)
	holder.Parent = getOverlayGui()

	local function makeButton(text, yScale, onChange)
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(0.5, yScale)
		button.Position = UDim2.fromScale(0.5, yScale)
		button.Size = UDim2.fromOffset(66, 66)
		button.BackgroundColor3 = Color3.fromRGB(45, 20, 80)
		button.BackgroundTransparency = 0.2
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 14
		button.Text = text
		button.AutoButtonColor = true
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = DEFAULT_COLOR
		stroke.Thickness = 2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				onChange(true)
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				onChange(false)
			end
		end)
		button.Parent = holder
	end

	makeButton("SUBIR", 0, function(v) touchUp = v end)
	makeButton("BAJAR", 1, function(v) touchDown = v end)
	flyButtons = holder
end

local function stopFlying()
	flying = false
	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end
	if flyVelocity then
		flyVelocity:Destroy()
		flyVelocity = nil
	end
	if flyGyro then
		flyGyro:Destroy()
		flyGyro = nil
	end
	if flyAttachment then
		flyAttachment:Destroy()
		flyAttachment = nil
	end
	destroyFlyButtons()
end

local function startFlying()
	local hum, root = getCharacterParts()
	if not hum or not root then return end
	stopFlying()
	flying = true

	flyAttachment = Instance.new("Attachment")
	flyAttachment.Name = "ES9C_FlyAttachment"
	flyAttachment.Parent = root

	flyVelocity = Instance.new("LinearVelocity")
	flyVelocity.Attachment0 = flyAttachment
	flyVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
	flyVelocity.MaxForce = math.huge
	flyVelocity.VectorVelocity = Vector3.zero
	flyVelocity.Parent = root

	flyGyro = Instance.new("AlignOrientation")
	flyGyro.Mode = Enum.OrientationAlignmentMode.OneAttachment
	flyGyro.Attachment0 = flyAttachment
	flyGyro.MaxTorque = math.huge
	flyGyro.Responsiveness = 50
	flyGyro.CFrame = root.CFrame.Rotation
	flyGyro.Parent = root

	createFlyButtons()

	local currentVelocity = Vector3.zero
	flyConnection = RunService.Heartbeat:Connect(function(dt)
		if not root.Parent or not hum.Parent or not flyVelocity or not flyVelocity.Parent then
			stopFlying()
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then return end
		local camCF = camera.CFrame
		local direction = Vector3.zero

		local moveDir = hum.MoveDirection
		if moveDir.Magnitude > 0.05 then
			local _, yaw = camCF:ToEulerAnglesYXZ()
			local localMove = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(moveDir)
			direction = camCF:VectorToWorldSpace(Vector3.new(localMove.X, 0, localMove.Z))
		end

		local typing = UserInputService:GetFocusedTextBox() ~= nil
		if touchUp or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space)) then
			direction = direction + Vector3.yAxis
		end
		if touchDown or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) then
			direction = direction - Vector3.yAxis
		end

		local goal = Vector3.zero
		if direction.Magnitude > 0.01 then
			goal = direction.Unit * flySpeed
		end
		currentVelocity = currentVelocity:Lerp(goal, math.clamp(dt * 12, 0, 1))
		flyVelocity.VectorVelocity = currentVelocity

		local look = camCF.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			flyGyro.CFrame = CFrame.lookAt(Vector3.zero, flat)
		end
	end)
end

local function setFly(state)
	flyWanted = state
	if state then
		if not flying then
			startFlying()
		end
	else
		stopFlying()
	end
end

local enemyTeamsCache = false
local enemyTeamsTime = -1

local function hasEnemyTeams()
	local now = os.clock()
	if now - enemyTeamsTime < 0.5 then
		return enemyTeamsCache
	end
	enemyTeamsTime = now
	enemyTeamsCache = false
	local myTeam = player.Team
	if myTeam == nil or player.Neutral then
		return false
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and not other.Neutral and other.Team ~= nil and other.Team ~= myTeam then
			enemyTeamsCache = true
			break
		end
	end
	return enemyTeamsCache
end

local function isTeammate(plr)
	if player.Neutral or plr.Neutral then
		return false
	end
	if player.Team == nil or plr.Team == nil then
		return false
	end
	if plr.Team ~= player.Team then
		return false
	end
	return hasEnemyTeams()
end

local function countTargets(teamCheck)
	local count = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and not (teamCheck and isTeammate(plr)) then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				count = count + 1
			end
		end
	end
	return count
end

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

local function isSeeThrough(part)
	if hitboxOriginals[part] then
		return true
	end
	if part.Transparency >= 0.9 then
		return true
	end
	return part:FindFirstAncestorOfClass("Accessory") ~= nil
end

local function hasLineOfSight(camera, targetPos, targetChar)
	if not aimbotWallCheck then return true end
	local ignore = { targetChar, camera }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local origin = camera.CFrame.Position
	for _ = 1, 8 do
		raycastParams.FilterDescendantsInstances = ignore
		local result = workspace:Raycast(origin, targetPos - origin, raycastParams)
		if not result then
			return true
		end
		if isSeeThrough(result.Instance) then
			table.insert(ignore, result.Instance)
		else
			return false
		end
	end
	return false
end

local function getTargetPart(char)
	if aimbotPart == "Torso" then
		return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
	end
	return char:FindFirstChild(aimbotPart) or char:FindFirstChild("HumanoidRootPart")
end

local function getAimPosition(part)
	local pos = part.Position
	if aimPrediction > 0 then
		local vel = part.AssemblyLinearVelocity
		if vel.Magnitude < 500 then
			pos = pos + vel * aimPrediction
		end
	end
	return pos
end

local function getAimOrigin(camera)
	if isMobile or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		return camera.ViewportSize / 2
	end
	return UserInputService:GetMouseLocation()
end

local TOGGLE_MODE = "Botón en pantalla"

local aimButton = nil
local aimButtonMode = nil
local aimButtonHeld = false
local aimToggleOn = false
local aimButtonConnections = {}
local togglePosition = nil

local function destroyAimButton()
	for _, connection in ipairs(aimButtonConnections) do
		pcall(function() connection:Disconnect() end)
	end
	table.clear(aimButtonConnections)
	if aimButton then
		aimButton:Destroy()
		aimButton = nil
	end
	aimButtonMode = nil
	aimButtonHeld = false
	aimToggleOn = false
end

local function isPressInput(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function createAimButton(mode)
	if aimButton and aimButtonMode == mode then return end
	destroyAimButton()

	local button = Instance.new("TextButton")
	button.Name = "ES9C_AimButton"
	button.Size = UDim2.fromOffset(70, 70)
	button.BackgroundColor3 = Color3.fromRGB(45, 20, 80)
	button.BackgroundTransparency = 0.2
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = DEFAULT_COLOR
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	if mode == TOGGLE_MODE then
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = togglePosition or UDim2.new(1, -135, 0.5, -90)

		local function refresh()
			button.Text = aimToggleOn and "AIM\nON" or "AIM\nOFF"
			stroke.Color = aimToggleOn and HIGH_HP_COLOR or DEFAULT_COLOR
		end
		refresh()

		local dragInput, dragStart, startPos, moved = nil, nil, nil, false

		table.insert(aimButtonConnections, button.InputBegan:Connect(function(input)
			if dragInput or not isPressInput(input) then return end
			dragInput = input
			dragStart = input.Position
			startPos = button.Position
			moved = false
		end))

		table.insert(aimButtonConnections, UserInputService.InputChanged:Connect(function(input)
			if not dragInput then return end
			local sameTouch = input == dragInput
			local mouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
			if not sameTouch and not mouseMove then return end
			local delta = input.Position - dragStart
			if not moved and Vector2.new(delta.X, delta.Y).Magnitude > 8 then
				moved = true
			end
			if moved then
				button.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
				togglePosition = button.Position
			end
		end))

		table.insert(aimButtonConnections, UserInputService.InputEnded:Connect(function(input)
			if not dragInput then return end
			if input ~= dragInput and not (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
				return
			end
			if not moved then
				aimToggleOn = not aimToggleOn
				refresh()
			end
			dragInput = nil
		end))
	else
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -100, 0.5, 0)
		button.Text = "AIM"
		table.insert(aimButtonConnections, button.InputBegan:Connect(function(input)
			if isPressInput(input) then
				aimButtonHeld = true
				stroke.Color = HIGH_HP_COLOR
			end
		end))
		table.insert(aimButtonConnections, button.InputEnded:Connect(function(input)
			if isPressInput(input) then
				aimButtonHeld = false
				stroke.Color = DEFAULT_COLOR
			end
		end))
	end

	button.Parent = getOverlayGui()
	aimButton = button
	aimButtonMode = mode
end

local function updateAimButton()
	local wantsButton = aimActivation == "Botón" or aimActivation == TOGGLE_MODE
	if wantsButton and (aimbotEnabled or silentAimEnabled) then
		createAimButton(aimActivation)
	elseif aimButton then
		destroyAimButton()
	end
end

local function isAimKeyDown()
	if aimActivation == "Siempre" then
		return true
	end
	if aimActivation == "Botón" then
		return aimButtonHeld
	end
	if aimActivation == TOGGLE_MODE then
		return aimToggleOn
	end
	if isMobile then
		return true
	end
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	if aimActivation == "Click Derecho" then
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.Q)
end

local function evaluateTarget(camera, origin, plr, limit)
	if plr == player or (aimbotTeamCheck and isTeammate(plr)) then
		return nil
	end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or char:FindFirstChildOfClass("ForceField") then
		return nil
	end
	local part = getTargetPart(char)
	if not part then
		return nil
	end
	local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
	if not onScreen or screenPos.Z <= 0 then
		return nil
	end
	local d = (Vector2.new(screenPos.X, screenPos.Y) - origin).Magnitude
	if d > limit then
		return nil
	end
	if not hasLineOfSight(camera, part.Position, char) then
		return nil
	end
	return part, d
end

local lockedTarget = nil

local function findTarget(camera, origin, keyDown)
	if aimSticky and keyDown and lockedTarget and lockedTarget.Parent then
		local part = evaluateTarget(camera, origin, lockedTarget, aimbotFOV)
		if part then
			return part
		end
	end
	local bestPlr, bestPart, bestDist = nil, nil, aimbotFOV
	for _, plr in ipairs(Players:GetPlayers()) do
		local part, d = evaluateTarget(camera, origin, plr, bestDist)
		if part then
			bestPlr, bestPart, bestDist = plr, part, d
		end
	end
	lockedTarget = keyDown and bestPlr or nil
	return bestPart
end

local carryX, carryY = 0, 0

local function sendMouse(x, y)
	x, y = x + carryX, y + carryY
	local ix, iy = math.round(x), math.round(y)
	carryX, carryY = x - ix, y - iy
	if ix ~= 0 or iy ~= 0 then
		pcall(moveMouse, ix, iy)
	end
end

local MOUSE_RAD_X = 0.002 * math.pi
local MOUSE_RAD_Y = 0.0015 * math.pi

local function aimWithCamera(camera, aimPos, alpha)
	local cf = camera.CFrame
	camera.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, aimPos), alpha)
end

local function aimWithCursor(camera, origin, aimPos, alpha)
	local screenPos = camera:WorldToViewportPoint(aimPos)
	sendMouse((screenPos.X - origin.X) * alpha, (screenPos.Y - origin.Y) * alpha)
end

local function aimWithLockedMouse(camera, aimPos, alpha)
	local cf = camera.CFrame
	local look = cf.LookVector
	local dir = aimPos - cf.Position
	if dir.Magnitude < 0.01 then return end
	dir = dir.Unit
	local curYaw = math.atan2(-look.X, -look.Z)
	local curPitch = math.asin(math.clamp(look.Y, -1, 1))
	local goalYaw = math.atan2(-dir.X, -dir.Z)
	local goalPitch = math.asin(math.clamp(dir.Y, -1, 1))
	local dYaw = (goalYaw - curYaw + math.pi) % (2 * math.pi) - math.pi
	local dPitch = goalPitch - curPitch
	local sens = UserInputService.MouseDeltaSensitivity
	if not sens or sens <= 0 then
		sens = 1
	end
	sendMouse(-dYaw / (MOUSE_RAD_X * sens) * alpha, -dPitch / (MOUSE_RAD_Y * sens) * alpha)
end

local function resolveAimMethod()
	if not moveMouse or aimMethod == "Cámara" then
		return "camera"
	end
	if isMobile then
		return aimMethod == "Ratón" and "lockedMouse" or "camera"
	end
	local locked = UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default
	if aimMethod == "Ratón" then
		return locked and "lockedMouse" or "cursor"
	end
	return locked and "camera" or "cursor"
end

local silentHooked = false
local silentTargetPart = nil
local silentTargetPos = nil
local lastCameraPos = Vector3.zero
local lastRootPos = nil
local aimRayDirection = nil
local aimCamera = nil
local aimOriginPos = Vector2.zero
local aimOriginGui = Vector2.zero

local function shouldRedirect(origin, dir)
	if not silentAimEnabled or not silentTargetPos or not aimRayDirection then
		return false
	end
	if dir.Magnitude < 1 then
		return false
	end
	local near = (origin - lastCameraPos).Magnitude < 30 or (lastRootPos ~= nil and (origin - lastRootPos).Magnitude < 30)
	if not near then
		return false
	end
	local unit = dir.Unit
	return unit:Dot(aimRayDirection) > 0.8 or unit:Dot((silentTargetPos - origin).Unit) > 0.8
end

local function setupSilentAim()
	if silentHooked then return true end
	if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then
		return false
	end
	local wrap = (typeof(newcclosure) == "function" and newcclosure) or function(f) return f end
	local isCaller = (typeof(checkcaller) == "function" and checkcaller) or function() return false end

	local ok = pcall(function()
		local oldIndex
		oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
			if silentAimEnabled and silentTargetPos and self == mouse and not isCaller() then
				if key == "Hit" then
					local look = silentTargetPos - lastCameraPos
					if look.Magnitude > 0.01 then
						return CFrame.new(silentTargetPos, silentTargetPos + look.Unit)
					end
					return CFrame.new(silentTargetPos)
				elseif key == "Target" then
					return silentTargetPart
				elseif key == "UnitRay" then
					local look = silentTargetPos - lastCameraPos
					if look.Magnitude > 0.01 then
						return Ray.new(lastCameraPos, look.Unit)
					end
				end
			end
			return oldIndex(self, key)
		end))

		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			local method = getnamecallmethod()
			if silentAimEnabled and silentTargetPos and not isCaller() then
				if self == workspace then
					if method == "Raycast" then
						local count = select("#", ...)
						local args = { ... }
						local origin, dir = args[1], args[2]
						if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and shouldRedirect(origin, dir) then
							args[2] = (silentTargetPos - origin).Unit * dir.Magnitude
							return oldNamecall(self, table.unpack(args, 1, count))
						end
					elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
						local count = select("#", ...)
						local args = { ... }
						local ray = args[1]
						if typeof(ray) == "Ray" and shouldRedirect(ray.Origin, ray.Direction) then
							args[1] = Ray.new(ray.Origin, (silentTargetPos - ray.Origin).Unit * ray.Direction.Magnitude)
							return oldNamecall(self, table.unpack(args, 1, count))
						end
					end
				elseif aimCamera and self == aimCamera and (method == "ScreenPointToRay" or method == "ViewportPointToRay") then
					local x, y = ...
					local ref = (method == "ScreenPointToRay") and aimOriginGui or aimOriginPos
					if type(x) == "number" and type(y) == "number" and (Vector2.new(x, y) - ref).Magnitude < 4 then
						local ray = oldNamecall(self, ...)
						if typeof(ray) == "Ray" then
							return Ray.new(ray.Origin, (silentTargetPos - ray.Origin).Unit)
						end
						return ray
					end
				end
			end
			return oldNamecall(self, ...)
		end))
	end)

	silentHooked = ok
	return ok
end

local fovFrame = Instance.new("Frame")
fovFrame.Name = "ES9C_FOV"
fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fovFrame.BackgroundTransparency = 1
fovFrame.BorderSizePixel = 0
fovFrame.Visible = false
local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovFrame
local fovStroke = Instance.new("UIStroke")
fovStroke.Color = DEFAULT_COLOR
fovStroke.Thickness = 1.5
fovStroke.Parent = fovFrame
fovFrame.Parent = getOverlayGui()

local function updateFovCircle(origin)
	if not fovFrame or not fovFrame.Parent then
		return
	end
	local visible = showFov and (aimbotEnabled or silentAimEnabled)
	fovFrame.Visible = visible
	if visible then
		fovFrame.Position = UDim2.fromOffset(origin.X, origin.Y)
		fovFrame.Size = UDim2.fromOffset(aimbotFOV * 2, aimbotFOV * 2)
	end
end

local function clearSilentTarget()
	silentTargetPart, silentTargetPos = nil, nil
end

local function aimStep(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	aimCamera = camera
	local origin = getAimOrigin(camera)
	aimOriginPos = origin
	local inset = GuiService:GetGuiInset()
	aimOriginGui = origin - inset
	updateFovCircle(origin)
	updateAimButton()

	lastCameraPos = camera.CFrame.Position
	local _, root = getCharacterParts()
	lastRootPos = root and root.Position or nil

	if not aimbotEnabled and not silentAimEnabled then
		clearSilentTarget()
		aimRayDirection = nil
		lockedTarget = nil
		carryX, carryY = 0, 0
		return
	end

	local keyDown = isAimKeyDown()
	if not keyDown then
		lockedTarget = nil
		carryX, carryY = 0, 0
	end

	local target = findTarget(camera, origin, keyDown)
	aimRayDirection = camera:ViewportPointToRay(origin.X, origin.Y).Direction.Unit

	if silentAimEnabled and target then
		silentTargetPart, silentTargetPos = target, getAimPosition(target)
	else
		clearSilentTarget()
	end

	if not target or not keyDown then return end

	local aimPos = getAimPosition(target)
	local method = resolveAimMethod()

	if aimbotEnabled then
		local alpha = 1
		if aimbotSmooth > 0 then
			alpha = math.clamp(1 - aimbotSmooth ^ (dt * 60), 0.02, 1)
		end
		if method == "cursor" then
			aimWithCursor(camera, origin, aimPos, alpha)
		elseif method == "lockedMouse" then
			aimWithLockedMouse(camera, aimPos, alpha)
		else
			aimWithCamera(camera, aimPos, alpha)
		end
	elseif silentAimEnabled and not silentHooked and moveMouse and not isMobile then
		if method == "cursor" then
			aimWithCursor(camera, origin, aimPos, 1)
		else
			aimWithLockedMouse(camera, aimPos, 1)
		end
	end
end

local espObjects = {}

local function makeStrokeFrame(parent, color, thickness, transparency)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Parent = frame
	frame.Parent = parent
	return frame, stroke
end

local function makeLabel(parent, color, size)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.Text = ""
	label.Parent = parent
	return label
end

local function createEspFor(plr)
	local gui = getOverlayGui()

	local holder = Instance.new("Frame")
	holder.Name = "ES9C_ESP_" .. plr.Name
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Visible = false
	holder.Parent = gui

	local outline = makeStrokeFrame(holder, Color3.new(0, 0, 0), 3, 0.3)
	local box, boxStroke = makeStrokeFrame(holder, DEFAULT_COLOR, 1.5, 0)

	local nameLabel = makeLabel(holder, Color3.new(1, 1, 1), 13)
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.new(0.5, 0, 0, -3)
	nameLabel.Size = UDim2.fromOffset(240, 16)

	local distLabel = makeLabel(holder, Color3.fromRGB(200, 200, 255), 12)
	distLabel.AnchorPoint = Vector2.new(0.5, 0)
	distLabel.Position = UDim2.new(0.5, 0, 1, 3)
	distLabel.Size = UDim2.fromOffset(240, 14)

	local healthLabel = makeLabel(holder, HIGH_HP_COLOR, 12)
	healthLabel.AnchorPoint = Vector2.new(0, 0)
	healthLabel.Position = UDim2.new(1, 5, 0, 0)
	healthLabel.Size = UDim2.fromOffset(80, 14)
	healthLabel.TextXAlignment = Enum.TextXAlignment.Left

	local healthBg = Instance.new("Frame")
	healthBg.AnchorPoint = Vector2.new(1, 0)
	healthBg.Position = UDim2.new(0, -4, 0, 0)
	healthBg.Size = UDim2.new(0, 4, 1, 0)
	healthBg.BackgroundColor3 = Color3.new(0, 0, 0)
	healthBg.BackgroundTransparency = 0.3
	healthBg.BorderSizePixel = 0
	healthBg.Parent = holder

	local healthFill = Instance.new("Frame")
	healthFill.AnchorPoint = Vector2.new(0, 1)
	healthFill.Position = UDim2.fromScale(0, 1)
	healthFill.Size = UDim2.fromScale(1, 1)
	healthFill.BackgroundColor3 = HIGH_HP_COLOR
	healthFill.BorderSizePixel = 0
	healthFill.Parent = healthBg

	local tracer = Instance.new("Frame")
	tracer.Name = "ES9C_Tracer_" .. plr.Name
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.BackgroundColor3 = DEFAULT_COLOR
	tracer.BorderSizePixel = 0
	tracer.Visible = false
	tracer.Parent = gui

	local obj = {
		frame = holder,
		outline = outline,
		box = box,
		boxStroke = boxStroke,
		name = nameLabel,
		dist = distLabel,
		health = healthLabel,
		healthBg = healthBg,
		healthFill = healthFill,
		tracer = tracer,
		chams = nil,
	}
	espObjects[plr] = obj
	return obj
end

local function hideChams(obj)
	if obj.chams then
		obj.chams.Enabled = false
	end
end

local function updateChams(obj, char, color)
	if not espShowChams then
		hideChams(obj)
		return
	end
	if not obj.chams or obj.chams.Parent ~= char then
		if obj.chams then
			obj.chams:Destroy()
		end
		local highlight = Instance.new("Highlight")
		highlight.Name = "ES9C_Chams"
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillTransparency = 0.6
		highlight.OutlineTransparency = 0
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.Adornee = char
		highlight.Parent = char
		obj.chams = highlight
	end
	obj.chams.FillColor = color
	obj.chams.Enabled = true
end

local function hideEsp(obj)
	obj.frame.Visible = false
	obj.tracer.Visible = false
	hideChams(obj)
end

local function removeEsp(plr)
	local obj = espObjects[plr]
	if not obj then return end
	espObjects[plr] = nil
	pcall(function() obj.frame:Destroy() end)
	pcall(function() obj.tracer:Destroy() end)
	if obj.chams then
		pcall(function() obj.chams:Destroy() end)
	end
end

local function clearEsp()
	for plr in pairs(espObjects) do
		removeEsp(plr)
	end
end

local function drawEsp(obj, plr, camera)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not (hum and hrp and head) or hum.Health <= 0 or (espTeamCheck and isTeammate(plr)) then
		hideEsp(obj)
		return
	end

	local camPos = camera.CFrame.Position
	local hrpPos = hrp.Position
	local dist = (camPos - hrpPos).Magnitude
	if dist > espMaxDistance then
		hideEsp(obj)
		return
	end

	local color = DEFAULT_COLOR
	if plr.Team then
		color = plr.TeamColor.Color
	end

	updateChams(obj, char, color)

	local center, onScreen = camera:WorldToViewportPoint(hrpPos)
	if not onScreen or center.Z <= 0 then
		obj.frame.Visible = false
		obj.tracer.Visible = false
		return
	end

	local bottomOffset = getOriginalSize(hrp).Y / 2 + hum.HipHeight
	if hum.RigType == Enum.HumanoidRigType.R6 then
		bottomOffset = 3
	end
	local topScreen = camera:WorldToViewportPoint(head.Position + Vector3.new(0, getOriginalSize(head).Y / 2 + 0.25, 0))
	local bottomScreen = camera:WorldToViewportPoint(hrpPos - Vector3.new(0, bottomOffset, 0))

	local h = math.max(math.abs(bottomScreen.Y - topScreen.Y), 8)
	local w = h * 0.6
	local cx = center.X
	local x = cx - w / 2
	local y = math.min(topScreen.Y, bottomScreen.Y)

	local health, maxHealth = hum.Health, hum.MaxHealth
	local pct = 1
	if maxHealth > 0 and maxHealth < math.huge then
		pct = math.clamp(health / maxHealth, 0, 1)
	end
	if pct ~= pct then
		pct = 1
	end
	local hpColor = LOW_HP_COLOR:Lerp(HIGH_HP_COLOR, pct)
	local hpText = "INF"
	if health < 1e9 then
		hpText = tostring(math.floor(health)) .. " HP"
	end

	local displayName = plr.DisplayName
	if displayName == nil or displayName == "" then
		displayName = plr.Name
	end

	obj.frame.Position = UDim2.fromOffset(x, y)
	obj.frame.Size = UDim2.fromOffset(w, h)
	obj.frame.Visible = true

	obj.box.Visible = espShowBox
	obj.outline.Visible = espShowBox
	obj.boxStroke.Color = color

	obj.name.Visible = espShowName
	if espShowName then
		obj.name.Text = displayName
		obj.name.TextColor3 = color
	end

	obj.health.Visible = espShowHealth
	obj.healthBg.Visible = espShowHealth
	if espShowHealth then
		obj.health.Text = hpText
		obj.health.TextColor3 = hpColor
		obj.healthFill.Size = UDim2.fromScale(1, pct)
		obj.healthFill.BackgroundColor3 = hpColor
	end

	obj.dist.Visible = espShowDist
	if espShowDist then
		obj.dist.Text = tostring(math.floor(dist)) .. " studs"
	end

	obj.tracer.Visible = espShowTracer
	if espShowTracer then
		local viewport = camera.ViewportSize
		local from = Vector2.new(viewport.X / 2, viewport.Y)
		local to = Vector2.new(cx, y + h)
		local delta = to - from
		local mid = (from + to) / 2
		obj.tracer.Position = UDim2.fromOffset(mid.X, mid.Y)
		obj.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
		obj.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		obj.tracer.BackgroundColor3 = color
	end
end

local function espStep()
	if not espEnabled then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local obj = espObjects[plr]
			if not obj or not obj.frame.Parent then
				if obj then
					removeEsp(plr)
				end
				local created, result = pcall(createEspFor, plr)
				obj = created and result or nil
			end
			if obj then
				local ok = pcall(drawEsp, obj, plr, camera)
				if not ok then
					pcall(hideEsp, obj)
				end
			end
		end
	end
end

local function onCharacterAdded(char)
	stopFlying()
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root or player.Character ~= char then return end
	captureDefaults(hum)
	if flyWanted then
		startFlying()
	end
	updateGhost()
	track(char.DescendantAdded:Connect(function(obj)
		if ghostTransparency or ghostHideAccessories or ghostHideName then
			task.defer(function()
				if obj.Parent and player.Character == char then
					applyGhostTo(obj)
				end
			end)
		end
	end))
end

track(player.CharacterAdded:Connect(onCharacterAdded))
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

track(RunService.Heartbeat:Connect(enforceStats))

track(RunService.Stepped:Connect(function()
	if not ghostNoCollide then return end
	local char = player.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			noclipParts[part] = true
			part.CanCollide = false
		end
	end
end))

local function restoreHitbox(part)
	local saved = hitboxOriginals[part]
	hitboxOriginals[part] = nil
	if not saved or not part.Parent then return end
	pcall(function()
		part.Size = saved.Size
		part.Transparency = saved.Transparency
		part.CanCollide = saved.CanCollide
		part.Color = saved.Color
		part.Material = saved.Material
	end)
end

local function restoreAllHitboxes()
	for part in pairs(hitboxOriginals) do
		restoreHitbox(part)
	end
end

local function applyHitbox(part)
	if not hitboxOriginals[part] then
		hitboxOriginals[part] = {
			Size = part.Size,
			Transparency = part.Transparency,
			CanCollide = part.CanCollide,
			Color = part.Color,
			Material = part.Material,
		}
	end
	local saved = hitboxOriginals[part]
	local goalSize = Vector3.new(hitboxSize, hitboxSize, hitboxSize)
	if part.Size ~= goalSize then
		part.Size = goalSize
	end
	if part.Transparency ~= hitboxTransparency then
		part.Transparency = hitboxTransparency
	end
	if part.CanCollide then
		part.CanCollide = false
	end
	if hitboxShowColor then
		if part.Color ~= DEFAULT_COLOR then
			part.Color = DEFAULT_COLOR
		end
		if part.Material ~= Enum.Material.ForceField then
			part.Material = Enum.Material.ForceField
		end
	else
		if part.Color ~= saved.Color then
			part.Color = saved.Color
		end
		if part.Material ~= saved.Material then
			part.Material = saved.Material
		end
	end
end

local function hitboxStep()
	if not hitboxEnabled then
		if next(hitboxOriginals) then
			restoreAllHitboxes()
		end
		return
	end
	local active = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and not (hitboxTeamCheck and isTeammate(plr)) then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local part = char and char:FindFirstChild(hitboxPart)
			if hum and hum.Health > 0 and part and part:IsA("BasePart") then
				active[part] = true
				pcall(applyHitbox, part)
			end
		end
	end
	for part in pairs(hitboxOriginals) do
		if not active[part] then
			restoreHitbox(part)
		end
	end
end

track(RunService.Stepped:Connect(hitboxStep))

track(RunService.RenderStepped:Connect(espStep))

track(Players.PlayerRemoving:Connect(removeEsp))

pcall(function() RunService:UnbindFromRenderStep(AIM_BIND_NAME) end)
RunService:BindToRenderStep(AIM_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, aimStep)

local function unload()
	aimbotEnabled = false
	silentAimEnabled = false
	silentTargetPart, silentTargetPos = nil, nil
	espEnabled = false
	flyWanted = false
	stopFlying()
	destroyAimButton()

	ghostTransparency = false
	ghostHideName = false
	ghostHideAccessories = false
	ghostNoCollide = false
	pcall(updateGhost)
	pcall(restoreNoclip)

	hitboxEnabled = false
	pcall(restoreAllHitboxes)

	if speedEnabled then
		speedEnabled = false
		pcall(restoreSpeed)
	end
	if jumpEnabled then
		jumpEnabled = false
		pcall(restoreJump)
	end

	pcall(function() RunService:UnbindFromRenderStep(AIM_BIND_NAME) end)
	for _, connection in ipairs(connections) do
		pcall(function() connection:Disconnect() end)
	end
	table.clear(connections)

	clearEsp()
	if overlayGui then
		overlayGui:Destroy()
		overlayGui = nil
	end
	fovFrame = nil

	if env.ES9C_Unload == unload then
		env.ES9C_Unload = nil
	end
	if Rayfield then
		pcall(function() Rayfield:Destroy() end)
	end
end

env.ES9C_Unload = unload

local function loadRayfield()
	local sources = {
		"https://sirius.menu/rayfield",
		"https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua",
	}
	for _, url in ipairs(sources) do
		local ok, lib = pcall(function()
			return loadstring(game:HttpGet(url))()
		end)
		if ok and type(lib) == "table" then
			return lib
		end
	end
	return nil
end

Rayfield = loadRayfield()
if not Rayfield then
	warn("[ES9C] No se pudo cargar Rayfield. Revisa tu conexión o tu executor.")
	return
end

local Window = Rayfield:CreateWindow({
	Name = "ES9C",
	Icon = LOGO_ID,
	LoadingTitle = "ES9C Loading...",
	LoadingSubtitle = "by Scar",
	Theme = "Amethyst",
	ToggleUIKeybind = "K",
	DisableRayfieldPrompts = false,
	DisableBuildWarnings = true,
	ConfigurationSaving = { Enabled = false },
	Discord = { Enabled = false },
	KeySystem = false,
})

local MainTab = Window:CreateTab("Main", "home")

MainTab:CreateSection("Movimiento")

MainTab:CreateToggle({
	Name = "Activar Velocidad",
	CurrentValue = speedEnabled,
	Callback = function(state)
		speedEnabled = state
		if not state then
			restoreSpeed()
		end
	end,
})

MainTab:CreateSlider({
	Name = "Velocidad",
	Range = { 0, 250 },
	Increment = 1,
	Suffix = "studs",
	CurrentValue = walkSpeed,
	Callback = function(value)
		walkSpeed = value
	end,
})

MainTab:CreateToggle({
	Name = "Activar Salto",
	CurrentValue = jumpEnabled,
	Callback = function(state)
		jumpEnabled = state
		if not state then
			restoreJump()
		end
	end,
})

MainTab:CreateSlider({
	Name = "Salto",
	Range = { 0, 300 },
	Increment = 1,
	Suffix = "power",
	CurrentValue = jumpPower,
	Callback = function(value)
		jumpPower = value
	end,
})

MainTab:CreateSection("Vuelo")

local FlyToggle = MainTab:CreateToggle({
	Name = "Vuelo",
	CurrentValue = false,
	Callback = function(state)
		setFly(state)
	end,
})

MainTab:CreateSlider({
	Name = "Velocidad de Vuelo",
	Range = { 10, 300 },
	Increment = 5,
	Suffix = "studs/s",
	CurrentValue = flySpeed,
	Callback = function(value)
		flySpeed = value
	end,
})

if not isMobile then
	MainTab:CreateKeybind({
		Name = "Tecla de Vuelo",
		CurrentKeybind = "F",
		HoldToInteract = false,
		Callback = function()
			if UserInputService:GetFocusedTextBox() then return end
			local newState = not flyWanted
			setFly(newState)
			pcall(function() FlyToggle:Set(newState) end)
		end,
	})
end

local AimbotTab = Window:CreateTab("Aimbot", "crosshair")

AimbotTab:CreateSection("Aimbot")

AimbotTab:CreateToggle({
	Name = "Aimbot",
	CurrentValue = aimbotEnabled,
	Callback = function(state)
		aimbotEnabled = state
	end,
})

AimbotTab:CreateToggle({
	Name = "Silent Aim",
	CurrentValue = silentAimEnabled,
	Callback = function(state)
		silentAimEnabled = state
		if state and not setupSilentAim() then
			if moveMouse then
				notify("Silent Aim", "Tu executor no soporta hookmetamethod. Se usará el modo de ratón.")
			else
				notify("Silent Aim", "Tu executor no soporta Silent Aim.")
			end
		end
	end,
})

AimbotTab:CreateDropdown({
	Name = "Activación",
	Options = isMobile and { "Siempre", "Botón", TOGGLE_MODE } or { "Q", "Click Derecho", "Siempre", TOGGLE_MODE },
	CurrentOption = { aimActivation },
	MultipleOptions = false,
	Callback = function(option)
		local value = option
		if type(option) == "table" then
			value = option[1]
		end
		if value then
			aimActivation = value
		end
	end,
})

AimbotTab:CreateDropdown({
	Name = "Parte Objetivo",
	Options = { "Head", "Torso", "HumanoidRootPart" },
	CurrentOption = { aimbotPart },
	MultipleOptions = false,
	Callback = function(option)
		local value = option
		if type(option) == "table" then
			value = option[1]
		end
		if value then
			aimbotPart = value
		end
	end,
})

AimbotTab:CreateToggle({
	Name = "Team Check",
	CurrentValue = aimbotTeamCheck,
	Callback = function(state)
		aimbotTeamCheck = state
	end,
})

AimbotTab:CreateToggle({
	Name = "Wall Check",
	CurrentValue = aimbotWallCheck,
	Callback = function(state)
		aimbotWallCheck = state
	end,
})

AimbotTab:CreateDropdown({
	Name = "Método",
	Options = { "Auto", "Cámara", "Ratón" },
	CurrentOption = { aimMethod },
	MultipleOptions = false,
	Callback = function(option)
		local value = option
		if type(option) == "table" then
			value = option[1]
		end
		if value then
			aimMethod = value
			if value == "Ratón" and not moveMouse then
				notify("Aimbot", "Tu executor no soporta mousemoverel. Se usará la cámara.")
			end
		end
	end,
})

AimbotTab:CreateToggle({
	Name = "Fijar Objetivo",
	CurrentValue = aimSticky,
	Callback = function(state)
		aimSticky = state
		if not state then
			lockedTarget = nil
		end
	end,
})

AimbotTab:CreateSlider({
	Name = "Predicción",
	Range = { 0, 300 },
	Increment = 10,
	Suffix = "ms",
	CurrentValue = math.floor(aimPrediction * 1000),
	Callback = function(value)
		aimPrediction = math.clamp(value / 1000, 0, 0.3)
	end,
})

AimbotTab:CreateSection("FOV")

AimbotTab:CreateToggle({
	Name = "Mostrar FOV",
	CurrentValue = showFov,
	Callback = function(state)
		showFov = state
	end,
})

AimbotTab:CreateSlider({
	Name = "FOV",
	Range = { 50, 600 },
	Increment = 5,
	Suffix = "px",
	CurrentValue = aimbotFOV,
	Callback = function(value)
		aimbotFOV = value
	end,
})

AimbotTab:CreateSlider({
	Name = "Suavizado",
	Range = { 0, 90 },
	Increment = 1,
	Suffix = "%",
	CurrentValue = math.floor(aimbotSmooth * 100),
	Callback = function(value)
		aimbotSmooth = math.clamp(value / 100, 0, 0.9)
	end,
})

local EspTab = Window:CreateTab("ESP", "eye")

EspTab:CreateSection("ESP")

EspTab:CreateToggle({
	Name = "Activar ESP",
	CurrentValue = espEnabled,
	Callback = function(state)
		espEnabled = state
		if state then
			notify("ESP", "Activado. Jugadores visibles: " .. tostring(countTargets(espTeamCheck)))
		else
			clearEsp()
		end
	end,
})

EspTab:CreateToggle({
	Name = "Team Check",
	CurrentValue = espTeamCheck,
	Callback = function(state)
		espTeamCheck = state
	end,
})

EspTab:CreateToggle({ Name = "Caja", CurrentValue = espShowBox, Callback = function(v) espShowBox = v end })
EspTab:CreateToggle({ Name = "Nombre", CurrentValue = espShowName, Callback = function(v) espShowName = v end })
EspTab:CreateToggle({ Name = "Vida", CurrentValue = espShowHealth, Callback = function(v) espShowHealth = v end })
EspTab:CreateToggle({ Name = "Distancia", CurrentValue = espShowDist, Callback = function(v) espShowDist = v end })
EspTab:CreateToggle({ Name = "Tracer", CurrentValue = espShowTracer, Callback = function(v) espShowTracer = v end })

EspTab:CreateToggle({
	Name = "Chams (Resaltar)",
	CurrentValue = espShowChams,
	Callback = function(v)
		espShowChams = v
		if not v then
			for _, obj in pairs(espObjects) do
				hideChams(obj)
			end
		end
	end,
})

EspTab:CreateSlider({
	Name = "Distancia Máxima",
	Range = { 100, 5000 },
	Increment = 50,
	Suffix = "studs",
	CurrentValue = espMaxDistance,
	Callback = function(value)
		espMaxDistance = value
	end,
})

local HitboxTab = Window:CreateTab("Hitbox", "box")

HitboxTab:CreateSection("Hitbox Expander")

HitboxTab:CreateToggle({
	Name = "Activar Hitbox",
	CurrentValue = hitboxEnabled,
	Callback = function(state)
		hitboxEnabled = state
		if state then
			notify("Hitbox", "Activado. Jugadores afectados: " .. tostring(countTargets(hitboxTeamCheck)))
		else
			restoreAllHitboxes()
		end
	end,
})

HitboxTab:CreateDropdown({
	Name = "Parte",
	Options = { "HumanoidRootPart", "Head" },
	CurrentOption = { hitboxPart },
	MultipleOptions = false,
	Callback = function(option)
		local value = option
		if type(option) == "table" then
			value = option[1]
		end
		if value and value ~= hitboxPart then
			restoreAllHitboxes()
			hitboxPart = value
		end
	end,
})

HitboxTab:CreateSlider({
	Name = "Tamaño",
	Range = { 2, 50 },
	Increment = 1,
	Suffix = "studs",
	CurrentValue = hitboxSize,
	Callback = function(value)
		hitboxSize = value
	end,
})

HitboxTab:CreateSlider({
	Name = "Transparencia",
	Range = { 0, 100 },
	Increment = 5,
	Suffix = "%",
	CurrentValue = math.floor(hitboxTransparency * 100),
	Callback = function(value)
		hitboxTransparency = math.clamp(value / 100, 0, 1)
	end,
})

HitboxTab:CreateToggle({
	Name = "Colorear Hitbox",
	CurrentValue = hitboxShowColor,
	Callback = function(state)
		hitboxShowColor = state
	end,
})

HitboxTab:CreateToggle({
	Name = "Team Check",
	CurrentValue = hitboxTeamCheck,
	Callback = function(state)
		hitboxTeamCheck = state
	end,
})

local GhostTab = Window:CreateTab("Ghost", "ghost")

GhostTab:CreateSection("Opciones Ghost")

GhostTab:CreateToggle({
	Name = "Invisibilidad Total",
	CurrentValue = false,
	Callback = function(v)
		ghostTransparency = v
		updateGhost()
	end,
})

GhostTab:CreateToggle({
	Name = "Sin Colisiones (Noclip)",
	CurrentValue = false,
	Callback = function(v)
		ghostNoCollide = v
		if not v then
			restoreNoclip()
		end
	end,
})

GhostTab:CreateToggle({
	Name = "Ocultar Nombres",
	CurrentValue = false,
	Callback = function(v)
		ghostHideName = v
		updateGhost()
	end,
})

GhostTab:CreateToggle({
	Name = "Ocultar Accesorios",
	CurrentValue = false,
	Callback = function(v)
		ghostHideAccessories = v
		updateGhost()
	end,
})

local SettingsTab = Window:CreateTab("Ajustes", "settings")

SettingsTab:CreateSection("Script")

SettingsTab:CreateButton({
	Name = "Destruir Script",
	Callback = function()
		unload()
	end,
})

notify("ES9C", "Script cargado. Pulsa K para mostrar u ocultar el menú.")
