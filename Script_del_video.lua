-- ============================================
-- SCRIPT HUB - Prediction Toggle + Team Fix
-- ============================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Estados
local upEnabled = false
local noclipEnabled = false
local espEnabled = false
local fireEnabled = false
local predictionEnabled = true   -- Toggle de predicción

local platforms = {}
local PLATFORM_LIFETIME = 10
local currentSpeed = 16
local minSpeed, maxSpeed = 16, 200

-- FOV & Predict
local AIM_FOV = 35
local MAX_AIM_DISTANCE = 500
local PREDICTION_STRENGTH = 0.14
local showFovCircle = true

local espFolder = Instance.new("Folder")
espFolder.Name = "ESP_Folder"
espFolder.Parent = CoreGui

-- ============================================
-- UI
-- ============================================

local function CreateUI()
	pcall(function()
		if CoreGui:FindFirstChild("ScriptHub") then CoreGui.ScriptHub:Destroy() end
		if gethui and gethui():FindFirstChild("ScriptHub") then gethui().ScriptHub:Destroy() end
	end)

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "ScriptHub"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 999999
	ScreenGui.IgnoreGuiInset = true
	if gethui then ScreenGui.Parent = gethui() else ScreenGui.Parent = CoreGui end

	local MainFrame = Instance.new("Frame")
	MainFrame.Size = UDim2.new(0, 260, 0, 560)
	MainFrame.Position = UDim2.new(0, 20, 0.5, -280)
	MainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	MainFrame.BorderSizePixel = 0
	MainFrame.Parent = ScreenGui
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

	local stroke = Instance.new("UIStroke", MainFrame)
	stroke.Color = Color3.fromRGB(55, 55, 75)
	stroke.Thickness = 1.5

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, 0, 0, 38)
	Title.BackgroundColor3 = Color3.fromRGB(28, 28, 38)
	Title.BorderSizePixel = 0
	Title.Text = "SCRIPT HUB"
	Title.TextColor3 = Color3.fromRGB(255, 255, 255)
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 17
	Title.Parent = MainFrame
	Instance.new("UICorner", Title).CornerRadius = UDim.new(0, 12)

	local function CreateToggle(name, y)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.88, 0, 0, 30)
		btn.Position = UDim2.new(0.06, 0, 0, y)
		btn.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		btn.BorderSizePixel = 0
		btn.Text = name .. "  [OFF]"
		btn.TextColor3 = Color3.fromRGB(200, 200, 210)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 13
		btn.Parent = MainFrame
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		return btn
	end

	local UpButton = CreateToggle("UP", 46)
	local NoclipButton = CreateToggle("NOCLIP", 82)
	local EspButton = CreateToggle("ESP", 118)
	local FireButton = CreateToggle("FIRE", 154)
	local PredictionButton = CreateToggle("PREDICTION", 190)

	-- Speed
	local SpeedLabel = Instance.new("TextLabel")
	SpeedLabel.Size = UDim2.new(0.88, 0, 0, 15)
	SpeedLabel.Position = UDim2.new(0.06, 0, 0, 230)
	SpeedLabel.BackgroundTransparency = 1
	SpeedLabel.Text = "Speed: 16"
	SpeedLabel.TextColor3 = Color3.fromRGB(180, 180, 190)
	SpeedLabel.Font = Enum.Font.Gotham
	SpeedLabel.TextSize = 12
	SpeedLabel.TextXAlignment = Enum.TextXAlignment.Left
	SpeedLabel.Parent = MainFrame

	local SliderBg = Instance.new("Frame")
	SliderBg.Size = UDim2.new(0.88, 0, 0, 7)
	SliderBg.Position = UDim2.new(0.06, 0, 0, 248)
	SliderBg.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
	SliderBg.BorderSizePixel = 0
	SliderBg.Parent = MainFrame
	Instance.new("UICorner", SliderBg).CornerRadius = UDim.new(1, 0)

	local SliderFill = Instance.new("Frame")
	SliderFill.Size = UDim2.new(0, 0, 1, 0)
	SliderFill.BackgroundColor3 = Color3.fromRGB(70, 130, 255)
	SliderFill.BorderSizePixel = 0
	SliderFill.Parent = SliderBg
	Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

	local SliderButton = Instance.new("TextButton")
	SliderButton.Size = UDim2.new(0, 14, 0, 14)
	SliderButton.Position = UDim2.new(0, -7, 0.5, -7)
	SliderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	SliderButton.Text = ""
	SliderButton.Parent = SliderBg
	Instance.new("UICorner", SliderButton).CornerRadius = UDim.new(1, 0)

	-- FOV
	local FovLabel = Instance.new("TextLabel")
	FovLabel.Size = UDim2.new(0.88, 0, 0, 15)
	FovLabel.Position = UDim2.new(0.06, 0, 0, 270)
	FovLabel.BackgroundTransparency = 1
	FovLabel.Text = "FOV: 35°"
	FovLabel.TextColor3 = Color3.fromRGB(180, 180, 190)
	FovLabel.Font = Enum.Font.Gotham
	FovLabel.TextSize = 12
	FovLabel.TextXAlignment = Enum.TextXAlignment.Left
	FovLabel.Parent = MainFrame

	local FovSliderBg = Instance.new("Frame")
	FovSliderBg.Size = UDim2.new(0.88, 0, 0, 7)
	FovSliderBg.Position = UDim2.new(0.06, 0, 0, 288)
	FovSliderBg.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
	FovSliderBg.BorderSizePixel = 0
	FovSliderBg.Parent = MainFrame
	Instance.new("UICorner", FovSliderBg).CornerRadius = UDim.new(1, 0)

	local FovSliderFill = Instance.new("Frame")
	FovSliderFill.Size = UDim2.new(0.3, 0, 1, 0)
	FovSliderFill.BackgroundColor3 = Color3.fromRGB(255, 140, 50)
	FovSliderFill.BorderSizePixel = 0
	FovSliderFill.Parent = FovSliderBg
	Instance.new("UICorner", FovSliderFill).CornerRadius = UDim.new(1, 0)

	local FovSliderButton = Instance.new("TextButton")
	FovSliderButton.Size = UDim2.new(0, 14, 0, 14)
	FovSliderButton.Position = UDim2.new(0.3, -7, 0.5, -7)
	FovSliderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	FovSliderButton.Text = ""
	FovSliderButton.Parent = FovSliderBg
	Instance.new("UICorner", FovSliderButton).CornerRadius = UDim.new(1, 0)

	local StatusLabel = Instance.new("TextLabel")
	StatusLabel.Size = UDim2.new(0.88, 0, 0, 55)
	StatusLabel.Position = UDim2.new(0.06, 0, 0, 315)
	StatusLabel.BackgroundTransparency = 1
	StatusLabel.Text = "UP: OFF | Speed: 16\nNoclip: OFF | ESP: OFF\nFIRE: OFF | Predict: ON"
	StatusLabel.TextColor3 = Color3.fromRGB(130, 130, 145)
	StatusLabel.Font = Enum.Font.Gotham
	StatusLabel.TextSize = 12
	StatusLabel.TextWrapped = true
	StatusLabel.Parent = MainFrame

	local Credit = Instance.new("TextLabel")
	Credit.Size = UDim2.new(1, 0, 0, 18)
	Credit.Position = UDim2.new(0, 0, 1, -22)
	Credit.BackgroundTransparency = 1
	Credit.Text = "Script Hub • Team Fix + Predict"
	Credit.TextColor3 = Color3.fromRGB(80, 80, 100)
	Credit.Font = Enum.Font.Gotham
	Credit.TextSize = 11
	Credit.Parent = MainFrame

	-- Arrastrar
	local dragging, dragStart, startPos = false
	Title.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position
		end
	end)
	Title.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)

	return {
		UpButton = UpButton,
		NoclipButton = NoclipButton,
		EspButton = EspButton,
		FireButton = FireButton,
		PredictionButton = PredictionButton,
		SpeedLabel = SpeedLabel,
		SliderBg = SliderBg,
		SliderFill = SliderFill,
		SliderButton = SliderButton,
		FovLabel = FovLabel,
		FovSliderBg = FovSliderBg,
		FovSliderFill = FovSliderFill,
		FovSliderButton = FovSliderButton,
		StatusLabel = StatusLabel,
		ScreenGui = ScreenGui
	}
end

local UI = CreateUI()

local function UpdateStatus()
	UI.StatusLabel.Text = string.format(
		"UP: %s | Speed: %d\nNoclip: %s | ESP: %s\nFIRE: %s | Predict: %s",
		upEnabled and "ON" or "OFF",
		math.floor(currentSpeed),
		noclipEnabled and "ON" or "OFF",
		espEnabled and "ON" or "OFF",
		fireEnabled and "ON" or "OFF",
		predictionEnabled and "ON" or "OFF"
	)
end

-- ============================================
-- CÍRCULO FOV
-- ============================================

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false
fovCircle.Parent = UI.ScreenGui

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 140, 50)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.25
fovStroke.Parent = fovCircle
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)

local function UpdateFovCircle()
	if not showFovCircle or not fireEnabled then
		fovCircle.Visible = false
		return
	end
	fovCircle.Visible = true
	local screenSize = Camera.ViewportSize
	local radius = math.tan(math.rad(AIM_FOV / 2)) * (screenSize.Y * 0.5) * 0.9
	fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
end

-- ============================================
-- SLIDERS
-- ============================================

local slidingSpeed, slidingFov = false, false

local function UpdateSpeed(value)
	currentSpeed = math.clamp(value, minSpeed, maxSpeed)
	UI.SpeedLabel.Text = "Speed: " .. math.floor(currentSpeed)
	local percent = (currentSpeed - minSpeed) / (maxSpeed - minSpeed)
	UI.SliderFill.Size = UDim2.new(percent, 0, 1, 0)
	UI.SliderButton.Position = UDim2.new(percent, -7, 0.5, -7)
	if humanoid then humanoid.WalkSpeed = currentSpeed end
	UpdateStatus()
end

local function UpdateFov(value)
	AIM_FOV = math.clamp(value, 10, 90)
	UI.FovLabel.Text = "FOV: " .. math.floor(AIM_FOV) .. "°"
	local percent = (AIM_FOV - 10) / 80
	UI.FovSliderFill.Size = UDim2.new(percent, 0, 1, 0)
	UI.FovSliderButton.Position = UDim2.new(percent, -7, 0.5, -7)
	UpdateFovCircle()
end

UI.SliderButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then slidingSpeed = true end
end)
UI.SliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local mousePos = UserInputService:GetMouseLocation()
		local pos, size = UI.SliderBg.AbsolutePosition, UI.SliderBg.AbsoluteSize
		UpdateSpeed(minSpeed + (maxSpeed - minSpeed) * math.clamp((mousePos.X - pos.X) / size.X, 0, 1))
		slidingSpeed = true
	end
end)

UI.FovSliderButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then slidingFov = true end
end)
UI.FovSliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local mousePos = UserInputService:GetMouseLocation()
		local pos, size = UI.FovSliderBg.AbsolutePosition, UI.FovSliderBg.AbsoluteSize
		UpdateFov(10 + 80 * math.clamp((mousePos.X - pos.X) / size.X, 0, 1))
		slidingFov = true
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local mousePos = UserInputService:GetMouseLocation()
		if slidingSpeed then
			local pos, size = UI.SliderBg.AbsolutePosition, UI.SliderBg.AbsoluteSize
			UpdateSpeed(minSpeed + (maxSpeed - minSpeed) * math.clamp((mousePos.X - pos.X) / size.X, 0, 1))
		end
		if slidingFov then
			local pos, size = UI.FovSliderBg.AbsolutePosition, UI.FovSliderBg.AbsoluteSize
			UpdateFov(10 + 80 * math.clamp((mousePos.X - pos.X) / size.X, 0, 1))
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingSpeed = false
		slidingFov = false
	end
end)

-- ============================================
-- UP + NOCLIP
-- ============================================

local function createPlatform(pos)
	local part = Instance.new("Part")
	part.Name = "UpPlatform"
	part.Size = Vector3.new(6, 1, 6)
	part.Position = pos
	part.Anchored = true
	part.CanCollide = true
	part.Transparency = 1
	part.Parent = workspace
	table.insert(platforms, {part = part, lastStood = tick()})
end

local function isStandingOn(platform)
	if not platform or not platform.Parent then return false end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {character}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local result = workspace:Raycast(rootPart.Position, Vector3.new(0, -5, 0), params)
	return result and result.Instance == platform
end

local function cleanupPlatforms()
	local now = tick()
	for i = #platforms, 1, -1 do
		local d = platforms[i]
		if not d.part or not d.part.Parent then
			table.remove(platforms, i)
		elseif isStandingOn(d.part) then
			d.lastStood = now
		elseif now - d.lastStood >= PLATFORM_LIFETIME then
			d.part:Destroy()
			table.remove(platforms, i)
		end
	end
end

local upConn
local function startUp()
	if upConn then return end
	upConn = RunService.Heartbeat:Connect(function()
		if not upEnabled or not rootPart or not humanoid then return end
		if humanoid.FloorMaterial == Enum.Material.Air or humanoid:GetState() == Enum.HumanoidStateType.Jumping or humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			local below = rootPart.Position - Vector3.new(0, 3.5, 0)
			local close = false
			for _, d in ipairs(platforms) do
				if d.part and d.part.Parent and (d.part.Position - below).Magnitude < 4 then close = true break end
			end
			if not close then createPlatform(below) end
		end
		cleanupPlatforms()
	end)
end

local function stopUp()
	if upConn then upConn:Disconnect() upConn = nil end
	for _, d in ipairs(platforms) do if d.part and d.part.Parent then d.part:Destroy() end end
	platforms = {}
end

UI.UpButton.MouseButton1Click:Connect(function()
	upEnabled = not upEnabled
	if upEnabled then
		UI.UpButton.Text = "UP  [ON]"
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(35, 110, 70)
		UI.UpButton.TextColor3 = Color3.fromRGB(210, 255, 210)
		startUp()
	else
		UI.UpButton.Text = "UP  [OFF]"
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		UI.UpButton.TextColor3 = Color3.fromRGB(200, 200, 210)
		stopUp()
	end
	UpdateStatus()
end)

local noclipConn
local function startNoclip()
	if noclipConn then return end
	noclipConn = RunService.Stepped:Connect(function()
		if not character then return end
		for _, p in pairs(character:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end)
end

local function stopNoclip()
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
end

UI.NoclipButton.MouseButton1Click:Connect(function()
	noclipEnabled = not noclipEnabled
	if noclipEnabled then
		UI.NoclipButton.Text = "NOCLIP  [ON]"
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(120, 55, 35)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(255, 210, 190)
		startNoclip()
	else
		UI.NoclipButton.Text = "NOCLIP  [OFF]"
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(200, 200, 210)
		stopNoclip()
	end
	UpdateStatus()
end)

-- ============================================
-- ESP + TEAM CHANGE FIX
-- ============================================

local espObjects = {}

local function isEnemy(plr)
	if not plr or plr == player then return false end
	-- Si no hay equipos, todos son enemigos
	if not player.Team and not plr.Team then return true end
	if player.Team and plr.Team and player.Team == plr.Team then return false end
	if player.TeamColor and plr.TeamColor and player.TeamColor == plr.TeamColor then return false end
	return true
end

local function getCharacterRoot(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
		or char:FindFirstChildWhichIsA("BasePart")
end

local function createESP(plr)
	if not plr or espObjects[plr] then return end
	local char = plr.Character
	if not char then return end
	local root = getCharacterRoot(char)
	if not root then return end

	local highlight = Instance.new("Highlight")
	highlight.Adornee = char
	highlight.FillColor = Color3.fromRGB(255, 40, 40)
	highlight.OutlineColor = Color3.fromRGB(255, 80, 80)
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Adornee = root
	billboard.Size = UDim2.new(0, 140, 0, 35)
	billboard.StudsOffset = Vector3.new(0, 3.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = espFolder

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 1, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = plr.Name
	nameLabel.TextColor3 = Color3.fromRGB(255, 70, 70)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 14
	nameLabel.Parent = billboard

	espObjects[plr] = {
		highlight = highlight,
		billboard = billboard,
		nameLabel = nameLabel
	}
end

local function removeESP(plr)
	if espObjects[plr] then
		pcall(function()
			if espObjects[plr].highlight then espObjects[plr].highlight:Destroy() end
			if espObjects[plr].billboard then espObjects[plr].billboard:Destroy() end
		end)
		espObjects[plr] = nil
	end
end

local function clearAllESP()
	for plr in pairs(espObjects) do
		removeESP(plr)
	end
end

local function refreshESPForPlayer(plr)
	if not plr or plr == player then return end
	if isEnemy(plr) and plr.Character then
		if not espObjects[plr] then
			createESP(plr)
		end
	else
		removeESP(plr)
	end
end

-- Escuchar cambios de equipo + joins
local function setupPlayer(plr)
	if plr == player then return end

	-- Cuando cambia de equipo
	plr:GetPropertyChangedSignal("Team"):Connect(function()
		if espEnabled then
			task.wait(0.3)
			refreshESPForPlayer(plr)
		end
	end)

	plr:GetPropertyChangedSignal("TeamColor"):Connect(function()
		if espEnabled then
			task.wait(0.3)
			refreshESPForPlayer(plr)
		end
	end)

	-- Cuando respawnea
	plr.CharacterAdded:Connect(function()
		if espEnabled then
			task.wait(0.6)
			refreshESPForPlayer(plr)
		end
	end)

	-- Si ya tiene character
	if plr.Character and espEnabled then
		task.defer(function()
			refreshESPForPlayer(plr)
		end)
	end
end

-- Jugadores que ya están en el juego
for _, plr in ipairs(Players:GetPlayers()) do
	setupPlayer(plr)
end

-- Jugadores nuevos
Players.PlayerAdded:Connect(function(plr)
	setupPlayer(plr)
end)

Players.PlayerRemoving:Connect(function(plr)
	removeESP(plr)
end)

-- También escuchar cuando TÚ cambias de equipo
player:GetPropertyChangedSignal("Team"):Connect(function()
	if espEnabled then
		clearAllESP()
		task.wait(0.4)
		for _, plr in ipairs(Players:GetPlayers()) do
			refreshESPForPlayer(plr)
		end
	end
end)

local espConn
local function startESP()
	if espConn then return end
	espConn = RunService.Heartbeat:Connect(function()
		if not espEnabled then return end

		for _, plr in ipairs(Players:GetPlayers()) do
			if isEnemy(plr) and plr.Character and plr.Character.Parent then
				if not espObjects[plr] then
					createESP(plr)
				else
					local data = espObjects[plr]
					local root = getCharacterRoot(plr.Character)
					if root and data.billboard and data.nameLabel and rootPart then
						local dist = math.floor((root.Position - rootPart.Position).Magnitude)
						data.nameLabel.Text = plr.Name .. " [" .. dist .. "m]"
						data.billboard.Adornee = root
					end
					-- Recrear highlight si fue destruido
					if not data.highlight or not data.highlight.Parent then
						data.highlight = Instance.new("Highlight")
						data.highlight.Adornee = plr.Character
						data.highlight.FillColor = Color3.fromRGB(255, 40, 40)
						data.highlight.OutlineColor = Color3.fromRGB(255, 80, 80)
						data.highlight.FillTransparency = 0.55
						data.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						data.highlight.Parent = espFolder
					end
				end
			else
				removeESP(plr)
			end
		end
	end)
end

local function stopESP()
	if espConn then espConn:Disconnect() espConn = nil end
	clearAllESP()
end

UI.EspButton.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	if espEnabled then
		UI.EspButton.Text = "ESP  [ON]"
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(140, 35, 35)
		UI.EspButton.TextColor3 = Color3.fromRGB(255, 200, 200)
		startESP()
	else
		UI.EspButton.Text = "ESP  [OFF]"
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		UI.EspButton.TextColor3 = Color3.fromRGB(200, 200, 210)
		stopESP()
	end
	UpdateStatus()
end)

-- ============================================
-- FIRE + PREDICTION TOGGLE
-- ============================================

local function getHead(char)
	return char and (char:FindFirstChild("Head") or char:FindFirstChild("head"))
end

local function isInFOV(targetPos, fov)
	local dir = (targetPos - Camera.CFrame.Position).Unit
	local angle = math.deg(math.acos(math.clamp(Camera.CFrame.LookVector:Dot(dir), -1, 1)))
	return angle <= (fov / 2)
end

local function hasLineOfSight(part)
	if not part then return false end
	local origin = Camera.CFrame.Position
	local dir = part.Position - origin
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {character, part.Parent}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local result = workspace:Raycast(origin, dir.Unit * dir.Magnitude, params)
	return not result or (result.Instance and result.Instance:IsDescendantOf(part.Parent))
end

local function getClosestEnemyInFOV()
	local bestHead, bestDist = nil, math.huge
	local myPos = rootPart and rootPart.Position or Camera.CFrame.Position

	for _, plr in ipairs(Players:GetPlayers()) do
		if isEnemy(plr) and plr.Character then
			local head = getHead(plr.Character)
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local root = plr.Character:FindFirstChild("HumanoidRootPart")

			if head and hum and hum.Health > 0 then
				local dist = (head.Position - myPos).Magnitude
				if dist <= MAX_AIM_DISTANCE and isInFOV(head.Position, AIM_FOV) and hasLineOfSight(head) then
					if dist < bestDist then
						bestDist = dist
						bestHead = head
					end
				end
			end
		end
	end
	return bestHead
end

local fireConn
local function startFire()
	if fireConn then return end
	fireConn = RunService.RenderStepped:Connect(function()
		if not fireEnabled then return end
		UpdateFovCircle()

		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			local head = getClosestEnemyInFOV()
			if head then
				local aimPos = head.Position

				if predictionEnabled then
					local targetChar = head.Parent
					local root = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
					local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
					local distance = (head.Position - Camera.CFrame.Position).Magnitude
					local predictionTime = math.clamp(distance / 340, 0.04, 0.38) * (PREDICTION_STRENGTH / 0.14)
					aimPos = head.Position + (velocity * predictionTime)
				end

				Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, aimPos)
			end
		end
	end)
end

local function stopFire()
	if fireConn then fireConn:Disconnect() fireConn = nil end
	fovCircle.Visible = false
end

UI.FireButton.MouseButton1Click:Connect(function()
	fireEnabled = not fireEnabled
	if fireEnabled then
		UI.FireButton.Text = "FIRE  [ON]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(160, 90, 20)
		UI.FireButton.TextColor3 = Color3.fromRGB(255, 230, 180)
		startFire()
	else
		UI.FireButton.Text = "FIRE  [OFF]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		UI.FireButton.TextColor3 = Color3.fromRGB(200, 200, 210)
		stopFire()
	end
	UpdateStatus()
end)

-- Toggle de Prediction
UI.PredictionButton.MouseButton1Click:Connect(function()
	predictionEnabled = not predictionEnabled
	if predictionEnabled then
		UI.PredictionButton.Text = "PREDICTION  [ON]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(50, 100, 160)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(200, 230, 255)
	else
		UI.PredictionButton.Text = "PREDICTION  [OFF]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(200, 200, 210)
	end
	UpdateStatus()
end)

-- Inicializar botón de prediction
UI.PredictionButton.Text = "PREDICTION  [ON]"
UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(50, 100, 160)
UI.PredictionButton.TextColor3 = Color3.fromRGB(200, 230, 255)

-- ============================================
-- REINICIO
-- ============================================

player.CharacterAdded:Connect(function(newChar)
	character = newChar
	humanoid = character:WaitForChild("Humanoid", 5)
	rootPart = character:WaitForChild("HumanoidRootPart", 5) or getCharacterRoot(character)
	if humanoid then humanoid.WalkSpeed = currentSpeed end
	if upEnabled then stopUp() startUp() end
	if noclipEnabled then stopNoclip() startNoclip() end
end)

UpdateSpeed(16)
UpdateFov(35)
print("✅ Script Hub actualizado - Team Fix + Prediction Toggle")