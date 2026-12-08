--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Safe anti-cheat cleanup if present
pcall(function()
	local map = workspace:FindFirstChild("Map")
	if map and map:FindFirstChild("AntiHack") then
		map.AntiHack:Destroy()
	end
	local char = player.Character
	if char then
		if char:FindFirstChild("StayOnPart") then char.StayOnPart:Destroy() end
		if char:FindFirstChild("HumanoidInit") then char.HumanoidInit:Destroy() end
	end
end)

-- Optional executor network helpers (safely guarded)
pcall(function()
	local env = (typeof(getgenv) == "function") and getgenv() or nil
	if env and typeof(newcclosure) == "function" and typeof(gethiddenproperty) == "function" and typeof(sethiddenproperty) == "function" then
		env.isNetworkOwner = newcclosure(function(part: BasePart)
			return not part.Anchored and part.ReceiveAge == 0 and gethiddenproperty(part, "NetworkIsSleeping") == false
		end)
		env.setSimulationRadius = newcclosure(function(minr: number?, maxr: number?)
			sethiddenproperty(player, "SimulationRadius", minr or 1e9)
			sethiddenproperty(player, "MaxSimulationRadius", maxr or 1e9)
			sethiddenproperty(player, "MaximumSimulationRadius", maxr or 1e9)
		end)
	end
end)

local SCAN_ROOTS: { Instance } = {
	workspace,
	ReplicatedStorage,
}

local OPTIONAL_PICKUP_REMOTE_NAME: string? = nil

local COLOR_ABBR_MAP: { [string]: string } = {
	r = "Red", rd = "Red", red = "Red", crimson = "Red", scarlet = "Red",
	b = "Blue", bl = "Blue", blu = "Blue", blue = "Blue", navy = "Blue", cobalt = "Blue",
	g = "Green", gr = "Green", grn = "Green", green = "Green", lime = "Green", emerald = "Green",
	y = "Yellow", yl = "Yellow", yel = "Yellow", yellow = "Yellow",
	gd = "Gold", gld = "Gold", gold = "Gold", amber = "Gold",
	o = "Orange", ["or"] = "Orange", org = "Orange", orange = "Orange",
	p = "Purple", pr = "Purple", purp = "Purple", purple = "Purple", violet = "Purple",
	pk = "Pink", pink = "Pink", mg = "Magenta", magenta = "Magenta",
	c = "Cyan", cy = "Cyan", cyan = "Cyan", aq = "Aqua", aqua = "Aqua", tl = "Teal", teal = "Teal",
	w = "White", wt = "White", wht = "White", white = "White",
	sv = "Silver", slv = "Silver", silver = "Silver",
	gy = "Gray", gry = "Gray", gray = "Gray", grey = "Gray",
	bk = "Black", blk = "Black", black = "Black",
}

local COLOR_BADGE_MAP: { [string]: Color3 } = {
	Red = Color3.fromRGB(239, 68, 68),
	Blue = Color3.fromRGB(59, 130, 246),
	Green = Color3.fromRGB(34, 197, 94),
	Yellow = Color3.fromRGB(250, 204, 21),
	Gold = Color3.fromRGB(245, 158, 11),
	Orange = Color3.fromRGB(249, 115, 22),
	Purple = Color3.fromRGB(168, 85, 247),
	Pink = Color3.fromRGB(244, 114, 182),
	Magenta = Color3.fromRGB(217, 70, 239),
	Cyan = Color3.fromRGB(34, 211, 238),
	Aqua = Color3.fromRGB(45, 212, 191),
	Teal = Color3.fromRGB(20, 184, 166),
	White = Color3.fromRGB(226, 232, 240),
	Silver = Color3.fromRGB(148, 163, 184),
	Gray = Color3.fromRGB(100, 116, 139),
	Black = Color3.fromRGB(30, 41, 59),
}

-- Shared state for extracted features
local autoZeroCooldown = false
local autoLegitCooldown = false
local killbricksDisabled = false
local savedReachSize = 10
local autoReachNew = false
local antiOrangeSmilers = false
local antiWhiteInfect = false
local antiStunRunning = false
local autoGrabKeys = false
local autoGrabCoins = false
local antiBlackHole = false
local killNearbyNpcs = false
local speedVal = 16
local speedOn = false
local noclipOn = false
local infJump = false
local isCollectingAll = false
local isMinimized = false

local statusLabel: TextLabel? = nil
local function setStatus(msg: string)
	if statusLabel then
		statusLabel.Text = msg
	end
end

local function getCharacterParts(): (Model?, Humanoid?, BasePart?)
	local char = player.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return char, hum, hrp
	end
	return char, hum, nil
end

-- Helper from source: get all tools (Character + Backpack)
local function getAllTools(): { Tool }
	local tools: { Tool } = {}
	local char = player.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(tools, item)
			end
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(tools, item)
			end
		end
	end
	return tools
end

local function applyReachToTool(tool: Instance, sizeNum: number)
	if sizeNum <= 0 then
		return
	end
	for _, part in ipairs(tool:GetDescendants()) do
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

local function setTouchAndQueryByBrickColor(brickColorName: string, disabled: boolean)
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and p.BrickColor.Name == brickColorName then
			p.CanTouch = not disabled
			p.CanQuery = not disabled
		end
	end
end

local function setKillbricksState(disabled: boolean)
	killbricksDisabled = disabled
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, part in ipairs(map:GetDescendants()) do
		if part:IsA("BasePart") and part:FindFirstChild("TouchInterest") and string.find(string.lower(part.Name), "kill") then
			part.CanTouch = not disabled
			part.CanQuery = not disabled
		end
	end
end

local function getMainWeapon()
	local _, _, hrp = getCharacterParts()
	local backpack = player:FindFirstChildOfClass("Backpack")
	local map = workspace:FindFirstChild("Map")
	if not hrp or not backpack or not map then
		setStatus("Missing character or Map.")
		return
	end

	local oldPos = hrp.CFrame
	local wName = "Bat"
	pcall(function()
		local mkt = player:FindFirstChild("Marketplace")
		local mainW = mkt and mkt:FindFirstChild("Main Weapon")
		local eq = mainW and mainW:FindFirstChild("Equipped")
		if eq and typeof(eq.Value) == "string" and eq.Value ~= "" and eq.Value ~= "Default" then
			wName = eq.Value
		end
	end)

	local batCol = map:FindFirstChild("HumanBase")
		and map.HumanBase:FindFirstChild("Vendor")
		and map.HumanBase.Vendor:FindFirstChild("BatCollection")
	local hitBox = batCol and batCol:FindFirstChild("HitBox")
	local detector = batCol and batCol:FindFirstChildOfClass("ClickDetector")

	if not hitBox or not hitBox:IsA("BasePart") or not detector then
		setStatus("BatCollection not found.")
		return
	end

	local startT = tick()
	repeat
		task.wait()
		hrp.CFrame = hitBox.CFrame
		detector.MaxActivationDistance = 9e9
		if typeof(fireclickdetector) == "function" then
			pcall(fireclickdetector, detector)
		end
	until backpack:FindFirstChild(wName) or (tick() - startT) > 1.2

	task.wait(0.35)
	repeat
		task.wait()
		hrp.CFrame = oldPos
	until (hrp.Position - oldPos.Position).Magnitude < 3
	setStatus("Checked main weapon: " .. wName)
end

local function getAllSpecialWeapons()
	local _, _, hrp = getCharacterParts()
	local backpack = player:FindFirstChildOfClass("Backpack")
	local map = workspace:FindFirstChild("Map")
	local sys = map and map:FindFirstChild("System")
	if not hrp or not backpack or not sys then
		setStatus("Map.System not found.")
		return
	end

	local collections = {
		"FirePotionCollection", "ShotgunCollection", "KnifeCollection",
		"HatchetCollection", "RustyShovelCollection", "WaterJugCollection",
		"HandgunCollection", "ShovelCollection",
	}

	local count = 0
	for _, obj in ipairs(sys:GetDescendants()) do
		if obj:IsA("ClickDetector") and obj.Parent and table.find(collections, obj.Parent.Name) and not obj.Parent:FindFirstAncestor("Locker") then
			local basePart = obj.Parent:FindFirstChildWhichIsA("BasePart")
			if basePart then
				local cleanName = obj.Parent.Name:gsub("Collection", ""):gsub("(%l)(%u)", "%1 %2")
				local old = hrp.CFrame
				local start = tick()
				repeat
					task.wait()
					hrp.CFrame = basePart.CFrame
					if typeof(fireclickdetector) == "function" then
						pcall(fireclickdetector, obj)
					end
				until backpack:FindFirstChild(cleanName) or (tick() - start) > 0.8
				task.wait(0.1)
				hrp.CFrame = old
				count += 1
			end
		end
	end
	setStatus(string.format("Processed %d special weapon nodes.", count))
end

local function infectYourself()
	local _, _, hrp = getCharacterParts()
	local map = workspace:FindFirstChild("Map")
	local inf = map and map:FindFirstChild("Infectors") and map.Infectors:FindFirstChild("Infector")
	local part = inf and inf:FindFirstChild("Part")
	if hrp and part and part:IsA("BasePart") and typeof(firetouchinterest) == "function" then
		pcall(firetouchinterest, hrp, part, 0)
		task.delay(0.1, function()
			pcall(firetouchinterest, hrp, part, 1)
		end)
		setStatus("Triggered Infector touch.")
	else
		setStatus("Infector part or touch interest unavailable.")
	end
end

local function setInfectReach(zLen: number)
	local char = player.Character
	local torso = char and char:FindFirstChild("Torso")
	local part = torso and torso:FindFirstChild("Part")
	if part and part:IsA("BasePart") then
		part.Size = Vector3.new(7, 2, zLen)
		part.Massless = true
		part.Transparency = 0.6
		if not part:FindFirstChildOfClass("SelectionBox") then
			local box = Instance.new("SelectionBox")
			box.Adornee = part
			box.Parent = part
		end
		setStatus("Infect reach set to Z = " .. tostring(zLen))
	else
		setStatus("Torso.Part not found.")
	end
end

local function zeroGrabCooldown()
	local char = player.Character
	local inf = char and char:FindFirstChild("Infected")
	local infectNode = inf and inf:FindFirstChild("Infect")
	local cd = infectNode and infectNode:FindFirstChild("Cooldown")
	if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
		cd.Value = 0
		setStatus("Zeroed Infected grab cooldown.")
	else
		setStatus("Infected.Infect.Cooldown not found.")
	end
end

local function setFullbright(enabled: boolean)
	if enabled then
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.Brightness = 2
		Lighting.FogEnd = 1e10
		for _, effect in ipairs(Lighting:GetDescendants()) do
			if effect:IsA("BloomEffect") or effect:IsA("BlurEffect") or effect:IsA("ColorCorrectionEffect") or effect:IsA("SunRaysEffect") then
				effect.Enabled = false
			end
		end
		setStatus("Fullbright enabled.")
	else
		Lighting.Ambient = Color3.fromRGB(170, 170, 170)
		Lighting.Brightness = 1
		Lighting.FogEnd = 100000
		setStatus("Fullbright reset.")
	end
end

local function noFog()
	Lighting.FogStart = math.huge
	Lighting.FogEnd = math.huge
	setStatus("Fog removed.")
end

local function quickSeismicCheck()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local old = cam.CFrame
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.new(-20, 6, -10) * CFrame.Angles(0, math.rad(90), 0)
	setStatus("Seismic camera check...")
	task.wait(2.5)
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = old
	setStatus("Seismic camera returned.")
end

local function spawnExitButton()
	local parentGui: Instance = playerGui
	pcall(function()
		if game:GetService("CoreGui") then
			parentGui = game:GetService("CoreGui")
		end
	end)
	local sg = Instance.new("ScreenGui")
	sg.Name = "HydroExitGui"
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
		player:Kick("gg")
		task.wait(0.1)
		pcall(function()
			game:Shutdown()
		end)
	end)
	setStatus("Spawned EXIT button.")
end

local function spawnRejoinButton()
	local parentGui: Instance = playerGui
	pcall(function()
		if game:GetService("CoreGui") then
			parentGui = game:GetService("CoreGui")
		end
	end)
	local sg = Instance.new("ScreenGui")
	sg.Name = "HydroRejoinGui"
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
			TeleportService:Teleport(game.PlaceId, player)
		end)
	end)
	setStatus("Spawned REJOIN button.")
end

-- Background loops for extracted toggles
task.spawn(function()
	while true do
		task.wait()
		local char = player.Character
		if char then
			local tool = char:FindFirstChildOfClass("Tool")
			local cd = tool and tool:FindFirstChild("Cooldown")
			if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
				if autoZeroCooldown then
					cd.Value = 0
				elseif autoLegitCooldown then
					cd.Value = 0.5
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if antiStunRunning then
			pcall(function()
				local char = player.Character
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
			local _, _, hrp = getCharacterParts()
			if particles and hrp and typeof(firetouchinterest) == "function" then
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
			local _, _, hrp = getCharacterParts()
			if sys and hrp and typeof(firetouchinterest) == "function" then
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
		if antiBlackHole and player.Character then
			for _, b in ipairs(player.Character:GetDescendants()) do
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
			local _, _, hrp = getCharacterParts()
			if hrp then
				local parts = workspace:GetPartBoundsInRadius(hrp.Position, 45)
				for _, p in ipairs(parts) do
					local parentModel = p.Parent
					if not p.Anchored and parentModel and not Players:GetPlayerFromCharacter(parentModel) then
						local h = parentModel:FindFirstChildOfClass("Humanoid")
						if h then
							pcall(function()
								if typeof(sethiddenproperty) == "function" then
									sethiddenproperty(player, "SimulationRadius", 1e9)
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
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if speedOn and hum then
				hum.WalkSpeed = speedVal
			end
			if noclipOn then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then
						p.CanCollide = false
					end
				end
			end
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if infJump then
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end)

player.CharacterAdded:Connect(function(char)
	char.DescendantAdded:Connect(function(obj)
		if autoReachNew and savedReachSize > 0 and obj:IsA("Tool") then
			task.wait(0.15)
			applyReachToTool(obj, savedReachSize)
		end
	end)
end)

-- Key & abbreviation scanner logic
local function normalizeTokens(raw: string): { string }
	local cleaned = string.lower(raw):gsub("[^%a%d]+", " ")
	local tokens: { string } = {}
	for token in string.gmatch(cleaned, "%S+") do
		table.insert(tokens, token)
	end
	return tokens
end

local function resolveKeyColor(inst: Instance): string?
	local attrColor = inst:GetAttribute("KeyColor") or inst:GetAttribute("Color")
	if typeof(attrColor) == "string" and attrColor ~= "" then
		local lowerAttr = string.lower(attrColor)
		if COLOR_ABBR_MAP[lowerAttr] then
			return COLOR_ABBR_MAP[lowerAttr]
		end
		return attrColor:sub(1, 1):upper() .. attrColor:sub(2)
	end

	for _, token in ipairs(normalizeTokens(inst.Name)) do
		if COLOR_ABBR_MAP[token] then
			return COLOR_ABBR_MAP[token]
		end
	end

	local c3 = inst:GetAttribute("Tint") or inst:GetAttribute("KeyTint")
	if typeof(c3) == "Color3" then
		if c3.R > 0.7 and c3.G < 0.35 and c3.B < 0.35 then
			return "Red"
		elseif c3.B > 0.7 and c3.R < 0.35 then
			return "Blue"
		elseif c3.G > 0.65 and c3.R < 0.45 then
			return "Green"
		elseif c3.R > 0.75 and c3.G > 0.75 and c3.B < 0.35 then
			return "Yellow"
		end
	end
	return nil
end

local function isKeyCandidate(inst: Instance): boolean
	if inst:GetAttribute("IsKey") == true then
		return true
	end
	for _, token in ipairs(normalizeTokens(inst.Name)) do
		if token == "key" or token == "keys" or token:match("^key[%a%d]*$") then
			return true
		end
	end
	return false
end

type FoundKey = {
	Name: string,
	Color: string,
	Path: string,
	InstanceRef: Instance,
}

local function findTargetCFrame(inst: Instance): CFrame?
	if inst:IsA("BasePart") then
		return inst.CFrame + Vector3.new(0, 3, 0)
	elseif inst:IsA("Model") then
		return inst:GetPivot() + Vector3.new(0, 3, 0)
	elseif inst:IsA("Tool") then
		local handle = inst:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			return handle.CFrame + Vector3.new(0, 3, 0)
		end
	end
	local ancestorPart = inst:FindFirstAncestorOfClass("BasePart")
	if ancestorPart then
		return ancestorPart.CFrame + Vector3.new(0, 3, 0)
	end
	local ancestorModel = inst:FindFirstAncestorOfClass("Model")
	if ancestorModel then
		return ancestorModel:GetPivot() + Vector3.new(0, 3, 0)
	end
	return nil
end

local function teleportToInstance(inst: Instance): boolean
	local _, _, hrp = getCharacterParts()
	if not hrp then
		return false
	end
	local targetCf = findTargetCFrame(inst)
	if not targetCf then
		return false
	end
	hrp.CFrame = targetCf
	return true
end

local function findToolAncestor(inst: Instance): Tool?
	if inst:IsA("Tool") then
		return inst
	end
	return inst:FindFirstAncestorOfClass("Tool")
end

local function equipOrCollectKey(item: FoundKey, waitDuration: number?): boolean
	local backpack = player:FindFirstChildOfClass("Backpack")
	local _, hum, _ = getCharacterParts()
	local inst = item.InstanceRef

	if OPTIONAL_PICKUP_REMOTE_NAME then
		local remote = ReplicatedStorage:FindFirstChild(OPTIONAL_PICKUP_REMOTE_NAME, true)
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer(inst)
		end
	end

	local tool = findToolAncestor(inst)
	if tool and hum then
		if tool.Parent == backpack and player.Character then
			tool.Parent = player.Character
		end
		if tool.Parent == player.Character then
			hum:EquipTool(tool)
			setStatus("Equipped: " .. tool.Name)
			return true
		end
	end

	if inst:IsDescendantOf(workspace) then
		local moved = teleportToInstance(inst)
		task.wait(waitDuration or 0.22)

		if backpack and hum then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") and (child == tool or child.Name == item.Name) then
					hum:EquipTool(child)
					setStatus("Collected & equipped: " .. child.Name)
					return true
				end
			end
		end

		if moved then
			setStatus("Teleported to: " .. item.Name)
			return true
		end
	end

	setStatus("Key (" .. item.Name .. ") has no world position.")
	return false
end

local function scanForKeys(): { FoundKey }
	local results: { FoundKey } = {}
	local seen: { [Instance]: boolean } = {}

	for _, root in ipairs(SCAN_ROOTS) do
		if root then
			for _, desc in ipairs(root:GetDescendants()) do
				if not seen[desc] and isKeyCandidate(desc) then
					seen[desc] = true
					table.insert(results, {
						Name = desc.Name,
						Color = resolveKeyColor(desc) or "Unmarked",
						Path = desc:GetFullName(),
						InstanceRef = desc,
					})
				end
			end
		end
	end

	table.sort(results, function(a, b)
		if a.Color == b.Color then
			return a.Name < b.Name
		end
		return a.Color < b.Color
	end)

	return results
end

-- Build dark minimalist water-themed UI with tabs, minimize, and close
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HydroTideHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local FULL_SIZE = UDim2.fromOffset(520, 410)
local MIN_SIZE = UDim2.fromOffset(520, 50)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = FULL_SIZE
mainFrame.Position = UDim2.new(0.5, -260, 0.5, -205)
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

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 30, 48)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 14, 24)),
})
gradient.Rotation = 135
gradient.Parent = mainFrame

local header = Instance.new("Frame")
header.Size = UDim2.new(1, -24, 0, 34)
header.Position = UDim2.fromOffset(12, 8)
header.BackgroundTransparency = 1
header.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.68, 0, 1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "HYDRO // KEYS & TIDE HUB"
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
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)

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
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

local bodyContainer = Instance.new("Frame")
bodyContainer.Name = "BodyContainer"
bodyContainer.Size = UDim2.new(1, -24, 1, -72)
bodyContainer.Position = UDim2.fromOffset(12, 46)
bodyContainer.BackgroundTransparency = 1
bodyContainer.Parent = mainFrame

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, 0, 0, 30)
tabBar.BackgroundTransparency = 1
tabBar.Parent = bodyContainer

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabBar

local pagesContainer = Instance.new("Frame")
pagesContainer.Size = UDim2.new(1, 0, 1, -36)
pagesContainer.Position = UDim2.fromOffset(0, 36)
pagesContainer.BackgroundTransparency = 1
pagesContainer.Parent = bodyContainer

local statusBar = Instance.new("TextLabel")
statusBar.Size = UDim2.new(1, -24, 0, 18)
statusBar.Position = UDim2.new(0, 12, 1, -22)
statusBar.BackgroundTransparency = 1
statusBar.Font = Enum.Font.Gotham
statusBar.Text = "Ready."
statusBar.TextColor3 = Color3.fromRGB(125, 211, 252)
statusBar.TextSize = 11
statusBar.TextXAlignment = Enum.TextXAlignment.Left
statusBar.TextTruncate = Enum.TextTruncate.AtEnd
statusBar.Parent = mainFrame
statusLabel = statusBar

local tabButtons: { [string]: TextButton } = {}
local tabPages: { [string]: ScrollingFrame } = {}

local function selectTab(name: string)
	for tabName, page in pairs(tabPages) do
		page.Visible = (tabName == name)
	end
	for tabName, btn in pairs(tabButtons) do
		btn.BackgroundColor3 = (tabName == name) and Color3.fromRGB(14, 116, 144) or Color3.fromRGB(8, 35, 56)
	end
end

local function createTabPage(name: string, orderIdx: number): ScrollingFrame
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = orderIdx
	btn.Size = UDim2.new(0.2, -5, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(8, 35, 56)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(224, 242, 254)
	btn.TextSize = 11
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "Page"
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundColor3 = Color3.fromRGB(5, 17, 29)
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(34, 211, 238)
	page.CanvasSize = UDim2.fromOffset(0, 0)
	page.Visible = false
	page.Parent = pagesContainer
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
		selectTab(name)
	end)

	tabButtons[name] = btn
	tabPages[name] = page
	return page
end

-- UI control helpers for pages
local rowOrder = 0
local function nextOrder(): number
	rowOrder += 1
	return rowOrder
end

local function addSection(parent: ScrollingFrame, text: string)
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = nextOrder()
	lbl.Size = UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = "-- " .. string.upper(text)
	lbl.TextColor3 = Color3.fromRGB(34, 211, 238)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
end

local function addButton(parent: ScrollingFrame, text: string, onClick: () -> ())
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextOrder()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(240, 249, 255)
	btn.TextSize = 12
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	btn.MouseButton1Click:Connect(onClick)
end

local function addToggle(parent: ScrollingFrame, text: string, initial: boolean, onToggle: (boolean) -> ())
	local state = initial
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextOrder()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = state and Color3.fromRGB(8, 145, 178) or Color3.fromRGB(10, 32, 52)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.Text = text .. ": " .. (state and "ON" or "OFF")
	btn.TextColor3 = Color3.fromRGB(224, 242, 254)
	btn.TextSize = 12
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	btn.MouseButton1Click:Connect(function()
		state = not state
		btn.Text = text .. ": " .. (state and "ON" or "OFF")
		btn.BackgroundColor3 = state and Color3.fromRGB(8, 145, 178) or Color3.fromRGB(10, 32, 52)
		onToggle(state)
	end)
end

local function addInput(parent: ScrollingFrame, placeholder: string, onSubmit: (string) -> ())
	local box = Instance.new("TextBox")
	box.LayoutOrder = nextOrder()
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
		onSubmit(box.Text)
	end)
end

-- Create tabs
local keysPage = createTabPage("Keys", 1)
local humanPage = createTabPage("Human", 2)
local infectedPage = createTabPage("Infected", 3)
local miscPage = createTabPage("Misc", 4)
local hacksPage = createTabPage("Hacks", 5)

-- 1. KEYS TAB (Scanner + Abbreviations + Equip/TP + Collect All)
local keyTopBar = Instance.new("Frame")
keyTopBar.LayoutOrder = nextOrder()
keyTopBar.Size = UDim2.new(1, 0, 0, 32)
keyTopBar.BackgroundTransparency = 1
keyTopBar.Parent = keysPage

local scanKeysBtn = Instance.new("TextButton")
scanKeysBtn.Size = UDim2.new(0.42, -4, 1, 0)
scanKeysBtn.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
scanKeysBtn.BorderSizePixel = 0
scanKeysBtn.Font = Enum.Font.GothamBold
scanKeysBtn.Text = "Scan Keys"
scanKeysBtn.TextColor3 = Color3.fromRGB(240, 249, 255)
scanKeysBtn.TextSize = 12
scanKeysBtn.Parent = keyTopBar
Instance.new("UICorner", scanKeysBtn).CornerRadius = UDim.new(0, 7)

local collectAllBtn = Instance.new("TextButton")
collectAllBtn.Size = UDim2.new(0.42, -4, 1, 0)
collectAllBtn.Position = UDim2.new(0.42, 4, 0, 0)
collectAllBtn.BackgroundColor3 = Color3.fromRGB(8, 145, 178)
collectAllBtn.BorderSizePixel = 0
collectAllBtn.Font = Enum.Font.GothamBold
collectAllBtn.Text = "Collect All"
collectAllBtn.TextColor3 = Color3.fromRGB(240, 249, 255)
collectAllBtn.TextSize = 12
collectAllBtn.Parent = keyTopBar
Instance.new("UICorner", collectAllBtn).CornerRadius = UDim.new(0, 7)

local keyCountLbl = Instance.new("TextLabel")
keyCountLbl.Size = UDim2.new(0.16, 0, 1, 0)
keyCountLbl.Position = UDim2.fromScale(0.84, 0)
keyCountLbl.BackgroundTransparency = 1
keyCountLbl.Font = Enum.Font.GothamBold
keyCountLbl.Text = "0"
keyCountLbl.TextColor3 = Color3.fromRGB(103, 232, 249)
keyCountLbl.TextSize = 12
keyCountLbl.TextXAlignment = Enum.TextXAlignment.Right
keyCountLbl.Parent = keyTopBar

local keyListContainer = Instance.new("Frame")
keyListContainer.LayoutOrder = nextOrder()
keyListContainer.Size = UDim2.new(1, 0, 0, 200)
keyListContainer.BackgroundTransparency = 1
keyListContainer.Parent = keysPage

local keyListLayout = Instance.new("UIListLayout")
keyListLayout.Padding = UDim.new(0, 5)
keyListLayout.Parent = keyListContainer

keyListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	keyListContainer.Size = UDim2.new(1, 0, 0, math.max(40, keyListLayout.AbsoluteContentSize.Y))
end)

local cachedKeys: { FoundKey } = {}

local function refreshKeysList()
	for _, child in ipairs(keyListContainer:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	cachedKeys = scanForKeys()
	keyCountLbl.Text = tostring(#cachedKeys)

	if #cachedKeys == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, 0, 0, 36)
		empty.BackgroundTransparency = 1
		empty.Font = Enum.Font.Gotham
		empty.Text = "No keys found in workspace or ReplicatedStorage."
		empty.TextColor3 = Color3.fromRGB(148, 163, 184)
		empty.TextSize = 12
		empty.Parent = keyListContainer
		return
	end

	for i, item in ipairs(cachedKeys) do
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, 40)
		row.BackgroundColor3 = Color3.fromRGB(10, 32, 52)
		row.BorderSizePixel = 0
		row.Parent = keyListContainer
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local badge = Instance.new("Frame")
		badge.Size = UDim2.fromOffset(8, 24)
		badge.Position = UDim2.fromOffset(8, 8)
		badge.BackgroundColor3 = COLOR_BADGE_MAP[item.Color] or Color3.fromRGB(56, 189, 248)
		badge.BorderSizePixel = 0
		badge.Parent = row
		Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

		local nLbl = Instance.new("TextLabel")
		nLbl.Size = UDim2.new(0.45, -24, 0, 18)
		nLbl.Position = UDim2.fromOffset(22, 3)
		nLbl.BackgroundTransparency = 1
		nLbl.Font = Enum.Font.GothamBold
		nLbl.Text = item.Name
		nLbl.TextColor3 = Color3.fromRGB(240, 249, 255)
		nLbl.TextSize = 12
		nLbl.TextXAlignment = Enum.TextXAlignment.Left
		nLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nLbl.Parent = row

		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.new(0.62, -24, 0, 14)
		pLbl.Position = UDim2.fromOffset(22, 21)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.Gotham
		pLbl.Text = item.Path
		pLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
		pLbl.TextSize = 10
		pLbl.TextXAlignment = Enum.TextXAlignment.Left
		pLbl.TextTruncate = Enum.TextTruncate.AtEnd
		pLbl.Parent = row

		local cTag = Instance.new("TextLabel")
		cTag.Size = UDim2.fromOffset(66, 22)
		cTag.Position = UDim2.new(1, -142, 0.5, -11)
		cTag.BackgroundColor3 = Color3.fromRGB(6, 23, 38)
		cTag.BorderSizePixel = 0
		cTag.Font = Enum.Font.GothamBold
		cTag.Text = item.Color
		cTag.TextColor3 = COLOR_BADGE_MAP[item.Color] or Color3.fromRGB(186, 230, 253)
		cTag.TextSize = 10
		cTag.Parent = row
		Instance.new("UICorner", cTag).CornerRadius = UDim.new(0, 6)

		local actBtn = Instance.new("TextButton")
		actBtn.Size = UDim2.fromOffset(68, 22)
		actBtn.Position = UDim2.new(1, -72, 0.5, -11)
		actBtn.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
		actBtn.BorderSizePixel = 0
		actBtn.Font = Enum.Font.GothamBold
		actBtn.Text = "Equip/TP"
		actBtn.TextColor3 = Color3.fromRGB(240, 249, 255)
		actBtn.TextSize = 10
		actBtn.Parent = row
		Instance.new("UICorner", actBtn).CornerRadius = UDim.new(0, 6)

		actBtn.MouseButton1Click:Connect(function()
			if isCollectingAll then return end
			equipOrCollectKey(item, 0.22)
			refreshKeysList()
		end)
	end
end

scanKeysBtn.MouseButton1Click:Connect(function()
	if isCollectingAll then return end
	refreshKeysList()
	setStatus("Scanned keys.")
end)

collectAllBtn.MouseButton1Click:Connect(function()
	if isCollectingAll then return end
	isCollectingAll = true
	collectAllBtn.Text = "Working..."
	refreshKeysList()

	local listCopy = table.clone(cachedKeys)
	local okCount = 0
	for idx, k in ipairs(listCopy) do
		setStatus(string.format("Key %d/%d: %s", idx, #listCopy, k.Name))
		if equipOrCollectKey(k, 0.22) then
			okCount += 1
		end
	end

	refreshKeysList()
	setStatus(string.format("Collected/processed %d/%d keys.", okCount, #listCopy))
	collectAllBtn.Text = "Collect All"
	isCollectingAll = false
end)

-- 2. HUMAN TAB (Extracted functions)
addSection(humanPage, "Weapons - Cooldown & Reach")
local weaponChoices = { "Bat", "Bottle", "Katana", "Branch", "Spare", "Chain" }
for _, wChoice in ipairs(weaponChoices) do
	addButton(humanPage, "Instant Cooldown: " .. wChoice, function()
		for _, tool in ipairs(getAllTools()) do
			if tool.Name == wChoice and tool:FindFirstChild("Cooldown") then
				local cd = tool:FindFirstChild("Cooldown")
				if cd and (cd:IsA("NumberValue") or cd:IsA("IntValue")) then
					cd.Value = 0
					setStatus("Zeroed cooldown on " .. wChoice)
				end
			end
		end
	end)
end

addToggle(humanPage, "Auto Zero Cooldown", false, function(v)
	autoZeroCooldown = v
end)
addToggle(humanPage, "Auto 0.5 Cooldown (Legit)", false, function(v)
	autoLegitCooldown = v
end)
addToggle(humanPage, "Disable Killbricks", false, function(v)
	setKillbricksState(v)
	setStatus(v and "Killbricks disabled." or "Killbricks restored.")
end)
addInput(humanPage, "Weapon Reach Size (e.g. 20, 0 = off)", function(txt)
	local num = tonumber(txt)
	if num and num > 0 then
		savedReachSize = num
		for _, tool in ipairs(getAllTools()) do
			applyReachToTool(tool, num)
		end
		setStatus("Applied reach size: " .. tostring(num))
	elseif num == 0 then
		savedReachSize = 0
		setStatus("Reach size set to 0.")
	end
end)
addToggle(humanPage, "Auto Reach on New Weapons", false, function(v)
	autoReachNew = v
end)
addButton(humanPage, "Get Main Weapon", getMainWeapon)
addButton(humanPage, "Get All Special Weapons", getAllSpecialWeapons)
addButton(humanPage, "Delete Current Tool", function()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		tool:Destroy()
		setStatus("Deleted equipped tool.")
	end
end)

-- 3. INFECTED TAB (Extracted functions)
addSection(infectedPage, "Infected Controls")
addButton(infectedPage, "Infect Yourself", infectYourself)
addInput(infectedPage, "Infect Reach Z Length (15-50)", function(val)
	local n = tonumber(val)
	if n then
		setInfectReach(n)
	end
end)
addToggle(infectedPage, "Anti Orange Smilers", false, function(v)
	antiOrangeSmilers = v
	setTouchAndQueryByBrickColor("Neon orange", v)
end)
addToggle(infectedPage, "Anti White Infect Objects", false, function(v)
	antiWhiteInfect = v
	setTouchAndQueryByBrickColor("Institutional white", v)
end)
addToggle(infectedPage, "Anti Stun / Down", false, function(v)
	antiStunRunning = v
end)
addButton(infectedPage, "Zero Grab Cooldown", zeroGrabCooldown)

-- 4. MISC TAB (Extracted Events / Misc functions)
addSection(miscPage, "Events & Visuals")
addToggle(miscPage, "Auto Grab Keys", false, function(v)
	autoGrabKeys = v
end)
addToggle(miscPage, "Auto Grab SmileCoins", false, function(v)
	autoGrabCoins = v
end)
addToggle(miscPage, "Fullbright", false, function(v)
	setFullbright(v)
end)
addButton(miscPage, "No Fog", noFog)
addButton(miscPage, "Quick Seismic Check", quickSeismicCheck)

addSection(miscPage, "Other & Ragebait")
addToggle(miscPage, "Anti Black Hole / BodyMovers", false, function(v)
	antiBlackHole = v
end)
addToggle(miscPage, "Kill Nearby NPCs (45 stud)", false, function(v)
	killNearbyNpcs = v
end)
addToggle(miscPage, "No Echo / Reverb Sound", false, function(v)
	if v then
		SoundService:ResetPropertyToDefault("AmbientReverb")
	else
		SoundService.AmbientReverb = Enum.ReverbType.Cave
	end
end)
addButton(miscPage, "Spawn EXIT Button", spawnExitButton)
addButton(miscPage, "Spawn REJOIN Button", spawnRejoinButton)

-- 5. HACKS TAB (Extracted movement & network controls)
addSection(hacksPage, "Movement")
addInput(hacksPage, "Walk Speed (0-100, default 16)", function(val)
	local n = tonumber(val)
	if n then
		speedVal = math.clamp(n, 0, 100)
		speedOn = (speedVal > 0)
		setStatus("WalkSpeed set to " .. tostring(speedVal))
	end
end)
addToggle(hacksPage, "Infinite Jump", false, function(v)
	infJump = v
end)
addToggle(hacksPage, "Noclip", false, function(v)
	noclipOn = v
end)

-- Minimize & Close behavior
minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	bodyContainer.Visible = not isMinimized
	statusBar.Visible = not isMinimized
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

selectTab("Keys")
refreshKeysList()