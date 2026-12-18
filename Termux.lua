-- ============================================
-- SCRIPT HUB - Mobile + Floating + Fix
-- ============================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Estados
local upEnabled = false
local noclipEnabled = false
local espEnabled = false
local fireEnabled = false
local predictionEnabled = true
local mobileAimHeld = false
local isMinimized = false
local isClosed = false

-- Configuración
local platforms = {}
local PLATFORM_LIFETIME = 10
local currentSpeed = 16
local minSpeed, maxSpeed = 16, 200

local AIM_FOV = 35
local MAX_AIM_DISTANCE = 500
local PREDICTION_STRENGTH = 0.14
local showFovCircle = true

-- Conexiones para limpieza total al cerrar
local connections = {}
local function trackConn(conn)
	table.insert(connections, conn)
	return conn
end

local espFolder = Instance.new("Folder")
espFolder.Name = "ESP_Folder"
espFolder.Parent = CoreGui

local function getGuiParent()
	if gethui then
		local ok, res = pcall(gethui)
		if ok and res then return res end
	end
	return CoreGui
end

-- ============================================
-- UI FLOTANTE (MINIMIZAR / CERRAR / MÓVIL)
-- ============================================

local function CreateUI()
	pcall(function()
		local parent = getGuiParent()
		if parent:FindFirstChild("ScriptHub") then parent.ScriptHub:Destroy() end
		if CoreGui:FindFirstChild("ScriptHub") then CoreGui.ScriptHub:Destroy() end
	end)

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "ScriptHub"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 999999
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.Parent = getGuiParent()

	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local isSmallScreen = viewport.X < 650 or UserInputService.TouchEnabled
	local panelWidth = isSmallScreen and 235 or 260
	local panelHeight = isSmallScreen and 470 or 520

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.new(0, panelWidth, 0, panelHeight)
	MainFrame.Position = UDim2.new(0, 16, 0.5, -math.floor(panelHeight / 2))
	MainFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 23)
	MainFrame.BackgroundTransparency = 0.05
	MainFrame.BorderSizePixel = 0
	MainFrame.Active = true
	MainFrame.Parent = ScreenGui
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

	local stroke = Instance.new("UIStroke", MainFrame)
	stroke.Color = Color3.fromRGB(65, 68, 92)
	stroke.Thickness = 1.5

	-- Barra superior (Header)
	local Header = Instance.new("Frame")
	Header.Name = "Header"
	Header.Size = UDim2.new(1, 0, 0, 38)
	Header.BackgroundColor3 = Color3.fromRGB(26, 28, 38)
	Header.BorderSizePixel = 0
	Header.Active = true
	Header.Parent = MainFrame
	Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, -76, 1, 0)
	Title.Position = UDim2.new(0, 12, 0, 0)
	Title.BackgroundTransparency = 1
	Title.Text = "SCRIPT HUB"
	Title.TextColor3 = Color3.fromRGB(245, 247, 255)
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 15
	Title.Parent = Header

	local MinButton = Instance.new("TextButton")
	MinButton.Name = "MinimizeButton"
	MinButton.Size = UDim2.new(0, 28, 0, 28)
	MinButton.Position = UDim2.new(1, -66, 0.5, -14)
	MinButton.BackgroundColor3 = Color3.fromRGB(45, 48, 66)
	MinButton.Text = "-"
	MinButton.TextColor3 = Color3.fromRGB(230, 235, 255)
	MinButton.Font = Enum.Font.GothamBold
	MinButton.TextSize = 18
	MinButton.Parent = Header
	Instance.new("UICorner", MinButton).CornerRadius = UDim.new(0, 7)

	local CloseButton = Instance.new("TextButton")
	CloseButton.Name = "CloseButton"
	CloseButton.Size = UDim2.new(0, 28, 0, 28)
	CloseButton.Position = UDim2.new(1, -34, 0.5, -14)
	CloseButton.BackgroundColor3 = Color3.fromRGB(145, 42, 48)
	CloseButton.Text = "×"
	CloseButton.TextColor3 = Color3.fromRGB(255, 235, 235)
	CloseButton.Font = Enum.Font.GothamBold
	CloseButton.TextSize = 18
	CloseButton.Parent = Header
	Instance.new("UICorner", CloseButton).CornerRadius = UDim.new(0, 7)

	-- Contenedor de controles (para ocultar/mostrar al minimizar)
	local Content = Instance.new("Frame")
	Content.Name = "Content"
	Content.Size = UDim2.new(1, 0, 1, -38)
	Content.Position = UDim2.new(0, 0, 0, 38)
	Content.BackgroundTransparency = 1
	Content.Parent = MainFrame

	local btnHeight = isSmallScreen and 32 or 34
	local stepY = isSmallScreen and 38 or 40

	local function CreateToggle(name, index)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.88, 0, 0, btnHeight)
		btn.Position = UDim2.new(0.06, 0, 0, 8 + (index - 1) * stepY)
		btn.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		btn.BorderSizePixel = 0
		btn.Text = name .. "  [OFF]"
		btn.TextColor3 = Color3.fromRGB(205, 208, 225)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 13
		btn.Parent = Content
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		return btn
	end

	local UpButton = CreateToggle("UP", 1)
	local NoclipButton = CreateToggle("NOCLIP", 2)
	local EspButton = CreateToggle("ESP", 3)
	local FireButton = CreateToggle("FIRE", 4)
	local PredictionButton = CreateToggle("PREDICTION", 5)

	local slidersStartY = 8 + (5 * stepY) + 6

	-- Speed Slider
	local SpeedLabel = Instance.new("TextLabel")
	SpeedLabel.Size = UDim2.new(0.88, 0, 0, 16)
	SpeedLabel.Position = UDim2.new(0.06, 0, 0, slidersStartY)
	SpeedLabel.BackgroundTransparency = 1
	SpeedLabel.Text = "Speed: 16"
	SpeedLabel.TextColor3 = Color3.fromRGB(190, 195, 215)
	SpeedLabel.Font = Enum.Font.GothamMedium
	SpeedLabel.TextSize = 12
	SpeedLabel.TextXAlignment = Enum.TextXAlignment.Left
	SpeedLabel.Parent = Content

	local SliderBg = Instance.new("TextButton")
	SliderBg.Size = UDim2.new(0.88, 0, 0, 18)
	SliderBg.Position = UDim2.new(0.06, 0, 0, slidersStartY + 18)
	SliderBg.BackgroundTransparency = 1
	SliderBg.Text = ""
	SliderBg.AutoButtonColor = false
	SliderBg.Parent = Content

	local SliderTrack = Instance.new("Frame")
	SliderTrack.Size = UDim2.new(1, 0, 0, 7)
	SliderTrack.Position = UDim2.new(0, 0, 0.5, -3.5)
	SliderTrack.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
	SliderTrack.BorderSizePixel = 0
	SliderTrack.Parent = SliderBg
	Instance.new("UICorner", SliderTrack).CornerRadius = UDim.new(1, 0)

	local SliderFill = Instance.new("Frame")
	SliderFill.Size = UDim2.new(0, 0, 1, 0)
	SliderFill.BackgroundColor3 = Color3.fromRGB(75, 138, 255)
	SliderFill.BorderSizePixel = 0
	SliderFill.Parent = SliderTrack
	Instance.new("UICorner", SliderFill).CornerRadius = UDim.new(1, 0)

	local SliderKnob = Instance.new("Frame")
	SliderKnob.Size = UDim2.new(0, 16, 0, 16)
	SliderKnob.Position = UDim2.new(0, -8, 0.5, -8)
	SliderKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	SliderKnob.BorderSizePixel = 0
	SliderKnob.Parent = SliderTrack
	Instance.new("UICorner", SliderKnob).CornerRadius = UDim.new(1, 0)

	-- FOV Slider
	local fovY = slidersStartY + 44
	local FovLabel = Instance.new("TextLabel")
	FovLabel.Size = UDim2.new(0.88, 0, 0, 16)
	FovLabel.Position = UDim2.new(0.06, 0, 0, fovY)
	FovLabel.BackgroundTransparency = 1
	FovLabel.Text = "FOV: 35°"
	FovLabel.TextColor3 = Color3.fromRGB(190, 195, 215)
	FovLabel.Font = Enum.Font.GothamMedium
	FovLabel.TextSize = 12
	FovLabel.TextXAlignment = Enum.TextXAlignment.Left
	FovLabel.Parent = Content

	local FovSliderBg = Instance.new("TextButton")
	FovSliderBg.Size = UDim2.new(0.88, 0, 0, 18)
	FovSliderBg.Position = UDim2.new(0.06, 0, 0, fovY + 18)
	FovSliderBg.BackgroundTransparency = 1
	FovSliderBg.Text = ""
	FovSliderBg.AutoButtonColor = false
	FovSliderBg.Parent = Content

	local FovSliderTrack = Instance.new("Frame")
	FovSliderTrack.Size = UDim2.new(1, 0, 0, 7)
	FovSliderTrack.Position = UDim2.new(0, 0, 0.5, -3.5)
	FovSliderTrack.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
	FovSliderTrack.BorderSizePixel = 0
	FovSliderTrack.Parent = FovSliderBg
	Instance.new("UICorner", FovSliderTrack).CornerRadius = UDim.new(1, 0)

	local FovSliderFill = Instance.new("Frame")
	FovSliderFill.Size = UDim2.new(0.3125, 0, 1, 0)
	FovSliderFill.BackgroundColor3 = Color3.fromRGB(255, 145, 55)
	FovSliderFill.BorderSizePixel = 0
	FovSliderFill.Parent = FovSliderTrack
	Instance.new("UICorner", FovSliderFill).CornerRadius = UDim.new(1, 0)

	local FovSliderKnob = Instance.new("Frame")
	FovSliderKnob.Size = UDim2.new(0, 16, 0, 16)
	FovSliderKnob.Position = UDim2.new(0.3125, -8, 0.5, -8)
	FovSliderKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	FovSliderKnob.BorderSizePixel = 0
	FovSliderKnob.Parent = FovSliderTrack
	Instance.new("UICorner", FovSliderKnob).CornerRadius = UDim.new(1, 0)

	-- Estado
	local StatusLabel = Instance.new("TextLabel")
	StatusLabel.Size = UDim2.new(0.88, 0, 0, 52)
	StatusLabel.Position = UDim2.new(0.06, 0, 0, fovY + 42)
	StatusLabel.BackgroundTransparency = 1
	StatusLabel.Text = "UP: OFF | Speed: 16\nNoclip: OFF | ESP: OFF\nFIRE: OFF | Predict: ON"
	StatusLabel.TextColor3 = Color3.fromRGB(145, 150, 175)
	StatusLabel.Font = Enum.Font.Gotham
	StatusLabel.TextSize = 11
	StatusLabel.TextWrapped = true
	StatusLabel.Parent = Content

	-- Botón flotante táctil para apuntar en móvil cuando FIRE está activo
	local MobileAimBtn = Instance.new("TextButton")
	MobileAimBtn.Name = "MobileAimButton"
	MobileAimBtn.Size = UDim2.new(0, 74, 0, 74)
	MobileAimBtn.Position = UDim2.new(1, -105, 0.55, 0)
	MobileAimBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 45)
	MobileAimBtn.BackgroundTransparency = 0.15
	MobileAimBtn.Text = "AIM\nLOCK"
	MobileAimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MobileAimBtn.Font = Enum.Font.GothamBold
	MobileAimBtn.TextSize = 13
	MobileAimBtn.Visible = false
	MobileAimBtn.Active = true
	MobileAimBtn.Parent = ScreenGui
	Instance.new("UICorner", MobileAimBtn).CornerRadius = UDim.new(1, 0)

	local aimStroke = Instance.new("UIStroke", MobileAimBtn)
	aimStroke.Color = Color3.fromRGB(255, 220, 180)
	aimStroke.Thickness = 2

	-- Arrastrar ventana principal (Touch + Mouse)
	local dragging, dragStart, startPos = false, nil, nil
	trackConn(Header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position
		end
	end))

	trackConn(Header.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			MainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	-- Arrastrar botón flotante de AIM en móvil
	local aimDragging, aimDragStart, aimStartPos, movedDuringAim = false, nil, nil, false
	trackConn(MobileAimBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			aimDragging = true
			movedDuringAim = false
			aimDragStart = input.Position
			aimStartPos = MobileAimBtn.Position
			mobileAimHeld = true
			MobileAimBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 110)
		end
	end))

	trackConn(MobileAimBtn.InputChanged:Connect(function(input)
		if aimDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - aimDragStart
			if delta.Magnitude > 8 then
				movedDuringAim = true
				MobileAimBtn.Position = UDim2.new(
					aimStartPos.X.Scale,
					aimStartPos.X.Offset + delta.X,
					aimStartPos.Y.Scale,
					aimStartPos.Y.Offset + delta.Y
				)
			end
		end
	end))

	trackConn(MobileAimBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			aimDragging = false
			if not movedDuringAim then
				mobileAimHeld = false
				MobileAimBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 45)
			else
				mobileAimHeld = false
				MobileAimBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 45)
			end
		end
	end))

	return {
		ScreenGui = ScreenGui,
		MainFrame = MainFrame,
		Content = Content,
		Title = Title,
		MinButton = MinButton,
		CloseButton = CloseButton,
		UpButton = UpButton,
		NoclipButton = NoclipButton,
		EspButton = EspButton,
		FireButton = FireButton,
		PredictionButton = PredictionButton,
		SpeedLabel = SpeedLabel,
		SliderBg = SliderBg,
		SliderTrack = SliderTrack,
		SliderFill = SliderFill,
		SliderKnob = SliderKnob,
		FovLabel = FovLabel,
		FovSliderBg = FovSliderBg,
		FovSliderTrack = FovSliderTrack,
		FovSliderFill = FovSliderFill,
		FovSliderKnob = FovSliderKnob,
		StatusLabel = StatusLabel,
		MobileAimBtn = MobileAimBtn,
		normalHeight = panelHeight
	}
end

local UI = CreateUI()

local function UpdateStatus()
	if not UI or not UI.StatusLabel then return end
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
fovStroke.Color = Color3.fromRGB(255, 145, 55)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.25
fovStroke.Parent = fovCircle
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)

local function UpdateFovCircle()
	if isClosed or not showFovCircle or not fireEnabled or not camera then
		fovCircle.Visible = false
		return
	end
	fovCircle.Visible = true
	local screenSize = camera.ViewportSize
	local radius = math.tan(math.rad(AIM_FOV / 2)) * (screenSize.Y * 0.5) * 0.9
	fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
end

-- ============================================
-- SLIDERS (CORREGIDOS PARA MÓVIL Y PC)
-- ============================================

local slidingSpeed, slidingFov = false, false

local function UpdateSpeed(value)
	currentSpeed = math.clamp(value, minSpeed, maxSpeed)
	UI.SpeedLabel.Text = "Speed: " .. math.floor(currentSpeed)
	local percent = (currentSpeed - minSpeed) / (maxSpeed - minSpeed)
	UI.SliderFill.Size = UDim2.new(percent, 0, 1, 0)
	UI.SliderKnob.Position = UDim2.new(percent, -8, 0.5, -8)
	if humanoid and humanoid.Parent then
		humanoid.WalkSpeed = currentSpeed
	end
	UpdateStatus()
end

local function UpdateFov(value)
	AIM_FOV = math.clamp(value, 10, 90)
	UI.FovLabel.Text = "FOV: " .. math.floor(AIM_FOV) .. "°"
	local percent = (AIM_FOV - 10) / 80
	UI.FovSliderFill.Size = UDim2.new(percent, 0, 1, 0)
	UI.FovSliderKnob.Position = UDim2.new(percent, -8, 0.5, -8)
	UpdateFovCircle()
end

local function applySliderFromX(screenX, trackObj, minVal, maxVal, callback)
	local pos = trackObj.AbsolutePosition
	local size = trackObj.AbsoluteSize
	if size.X <= 0 then return end
	local alpha = math.clamp((screenX - pos.X) / size.X, 0, 1)
	callback(minVal + (maxVal - minVal) * alpha)
end

trackConn(UI.SliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingSpeed = true
		applySliderFromX(input.Position.X, UI.SliderTrack, minSpeed, maxSpeed, UpdateSpeed)
	end
end))

trackConn(UI.FovSliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingFov = true
		applySliderFromX(input.Position.X, UI.FovSliderTrack, 10, 90, UpdateFov)
	end
end))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if slidingSpeed then
			applySliderFromX(input.Position.X, UI.SliderTrack, minSpeed, maxSpeed, UpdateSpeed)
		end
		if slidingFov then
			applySliderFromX(input.Position.X, UI.FovSliderTrack, 10, 90, UpdateFov)
		end
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingSpeed = false
		slidingFov = false
	end
end))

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
	if not platform or not platform.Parent or not rootPart then return false end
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
	upConn = trackConn(RunService.Heartbeat:Connect(function()
		if isClosed or not upEnabled or not rootPart or not rootPart.Parent or not humanoid or not humanoid.Parent then return end
		local state = humanoid:GetState()
		if humanoid.FloorMaterial == Enum.Material.Air or state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
			local below = rootPart.Position - Vector3.new(0, 3.5, 0)
			local close = false
			for _, d in ipairs(platforms) do
				if d.part and d.part.Parent and (d.part.Position - below).Magnitude < 4 then
					close = true
					break
				end
			end
			if not close then
				createPlatform(below)
			end
		end
		cleanupPlatforms()
	end))
end

local function stopUp()
	if upConn then upConn:Disconnect() upConn = nil end
	for _, d in ipairs(platforms) do
		if d.part and d.part.Parent then d.part:Destroy() end
	end
	platforms = {}
end

trackConn(UI.UpButton.MouseButton1Click:Connect(function()
	upEnabled = not upEnabled
	if upEnabled then
		UI.UpButton.Text = "UP  [ON]"
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(35, 110, 70)
		UI.UpButton.TextColor3 = Color3.fromRGB(215, 255, 215)
		startUp()
	else
		UI.UpButton.Text = "UP  [OFF]"
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		UI.UpButton.TextColor3 = Color3.fromRGB(205, 208, 225)
		stopUp()
	end
	UpdateStatus()
end))

local noclipConn
local function startNoclip()
	if noclipConn then return end
	noclipConn = trackConn(RunService.Stepped:Connect(function()
		if isClosed or not noclipEnabled or not character then return end
		for _, p in ipairs(character:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CanCollide = false
			end
		end
	end))
end

local function stopNoclip()
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
	if character then
		for _, p in ipairs(character:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				p.CanCollide = true
			end
		end
	end
end

trackConn(UI.NoclipButton.MouseButton1Click:Connect(function()
	noclipEnabled = not noclipEnabled
	if noclipEnabled then
		UI.NoclipButton.Text = "NOCLIP  [ON]"
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(120, 55, 35)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(255, 215, 195)
		startNoclip()
	else
		UI.NoclipButton.Text = "NOCLIP  [OFF]"
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(205, 208, 225)
		stopNoclip()
	end
	UpdateStatus()
end))

-- ============================================
-- ESP + TEAM CHANGE FIX
-- ============================================

local espObjects = {}

local function isEnemy(plr)
	if not plr or plr == player then return false end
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
	if not plr or espObjects[plr] or isClosed then return end
	local char = plr.Character
	if not char then return end
	local root = getCharacterRoot(char)
	if not root then return end

	local highlight = Instance.new("Highlight")
	highlight.Adornee = char
	highlight.FillColor = Color3.fromRGB(255, 45, 45)
	highlight.OutlineColor = Color3.fromRGB(255, 90, 90)
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Adornee = root
	billboard.Size = UDim2.new(0, 150, 0, 34)
	billboard.StudsOffset = Vector3.new(0, 3.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = espFolder

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 1, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = plr.Name
	nameLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 13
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
	if isClosed or not plr or plr == player then return end
	if isEnemy(plr) and plr.Character then
		if not espObjects[plr] then
			createESP(plr)
		end
	else
		removeESP(plr)
	end
end

local function setupPlayer(plr)
	if plr == player then return end

	trackConn(plr:GetPropertyChangedSignal("Team"):Connect(function()
		if espEnabled and not isClosed then
			task.wait(0.25)
			refreshESPForPlayer(plr)
		end
	end))

	trackConn(plr:GetPropertyChangedSignal("TeamColor"):Connect(function()
		if espEnabled and not isClosed then
			task.wait(0.25)
			refreshESPForPlayer(plr)
		end
	end))

	trackConn(plr.CharacterAdded:Connect(function()
		if espEnabled and not isClosed then
			task.wait(0.5)
			refreshESPForPlayer(plr)
		end
	end))

	if plr.Character and espEnabled then
		task.defer(function()
			refreshESPForPlayer(plr)
		end)
	end
end

for _, plr in ipairs(Players:GetPlayers()) do
	setupPlayer(plr)
end

trackConn(Players.PlayerAdded:Connect(setupPlayer))
trackConn(Players.PlayerRemoving:Connect(removeESP))

trackConn(player:GetPropertyChangedSignal("Team"):Connect(function()
	if espEnabled and not isClosed then
		clearAllESP()
		task.wait(0.3)
		for _, plr in ipairs(Players:GetPlayers()) do
			refreshESPForPlayer(plr)
		end
	end
end))

local espConn
local function startESP()
	if espConn then return end
	espConn = trackConn(RunService.Heartbeat:Connect(function()
		if isClosed or not espEnabled then return end
		for _, plr in ipairs(Players:GetPlayers()) do
			if isEnemy(plr) and plr.Character and plr.Character.Parent then
				if not espObjects[plr] then
					createESP(plr)
				else
					local data = espObjects[plr]
					local root = getCharacterRoot(plr.Character)
					if root and data.billboard and data.nameLabel then
						local originPos = (rootPart and rootPart.Parent and rootPart.Position) or (camera and camera.CFrame.Position)
						if originPos then
							local dist = math.floor((root.Position - originPos).Magnitude)
							data.nameLabel.Text = plr.Name .. " [" .. dist .. "m]"
						end
						data.billboard.Adornee = root
					end
					if not data.highlight or not data.highlight.Parent then
						local hl = Instance.new("Highlight")
						hl.Adornee = plr.Character
						hl.FillColor = Color3.fromRGB(255, 45, 45)
						hl.OutlineColor = Color3.fromRGB(255, 90, 90)
						hl.FillTransparency = 0.55
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = espFolder
						data.highlight = hl
					end
				end
			else
				removeESP(plr)
			end
		end
	end))
end

local function stopESP()
	if espConn then espConn:Disconnect() espConn = nil end
	clearAllESP()
end

trackConn(UI.EspButton.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	if espEnabled then
		UI.EspButton.Text = "ESP  [ON]"
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(140, 35, 35)
		UI.EspButton.TextColor3 = Color3.fromRGB(255, 210, 210)
		startESP()
	else
		UI.EspButton.Text = "ESP  [OFF]"
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		UI.EspButton.TextColor3 = Color3.fromRGB(205, 208, 225)
		stopESP()
	end
	UpdateStatus()
end))

-- ============================================
-- FIRE + PREDICTION (MÓVIL + PC)
-- ============================================

local function getHead(char)
	return char and (char:FindFirstChild("Head") or char:FindFirstChild("head"))
end

local function isInFOV(targetPos, fov)
	if not camera then return false end
	local dir = (targetPos - camera.CFrame.Position).Unit
	local angle = math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot(dir), -1, 1)))
	return angle <= (fov / 2)
end

local function hasLineOfSight(part)
	if not part or not camera then return false end
	local origin = camera.CFrame.Position
	local dir = part.Position - origin
	local params = RaycastParams.new()
	local ignoreList = {}
	if character then table.insert(ignoreList, character) end
	if part.Parent then table.insert(ignoreList, part.Parent) end
	params.FilterDescendantsInstances = ignoreList
	params.FilterType = Enum.RaycastFilterType.Exclude
	local result = workspace:Raycast(origin, dir.Unit * dir.Magnitude, params)
	return not result or (result.Instance and result.Instance:IsDescendantOf(part.Parent))
end

local function getClosestEnemyInFOV()
	local bestHead, bestDist = nil, math.huge
	local myPos = (rootPart and rootPart.Parent and rootPart.Position) or (camera and camera.CFrame.Position)
	if not myPos then return nil end

	for _, plr in ipairs(Players:GetPlayers()) do
		if isEnemy(plr) and plr.Character then
			local head = getHead(plr.Character)
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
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

local function shouldAimNow()
	local mouseRight = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	return mouseRight or mobileAimHeld
end

local fireConn
local function startFire()
	if fireConn then return end
	if UserInputService.TouchEnabled then
		UI.MobileAimBtn.Visible = true
	end

	fireConn = trackConn(RunService.RenderStepped:Connect(function()
		if isClosed or not fireEnabled or not camera then return end
		UpdateFovCircle()

		if shouldAimNow() then
			local head = getClosestEnemyInFOV()
			if head then
				local aimPos = head.Position
				if predictionEnabled then
					local targetChar = head.Parent
					local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
					local velocity = targetRoot and targetRoot.AssemblyLinearVelocity or Vector3.zero
					local distance = (head.Position - camera.CFrame.Position).Magnitude
					local predictionTime = math.clamp(distance / 340, 0.04, 0.38) * (PREDICTION_STRENGTH / 0.14)
					aimPos = head.Position + (velocity * predictionTime)
				end
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, aimPos)
			end
		end
	end))
end

local function stopFire()
	if fireConn then fireConn:Disconnect() fireConn = nil end
	mobileAimHeld = false
	if UI and UI.MobileAimBtn then
		UI.MobileAimBtn.Visible = false
		UI.MobileAimBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 45)
	end
	fovCircle.Visible = false
end

trackConn(UI.FireButton.MouseButton1Click:Connect(function()
	fireEnabled = not fireEnabled
	if fireEnabled then
		UI.FireButton.Text = "FIRE  [ON]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(160, 90, 20)
		UI.FireButton.TextColor3 = Color3.fromRGB(255, 230, 180)
		startFire()
	else
		UI.FireButton.Text = "FIRE  [OFF]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		UI.FireButton.TextColor3 = Color3.fromRGB(205, 208, 225)
		stopFire()
	end
	UpdateStatus()
end))

trackConn(UI.PredictionButton.MouseButton1Click:Connect(function()
	predictionEnabled = not predictionEnabled
	if predictionEnabled then
		UI.PredictionButton.Text = "PREDICTION  [ON]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(50, 100, 160)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(210, 235, 255)
	else
		UI.PredictionButton.Text = "PREDICTION  [OFF]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(36, 38, 52)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(205, 208, 225)
	end
	UpdateStatus()
end))

-- ============================================
-- MINIMIZAR Y CERRAR
-- ============================================

trackConn(UI.MinButton.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		UI.Content.Visible = false
		UI.MainFrame.Size = UDim2.new(0, UI.MainFrame.Size.X.Offset, 0, 38)
		UI.MinButton.Text = "+"
	else
		UI.MainFrame.Size = UDim2.new(0, UI.MainFrame.Size.X.Offset, 0, UI.normalHeight)
		UI.Content.Visible = true
		UI.MinButton.Text = "-"
	end
end))

local function CloseScriptHub()
	if isClosed then return end
	isClosed = true

	upEnabled = false
	noclipEnabled = false
	espEnabled = false
	fireEnabled = false
	slidingSpeed = false
	slidingFov = false

	stopUp()
	stopNoclip()
	stopESP()
	stopFire()

	if humanoid and humanoid.Parent then
		pcall(function()
			humanoid.WalkSpeed = 16
		end)
	end

	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	connections = {}

	pcall(function()
		if espFolder then espFolder:Destroy() end
		if UI and UI.ScreenGui then UI.ScreenGui:Destroy() end
	end)
end

trackConn(UI.CloseButton.MouseButton1Click:Connect(CloseScriptHub))

-- ============================================
-- REINICIO AL RESPAWNEAR
-- ============================================

trackConn(player.CharacterAdded:Connect(function(newChar)
	if isClosed then return end
	character = newChar
	humanoid = character:WaitForChild("Humanoid", 5)
	rootPart = character:WaitForChild("HumanoidRootPart", 5) or getCharacterRoot(character)
	if humanoid then
		humanoid.WalkSpeed = currentSpeed
	end
	if upEnabled then
		stopUp()
		startUp()
	end
	if noclipEnabled then
		stopNoclip()
		startNoclip()
	end
end))

-- Inicialización
UI.PredictionButton.Text = "PREDICTION  [ON]"
UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(50, 100, 160)
UI.PredictionButton.TextColor3 = Color3.fromRGB(210, 235, 255)

UpdateSpeed(16)
UpdateFov(35)
print("✅ Script Hub cargado: Móvil + Menú Flotante + Minimizar + Cerrar")