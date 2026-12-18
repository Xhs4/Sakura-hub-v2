-- ============================================
-- SCRIPT HUB - AIM Toggle Menu + Bolita Toggle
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
local aimEnabled = false         -- Toggle en el menú (habilita el sistema + bolita)
local aimLockActive = false    -- Toggle en la bolita flotante (activa/desactiva al presionar)
local predictionEnabled = true
local isMinimized = false
local isClosed = false

-- Parámetros
local platforms = {}
local PLATFORM_LIFETIME = 10
local currentSpeed = 16
local minSpeed, maxSpeed = 16, 200

local AIM_FOV = 35
local MAX_AIM_DISTANCE = 500
local PREDICTION_STRENGTH = 0.14
local showFovCircle = true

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
-- UI MINIMALISTA (RESPONSIVE + SCROLL)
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

	local vp = camera and camera.ViewportSize or Vector2.new(800, 600)
	local isMobile = UserInputService.TouchEnabled or vp.X < 620

	local winW = isMobile and math.clamp(math.floor(vp.X * 0.44), 195, 240) or 250
	local winH = isMobile and math.clamp(math.floor(vp.Y * 0.72), 240, 360) or 425

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.new(0, winW, 0, winH)
	MainFrame.Position = UDim2.new(0, 12, 0.5, -math.floor(winH / 2))
	MainFrame.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
	MainFrame.BackgroundTransparency = 0.04
	MainFrame.BorderSizePixel = 0
	MainFrame.Active = true
	MainFrame.Parent = ScreenGui
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

	local mainStroke = Instance.new("UIStroke", MainFrame)
	mainStroke.Color = Color3.fromRGB(48, 52, 70)
	mainStroke.Thickness = 1

	-- TopBar
	local TopBar = Instance.new("Frame")
	TopBar.Name = "TopBar"
	TopBar.Size = UDim2.new(1, 0, 0, 34)
	TopBar.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
	TopBar.BorderSizePixel = 0
	TopBar.Active = true
	TopBar.Parent = MainFrame
	Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, -68, 1, 0)
	Title.Position = UDim2.new(0, 10, 0, 0)
	Title.BackgroundTransparency = 1
	Title.Text = "HUB // CORE"
	Title.TextColor3 = Color3.fromRGB(235, 240, 255)
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 13
	Title.Parent = TopBar

	local MinBtn = Instance.new("TextButton")
	MinBtn.Size = UDim2.new(0, 24, 0, 24)
	MinBtn.Position = UDim2.new(1, -56, 0.5, -12)
	MinBtn.BackgroundColor3 = Color3.fromRGB(36, 39, 52)
	MinBtn.Text = "-"
	MinBtn.TextColor3 = Color3.fromRGB(210, 215, 235)
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.TextSize = 16
	MinBtn.Parent = TopBar
	Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

	local CloseBtn = Instance.new("TextButton")
	CloseBtn.Size = UDim2.new(0, 24, 0, 24)
	CloseBtn.Position = UDim2.new(1, -28, 0.5, -12)
	CloseBtn.BackgroundColor3 = Color3.fromRGB(130, 38, 46)
	CloseBtn.Text = "×"
	CloseBtn.TextColor3 = Color3.fromRGB(255, 230, 230)
	CloseBtn.Font = Enum.Font.GothamBold
	CloseBtn.TextSize = 16
	CloseBtn.Parent = TopBar
	Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

	-- Área desplazable
	local Scroll = Instance.new("ScrollingFrame")
	Scroll.Name = "BodyScroll"
	Scroll.Size = UDim2.new(1, -8, 1, -40)
	Scroll.Position = UDim2.new(0, 4, 0, 36)
	Scroll.BackgroundTransparency = 1
	Scroll.BorderSizePixel = 0
	Scroll.ScrollBarThickness = isMobile and 3 or 4
	Scroll.ScrollBarImageColor3 = Color3.fromRGB(95, 110, 155)
	Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	Scroll.Parent = MainFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = Scroll

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = Scroll

	local function CreateToggle(label, order)
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, 0, 0, 30)
		btn.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		btn.BorderSizePixel = 0
		btn.Text = label .. "  [OFF]"
		btn.TextColor3 = Color3.fromRGB(195, 200, 220)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Parent = Scroll
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

		local s = Instance.new("UIStroke", btn)
		s.Color = Color3.fromRGB(45, 48, 64)
		s.Thickness = 1
		return btn
	end

	local UpButton = CreateToggle("UP", 1)
	local NoclipButton = CreateToggle("NOCLIP", 2)
	local EspButton = CreateToggle("ESP", 3)
	local FireButton = CreateToggle("FIRE", 4)
	local AimButton = CreateToggle("AIM", 5)
	local PredictionButton = CreateToggle("PREDICTION", 6)

	local function CreateSliderBlock(titleText, accentColor, order)
		local box = Instance.new("Frame")
		box.LayoutOrder = order
		box.Size = UDim2.new(1, 0, 0, 38)
		box.BackgroundColor3 = Color3.fromRGB(22, 24, 33)
		box.BorderSizePixel = 0
		box.Parent = Scroll
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -12, 0, 15)
		lbl.Position = UDim2.new(0, 6, 0, 2)
		lbl.BackgroundTransparency = 1
		lbl.Text = titleText
		lbl.TextColor3 = Color3.fromRGB(185, 190, 210)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 11
		lbl.Parent = box

		local hitArea = Instance.new("TextButton")
		hitArea.Size = UDim2.new(1, -12, 0, 18)
		hitArea.Position = UDim2.new(0, 6, 0, 18)
		hitArea.BackgroundTransparency = 1
		hitArea.Text = ""
		hitArea.AutoButtonColor = false
		hitArea.Parent = box

		local track = Instance.new("Frame")
		track.Size = UDim2.new(1, 0, 0, 6)
		track.Position = UDim2.new(0, 0, 0.5, -3)
		track.BackgroundColor3 = Color3.fromRGB(40, 43, 58)
		track.BorderSizePixel = 0
		track.Parent = hitArea
		Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = accentColor
		fill.BorderSizePixel = 0
		fill.Parent = track
		Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.new(0, 14, 0, 14)
		knob.Position = UDim2.new(0, -7, 0.5, -7)
		knob.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
		knob.BorderSizePixel = 0
		knob.Parent = track
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		return lbl, hitArea, track, fill, knob
	end

	local SpeedLabel, SliderBg, SliderTrack, SliderFill, SliderKnob =
		CreateSliderBlock("Speed: 16", Color3.fromRGB(80, 145, 255), 7)

	local FovLabel, FovSliderBg, FovSliderTrack, FovSliderFill, FovSliderKnob =
		CreateSliderBlock("FOV: 35°", Color3.fromRGB(255, 145, 55), 8)

	local StatusLabel = Instance.new("TextLabel")
	StatusLabel.LayoutOrder = 9
	StatusLabel.Size = UDim2.new(1, 0, 0, 56)
	StatusLabel.BackgroundColor3 = Color3.fromRGB(19, 21, 29)
	StatusLabel.Text = "UP: OFF | Speed: 16\nNoclip: OFF | ESP: OFF\nFIRE: OFF | AIM: OFF (OFF)\nPredict: ON"
	StatusLabel.TextColor3 = Color3.fromRGB(140, 145, 168)
	StatusLabel.Font = Enum.Font.Gotham
	StatusLabel.TextSize = 10
	StatusLabel.TextWrapped = true
	StatusLabel.Parent = Scroll
	Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 7)

	-- Bolita flotante tipo interruptor (tap/clic activa o desactiva)
	local FloatingAimBall = Instance.new("TextButton")
	FloatingAimBall.Name = "FloatingAimBall"
	FloatingAimBall.Size = UDim2.new(0, 62, 0, 62)
	FloatingAimBall.Position = UDim2.new(1, -82, 0.55, 0)
	FloatingAimBall.BackgroundColor3 = Color3.fromRGB(235, 125, 40)
	FloatingAimBall.BackgroundTransparency = 0.1
	FloatingAimBall.Text = "AIM\nOFF"
	FloatingAimBall.TextColor3 = Color3.fromRGB(255, 255, 255)
	FloatingAimBall.Font = Enum.Font.GothamBold
	FloatingAimBall.TextSize = 12
	FloatingAimBall.Visible = false
	FloatingAimBall.Active = true
	FloatingAimBall.Parent = ScreenGui
	Instance.new("UICorner", FloatingAimBall).CornerRadius = UDim.new(1, 0)

	local ballStroke = Instance.new("UIStroke", FloatingAimBall)
	ballStroke.Color = Color3.fromRGB(255, 230, 200)
	ballStroke.Thickness = 2

	-- Arrastrar ventana desde TopBar
	local dragging, dragStart, startPos = false, nil, nil
	trackConn(TopBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position
		end
	end))
	trackConn(TopBar.InputEnded:Connect(function(input)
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

	return {
		ScreenGui = ScreenGui,
		MainFrame = MainFrame,
		Scroll = Scroll,
		MinBtn = MinBtn,
		CloseBtn = CloseBtn,
		UpButton = UpButton,
		NoclipButton = NoclipButton,
		EspButton = EspButton,
		FireButton = FireButton,
		AimButton = AimButton,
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
		FloatingAimBall = FloatingAimBall,
		normalHeight = winH
	}
end

local UI = CreateUI()

local function UpdateStatus()
	if not UI or not UI.StatusLabel then return end
	UI.StatusLabel.Text = string.format(
		"UP: %s | Speed: %d\nNoclip: %s | ESP: %s\nFIRE: %s | AIM: %s (%s)\nPredict: %s",
		upEnabled and "ON" or "OFF",
		math.floor(currentSpeed),
		noclipEnabled and "ON" or "OFF",
		espEnabled and "ON" or "OFF",
		fireEnabled and "ON" or "OFF",
		aimEnabled and "ON" or "OFF",
		aimLockActive and "LOCK" or "IDLE",
		predictionEnabled and "ON" or "OFF"
	)
end

local function SyncAimBallVisual()
	if not UI or not UI.FloatingAimBall then return end
	if aimLockActive then
		UI.FloatingAimBall.Text = "AIM\nON"
		UI.FloatingAimBall.BackgroundColor3 = Color3.fromRGB(45, 185, 105)
	else
		UI.FloatingAimBall.Text = "AIM\nOFF"
		UI.FloatingAimBall.BackgroundColor3 = Color3.fromRGB(235, 125, 40)
	end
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
	if isClosed or not showFovCircle or not (aimEnabled or fireEnabled) or not camera then
		fovCircle.Visible = false
		return
	end
	fovCircle.Visible = true
	local screenSize = camera.ViewportSize
	local radius = math.tan(math.rad(AIM_FOV / 2)) * (screenSize.Y * 0.5) * 0.9
	fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
end

-- ============================================
-- SLIDERS (TOUCH + MOUSE)
-- ============================================

local slidingSpeed, slidingFov = false, false

local function UpdateSpeed(value)
	currentSpeed = math.clamp(value, minSpeed, maxSpeed)
	UI.SpeedLabel.Text = "Speed: " .. math.floor(currentSpeed)
	local percent = (currentSpeed - minSpeed) / (maxSpeed - minSpeed)
	UI.SliderFill.Size = UDim2.new(percent, 0, 1, 0)
	UI.SliderKnob.Position = UDim2.new(percent, -7, 0.5, -7)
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
	UI.FovSliderKnob.Position = UDim2.new(percent, -7, 0.5, -7)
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
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(32, 105, 68)
		UI.UpButton.TextColor3 = Color3.fromRGB(215, 255, 215)
		startUp()
	else
		UI.UpButton.Text = "UP  [OFF]"
		UI.UpButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.UpButton.TextColor3 = Color3.fromRGB(195, 200, 220)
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
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(115, 52, 35)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(255, 215, 195)
		startNoclip()
	else
		UI.NoclipButton.Text = "NOCLIP  [OFF]"
		UI.NoclipButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.NoclipButton.TextColor3 = Color3.fromRGB(195, 200, 220)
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
	billboard.Size = UDim2.new(0, 145, 0, 32)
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
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(135, 35, 35)
		UI.EspButton.TextColor3 = Color3.fromRGB(255, 210, 210)
		startESP()
	else
		UI.EspButton.Text = "ESP  [OFF]"
		UI.EspButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.EspButton.TextColor3 = Color3.fromRGB(195, 200, 220)
		stopESP()
	end
	UpdateStatus()
end))

-- ============================================
-- AIM / FIRE + PREDICTION (TOGGLE BOLITA + MENÚ)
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
	if not aimEnabled then return false end
	local mouseRight = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	return aimLockActive or mouseRight
end

local aimConn
local function startAimLoop()
	if aimConn then return end
	aimConn = trackConn(RunService.RenderStepped:Connect(function()
		if isClosed or not aimEnabled or not camera then return end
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

local function stopAimLoop()
	if aimConn then aimConn:Disconnect() aimConn = nil end
	aimLockActive = false
	SyncAimBallVisual()
	if UI and UI.FloatingAimBall then
		UI.FloatingAimBall.Visible = false
	end
	if not fireEnabled then
		fovCircle.Visible = false
	end
end

local function setAimEnabled(state)
	aimEnabled = state
	if aimEnabled then
		UI.AimButton.Text = "AIM  [ON]"
		UI.AimButton.BackgroundColor3 = Color3.fromRGB(45, 130, 95)
		UI.AimButton.TextColor3 = Color3.fromRGB(220, 255, 235)
		UI.FloatingAimBall.Visible = true
		aimLockActive = false
		SyncAimBallVisual()
		startAimLoop()
	else
		UI.AimButton.Text = "AIM  [OFF]"
		UI.AimButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.AimButton.TextColor3 = Color3.fromRGB(195, 200, 220)
		stopAimLoop()
	end
	UpdateStatus()
end

-- Arrastrar bolita o alternar estado al presionar (sin mantener presionada)
do
	local ballDragging, ballDragStart, ballStartPos, wasDragged = false, nil, nil, false

	trackConn(UI.FloatingAimBall.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			ballDragging = true
			wasDragged = false
			ballDragStart = input.Position
			ballStartPos = UI.FloatingAimBall.Position
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if ballDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - ballDragStart
			if delta.Magnitude > 8 then
				wasDragged = true
				UI.FloatingAimBall.Position = UDim2.new(
					ballStartPos.X.Scale,
					ballStartPos.X.Offset + delta.X,
					ballStartPos.Y.Scale,
					ballStartPos.Y.Offset + delta.Y
				)
			end
		end
	end))

	trackConn(UI.FloatingAimBall.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if ballDragging and not wasDragged and aimEnabled then
				aimLockActive = not aimLockActive
				SyncAimBallVisual()
				UpdateStatus()
			end
			ballDragging = false
		end
	end))
end

trackConn(UI.AimButton.MouseButton1Click:Connect(function()
	setAimEnabled(not aimEnabled)
end))

-- Botón FIRE en el menú (activa también AIM/FOV de forma cómoda)
local fireConn
local function startFire()
	if fireConn then return end
	fireConn = trackConn(RunService.RenderStepped:Connect(function()
		if isClosed or not fireEnabled then return end
		UpdateFovCircle()
	end))
end

local function stopFire()
	if fireConn then fireConn:Disconnect() fireConn = nil end
	if not aimEnabled then
		fovCircle.Visible = false
	end
end

trackConn(UI.FireButton.MouseButton1Click:Connect(function()
	fireEnabled = not fireEnabled
	if fireEnabled then
		UI.FireButton.Text = "FIRE  [ON]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(155, 85, 20)
		UI.FireButton.TextColor3 = Color3.fromRGB(255, 230, 180)
		startFire()
		if not aimEnabled then
			setAimEnabled(true)
		end
	else
		UI.FireButton.Text = "FIRE  [OFF]"
		UI.FireButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.FireButton.TextColor3 = Color3.fromRGB(195, 200, 220)
		stopFire()
		if aimEnabled then
			setAimEnabled(false)
		end
	end
	UpdateStatus()
end))

trackConn(UI.PredictionButton.MouseButton1Click:Connect(function()
	predictionEnabled = not predictionEnabled
	if predictionEnabled then
		UI.PredictionButton.Text = "PREDICTION  [ON]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(45, 95, 155)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(210, 235, 255)
	else
		UI.PredictionButton.Text = "PREDICTION  [OFF]"
		UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(28, 30, 40)
		UI.PredictionButton.TextColor3 = Color3.fromRGB(195, 200, 220)
	end
	UpdateStatus()
end))

-- ============================================
-- MINIMIZAR Y CERRAR
-- ============================================

trackConn(UI.MinBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		UI.Scroll.Visible = false
		UI.MainFrame.Size = UDim2.new(0, UI.MainFrame.Size.X.Offset, 0, 34)
		UI.MinBtn.Text = "+"
	else
		UI.MainFrame.Size = UDim2.new(0, UI.MainFrame.Size.X.Offset, 0, UI.normalHeight)
		UI.Scroll.Visible = true
		UI.MinBtn.Text = "-"
	end
end))

local function CloseScriptHub()
	if isClosed then return end
	isClosed = true

	upEnabled = false
	noclipEnabled = false
	espEnabled = false
	fireEnabled = false
	aimEnabled = false
	aimLockActive = false
	slidingSpeed = false
	slidingFov = false

	stopUp()
	stopNoclip()
	stopESP()
	stopFire()
	stopAimLoop()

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

trackConn(UI.CloseBtn.MouseButton1Click:Connect(CloseScriptHub))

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

-- Estado inicial
UI.PredictionButton.Text = "PREDICTION  [ON]"
UI.PredictionButton.BackgroundColor3 = Color3.fromRGB(45, 95, 155)
UI.PredictionButton.TextColor3 = Color3.fromRGB(210, 235, 255)

UpdateSpeed(16)
UpdateFov(35)
print("✅ AIM toggle en menú y bolita flotante listo")