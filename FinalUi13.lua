local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local PlayerGui = LP:WaitForChild("PlayerGui")

for _, name in ipairs({ "SakuraMasterUI", "SakuraUIKit" }) do
	if CoreGui:FindFirstChild(name) then CoreGui[name]:Destroy() end
	if PlayerGui:FindFirstChild(name) then PlayerGui[name]:Destroy() end
end

------------------------------------------------------------------------
-- JUNKIE CONFIG (SAFE LOAD)
------------------------------------------------------------------------
local Junkie = nil
pcall(function()
	Junkie = loadstring(game:HttpGet("https://jnkie.com/sdk/library.lua"))()
	if Junkie then
		Junkie.service = "Sakura Hub"
		Junkie.identifier = "1170353"
		Junkie.provider = "Sakura Hub"
	end
end)

local Config = {
	ESPEnabled = true,
	TracersEnabled = true,
	HighlightsEnabled = true,
	ESPNickname = false,
	ESPHealth = false,
	ESPStuds = false,
	ESPLines = false,
	ESPSkeleton = false,
	ESPHead = false,
	AimbotEnabled = false,
	AimPart = "Head",
	AimFOV = 80,
	ShowFOV = true,
	WallCheck = true,
	MaxDistance = 250,
	DiscordInvite = "https://discord.gg/MfcZYtxuS",
	KeyFileName = "Sakura_SavedKey.txt",
	TeamFilter = {},
}

local ESP = {}
local KeyFileName = Config.KeyFileName
local IsAuthenticated = false
local httpRequest = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request

local function SaveKey(key)
	if writefile then pcall(function() writefile(KeyFileName, key) end) end
end

local function LoadSavedKey()
	if isfile and readfile and isfile(KeyFileName) then
		local ok, res = pcall(function() return readfile(KeyFileName) end)
		if ok and res then return res end
	end
	return nil
end

local function DeleteSavedKey()
	if isfile and delfile and isfile(KeyFileName) then
		pcall(function() delfile(KeyFileName) end)
	end
end

------------------------------------------------------------------------
-- PALETA Y HELPERS
------------------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)
local T = {
	Deep = Color3.fromRGB(18, 10, 16),
	Panel = Color3.fromRGB(24, 12, 20),
	Card = Color3.fromRGB(40, 20, 34),
	CardHover = Color3.fromRGB(56, 28, 48),
	Off = Color3.fromRGB(76, 46, 68),
	Accent = Color3.fromRGB(255, 115, 162),
	Accent2 = Color3.fromRGB(255, 188, 214),
	Rose = Color3.fromRGB(190, 70, 120),
	Text = Color3.fromRGB(255, 236, 244),
	Sub = Color3.fromRGB(210, 162, 188),
	Good = Color3.fromRGB(130, 225, 165),
	Bad = Color3.fromRGB(255, 100, 125),
	Petals = {
		Color3.fromRGB(255, 183, 206),
		Color3.fromRGB(255, 145, 182),
		Color3.fromRGB(255, 214, 228),
		Color3.fromRGB(245, 120, 165),
	},
	Font = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
	Title = Enum.Font.FredokaOne,
	Code = Enum.Font.Code,
}

local function New(class, props, kids)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end

local function Corner(r)
	return New("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function Stroke(color, thickness, transparency)
	return New("UIStroke", {
		Color = color,
		Thickness = thickness or 1.2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function Grad(c0, c1, rot)
	return New("UIGradient", {
		Color = ColorSequence.new(c0, c1),
		Rotation = rot or 0,
	})
end

local function Tw(obj, t, props, style, dir)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function Label(parent, text, size, color, font, props)
	local l = New("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color or T.Text,
		Font = font or T.Font,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end

local function IsPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

local function IsMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

local function MakeDraggable(handle, target, threshold, onClick)
	local dragging, moved, origin, startPos = false, false, nil, nil
	handle.InputBegan:Connect(function(i)
		if IsPress(i) then
			dragging, moved, origin, startPos = true, false, i.Position, target.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and IsMove(i) then
			local d = i.Position - origin
			if not moved and d.Magnitude < (threshold or 0) then return end
			moved = true
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + d.X,
				startPos.Y.Scale,
				startPos.Y.Offset + d.Y
			)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if dragging and IsPress(i) then
			dragging = false
			if not moved and onClick then onClick() end
		end
	end)
end

local function Shake(frame)
	task.spawn(function()
		local p = frame.Position
		for _, dx in ipairs({ -8, 8, -5, 5, -2, 0 }) do
			Tw(frame, 0.05, { Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset) }, Enum.EasingStyle.Sine)
			task.wait(0.05)
		end
		frame.Position = p
	end)
end

------------------------------------------------------------------------
-- SCREENGUI PRINCIPAL (AJUSTE DE PANTALLA)
------------------------------------------------------------------------
local ScreenGui = New("ScreenGui", {
	Name = "SakuraMasterUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
})
local okParent = pcall(function() ScreenGui.Parent = CoreGui end)
if not okParent or not ScreenGui.Parent then ScreenGui.Parent = PlayerGui end

local function BindScreenFit(guiObject, baseW, baseH, minScale, maxScale)
	local scale = New("UIScale", { Parent = guiObject })
	local function update()
		local vp = ScreenGui.AbsoluteSize
		if vp.X <= 0 or vp.Y <= 0 then return end
		local sx = vp.X / math.max(baseW + 32, 1)
		local sy = vp.Y / math.max(baseH + 32, 1)
		scale.Scale = math.clamp(math.min(sx, sy), minScale or 0.55, maxScale or 1.05)
	end
	update()
	ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	return scale
end

------------------------------------------------------------------------
-- FLOR SAKURA (BLOOM), PÉTALOS Y BORDE ANIMADO
------------------------------------------------------------------------
local function Bloom(parent, size, spinTime, alpha)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local pw, ph, r = size * 0.36, size * 0.52, size * 0.2
	for i = 0, 4 do
		local a = math.rad(i * 72)
		New("Frame", {
			Size = UDim2.fromOffset(pw, ph),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r),
			Rotation = i * 72,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = alpha or 0,
			BorderSizePixel = 0,
			Parent = holder,
		}, { Corner(math.floor(size * 0.25)), Grad(T.Accent2, T.Accent, 90) })
	end
	New("Frame", {
		Size = UDim2.fromOffset(size * 0.16, size * 0.16),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 226, 140),
		BackgroundTransparency = alpha or 0,
		BorderSizePixel = 0,
		Parent = holder,
	}, { Corner(999) })
	if spinTime then
		TweenService:Create(
			holder,
			TweenInfo.new(spinTime, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		):Play()
	end
	return holder
end

local function PetalField(parent, count, zindex)
	local holder = New("Frame", {
		Name = "Petals",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = zindex or 1,
		Parent = parent,
	})
	local field = { Active = count }
	local alive = true

	for i = 1, count do
		task.spawn(function()
			local size = math.random(8, 15)
			local outer = New("Frame", {
				Size = UDim2.fromOffset(size, size),
				BackgroundTransparency = 1,
				Visible = false,
				Parent = holder,
			})
			local petal = New("Frame", {
				Size = UDim2.fromOffset(size, math.floor(size * 0.68)),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = T.Petals[math.random(#T.Petals)],
				BackgroundTransparency = math.random(15, 45) / 100,
				BorderSizePixel = 0,
				Parent = outer,
			}, { Corner(999) })

			local side = math.random() < 0.5 and -1 or 1
			TweenService:Create(
				petal,
				TweenInfo.new(math.random(20, 35) / 10, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.new(0.5, math.random(14, 34) * side, 0.5, 0) }
			):Play()
			TweenService:Create(
				petal,
				TweenInfo.new(math.random(30, 60) / 10, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = 360 * -side }
			):Play()

			task.wait(math.random() * 5)
			while alive and outer.Parent do
				local x = math.random()
				outer.Visible = i <= field.Active
				outer.Position = UDim2.new(x, 0, 0, -20)
				local fall = Tw(outer, math.random(70, 125) / 10, { Position = UDim2.new(x, 0, 1, 20) }, Enum.EasingStyle.Linear)
				fall.Completed:Wait()
			end
		end)
	end

	function field:SetDensity(n) field.Active = n end
	function field:Destroy() alive = false holder:Destroy() end
	return field
end

local function AnimatedBorder(parent, thickness, speed)
	local stroke = Stroke(WHITE, thickness or 1.6, 0)
	stroke.Parent = parent
	local grad = New("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, T.Accent),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(115, 45, 88)),
			ColorSequenceKeypoint.new(1, T.Accent2),
		}),
		Parent = stroke,
	})
	local spin = TweenService:Create(
		grad,
		TweenInfo.new(speed or 6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	spin:Play()
	return stroke, spin
end

------------------------------------------------------------------------
-- NOTIFICACIONES ANIMADAS
------------------------------------------------------------------------
local toastHolder
local function Notify(o)
	o = o or {}
	if not toastHolder then
		toastHolder = New("Frame", {
			Name = "SakuraToasts",
			Size = UDim2.new(0, 280, 1, -24),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 12),
			BackgroundTransparency = 1,
			ZIndex = 200,
			Parent = ScreenGui,
		}, {
			New("UIListLayout", {
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
			}),
		})
	end

	local dur = o.Duration or 4
	local col = o.Type == "ok" and T.Good or o.Type == "error" and T.Bad or T.Accent
	local icon = o.Type == "ok" and "✔" or o.Type == "error" and "✖" or "🌸"

	local wrapper = New("Frame", {
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundTransparency = 1,
		Parent = toastHolder,
	})
	local toast = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(1, 40, 0, 0),
		BackgroundColor3 = T.Panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = wrapper,
	}, { Corner(12), Stroke(col, 1.2, 0.35) })

	local ic = Label(toast, icon, 22, col, T.Bold, { Size = UDim2.fromOffset(44, 62), TextXAlignment = Enum.TextXAlignment.Center })
	local ti = Label(toast, o.Title or "Sakura Hub", 14, T.Text, T.Bold, { Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 10) })
	local tx = Label(toast, o.Text or "", 12, T.Sub, T.Font, {
		Size = UDim2.new(1, -56, 0, 30),
		Position = UDim2.fromOffset(46, 28),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local bar = New("Frame", {
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.new(0, 0, 1, -3),
		BackgroundColor3 = col,
		BorderSizePixel = 0,
		Parent = toast,
	})

	Tw(toast, 0.45, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.2 }, Enum.EasingStyle.Back)
	Tw(bar, dur, { Size = UDim2.new(0, 0, 0, 3) }, Enum.EasingStyle.Linear)

	task.delay(dur, function()
		if not wrapper.Parent then return end
		Tw(toast, 0.3, { Position = UDim2.new(1, 40, 0, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		Tw(ic, 0.25, { TextTransparency = 1 })
		Tw(ti, 0.25, { TextTransparency = 1 })
		Tw(tx, 0.25, { TextTransparency = 1 })
		task.wait(0.35)
		if wrapper.Parent then wrapper:Destroy() end
	end)
end

------------------------------------------------------------------------
-- 1. SPLASH SCREEN
------------------------------------------------------------------------
local blur = New("BlurEffect", { Size = 0, Parent = Lighting })
Tw(blur, 0.5, { Size = 20 })

local SplashBg = New("Frame", {
	Name = "SplashBackground",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = T.Deep,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	ZIndex = 100,
	Parent = ScreenGui,
})
local splashPetals = PetalField(SplashBg, 24, 101)

local CenterContainer = New("Frame", {
	Name = "CenterContainer",
	Size = UDim2.fromOffset(310, 185),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	ZIndex = 102,
	Parent = SplashBg,
})
BindScreenFit(CenterContainer, 310, 185, 0.65, 1.05)

local splashFlower = New("Frame", {
	Size = UDim2.fromOffset(58, 58),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	BackgroundTransparency = 1,
	ZIndex = 102,
	Parent = CenterContainer,
})
Bloom(splashFlower, 48, 14)

local SplashTitle = Label(CenterContainer, "SAKURA HUB", 24, WHITE, T.Title, {
	Size = UDim2.new(1, 0, 0, 32),
	Position = UDim2.new(0, 0, 0, 62),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 102,
})
Grad(T.Accent, T.Accent2, 0).Parent = SplashTitle

local StatusLabel = Label(CenterContainer, "Cargando...", 13, T.Sub, T.Font, {
	Name = "StatusLabel",
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.new(0, 0, 0, 98),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 102,
})

local ProgressBarBackground = New("Frame", {
	Name = "ProgressBarBackground",
	Size = UDim2.new(0.9, 0, 0, 8),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 130),
	BackgroundColor3 = Color3.fromRGB(45, 20, 35),
	BorderSizePixel = 0,
	ZIndex = 102,
	Parent = CenterContainer,
}, { Corner(999) })

local ProgressBarFill = New("Frame", {
	Name = "ProgressBarFill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
	ZIndex = 103,
	Parent = ProgressBarBackground,
}, { Corner(999), Grad(T.Accent, T.Accent2, 0) })

------------------------------------------------------------------------
-- 2. PANEL DE LOGIN / VERIFICACIÓN
------------------------------------------------------------------------
local LoginFrame = New("Frame", {
	Name = "LoginFrame",
	Size = UDim2.fromOffset(350, 286),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = T.Panel,
	BackgroundTransparency = 0.08,
	Visible = false,
	ZIndex = 50,
	Parent = ScreenGui,
}, { Corner(18), Grad(Color3.fromRGB(44, 20, 38), T.Deep, 130) })
BindScreenFit(LoginFrame, 350, 286, 0.6, 1.05)
local loginPop = New("UIScale", { Scale = 0.92, Parent = LoginFrame })
AnimatedBorder(LoginFrame, 1.6, 6)
PetalField(LoginFrame, 8, 51)
MakeDraggable(LoginFrame, LoginFrame, 4)

local LogoFrame = New("Frame", {
	Size = UDim2.fromOffset(54, 54),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 34),
	BackgroundColor3 = Color3.fromRGB(255, 110, 150),
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ZIndex = 52,
	Parent = LoginFrame,
}, { Corner(999), Stroke(T.Accent2, 1.5, 0.25) })
Bloom(LogoFrame, 38, 16)

Label(LoginFrame, "Sakura Verification", 17, T.Text, T.Title, {
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.new(0, 0, 0, 66),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 52,
})

local StatusText = Label(LoginFrame, "Ingresa tu Key para continuar", 11, T.Sub, T.Font, {
	Size = UDim2.new(1, -24, 0, 20),
	Position = UDim2.new(0, 12, 0, 90),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 52,
})

local KeyContainer = New("Frame", {
	Size = UDim2.new(0.88, 0, 0, 42),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 118),
	BackgroundColor3 = Color3.fromRGB(35, 15, 28),
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ZIndex = 52,
	Parent = LoginFrame,
}, { Corner(10) })
local keyStroke = Stroke(T.Accent, 1.2, 0.55)
keyStroke.Parent = KeyContainer

local KeyBox = New("TextBox", {
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.new(0, 10, 0, 0),
	BackgroundTransparency = 1,
	Text = "",
	PlaceholderText = "Key aquí...",
	PlaceholderColor3 = T.Sub,
	TextColor3 = T.Text,
	Font = T.Code,
	TextSize = 12,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 53,
	Parent = KeyContainer,
})
KeyBox.Focused:Connect(function() Tw(keyStroke, 0.2, { Transparency = 0 }) end)
KeyBox.FocusLost:Connect(function() Tw(keyStroke, 0.2, { Transparency = 0.55 }) end)

local GetKeyBtn = New("TextButton", {
	Size = UDim2.new(0.42, 0, 0, 38),
	Position = UDim2.new(0.06, 0, 0, 174),
	BackgroundColor3 = T.Card,
	BackgroundTransparency = 0.25,
	AutoButtonColor = false,
	Text = "🔑 Get Key",
	TextColor3 = T.Accent2,
	Font = T.Bold,
	TextSize = 11,
	BorderSizePixel = 0,
	ZIndex = 52,
	Parent = LoginFrame,
}, { Corner(9), Stroke(T.Accent, 1.1, 0.35) })

local CheckBtn = New("TextButton", {
	Size = UDim2.new(0.42, 0, 0, 38),
	Position = UDim2.new(0.52, 0, 0, 174),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0,
	AutoButtonColor = false,
	Text = "🛡️ Check Key",
	TextColor3 = Color3.fromRGB(50, 12, 32),
	Font = T.Bold,
	TextSize = 11,
	BorderSizePixel = 0,
	ZIndex = 52,
	Parent = LoginFrame,
}, { Corner(9), Grad(T.Accent, T.Accent2, 20) })

local DiscordLoginBtn = New("TextButton", {
	Size = UDim2.new(0.88, 0, 0, 32),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 224),
	BackgroundColor3 = T.Card,
	BackgroundTransparency = 0.45,
	AutoButtonColor = false,
	Text = "💬 Copy Discord Invite",
	TextColor3 = T.Text,
	Font = T.Bold,
	TextSize = 11,
	BorderSizePixel = 0,
	ZIndex = 52,
	Parent = LoginFrame,
}, { Corner(8), Stroke(T.Accent, 1, 0.65) })

DiscordLoginBtn.Activated:Connect(function()
	if setclipboard then
		setclipboard(Config.DiscordInvite)
		DiscordLoginBtn.Text = "✔ Discord Copied!"
		Notify({ Title = "Discord", Text = "Invitación copiada al portapapeles.", Type = "ok", Duration = 2.5 })
		task.wait(2)
		DiscordLoginBtn.Text = "💬 Copy Discord Invite"
	end
end)

local function ShowLogin()
	LoginFrame.Visible = true
	loginPop.Scale = 0.92
	Tw(loginPop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
end

------------------------------------------------------------------------
-- 3. INTERFAZ PRINCIPAL + FOV CIRCLE + QUICK AIMBOT BUTTON
------------------------------------------------------------------------
local BASE_W, BASE_H = 560, 370

local FOV = New("Frame", {
	Name = "AimbotFOVCircle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(Config.AimFOV * 2, Config.AimFOV * 2),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 15,
	Parent = ScreenGui,
}, { Corner(999), Stroke(T.Accent2, 1.8, 0.15) })

local MF = New("Frame", {
	Name = "SakuraMainWindow",
	Size = UDim2.fromOffset(BASE_W, BASE_H),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = T.Panel,
	BackgroundTransparency = 0.08,
	Active = true,
	Visible = false,
	ZIndex = 20,
	Parent = ScreenGui,
}, { Corner(16), Grad(Color3.fromRGB(45, 20, 39), T.Deep, 125) })
BindScreenFit(MF, BASE_W, BASE_H, 0.58, 1.05)
local mfScale = New("UIScale", { Scale = 1, Parent = MF })
local _, borderSpin = AnimatedBorder(MF, 1.7, 6)
local winPetals = PetalField(MF, 12, 21)

local watermark = Bloom(MF, 190, 85, 0.93)
watermark.Position = UDim2.new(1, -45, 1, -35)
watermark.ZIndex = 21

local OpenBtn = New("TextButton", {
	Name = "SakuraMinimizedFlower",
	Size = UDim2.fromOffset(54, 54),
	Position = UDim2.new(0, 20, 0.5, -27),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.3,
	AutoButtonColor = false,
	Text = "",
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
	Parent = ScreenGui,
}, { Corner(999), Grad(T.Accent, T.Rose, 45) })
Bloom(OpenBtn, 34, 11)
local openStroke = Stroke(T.Accent2, 2, 0.15)
openStroke.Parent = OpenBtn
TweenService:Create(
	openStroke,
	TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.78 }
):Play()
local openScale = New("UIScale", { Parent = OpenBtn })
OpenBtn.MouseEnter:Connect(function() Tw(openScale, 0.15, { Scale = 1.1 }) end)
OpenBtn.MouseLeave:Connect(function() Tw(openScale, 0.15, { Scale = 1 }) end)

local QB = New("TextButton", {
	Name = "QuickAimbotButton",
	Size = UDim2.fromOffset(50, 50),
	Position = UDim2.new(0.85, 0, 0.3, 0),
	BackgroundColor3 = T.Card,
	BackgroundTransparency = 0.15,
	AutoButtonColor = false,
	Text = "🎯\nOFF",
	TextColor3 = T.Accent2,
	Font = T.Bold,
	TextSize = 10,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 31,
	Parent = ScreenGui,
}, { Corner(999) })
local qbStroke = Stroke(T.Accent, 2, 0.2)
qbStroke.Parent = QB

local AimbotToggleCtrl = nil
local function SetAimbotState(enabled, syncUI)
	Config.AimbotEnabled = enabled
	if enabled then
		QB.Text = "🎯\nON"
		QB.BackgroundColor3 = T.Accent
		QB.TextColor3 = WHITE
		qbStroke.Color = T.Accent2
	else
		QB.Text = "🎯\nOFF"
		QB.BackgroundColor3 = T.Card
		QB.TextColor3 = T.Accent2
		qbStroke.Color = T.Accent
	end
	if syncUI and AimbotToggleCtrl then
		AimbotToggleCtrl:Set(enabled)
	end
end

MakeDraggable(QB, QB, 45, function()
	if IsAuthenticated then
		SetAimbotState(not Config.AimbotEnabled, true)
		Notify({
			Title = "Aimbot",
			Text = Config.AimbotEnabled and "Aimbot activado." or "Aimbot desactivado.",
			Type = Config.AimbotEnabled and "ok" or nil,
			Duration = 1.8,
		})
	end
end)

local TB = New("Frame", {
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, 46),
	BackgroundTransparency = 1,
	ZIndex = 23,
	Parent = MF,
})
local tbFlower = New("Frame", {
	Size = UDim2.fromOffset(30, 30),
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.5, 0),
	BackgroundTransparency = 1,
	ZIndex = 24,
	Parent = TB,
})
Bloom(tbFlower, 24, 18)

local TBT = Label(TB, "SAKURA HUB", 16, WHITE, T.Title, {
	Size = UDim2.new(1, -140, 0, 22),
	Position = UDim2.fromOffset(50, 5),
	ZIndex = 24,
})
Grad(T.Accent, T.Accent2, 0).Parent = TBT

Label(TB, "v5.1  ·  Created by ColorOzz | Aim by Zelan", 10, T.Sub, T.Font, {
	Size = UDim2.new(1, -140, 0, 16),
	Position = UDim2.fromOffset(50, 25),
	ZIndex = 24,
})

local MinBtn = New("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -48, 0.5, 0),
	BackgroundColor3 = T.Card,
	BackgroundTransparency = 0.2,
	AutoButtonColor = false,
	Text = "—",
	TextColor3 = T.Accent2,
	Font = T.Bold,
	TextSize = 12,
	BorderSizePixel = 0,
	ZIndex = 24,
	Parent = TB,
}, { Corner(8) })

local CloseBtn = New("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	BackgroundColor3 = T.Rose,
	BackgroundTransparency = 0.15,
	AutoButtonColor = false,
	Text = "🌸",
	TextColor3 = WHITE,
	Font = T.Bold,
	TextSize = 12,
	BorderSizePixel = 0,
	ZIndex = 24,
	Parent = TB,
}, { Corner(8) })

New("Frame", {
	Size = UDim2.new(1, -28, 0, 1),
	Position = UDim2.fromOffset(14, 46),
	BackgroundColor3 = T.Accent,
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
	ZIndex = 23,
	Parent = MF,
})

MakeDraggable(TB, MF, 0)

local Sidebar = New("Frame", {
	Name = "Sidebar",
	Size = UDim2.new(0, 152, 1, -47),
	Position = UDim2.fromOffset(0, 47),
	BackgroundTransparency = 1,
	ZIndex = 23,
	Parent = MF,
}, {
	New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6) }),
	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local ContentArea = New("Frame", {
	Name = "ContentArea",
	Size = UDim2.new(1, -152, 1, -47),
	Position = UDim2.fromOffset(152, 47),
	BackgroundTransparency = 1,
	ZIndex = 23,
	Parent = MF,
}, {
	New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }),
})

local Tabs, ActiveTab = {}, nil
local function SelectTab(tab)
	ActiveTab = tab
	for _, t in ipairs(Tabs) do
		local on = t == tab
		t.Page.Visible = on
		Tw(t.Button, 0.22, { BackgroundTransparency = on and 0.65 or 1 })
		Tw(t.Pill, 0.22, { BackgroundTransparency = on and 0 or 1 })
		Tw(t.Label, 0.22, { TextColor3 = on and T.Text or T.Sub })
		if on then
			t.Page.Position = UDim2.fromOffset(0, 10)
			Tw(t.Page, 0.3, { Position = UDim2.fromOffset(0, 0) })
		end
	end
end

local function AddTab(name, icon)
	local tab = {}
	local order = #Tabs + 1

	local btn = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		LayoutOrder = order,
		ZIndex = 24,
		Parent = Sidebar,
	}, { Corner(10), Grad(T.Accent, Color3.fromRGB(140, 56, 104), 0) })

	local pill = New("Frame", {
		Size = UDim2.fromOffset(3, 18),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		BackgroundColor3 = T.Accent2,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 25,
		Parent = btn,
	}, { Corner(2) })

	Label(btn, icon or "✿", 15, WHITE, T.Font, {
		Size = UDim2.fromOffset(22, 36),
		Position = UDim2.fromOffset(12, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 25,
	})

	local lbl = Label(btn, name, 12, T.Sub, T.Bold, {
		Size = UDim2.new(1, -42, 1, 0),
		Position = UDim2.fromOffset(40, 0),
		ZIndex = 25,
	})

	btn.MouseEnter:Connect(function()
		if ActiveTab ~= tab then Tw(btn, 0.15, { BackgroundTransparency = 0.88 }) end
	end)
	btn.MouseLeave:Connect(function()
		if ActiveTab ~= tab then Tw(btn, 0.15, { BackgroundTransparency = 1 }) end
	end)

	local page = New("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = T.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 24,
		Parent = ContentArea,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingRight = UDim.new(0, 6) }),
	})

	tab.Button, tab.Pill, tab.Label, tab.Page = btn, pill, lbl, page
	Tabs[order] = tab
	btn.Activated:Connect(function() SelectTab(tab) end)
	if order == 1 then SelectTab(tab) end

	local function Card(h, clip)
		local st = Stroke(T.Accent, 1, 0.82)
		local c = New("Frame", {
			Size = UDim2.new(1, 0, 0, h),
			BackgroundColor3 = T.Card,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ClipsDescendants = clip or false,
			ZIndex = 25,
			Parent = page,
		}, { Corner(10), st })
		c.MouseEnter:Connect(function()
			Tw(c, 0.15, { BackgroundColor3 = T.CardHover })
			Tw(st, 0.15, { Transparency = 0.5 })
		end)
		c.MouseLeave:Connect(function()
			Tw(c, 0.15, { BackgroundColor3 = T.Card })
			Tw(st, 0.15, { Transparency = 0.82 })
		end)
		return c
	end

	function tab:AddSection(text)
		return Label(page, string.upper(text), 11, T.Accent, T.Bold, {
			Size = UDim2.new(1, 0, 0, 20),
			TextYAlignment = Enum.TextYAlignment.Bottom,
			ZIndex = 25,
		})
	end

	function tab:AddLabel(text)
		local l = Label(page, text, 12, T.Sub, T.Font, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 25,
		})
		return { Set = function(_, t) l.Text = t end }
	end

	function tab:AddButton(o)
		local b = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			AutoButtonColor = false,
			Text = o.Name or "Button",
			Font = T.Bold,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(52, 14, 34),
			BorderSizePixel = 0,
			ZIndex = 25,
			Parent = page,
		}, { Corner(10), Grad(T.Accent, T.Accent2, 20) })
		local sc = New("UIScale", { Parent = b })
		b.MouseEnter:Connect(function() Tw(sc, 0.15, { Scale = 1.02 }) end)
		b.MouseLeave:Connect(function() Tw(sc, 0.15, { Scale = 1 }) end)
		b.MouseButton1Down:Connect(function() Tw(sc, 0.1, { Scale = 0.97 }) end)
		b.MouseButton1Up:Connect(function() Tw(sc, 0.15, { Scale = 1.02 }, Enum.EasingStyle.Back) end)
		b.Activated:Connect(function() if o.Callback then task.spawn(o.Callback) end end)
		return b
	end

	function tab:AddToggle(o)
		local state = o.Default or false
		local card = Card(40)
		Label(card, o.Name or "Toggle", 12, T.Text, T.Font, {
			Size = UDim2.new(1, -68, 1, 0),
			Position = UDim2.fromOffset(14, 0),
			ZIndex = 26,
		})
		local sw = New("Frame", {
			Size = UDim2.fromOffset(42, 22),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundColor3 = state and T.Accent or T.Off,
			BorderSizePixel = 0,
			ZIndex = 26,
			Parent = card,
		}, { Corner(999) })
		local knob = New("Frame", {
			Size = UDim2.fromOffset(16, 16),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 27,
			Parent = sw,
		}, { Corner(999) })
		local hit = New("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 28,
			Parent = card,
		})
		local function set(v, silent)
			state = v
			Tw(sw, 0.2, { BackgroundColor3 = v and T.Accent or T.Off })
			Tw(knob, 0.3, { Position = v and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
			if not silent and o.Callback then task.spawn(o.Callback, v) end
		end
		hit.Activated:Connect(function() set(not state) end)
		return { Set = function(_, v) set(v, true) end, Get = function() return state end }
	end

	function tab:AddSlider(o)
		local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
		local value = math.clamp(o.Default or min, min, max)
		local card = Card(56)
		Label(card, o.Name or "Slider", 12, T.Text, T.Font, {
			Size = UDim2.new(0.6, 0, 0, 20),
			Position = UDim2.fromOffset(14, 7),
			ZIndex = 26,
		})
		local valLbl = Label(card, "", 11, T.Accent2, T.Bold, {
			Size = UDim2.new(0.4, -14, 0, 20),
			Position = UDim2.new(0.6, 0, 0, 7),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 26,
		})
		local track = New("Frame", {
			Size = UDim2.new(1, -28, 0, 6),
			Position = UDim2.fromOffset(14, 39),
			BackgroundColor3 = Color3.fromRGB(72, 41, 66),
			BorderSizePixel = 0,
			ZIndex = 26,
			Parent = card,
		}, { Corner(999) })
		local fill = New("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 27,
			Parent = track,
		}, { Corner(999), Grad(T.Accent, T.Accent2, 0) })
		local knob = New("Frame", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 28,
			Parent = track,
		}, { Corner(999), Stroke(T.Accent, 2, 0) })
		local hit = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 26),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 29,
			Parent = track,
		})

		local function setValue(v, silent)
			v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
			v = tonumber(string.format("%.4f", v))
			value = v
			local a = (max == min) and 0 or (v - min) / (max - min)
			Tw(fill, 0.08, { Size = UDim2.fromScale(a, 1) })
			Tw(knob, 0.08, { Position = UDim2.new(a, 0, 0.5, 0) })
			valLbl.Text = tostring(v) .. (o.Suffix or "")
			if not silent and o.Callback then task.spawn(o.Callback, v) end
		end
		setValue(value, true)

		local dragging = false
		local function fromInput(i)
			local a = math.clamp((i.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			setValue(min + (max - min) * a)
		end
		hit.InputBegan:Connect(function(i)
			if IsPress(i) then
				dragging, page.ScrollingEnabled = true, false
				Tw(knob, 0.12, { Size = UDim2.fromOffset(18, 18) })
				fromInput(i)
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if dragging and IsMove(i) then fromInput(i) end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if dragging and IsPress(i) then
				dragging, page.ScrollingEnabled = false, true
				Tw(knob, 0.15, { Size = UDim2.fromOffset(14, 14) })
			end
		end)
		return { Set = function(_, v) setValue(v, true) end, Get = function() return value end }
	end

	function tab:AddDropdown(o)
		local options = o.Options or {}
		local current = o.Default or options[1]
		local open = false
		local card = Card(40, true)
		Label(card, o.Name or "Dropdown", 12, T.Text, T.Font, {
			Size = UDim2.new(0.5, 0, 0, 40),
			Position = UDim2.fromOffset(14, 0),
			ZIndex = 26,
		})
		local valLbl = Label(card, "", 11, T.Accent2, T.Bold, {
			Size = UDim2.new(0.5, -14, 0, 40),
			Position = UDim2.new(0.5, 0, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 26,
		})
		local head = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 27,
			Parent = card,
		})
		local list = New("Frame", {
			Size = UDim2.new(1, -16, 0, #options * 30),
			Position = UDim2.fromOffset(8, 44),
			BackgroundTransparency = 1,
			ZIndex = 26,
			Parent = card,
		}, { New("UIListLayout", { Padding = UDim.new(0, 2) }) })

		local buttons = {}
		local function refresh()
			valLbl.Text = tostring(current) .. (open and "  ▴" or "  ▾")
			for name, b in pairs(buttons) do b.TextColor3 = (name == current) and T.Accent2 or T.Sub end
		end
		local function setOpen(v)
			open = v
			refresh()
			Tw(card, 0.3, { Size = UDim2.new(1, 0, 0, v and (50 + #options * 30) or 40) })
		end
		for _, name in ipairs(options) do
			local b = New("TextButton", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = T.CardHover,
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = tostring(name),
				Font = T.Font,
				TextSize = 12,
				TextColor3 = T.Sub,
				BorderSizePixel = 0,
				ZIndex = 27,
				Parent = list,
			}, { Corner(7) })
			buttons[name] = b
			b.MouseEnter:Connect(function() Tw(b, 0.12, { BackgroundTransparency = 0.4 }) end)
			b.MouseLeave:Connect(function() Tw(b, 0.12, { BackgroundTransparency = 1 }) end)
			b.Activated:Connect(function()
				current = name
				setOpen(false)
				if o.Callback then task.spawn(o.Callback, name) end
			end)
		end
		head.Activated:Connect(function() setOpen(not open) end)
		refresh()
		return { Set = function(_, v) current = v refresh() end, Get = function() return current end }
	end

	function tab:ClearDynamic()
		for _, child in ipairs(page:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then
				if child:GetAttribute("DynamicTeam") then
					child:Destroy()
				end
			end
		end
	end

	function tab:AddDynamicToggle(o)
		local state = o.Default or false
		local card = Card(40)
		card:SetAttribute("DynamicTeam", true)
		Label(card, o.Name or "Toggle", 12, T.Text, T.Font, {
			Size = UDim2.new(1, -68, 1, 0),
			Position = UDim2.fromOffset(14, 0),
			ZIndex = 26,
		})
		local sw = New("Frame", {
			Size = UDim2.fromOffset(42, 22),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundColor3 = state and T.Accent or T.Off,
			BorderSizePixel = 0,
			ZIndex = 26,
			Parent = card,
		}, { Corner(999) })
		local knob = New("Frame", {
			Size = UDim2.fromOffset(16, 16),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 27,
			Parent = sw,
		}, { Corner(999) })
		local hit = New("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 28,
			Parent = card,
		})
		local function set(v, silent)
			state = v
			Tw(sw, 0.2, { BackgroundColor3 = v and T.Accent or T.Off })
			Tw(knob, 0.3, { Position = v and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
			if not silent and o.Callback then task.spawn(o.Callback, v) end
		end
		hit.Activated:Connect(function() set(not state) end)
		return { Set = function(_, v) set(v, true) end, Get = function() return state end }
	end

	return tab
end

local function CTab(name, icon)
	return AddTab(name, icon)
end

local function STab(tab)
	SelectTab(tab)
end

local function AddL(parent, padding)
	return New("UIListLayout", { Padding = UDim.new(0, padding or 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
end

local function CToggle(parent, name, def, cb)
	local state = def or false
	local card = New("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = T.Card,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 25,
		Parent = parent,
	}, { Corner(10), Stroke(T.Accent, 1, 0.82) })
	Label(card, name or "Toggle", 12, T.Text, T.Font, {
		Size = UDim2.new(1, -68, 1, 0),
		Position = UDim2.fromOffset(14, 0),
		ZIndex = 26,
	})
	local sw = New("Frame", {
		Size = UDim2.fromOffset(42, 22),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundColor3 = state and T.Accent or T.Off,
		BorderSizePixel = 0,
		ZIndex = 26,
		Parent = card,
	}, { Corner(999) })
	local knob = New("Frame", {
		Size = UDim2.fromOffset(16, 16),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 27,
		Parent = sw,
	}, { Corner(999) })
	local hit = New("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 28,
		Parent = card,
	})
	hit.Activated:Connect(function()
		state = not state
		Tw(sw, 0.2, { BackgroundColor3 = state and T.Accent or T.Off })
		Tw(knob, 0.3, { Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
		if cb then task.spawn(cb, state) end
	end)
	return card
end

local function updateFOV(radius)
	Config.AimFOV = math.clamp(math.floor(tonumber(radius) or Config.AimFOV), 0, 100)
	FOV.Size = UDim2.fromOffset(Config.AimFOV * 2, Config.AimFOV * 2)
end

local MainTab = AddTab("Main", "🌸")
MainTab:AddSection("Sakura Hub v5.1")
MainTab:AddLabel("Created by: ColorOzz | Aim by Zelan\nPulsa K o RightShift para minimizar a la flor.")
MainTab:AddButton({
	Name = "Copy Discord Invite",
	Callback = function()
		if setclipboard then
			setclipboard(Config.DiscordInvite)
			Notify({ Title = "Discord", Text = "Enlace de invitación copiado.", Type = "ok" })
		else
			Notify({ Title = "Discord", Text = "Clipboard no disponible en este ejecutor.", Type = "error" })
		end
	end,
})
MainTab:AddButton({
	Name = "Test Notification",
	Callback = function()
		Notify({ Title = "Sakura Hub", Text = "Notificaciones y animaciones activas.", Type = "ok" })
	end,
})

local ESPTab = AddTab("ESP", "👁️")
ESPTab:AddSection("Player ESP")
ESPTab:AddToggle({
	Name = "ESP Boxes",
	Default = Config.ESPEnabled,
	Callback = function(v) Config.ESPEnabled = v end,
})
ESPTab:AddToggle({
	Name = "Tracers",
	Default = Config.TracersEnabled,
	Callback = function(v) Config.TracersEnabled = v end,
})
ESPTab:AddToggle({
	Name = "Chams / Highlights",
	Default = Config.HighlightsEnabled,
	Callback = function(v) Config.HighlightsEnabled = v end,
})
ESPTab:AddToggle({
	Name = "ESP Nickname",
	Default = Config.ESPNickname,
	Callback = function(v) Config.ESPNickname = v end,
})
ESPTab:AddToggle({
	Name = "ESP Health",
	Default = Config.ESPHealth,
	Callback = function(v) Config.ESPHealth = v end,
})
ESPTab:AddToggle({
	Name = "ESP Studs",
	Default = Config.ESPStuds,
	Callback = function(v) Config.ESPStuds = v end,
})
ESPTab:AddToggle({
	Name = "ESP Lines",
	Default = Config.ESPLines,
	Callback = function(v) Config.ESPLines = v end,
})
ESPTab:AddToggle({
	Name = "Skeleton",
	Default = Config.ESPSkeleton,
	Callback = function(v) Config.ESPSkeleton = v end,
})
ESPTab:AddToggle({
	Name = "Head",
	Default = Config.ESPHead,
	Callback = function(v) Config.ESPHead = v end,
})

local AimTab = AddTab("Aimbot", "🎯")
AimTab:AddSection("Aimbot Settings")
AimbotToggleCtrl = AimTab:AddToggle({
	Name = "Aimbot Enabled",
	Default = Config.AimbotEnabled,
	Callback = function(v) SetAimbotState(v, false) end,
})
AimTab:AddToggle({
	Name = "Show FOV Circle",
	Default = Config.ShowFOV,
	Callback = function(v)
		Config.ShowFOV = v
		FOV.Visible = v and IsAuthenticated
	end,
})
AimTab:AddToggle({
	Name = "Wall Check (Visible Only)",
	Default = Config.WallCheck,
	Callback = function(v) Config.WallCheck = v end,
})
AimTab:AddDropdown({
	Name = "Target Part",
	Options = { "Head", "HumanoidRootPart" },
	Default = Config.AimPart,
	Callback = function(v) Config.AimPart = v end,
})
AimTab:AddSlider({
	Name = "FOV Radius",
	Min = 0,
	Max = 100,
	Increment = 1,
	Default = Config.AimFOV,
	Callback = function(v)
		Config.AimFOV = v
		FOV.Size = UDim2.fromOffset(v * 2, v * 2)
	end,
})
AimTab:AddSlider({
	Name = "Max Distance",
	Min = 50,
	Max = 1000,
	Increment = 10,
	Default = Config.MaxDistance,
	Suffix = " m",
	Callback = function(v) Config.MaxDistance = v end,
})

local TeamsTab = AddTab("Teams", "🛡️")
TeamsTab:AddSection("Team Filter")
local noTeamsLabel = TeamsTab:AddLabel("No teams available")

local function RefTeams()
	TeamsTab:ClearDynamic()
	local allT = Teams:GetTeams()
	if #allT == 0 then
		noTeamsLabel:Set("No teams available")
		return
	end
	noTeamsLabel:Set("Activa o desactiva los equipos a filtrar:")
	for _, t in ipairs(allT) do
		if Config.TeamFilter[t.Name] == nil then Config.TeamFilter[t.Name] = true end
		TeamsTab:AddDynamicToggle({
			Name = "Team: " .. t.Name,
			Default = Config.TeamFilter[t.Name],
			Callback = function(v) Config.TeamFilter[t.Name] = v end,
		})
	end
end
RefTeams()
Teams.ChildAdded:Connect(RefTeams)
Teams.ChildRemoved:Connect(RefTeams)

local VisualTab = AddTab("Visuals", "✨")
VisualTab:AddSection("Interfaz y Pétalos")
VisualTab:AddSlider({
	Name = "Cantidad de pétalos",
	Min = 0,
	Max = 16,
	Default = 12,
	Callback = function(v)
		winPetals:SetDensity(v)
	end,
})
VisualTab:AddToggle({
	Name = "Borde animado",
	Default = true,
	Callback = function(v)
		if v then borderSpin:Play() else borderSpin:Pause() end
	end,
})
VisualTab:AddDropdown({
	Name = "Estilo de aviso",
	Options = { "Sakura", "Éxito", "Alerta" },
	Default = "Sakura",
	Callback = function(v)
		local kind = v == "Éxito" and "ok" or v == "Alerta" and "error" or nil
		Notify({ Title = "Estilo: " .. v, Text = "Vista previa de notificación.", Type = kind })
	end,
})

local function ToggleGUI(show)
	if show then
		OpenBtn.Visible = false
		MF.Visible = true
		mfScale.Scale = 0.92
		Tw(mfScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		MF.Visible = false
		OpenBtn.Visible = true
		openScale.Scale = 0.8
		Tw(openScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

MinBtn.MouseButton1Click:Connect(function() ToggleGUI(false) end)
CloseBtn.MouseButton1Click:Connect(function() ToggleGUI(false) end)
MakeDraggable(OpenBtn, OpenBtn, 6, function()
	if IsAuthenticated then ToggleGUI(not MF.Visible) end
end)

UserInputService.InputBegan:Connect(function(i, processed)
	if IsAuthenticated and not processed and (i.KeyCode == Enum.KeyCode.K or i.KeyCode == Enum.KeyCode.RightShift) then
		ToggleGUI(not MF.Visible)
	end
end)

------------------------------------------------------------------------
-- 4. ESP & AIMBOT ENGINE (FUNCIONES DE SAKURA HUB + COPIADO DE TAPHHUB)
------------------------------------------------------------------------
local OverlayGui = New("ScreenGui", {
	Name = "TaphHub_ESPOverlay_Copied",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 95,
})
local okOvParent = pcall(function() OverlayGui.Parent = CoreGui end)
if not okOvParent or not OverlayGui.Parent then OverlayGui.Parent = PlayerGui end

local bonePairsR15 = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"}
}
local bonePairsR6 = {
	{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"}, {"Torso", "Left Leg"}, {"Torso", "Right Leg"}
}

local function createLineFrame()
	return New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
		Visible = false,
		Parent = OverlayGui,
	})
end

local function draw2DLine(frame, p1, p2, color, thickness)
	local dx, dy = p2.X - p1.X, p2.Y - p1.Y
	local dist = math.sqrt(dx * dx + dy * dy)
	frame.Position = UDim2.new(0, (p1.X + p2.X) / 2, 0, (p1.Y + p2.Y) / 2)
	frame.Size = UDim2.new(0, dist, 0, thickness or 1.5)
	frame.Rotation = math.deg(math.atan2(dy, dx))
	frame.BackgroundColor3 = color
	frame.Visible = true
end

local function projectWorldEvenOffscreen(worldPos)
	local vp = Camera.ViewportSize
	local screenPos = Camera:WorldToViewportPoint(worldPos)
	if screenPos.Z < 0 then
		local center = Vector2.new(vp.X / 2, vp.Y / 2)
		local dir = (Vector2.new(vp.X - screenPos.X, vp.Y - screenPos.Y) - center).Unit
		local edge = center + dir * math.max(vp.X, vp.Y)
		return Vector2.new(math.clamp(edge.X, 0, vp.X), math.clamp(edge.Y, 0, vp.Y))
	end
	return Vector2.new(screenPos.X, screenPos.Y)
end

local function AddP(p)
	if not IsAuthenticated or p == LP then return end
	local box, line, txt, nameTxt = Drawing.new("Square"), Drawing.new("Line"), Drawing.new("Text"), Drawing.new("Text")
	box.Thickness, box.Filled, box.Transparency, box.Visible = 1.5, false, 1, false
	line.Thickness, line.Transparency, line.Visible = 1.2, 0.8, false
	txt.Color, txt.Size, txt.Center, txt.Outline, txt.Visible = Color3.fromRGB(255, 255, 255), 11, true, true, false
	nameTxt.Color, nameTxt.Size, nameTxt.Center, nameTxt.Outline, nameTxt.Visible = Color3.fromRGB(255, 220, 235), 12, true, true, false
	local hl = Instance.new("Highlight")
	hl.FillTransparency, hl.OutlineTransparency, hl.Enabled = 0.6, 0.2, false

	local tracerFrame = createLineFrame()
	local bones = {}
	for i = 1, 14 do bones[i] = createLineFrame() end

	local hcs = Stroke(WHITE, 1.6, 0)
	local headCircle = New("Frame", {
		BackgroundTransparency = 1,
		Visible = false,
		Parent = OverlayGui,
	}, { Corner(999), hcs })

	local bbl = New("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextStrokeTransparency = 0.2,
		TextColor3 = Color3.fromRGB(255, 255, 255),
	})
	local billboard = New("BillboardGui", {
		Size = UDim2.new(0, 200, 0, 50),
		StudsOffset = Vector3.new(0, 3.2, 0),
		AlwaysOnTop = true,
		Enabled = false,
		Parent = OverlayGui,
	}, { bbl })

	ESP[p] = {
		Ch = p.Character,
		B = box,
		L = line,
		T = txt,
		N = nameTxt,
		H = hl,
		Tracer = tracerFrame,
		Bones = bones,
		HeadCircle = headCircle,
		HeadStroke = hcs,
		Billboard = billboard,
		BillboardText = bbl,
	}
	if p.Character then hl.Adornee, hl.Parent = p.Character, p.Character end
	p.CharacterAdded:Connect(function(c)
		if ESP[p] then
			ESP[p].Ch, hl.Adornee, hl.Parent = c, c, c
		end
	end)
	p.CharacterRemoving:Connect(function()
		if ESP[p] then
			ESP[p].Ch, hl.Adornee = nil, nil
			if ESP[p].Tracer then ESP[p].Tracer.Visible = false end
			if ESP[p].HeadCircle then ESP[p].HeadCircle.Visible = false end
			if ESP[p].Billboard then ESP[p].Billboard.Enabled = false end
			if ESP[p].Bones then
				for _, bFrame in ipairs(ESP[p].Bones) do bFrame.Visible = false end
			end
		end
	end)
end

local function RemP(p)
	local d = ESP[p]
	if not d then return end
	if d.B then d.B:Remove() end
	if d.L then d.L:Remove() end
	if d.T then d.T:Remove() end
	if d.N then d.N:Remove() end
	if d.H then d.H:Destroy() end
	if d.Tracer then d.Tracer:Destroy() end
	if d.HeadCircle then d.HeadCircle:Destroy() end
	if d.Billboard then d.Billboard:Destroy() end
	if d.Bones then
		for _, b in ipairs(d.Bones) do b:Destroy() end
	end
	ESP[p] = nil
end

local function StartCheatEngine()
	for _, p in ipairs(Players:GetPlayers()) do AddP(p) end
	Players.PlayerAdded:Connect(AddP)
	Players.PlayerRemoving:Connect(RemP)
end

local function IsEnemy(p)
	if not p.Team or not LP.Team then return true end
	local myTeam = LP.Team.Name:lower()
	local targetTeam = p.Team.Name:lower()

	if myTeam:find("police") or myTeam:find("cop") or myTeam:find("guard") or myTeam:find("policía") or myTeam:find("policia") then
		return targetTeam:find("civil") or targetTeam:find("citizen") or targetTeam:find("criminal")
	else
		return myTeam ~= targetTeam
	end
end

local function isAlive(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

local function visible(pos)
	if not Config.WallCheck then return true end
	local origin = Camera.CFrame.Position
	local dir = (pos - origin)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { LP.Character, Camera, ScreenGui, OverlayGui }
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local result = workspace:Raycast(origin, dir, params)
	if not result then return true end
	return (result.Position - pos).Magnitude < 3
end

local function getBestTarget()
	local best, bestDot = nil, -1
	local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
	local fovLimit = math.min(Config.AimFOV, 100)

	for _, plr in pairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character and IsEnemy(plr) and not (plr.Team and Config.TeamFilter[plr.Team.Name] == false) then
			local part = plr.Character:FindFirstChild(Config.AimPart) or plr.Character:FindFirstChild("Head")
			if part and isAlive(plr.Character) then
				local dist = (part.Position - Camera.CFrame.Position).Magnitude
				if dist <= Config.MaxDistance and visible(part.Position) then
					local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
					if onScreen then
						local screenVec = Vector2.new(screenPos.X, screenPos.Y)
						local distFromCenter = (screenVec - screenCenter).Magnitude

						if distFromCenter <= fovLimit then
							local dir = (part.Position - Camera.CFrame.Position).Unit
							local dot = Camera.CFrame.LookVector:Dot(dir)
							if dot > bestDot then
								bestDot = dot
								best = part
							end
						end
					end
				end
			end
		end
	end
	return best
end

RunService.RenderStepped:Connect(function()
	if not IsAuthenticated then return end

	if Config.AimbotEnabled then
		local target = getBestTarget()
		if target then
			Camera.CFrame = CFrame.new(Camera.CFrame.Position, target.Position)
		end
	end

	if Config.ShowFOV and Config.AimFOV > 0 then
		FOV.Size = UDim2.fromOffset(Config.AimFOV * 2, Config.AimFOV * 2)
		FOV.Visible = true
	else
		FOV.Visible = false
	end

	local vp = Camera.ViewportSize
	local lc = LP.Character
	local lr = lc and lc:FindFirstChild("HumanoidRootPart")
	for p, d in pairs(ESP) do
		local char, root, head = d.Ch, d.Ch and d.Ch:FindFirstChild("HumanoidRootPart"), d.Ch and d.Ch:FindFirstChild("Head")
		local hum = d.Ch and d.Ch:FindFirstChildOfClass("Humanoid")
		if char and root and head and lr and hum and hum.Health > 0 and IsEnemy(p) and not (p.Team and Config.TeamFilter[p.Team.Name] == false) then
			local pos, onS = Camera:WorldToViewportPoint(root.Position)
			local col = p.TeamColor and p.TeamColor.Color or Color3.fromRGB(255, 110, 150)

			if Config.ESPNickname or Config.ESPHealth or Config.ESPStuds then
				d.Billboard.Adornee = head or root
				d.Billboard.Enabled = true
				local lines = {}
				if Config.ESPNickname then table.insert(lines, p.Name) end
				if Config.ESPHealth then table.insert(lines, "HP: " .. tostring(math.floor(hum.Health)) .. "/" .. tostring(math.floor(hum.MaxHealth))) end
				if Config.ESPStuds and lr then
					table.insert(lines, tostring(math.floor((root.Position - lr.Position).Magnitude)) .. " studs")
				end
				d.BillboardText.TextColor3 = col
				d.BillboardText.Text = table.concat(lines, "\n")
			else
				d.Billboard.Enabled = false
			end

			if Config.ESPLines then
				local origin2D = Vector2.new(vp.X / 2, vp.Y)
				if lr then
					local myPos2D, myOn = Camera:WorldToViewportPoint(lr.Position)
					if myOn and myPos2D.Z > 0 then origin2D = Vector2.new(myPos2D.X, myPos2D.Y) end
				end
				draw2DLine(d.Tracer, origin2D, projectWorldEvenOffscreen(root.Position), col, 1.5)
			else
				d.Tracer.Visible = false
			end

			if Config.ESPHead and head then
				local hPos, hOn = Camera:WorldToViewportPoint(head.Position)
				if hOn and hPos.Z > 0 then
					local topPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2 + 0.3, 0))
					local rad = math.clamp(math.abs(topPos.Y - hPos.Y), 4, 80)
					d.HeadCircle.Size = UDim2.new(0, rad * 2, 0, rad * 2)
					d.HeadCircle.Position = UDim2.new(0, hPos.X - rad, 0, hPos.Y - rad)
					d.HeadStroke.Color = col
					d.HeadCircle.Visible = true
				else
					d.HeadCircle.Visible = false
				end
			else
				d.HeadCircle.Visible = false
			end

			if Config.ESPSkeleton then
				local pairsList = (hum.RigType == Enum.HumanoidRigType.R15) and bonePairsR15 or bonePairsR6
				for idx, bFrame in ipairs(d.Bones) do
					local pair = pairsList[idx]
					local pA = pair and char:FindFirstChild(pair[1])
					local pB = pair and char:FindFirstChild(pair[2])
					if pA and pB then
						local sA, onA = Camera:WorldToViewportPoint(pA.Position)
						local sB, onB = Camera:WorldToViewportPoint(pB.Position)
						if onA and onB and sA.Z > 0 and sB.Z > 0 then
							draw2DLine(bFrame, Vector2.new(sA.X, sA.Y), Vector2.new(sB.X, sB.Y), col, 1.4)
						else
							bFrame.Visible = false
						end
					else
						bFrame.Visible = false
					end
				end
			else
				for _, bFrame in ipairs(d.Bones) do bFrame.Visible = false end
			end

			if onS then
				local sc = 1 / (pos.Z * math.tan(math.rad(Camera.FieldOfView * 0.5)) * 2) * 1000
				local w, h = math.floor(4.5 * sc), math.floor(6.5 * sc)
				local x, y = math.floor(pos.X - w * 0.5), math.floor((pos.Y - h * 0.5) + (0.5 * sc))

				if Config.ESPEnabled then
					d.B.Color, d.B.Position, d.B.Size, d.B.Visible = col, Vector2.new(x, y), Vector2.new(w, h), true

					local hp = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.8, 0))
					local dist = math.floor((lr.Position - root.Position).Magnitude)

					d.T.Text = string.format("🌸 [%d m]", dist)
					d.T.Position, d.T.Visible = Vector2.new(hp.X, hp.Y - 14), true

					d.N.Text = p.Name
					d.N.Color = col
					d.N.Position = Vector2.new(hp.X, hp.Y - 28)
					d.N.Visible = true
				else
					d.B.Visible, d.T.Visible, d.N.Visible = false, false, false
				end

				if Config.TracersEnabled then
					d.L.Color, d.L.From, d.L.To, d.L.Visible = col, Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y), Vector2.new(pos.X, pos.Y), true
				else
					d.L.Visible = false
				end

				if Config.HighlightsEnabled then
					d.H.FillColor, d.H.Enabled = col, true
				else
					d.H.Enabled = false
				end
			else
				d.B.Visible, d.T.Visible, d.N.Visible, d.L.Visible, d.H.Enabled = false, false, false, false, false
			end
		else
			d.B.Visible, d.T.Visible, d.N.Visible, d.L.Visible, d.H.Enabled = false, false, false, false, false
			d.Tracer.Visible = false
			d.HeadCircle.Visible = false
			d.Billboard.Enabled = false
			for _, bFrame in ipairs(d.Bones) do bFrame.Visible = false end
		end
	end
end)

------------------------------------------------------------------------
-- 5. LÓGICA DE VERIFICACIÓN (JUNKIE)
------------------------------------------------------------------------
local function UnlockScript()
	IsAuthenticated = true
	StartCheatEngine()
	pcall(function() LoginFrame:Destroy() end)
	ToggleGUI(true)
	QB.Visible = true
	FOV.Visible = Config.ShowFOV
	Notify({ Title = "Sakura Hub v5.1", Text = "Acceso concedido. ¡Bienvenido!", Type = "ok" })
end

local function VerifyKey(enteredKey, isAutoLogin)
	if not enteredKey or enteredKey == "" then return end

	if not Junkie or not Junkie.check_key then
		StatusText.Text = "❌ SDK de Junkie no disponible"
		StatusText.TextColor3 = T.Bad
		Shake(LoginFrame)
		return
	end

	StatusText.Text = "🔄 Verificando..."
	StatusText.TextColor3 = Color3.fromRGB(255, 200, 120)
	CheckBtn.Text = "Checking..."

	task.wait(0.3)
	local okCall, result = pcall(function() return Junkie.check_key(enteredKey) end)

	if okCall and result and result.valid then
		SaveKey(enteredKey)
		StatusText.Text = "✔ Acceso concedido"
		StatusText.TextColor3 = T.Good
		task.wait(0.3)
		UnlockScript()
	else
		DeleteSavedKey()
		local errorMsg = (okCall and result and (result.error or result.message)) or "Key inválida"
		StatusText.Text = isAutoLogin and "⚠️ Key expirada o inválida" or ("❌ " .. tostring(errorMsg))
		StatusText.TextColor3 = T.Bad
		CheckBtn.Text = "🛡️ Check Key"
		Shake(LoginFrame)
	end
end

GetKeyBtn.MouseButton1Click:Connect(function()
	if not Junkie or not Junkie.get_key_link then
		StatusText.Text = "❌ SDK de Junkie no disponible"
		StatusText.TextColor3 = T.Bad
		return
	end

	GetKeyBtn.Text = "Generando..."
	local okCall, link, err = pcall(function() return Junkie.get_key_link() end)

	if okCall and link then
		if setclipboard then
			setclipboard(link)
			GetKeyBtn.Text = "¡Link Copiado!"
			StatusText.Text = "Link copiado al portapapeles"
			StatusText.TextColor3 = T.Good
			Notify({ Title = "Get Key", Text = "Enlace copiado al portapapeles.", Type = "ok" })
		else
			GetKeyBtn.Text = "Error"
			StatusText.Text = "No se pudo copiar el link"
			StatusText.TextColor3 = T.Bad
		end
	else
		GetKeyBtn.Text = "Espera..."
		StatusText.Text = (err == "RATE_LIMITED") and "Espera 5 minutos" or "Error al generar link"
		StatusText.TextColor3 = T.Bad
	end

	task.wait(2)
	GetKeyBtn.Text = "🔑 Get Key"
end)

CheckBtn.MouseButton1Click:Connect(function()
	VerifyKey(KeyBox.Text, false)
end)

KeyBox.FocusLost:Connect(function(enter)
	if enter then VerifyKey(KeyBox.Text, false) end
end)

------------------------------------------------------------------------
-- 6. EJECUCIÓN SECUENCIAL
------------------------------------------------------------------------
local sequence = {
	{ text = "Loading resources...", progress = 0.35, duration = 1.0 },
	{ text = "Connecting to server...", progress = 0.75, duration = 1.2 },
	{ text = "Ready!", progress = 1.0, duration = 0.6 },
}

task.spawn(function()
	task.wait(0.2)
	for _, step in ipairs(sequence) do
		StatusLabel.Text = step.text
		local tweenProgress = Tw(
			ProgressBarFill,
			step.duration,
			{ Size = UDim2.new(step.progress, 0, 1, 0) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		)
		tweenProgress.Completed:Wait()
		task.wait(0.1)
	end

	task.wait(0.35)

	local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(blur, fadeInfo, { Size = 0 }):Play()
	TweenService:Create(SplashBg, fadeInfo, { BackgroundTransparency = 1 }):Play()
	for _, d in ipairs(CenterContainer:GetDescendants()) do
		if d:IsA("TextLabel") then
			TweenService:Create(d, fadeInfo, { TextTransparency = 1 }):Play()
		elseif d:IsA("Frame") then
			TweenService:Create(d, fadeInfo, { BackgroundTransparency = 1 }):Play()
		end
	end
	task.wait(0.4)

	blur:Destroy()
	splashPetals:Destroy()
	SplashBg:Destroy()

	ShowLogin()

	local savedKey = LoadSavedKey()
	if savedKey and savedKey ~= "" then
		KeyBox.Text = savedKey
		VerifyKey(savedKey, true)
	end
end)