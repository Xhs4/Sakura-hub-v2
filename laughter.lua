--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local plr = Players.LocalPlayer
local playerGui = plr:WaitForChild("PlayerGui")

-- Limpieza inicial segura si existen esos objetos
pcall(function()
	local map = workspace:FindFirstChild("Map")
	if map and map:FindFirstChild("AntiHack") then
		map.AntiHack:Destroy()
	end
	if plr.Character then
		if plr.Character:FindFirstChild("StayOnPart") then plr.Character.StayOnPart:Destroy() end
		if plr.Character:FindFirstChild("HumanoidInit") then plr.Character.HumanoidInit:Destroy() end
	end
end)

-- Helpers de red protegidos con pcall por si no corre en ejecutor
pcall(function()
	local env = (typeof(getgenv) == "function") and getgenv() or nil
	if env and typeof(newcclosure) == "function" and typeof(gethiddenproperty) == "function" and typeof(sethiddenproperty) == "function" then
		env.isNetworkOwner = newcclosure(function(part: BasePart)
			return not part.Anchored and part.ReceiveAge == 0 and gethiddenproperty(part, "NetworkIsSleeping") == false
		end)
		env.setSimulationRadius = newcclosure(function(minr: number?, maxr: number?)
			sethiddenproperty(plr, "SimulationRadius", minr or 1e9)
			sethiddenproperty(plr, "MaxSimulationRadius", maxr or 1e9)
			sethiddenproperty(plr, "MaximumSimulationRadius", maxr or 1e9)
		end)
	end
end)

local function getAllTools(): { Tool }
	local tools: { Tool } = {}
	if plr.Character then
		for _, item in ipairs(plr.Character:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(tools, item)
			end
		end
	end
	local backpack = plr:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(tools, item)
			end
		end
	end
	return tools
end

-- Estados de las funciones
local autoZero = false
local autoLegit = false
local killbricksOff = false
local savedReachSize = 10
local autoReachNew = false
local antiOrangeSmilers = false
local antiWhiteInfect = false
local antiStunRunning = false
local autoGrabKeys = false
local autoGrabCoins = false
local fullbrightOn = false
local antiBlackHole = false
local killNearbyNpcs = false
local speedVal = 16
local speedOn = false
local noclipOn = false
local infJump = false
local isMinimized = false

local function applyReachToInstance(container: Instance, sizeNum: number)
	for _, part in ipairs(container:GetDescendants()) do
		if part:IsA("BasePart") and part:FindFirstChild("TouchInterest") then
			part.Size = Vector3.new(sizeNum, sizeNum, sizeNum)
			part.Transparency = 0.7
			part.Massless = true
			if not part:FindFirstChildOfClass("SelectionBox") then
				local box = Instance.new("SelectionBox")
				box.Adornee = part
				box.Parent = part
			end
		end
	end
end

local function getMainWeapon()
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local backpack = plr:FindFirstChildOfClass("Backpack")
	local map = workspace:FindFirstChild("Map")
	if not hrp or not hrp:IsA("BasePart") or not backpack or not map then return end

	local oldPos = hrp.CFrame
	local wName = "Bat"
	pcall(function()
		local mkt = plr:FindFirstChild("Marketplace")
		local mainW = mkt and mkt:FindFirstChild("Main Weapon")
		local eq = mainW and mainW:FindFirstChild("Equipped")
		if eq and typeof(eq.Value) == "string" and eq.Value ~= "Default" and eq.Value ~= "" then
			wName = eq.Value
		end
	end)

	local batCol = map:FindFirstChild("HumanBase")
		and map.HumanBase:FindFirstChild("Vendor")
		and map.HumanBase.Vendor:FindFirstChild("BatCollection")
	local hitBox = batCol and batCol:FindFirstChild("HitBox")
	local detector = batCol and batCol:FindFirstChildOfClass("ClickDetector")
	if not hitBox or not hitBox:IsA("BasePart") or not detector then return end

	local startT = tick()
	repeat
		task.wait()
		hrp.CFrame = hitBox.CFrame
		detector.MaxActivationDistance = 9e9
		if typeof(fireclickdetector) == "function" then
			pcall(fireclickdetector, detector)
		end
	until backpack:FindFirstChild(wName) or (tick() - startT) > 1.2

	task.wait(0.4)
	repeat
		task.wait()
		hrp.CFrame = oldPos
	until (hrp.Position - oldPos.Position).Magnitude < 3
end

local function getAllSpecialWeapons()
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local backpack = plr:FindFirstChildOfClass("Backpack")
	local map = workspace:FindFirstChild("Map")
	local sys = map and map:FindFirstChild("System")
	if not hrp or not hrp:IsA("BasePart") or not backpack or not sys then return end

	local collections = {
		"FirePotionCollection", "ShotgunCollection", "KnifeCollection",
		"HatchetCollection", "RustyShovelCollection", "WaterJugCollection",
		"HandgunCollection", "ShovelCollection",
	}

	for _, obj in ipairs(sys:GetDescendants()) do
		if obj:IsA("ClickDetector") and obj.Parent and table.find(collections, obj.Parent.Name) and not obj.Parent:FindFirstAncestor("Locker") then
			local basePart = obj.Parent:FindFirstChildWhichIsA("BasePart")
			if basePart then
				local name = obj.Parent.Name:gsub("Collection", ""):gsub("(%l)(%u)", "%1 %2")
				local old = hrp.CFrame
				local start = tick()
				repeat
					task.wait()
					hrp.CFrame = basePart.CFrame
					if typeof(fireclickdetector) == "function" then
						pcall(fireclickdetector, obj)
					end
				until backpack:FindFirstChild(name) or (tick() - start) > 0.8
				task.wait(0.1)
				hrp.CFrame = old
			end
		end
	end
end

local function infectYourself()
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local map = workspace:FindFirstChild("Map")
	local inf = map and map:FindFirstChild("Infectors") and map.Infectors:FindFirstChild("Infector")
	local part = inf and inf:FindFirstChild("Part")
	if hrp and hrp:IsA("BasePart") and part and part:IsA("BasePart") and typeof(firetouchinterest) == "function" then
		pcall(firetouchinterest, hrp, part, 0)
		task.delay(0.1, function()
			pcall(firetouchinterest, hrp, part, 1)
		end)
	end
end

local function setInfectReach(n: number)
	local char = plr.Character
	local torso = char and char:FindFirstChild("Torso")
	local p = torso and torso:FindFirstChild("Part")
	if p and p:IsA("BasePart") then
		p.Size = Vector3.new(7, 2, n)
		p.Massless = true
		p.Transparency = 0.6
		if not p:FindFirstChildOfClass("SelectionBox") then
			local box = Instance.new("SelectionBox")
			box.Adornee = p
			box.Parent = p
		end
	end
end

local function setBrickTouchState(brickColorName: string, disabled: boolean)
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and p.BrickColor.Name == brickColorName then
			p.CanTouch = not disabled
			p.CanQuery = not disabled
		end
	end
end

local function zeroGrabCooldown()
	local char = plr.Character
	local inf = char and char:FindFirstChild("Infected")
	local infectNode = inf and inf:FindFirstChild("Infect")
	local cd = infectNode and infectNode:FindFirstChild("Cooldown")
	if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
		cd.Value = 0
	end
end

local function toggleFullbright(enabled: boolean)
	fullbrightOn = enabled
	if enabled then
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.Brightness = 2
		Lighting.FogEnd = 1e10
		for _, effect in ipairs(Lighting:GetDescendants()) do
			if effect:IsA("BloomEffect") or effect:IsA("BlurEffect") or effect:IsA("ColorCorrectionEffect") or effect:IsA("SunRaysEffect") then
				effect.Enabled = false
			end
		end
	else
		Lighting.Ambient = Color3.fromRGB(170, 170, 170)
		Lighting.Brightness = 1
		Lighting.FogEnd = 100000
	end
end

local function noFog()
	Lighting.FogStart = math.huge
	Lighting.FogEnd = math.huge
end

local function quickSeismicCheck()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local old = cam.CFrame
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.new(-20, 6, -10) * CFrame.Angles(0, math.rad(90), 0)
	task.wait(2.5)
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = old
end

local function spawnExitButton()
	local parentGui: Instance = playerGui
	pcall(function()
		if game:GetService("CoreGui") then
			parentGui = game:GetService("CoreGui")
		end
	end)
	local sg = Instance.new("ScreenGui")
	sg.ResetOnSpawn = false
	sg.Parent = parentGui

	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(140, 55)
	b.Position = UDim2.new(1, -160, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
	b.Text = "EXIT"
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 30
	b.Parent = sg
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)

	b.MouseButton1Click:Connect(function()
		plr:Kick("gg")
		task.wait(0.1)
		pcall(function()
			game:Shutdown()
		end)
	end)
end

local function spawnRejoinButton()
	local parentGui: Instance = playerGui
	pcall(function()
		if game:GetService("CoreGui") then
			parentGui = game:GetService("CoreGui")
		end
	end)
	local sg = Instance.new("ScreenGui")
	sg.ResetOnSpawn = false
	sg.Parent = parentGui

	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(140, 55)
	b.Position = UDim2.new(1, -160, 0, 100)
	b.BackgroundColor3 = Color3.fromRGB(0, 120, 255)
	b.Text = "REJOIN"
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 30
	b.Parent = sg
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)

	b.MouseButton1Click:Connect(function()
		pcall(function()
			TeleportService:Teleport(game.PlaceId, plr)
		end)
	end)
end

-- Loops de funciones
task.spawn(function()
	while true do
		task.wait()
		if autoZero and plr.Character then
			local tool = plr.Character:FindFirstChildOfClass("Tool")
			local cd = tool and tool:FindFirstChild("Cooldown")
			if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
				cd.Value = 0
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait()
		if autoLegit and plr.Character then
			local tool = plr.Character:FindFirstChildOfClass("Tool")
			local cd = tool and tool:FindFirstChild("Cooldown")
			if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
				cd.Value = 0.5
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if antiStunRunning then
			pcall(function()
				local char = plr.Character
				local stats = char and char:FindFirstChild("Stats")
				local downed = stats and stats:FindFirstChild("Downed")
				local ragdoll = stats and stats:FindFirstChild("Ragdoll")
				if (downed and downed:IsA("BoolValue") and downed.Value) or (ragdoll and ragdoll:IsA("BoolValue") and ragdoll.Value) then
					local h = char and char:FindFirstChildOfClass("Humanoid")
					if h then
						h.WalkSpeed = 20
						h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
					end
					if downed and downed:IsA("BoolValue") then downed.Value = false end
					if ragdoll and ragdoll:IsA("BoolValue") then ragdoll.Value = false end
				end
			end)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if autoGrabKeys then
			local particles = workspace:FindFirstChild("Particles")
			local char = plr.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if particles and hrp and hrp:IsA("BasePart") and typeof(firetouchinterest) == "function" then
				for _, k in ipairs(particles:GetChildren()) do
					if k:IsA("BasePart") and string.find(string.lower(k.Name), "key") then
						pcall(firetouchinterest, hrp, k, 0)
						task.delay(0.1, function()
							pcall(firetouchinterest, hrp, k, 1)
						end)
					end
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.4)
		if autoGrabCoins then
			local map = workspace:FindFirstChild("Map")
			local sys = map and map:FindFirstChild("System")
			local char = plr.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if sys and hrp and hrp:IsA("BasePart") and typeof(firetouchinterest) == "function" then
				for _, c in ipairs(sys:GetDescendants()) do
					if c.Name == "SmileCoin" and c:IsA("BasePart") and c:FindFirstChild("TouchInterest") then
						pcall(firetouchinterest, hrp, c, 0)
						task.delay(0.1, function()
							pcall(firetouchinterest, hrp, c, 1)
						end)
					end
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.3)
		if antiBlackHole and plr.Character then
			for _, b in ipairs(plr.Character:GetDescendants()) do
				if b:IsA("BodyMover") then
					b:Destroy()
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if killNearbyNpcs then
			local char = plr.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local parts = workspace:GetPartBoundsInRadius(hrp.Position, 45)
				for _, p in ipairs(parts) do
					local parentModel = p.Parent
					if not p.Anchored and parentModel and not Players:GetPlayerFromCharacter(parentModel) then
						local h = parentModel:FindFirstChildOfClass("Humanoid")
						if h then
							pcall(function()
								if typeof(sethiddenproperty) == "function" then
									sethiddenproperty(plr, "SimulationRadius", 1e9)
								end
							end)
							h.Health = 0
						end
					end
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.1)
		if speedOn and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
			plr.Character.Humanoid.WalkSpeed = speedVal
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.1)
		if noclipOn and plr.Character then
			for _, p in ipairs(plr.Character:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = false
				end
			end
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if infJump and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
		plr.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

plr.CharacterAdded:Connect(function(char)
	char.DescendantAdded:Connect(function(obj)
		if autoReachNew and savedReachSize > 0 and obj:IsA("Tool") then
			task.wait(0.15)
			applyReachToInstance(obj, savedReachSize)
		end
	end)
end)

-- Interfaz tematica de agua (sin Rayfield)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HydroInfectiousSmileGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local FULL_SIZE = UDim2.fromOffset(520, 400)
local MIN_SIZE = UDim2.fromOffset(520, 48)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = FULL_SIZE
mainFrame.Position = UDim2.new(0.5, -260, 0.5, -200)
mainFrame.BackgroundColor3 = Color3.fromRGB(7, 22, 36)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(34, 211, 238)
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.35
mainStroke.Parent = mainFrame

local waterGradient = Instance.new("UIGradient")
waterGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(9, 34, 54)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(6, 22, 36)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 13, 23)),
})
waterGradient.Rotation = 135
waterGradient.Parent = mainFrame

local header = Instance.new("Frame")
header.Size = UDim2.new(1, -24, 0, 34)
header.Position = UDim2.fromOffset(12, 7)
header.BackgroundTransparency = 1
header.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.75, 0, 1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "HYDRO // INFECTIOUS SMILE"
titleLabel.TextColor3 = Color3.fromRGB(224, 242, 254)
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.fromOffset(28, 28)
minimizeBtn.Position = UDim2.new(1, -62, 0.5, -14)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(12, 74, 110)
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(224, 242, 254)
minimizeBtn.TextSize = 16
minimizeBtn.Parent = header
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 7)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.new(1, -28, 0.5, -14)
closeBtn.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
closeBtn.BorderSizePixel = 0
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(254, 226, 226)
closeBtn.TextSize = 13
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local bodyContainer = Instance.new("Frame")
bodyContainer.Size = UDim2.new(1, -24, 1, -54)
bodyContainer.Position = UDim2.fromOffset(12, 46)
bodyContainer.BackgroundTransparency = 1
bodyContainer.Parent = mainFrame

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, 0, 0, 32)
tabBar.BackgroundTransparency = 1
tabBar.Parent = bodyContainer

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabBar

local pagesHolder = Instance.new("Frame")
pagesHolder.Size = UDim2.new(1, 0, 1, -40)
pagesHolder.Position = UDim2.fromOffset(0, 40)
pagesHolder.BackgroundTransparency = 1
pagesHolder.Parent = bodyContainer

local pages: { [string]: ScrollingFrame } = {}
local tabBtns: { [string]: TextButton } = {}

local function openTab(name: string)
	for pName, page in pairs(pages) do
		page.Visible = (pName == name)
	end
	for bName, btn in pairs(tabBtns) do
		btn.BackgroundColor3 = (bName == name) and Color3.fromRGB(14, 116, 144) or Color3.fromRGB(9, 32, 52)
	end
end

local function makeTab(name: string, idx: number): ScrollingFrame
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = idx
	btn.Size = UDim2.new(0.25, -6, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(9, 32, 52)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(224, 242, 254)
	btn.TextSize = 11
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundColor3 = Color3.fromRGB(5, 17, 29)
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(34, 211, 238)
	page.CanvasSize = UDim2.fromOffset(0, 0)
	page.Visible = false
	page.Parent = pagesHolder
	Instance.new("UICorner", page).CornerRadius = UDim.new(0, 10)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = page

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 16)
	end)

	btn.MouseButton1Click:Connect(function()
		openTab(name)
	end)

	pages[name] = page
	tabBtns[name] = btn
	return page
end

local orderCounter = 0
local function nextId(): number
	orderCounter += 1
	return orderCounter
end

local function addSection(parent: ScrollingFrame, title: string)
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = nextId()
	lbl.Size = UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = "-- " .. title
	lbl.TextColor3 = Color3.fromRGB(34, 211, 238)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
end

local function addButton(parent: ScrollingFrame, label: string, cb: () -> ())
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextId()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = label
	btn.TextColor3 = Color3.fromRGB(240, 249, 255)
	btn.TextSize = 12
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	btn.MouseButton1Click:Connect(cb)
end

local function addToggle(parent: ScrollingFrame, label: string, initial: boolean, cb: (boolean) -> ())
	local active = initial
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextId()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = active and Color3.fromRGB(8, 145, 178) or Color3.fromRGB(10, 32, 52)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = label .. ": " .. (active and "ON" or "OFF")
	btn.TextColor3 = Color3.fromRGB(224, 242, 254)
	btn.TextSize = 12
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	btn.MouseButton1Click:Connect(function()
		active = not active
		btn.Text = label .. ": " .. (active and "ON" or "OFF")
		btn.BackgroundColor3 = active and Color3.fromRGB(8, 145, 178) or Color3.fromRGB(10, 32, 52)
		cb(active)
	end)
end

local function addInput(parent: ScrollingFrame, placeholder: string, cb: (string) -> ())
	local box = Instance.new("TextBox")
	box.LayoutOrder = nextId()
	box.Size = UDim2.new(1, 0, 0, 30)
	box.BackgroundColor3 = Color3.fromRGB(9, 28, 46)
	box.BorderSizePixel = 0
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(100, 150, 180)
	box.Text = ""
	box.TextColor3 = Color3.fromRGB(240, 249, 255)
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = parent
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)

	box.FocusLost:Connect(function()
		cb(box.Text)
	end)
end

local humanTab = makeTab("Human", 1)
local infectedTab = makeTab("Infected", 2)
local miscTab = makeTab("Events / Misc", 3)
local hacksTab = makeTab("Hacks", 4)

-- Human
addSection(humanTab, "Weapons - Cooldown & Reach")
for _, weaponName in ipairs({ "Bat", "Bottle", "Katana", "Branch", "Spare", "Chain" }) do
	addButton(humanTab, "Instant Cooldown: " .. weaponName, function()
		for _, tool in ipairs(getAllTools()) do
			if tool.Name == weaponName and tool:FindFirstChild("Cooldown") then
				local cd = tool:FindFirstChild("Cooldown")
				if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
					cd.Value = 0
				end
			end
		end
	end)
end

addToggle(humanTab, "Auto Zero Cooldown", false, function(v) autoZero = v end)
addToggle(humanTab, "Auto 0.5 Cooldown (looks legit)", false, function(v) autoLegit = v end)
addToggle(humanTab, "Disable Killbricks", false, function(v)
	killbricksOff = v
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, part in ipairs(map:GetDescendants()) do
			if part:IsA("BasePart") and part:FindFirstChild("TouchInterest") and string.find(string.lower(part.Name), "kill") then
				part.CanTouch = not v
				part.CanQuery = not v
			end
		end
	end
end)
addInput(humanTab, "Weapon Reach Size (15-30, 0 = off)", function(txt)
	local num = tonumber(txt)
	if num and num > 0 then
		savedReachSize = num
		for _, tool in ipairs(getAllTools()) do
			applyReachToInstance(tool, num)
		end
	elseif num == 0 then
		savedReachSize = 0
	end
end)
addToggle(humanTab, "Auto Reach on New Weapons", false, function(v) autoReachNew = v end)
addButton(humanTab, "Get Main Weapon", getMainWeapon)
addButton(humanTab, "Get All Special Weapons", getAllSpecialWeapons)
addButton(humanTab, "Delete Current Tool", function()
	local tool = plr.Character and plr.Character:FindFirstChildOfClass("Tool")
	if tool then tool:Destroy() end
end)

-- Infected
addSection(infectedTab, "Infected")
addButton(infectedTab, "Infect Yourself", infectYourself)
addInput(infectedTab, "Infect Reach (Z length, 15-50)", function(val)
	local n = tonumber(val)
	if n then setInfectReach(n) end
end)
addToggle(infectedTab, "Anti Orange Smilers", false, function(v)
	antiOrangeSmilers = v
	setBrickTouchState("Neon orange", v)
end)
addToggle(infectedTab, "Anti White Infect Objects", false, function(v)
	antiWhiteInfect = v
	setBrickTouchState("Institutional white", v)
end)
addToggle(infectedTab, "Anti Stun / Down", false, function(v) antiStunRunning = v end)
addButton(infectedTab, "Zero Grab Cooldown", zeroGrabCooldown)

-- Events / Misc
addSection(miscTab, "Events & Visuals")
addToggle(miscTab, "Auto Grab Keys", false, function(v) autoGrabKeys = v end)
addToggle(miscTab, "Auto Grab SmileCoins", false, function(v) autoGrabCoins = v end)
addToggle(miscTab, "Fullbright", false, function(v) toggleFullbright(v) end)
addButton(miscTab, "No Fog", noFog)
addButton(miscTab, "Quick Seismic Check", quickSeismicCheck)

addSection(miscTab, "Other Stuff & Ragebait")
addToggle(miscTab, "Anti Black Hole / BodyMovers", false, function(v) antiBlackHole = v end)
addToggle(miscTab, "Kill Nearby NPCs (45 stud)", false, function(v) killNearbyNpcs = v end)
addToggle(miscTab, "No Echo/Reverb Sound", false, function(v)
	if v then
		SoundService:ResetPropertyToDefault("AmbientReverb")
	else
		SoundService.AmbientReverb = Enum.ReverbType.Cave
	end
end)
addButton(miscTab, "Spawn EXIT Button", spawnExitButton)
addButton(miscTab, "Spawn REJOIN Button", spawnRejoinButton)

-- Hacks
addSection(hacksTab, "Movement")
addInput(hacksTab, "Walk Speed (0-100)", function(val)
	local n = tonumber(val)
	if n then
		speedVal = n
		speedOn = (n > 0)
	end
end)
addToggle(hacksTab, "Infinite Jump", false, function(v) infJump = v end)
addToggle(hacksTab, "Noclip", false, function(v) noclipOn = v end)

minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	bodyContainer.Visible = not isMinimized
	minimizeBtn.Text = isMinimized and "+" or "-"
	TweenService:Create(
		mainFrame,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = isMinimized and MIN_SIZE or FULL_SIZE }
	):Play()
end)

closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
end)

openTab("Human")