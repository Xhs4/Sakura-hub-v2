--═══════════════════════════════════════════════════════════════════════════
--  VENICE // SILENT AIM — MOBILE EDITION  v3.2
--  Motor real: hooks sobre Camera.ViewportPointToRay / ScreenPointToRay /
--  UserInputService.GetMouseLocation / Mouse.Hit / Mouse.UnitRay.
--  El juego calcula su rayo "a través de" la hitbox del enemigo aunque tú
--  no mires ni apuntes ahí. Lock de cámara opcional e independiente.
--  UI 100% táctil: botón flotante arrastrable + panel con sliders.
--═══════════════════════════════════════════════════════════════════════════

if not game:IsLoaded() then game.Loaded:Wait() end

local G = (getgenv or function() return _G end)()
if G.VeniceSilentAim then pcall(function() G.VeniceSilentAim.Unload() end) end

local cloneref = cloneref or function(o) return o end
local Players          = cloneref(game:GetService("Players"))
local RunService       = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local HttpService      = cloneref(game:GetService("HttpService"))
local StarterGui       = cloneref(game:GetService("StarterGui"))
local Workspace        = workspace
local LocalPlayer      = Players.LocalPlayer
local Camera           = Workspace.CurrentCamera
local typeof           = typeof or type

local FILE = "venice_silent_aim.json"
local ACCENT = Color3.fromRGB(120, 200, 255)
local DANGER = Color3.fromRGB(255, 70, 90)
local BG     = Color3.fromRGB(16, 17, 21)
local BG2    = Color3.fromRGB(26, 28, 34)

--────────────────────────────── CONFIG ────────────────────────────────────
local DEFAULTS = {
	enabled      = false,
	mode         = "Silent",   -- Silent | Camera | Both
	fov          = 220,
	smoothing    = 0.30,
	prediction   = 0.12,
	speed        = 900,
	hitChance    = 100,
	maxDistance  = 900,
	part         = "Head",     -- Head | Torso | Nearest | Random
	wallCheck    = true,
	teamCheck    = true,
	requireTouch = false,
	showFov      = true,
	showBox      = true,
	showTracer   = true,
	fovColor     = { 120, 200, 255 },
	lockColor    = { 255, 70, 90 },
	centerOffset = { 0, 0 },
}
local Config = {}
for k, v in pairs(DEFAULTS) do
	Config[k] = (type(v) == "table") and { unpack(v) } or v
end

local State = {
	enabled   = false,
	holding   = false,
	target    = nil,
	aimPos    = nil,
	stickTill = 0,
	rollMiss  = false,
}

local Conns = {}
local function track(c) table.insert(Conns, c) return c end
local function notify(t)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Venice Silent Aim", Text = t, Duration = 3 })
	end)
end

--────────────────────────────── HELPERS ───────────────────────────────────
local function getCenter()
	local vp = Camera.ViewportSize
	return Vector2.new(vp.X / 2 + Config.centerOffset[1], vp.Y / 2 + Config.centerOffset[2])
end

local function isAlive(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function resolvePart(char)
	local mode = Config.part
	if mode == "Head" then return char:FindFirstChild("Head") end
	if mode == "Torso" then
		return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	end
	if mode == "Nearest" then
		local best, bd, c = nil, math.huge, getCenter()
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				local sp, on = Camera:WorldToViewportPoint(p.Position)
				if on then
					local d = (Vector2.new(sp.X, sp.Y) - c).Magnitude
					if d < bd then best, bd = p, d end
				end
			end
		end
		return best or char:FindFirstChild("HumanoidRootPart")
	end
	if mode == "Random" then
		local parts = {}
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then table.insert(parts, p) end
		end
		if #parts > 0 then return parts[math.random(1, #parts)] end
	end
	return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function isVisible(part, char)
	local origin = Camera.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { char }
	if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	local hit = Workspace:Raycast(origin, part.Position - origin, params)
	return hit == nil or hit.Instance:IsDescendantOf(char)
end

local function acquireTarget()
	if not State.enabled then return nil end
	if Config.requireTouch and not State.holding then return nil end

	local center = getCenter()
	local myChar = LocalPlayer.Character
	local myTeam = LocalPlayer.Team
	local best, bestScore = nil, math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			if char and char.Parent and isAlive(char) and not char:FindFirstChildOfClass("ForceField") then
				local teamOk = true
				if Config.teamCheck and myChar and plr.Team and myTeam and plr.Team == myTeam then
					teamOk = false
				end
				local root = char:FindFirstChild("HumanoidRootPart")
				if teamOk and root then
					local dist = (root.Position - Camera.CFrame.Position).Magnitude
					if dist <= Config.maxDistance then
						local part = resolvePart(char)
						if part then
							local sp, on = Camera:WorldToViewportPoint(part.Position)
							if on and sp.Z > 0 then
								local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
								if d <= Config.fov and d < bestScore then
									if (not Config.wallCheck) or isVisible(part, char) then
										best, bestScore = plr, d
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function computeAimPos(plr)
	local char = plr and plr.Character
	if not char then return nil end
	local part = resolvePart(char)
	if not part then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local pos = part.Position

	if root and Config.prediction > 0 then
		local dist = (pos - Camera.CFrame.Position).Magnitude
		local lead = (dist / math.max(Config.speed, 1)) * Config.prediction
		pos = pos + root.AssemblyLinearVelocity * lead
	end

	if State.rollMiss then
		local s = part.Size
		pos = pos + Vector3.new(
			(math.random() - 0.5) * s.X * 1.5,
			(math.random() - 0.5) * s.Y * 1.5,
			(math.random() - 0.5) * s.Z * 1.5)
	end
	return pos
end

local function isFiring()
	return State.enabled and State.aimPos ~= nil and ((not Config.requireTouch) or State.holding)
end

local function aimScreenPoint()
	if not isFiring() then return nil end
	local sp, on = Camera:WorldToViewportPoint(State.aimPos)
	if on and sp.Z > 0 then return Vector2.new(sp.X, sp.Y) end
	return nil
end

--────────────────────────────── HOOKS ─────────────────────────────────────
local hooked = {}
local mtRef, oldIndex = nil, nil

local function hookFn(orig, new)
	if not hookfunction then return false end
	local ok = pcall(hookfunction, orig, new)
	if ok then table.insert(hooked, { h = new, o = orig }) end
	return ok
end

local function makeRayHook(orig)
	return function(self, x, y, ...)
		local sp = aimScreenPoint()
		if sp then x, y = sp.X, sp.Y end
		return orig(self, x, y, ...)
	end
end

local function installHooks()
	hooked = {}
	local cam = Workspace.CurrentCamera
	if cam then
		local origV = cam.ViewportPointToRay
		local origS = cam.ScreenPointToRay
		hookFn(origV, makeRayHook(origV))
		hookFn(origS, makeRayHook(origS))
	end

	local origGML = UserInputService.GetMouseLocation
	if origGML then
		hookFn(origGML, function(self)
			local sp = aimScreenPoint()
			if sp then return sp end
			return origGML(self)
		end)
	end

	pcall(function()
		if not getrawmetatable then return end
		local mt = getrawmetatable(game)
		setreadonly(mt, false)
		oldIndex = mt.__index
		mt.__index = function(self, key)
			if typeof(self) == "Instance" and self:IsA("Mouse") and isFiring() then
				if key == "Hit" then
					return CFrame.new(State.aimPos)
				elseif key == "UnitRay" then
					local o = Camera.CFrame.Position
					return Ray.new(o, (State.aimPos - o).Unit)
				end
			end
			return oldIndex(self, key)
		end
		setreadonly(mt, true)
		mtRef = mt
	end)
end

local function removeHooks()
	for _, pair in ipairs(hooked) do
		pcall(hookfunction, pair.h, pair.o)
	end
	hooked = {}
	if mtRef and oldIndex then
		pcall(function()
			setreadonly(mtRef, false)
			mtRef.__index = oldIndex
			setreadonly(mtRef, true)
		end)
		mtRef, oldIndex = nil, nil
	end
end

--────────────────────────────── VISUALS ───────────────────────────────────
local function tryDrawing(class)
	if not Drawing then return nil end
	local ok, obj = pcall(function() return Drawing.new(class) end)
	if ok then return obj end
	return nil
end

local Ring = tryDrawing("Circle")
local Box = tryDrawing("Square")
local Tracer = tryDrawing("Line")
local Hud = nil

if Ring then
	Ring.Thickness = 1.6
	Ring.NumSides = 90
	Ring.Filled = false
	Ring.Transparency = 0.55
	Ring.Visible = false
end
if Box then
	Box.Thickness = 1.2
	Box.Filled = false
	Box.Transparency = 0.4
	Box.Visible = false
end
if Tracer then
	Tracer.Thickness = 1
	Tracer.Transparency = 0.45
	Tracer.Visible = false
end

local function paint(tbl) return Color3.fromRGB(tbl[1], tbl[2], tbl[3]) end

--────────────────────────────── UI ────────────────────────────────────────
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local Gui = new("ScreenGui", {
	Name = "VeniceSilentAim",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 9999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function pad(v) return new("UIPadding", v) end

-- contenedor arrastrable
local Dock = new("Frame", {
	Size = UDim2.fromOffset(104, 36),
	Position = UDim2.fromOffset(14, 90),
	BackgroundTransparency = 1,
}, Gui)

local ToggleBtn = new("TextButton", {
	Size = UDim2.fromOffset(64, 36),
	BackgroundColor3 = BG,
	Text = "SA",
	TextColor3 = Color3.fromRGB(150, 150, 160),
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, Dock)
corner(8)

local GearBtn = new("TextButton", {
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.fromOffset(68, 0),
	BackgroundColor3 = BG,
	Text = "⚙",
	TextColor3 = Color3.fromRGB(190, 190, 200),
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	AutoButtonColor = false,
	BorderSizePixel = 0,
}, Dock)
corner(8)

-- arrastre del dock
do
	local dragging, startPos, startDock = false, nil, nil
	local function began(input)
		dragging = true
		startPos = Vector2.new(input.Position.X, input.Position.Y)
		startDock = Dock.Position
	end
	track(UserInputService.InputChanged:Connect(function(i)
		if not dragging then return end
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local d = Vector2.new(i.Position.X, i.Position.Y) - startPos
		Dock.Position = UDim2.fromOffset(math.max(0, startDock.X.Offset + d.X), math.max(0, startDock.Y.Offset + d.Y))
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
	track(Dock.InputBegan or ToggleBtn.InputBegan)
	ToggleBtn.InputBegan:Connect(function(i) began(i) end)
	GearBtn.InputBegan:Connect(function(i) began(i) end)
end

-- panel
local Panel = new("Frame", {
	Size = UDim2.fromOffset(248, 330),
	Position = UDim2.fromOffset(14, 132),
	BackgroundColor3 = BG,
	BorderSizePixel = 0,
	Visible = false,
}, Gui)
corner(12)

local Title = new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = BG2,
	Text = "  VENICE // SILENT AIM",
	TextColor3 = ACCENT,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	BorderSizePixel = 0,
}, Panel)
corner(12)

local CloseBtn = new("TextButton", {
	Size = UDim2.fromOffset(34, 34),
	Position = UDim2.new(1, -34, 0, 0),
	BackgroundTransparency = 1,
	Text = "×",
	TextColor3 = Color3.fromRGB(200, 200, 210),
	Font = Enum.Font.GothamBold,
	TextSize = 20,
}, Panel)

local Scroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -42),
	Position = UDim2.fromOffset(8, 38),
	BackgroundTransparency = 1,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, Panel)
pad({ PaddingBottom = UDim.new(0, 10) })(Scroll) -- aplica padding

do
	local dragging, startPos, startPanel = false, nil, nil
	Title.InputBegan:Connect(function(i)
		dragging = true
		startPos = Vector2.new(i.Position.X, i.Position.Y)
		startPanel = Panel.Position
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if not dragging then return end
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local d = Vector2.new(i.Position.X, i.Position.Y) - startPos
		Panel.Position = UDim2.fromOffset(startPanel.X.Offset + d.X, startPanel.Y.Offset + d.Y)
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
end

local function slider(label, min, max, dec, getter, setter)
	local row = new("Frame", { Size = UDim2.new(1, -8, 0, 34), BackgroundTransparency = 1 }, Scroll)
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
		Text = label, TextColor3 = Color3.fromRGB(185, 185, 195),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local bar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 6), Position = UDim2.fromOffset(0, 22),
		BackgroundColor3 = BG2, BorderSizePixel = 0,
	}, row)
	corner(3)
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, bar)
	corner(3)

	local value = getter()
	local function set(v, silent)
		value = math.clamp(v, min, max)
		fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
		lbl.Text = string.format("%s  ·  %." .. dec .. "f", label, value)
		if not silent then setter(value) end
	end
	local dragging = false
	local function fromX(ax)
		local rel = (ax - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
		set(min + rel * (max - min))
	end
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true fromX(i.Position.X)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			fromX(i.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
	set(value, true)
	return { set = set }
end

local function toggle(label, getter, setter)
	local row = new("TextButton", {
		Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = BG2,
		Text = "  " .. label, TextColor3 = Color3.fromRGB(190, 190, 200),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false, BorderSizePixel = 0,
	}, Scroll)
	corner(6)
	local dot = new("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(1, -16, 0.5, -4), BackgroundColor3 = Color3.fromRGB(90, 90, 100), BorderSizePixel = 0 }, row)
	corner(4)
	local function refresh()
		local on = getter()
		dot.BackgroundColor3 = on and ACCENT or Color3.fromRGB(90, 90, 100)
		row.TextColor3 = on and Color3.fromRGB(235, 235, 245) or Color3.fromRGB(190, 190, 200)
	end
	row.Activated:Connect(function() setter(not getter()) refresh() end)
	refresh()
	return { refresh = refresh }
end

local function cycle(label, options, getter, setter)
	local row = new("TextButton", {
		Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = BG2,
		Text = "", TextColor3 = ACCENT, Font = Enum.Font.GothamBold,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false, BorderSizePixel = 0,
	}, Scroll)
	corner(6)
	local function refresh()
		row.Text = "  " .. label .. ":  " .. tostring(getter())
	end
	row.Activated:Connect(function()
		local list, idx = options, 1
		for i, v in ipairs(list) do if v == getter() then idx = i break end end
		setter(list[(idx % #list) + 1])
		refresh()
	end)
	refresh()
	return { refresh = refresh }
end

-- controles
cycle("Modo", { "Silent", "Camera", "Both" }, function() return Config.mode end, function(v) Config.mode = v end)
local sFov  = slider("FOV", 20, 600, 0, function() return Config.fov end, function(v) Config.fov = v end)
local sSm   = slider("Suavizado cámara", 0, 0.95, 2, function() return Config.smoothing end, function(v) Config.smoothing = v end)
local sPred = slider("Predicción", 0, 1, 2, function() return Config.prediction end, function(v) Config.prediction = v end)
local sSpd  = slider("Velocidad proyectil", 50, 4000, 0, function() return Config.speed end, function(v) Config.speed = v end)
local sHit  = slider("Hit chance %", 0, 100, 0, function() return Config.hitChance end, function(v) Config.hitChance = v end)
local sDist = slider("Distancia máx", 50, 2500, 0, function() return Config.maxDistance end, function(v) Config.maxDistance = v end)

cycle("Parte", { "Head", "Torso", "Nearest", "Random" }, function() return Config.part end, function(v) Config.part = v end)
toggle("Comprobar paredes", function() return Config.wallCheck end, function(v) Config.wallCheck = v end)
toggle("Ignorar equipo", function() return Config.teamCheck end, function(v) Config.teamCheck = v end)
toggle("Solo al tocar", function() return Config.requireTouch end, function(v) Config.requireTouch = v end)
toggle("Círculo FOV", function() return Config.showFov end, function(v) Config.showFov = v end)
toggle("Caja objetivo", function() return Config.showBox end, function(v) Config.showBox = v end)
toggle("Trazadora", function() return Config.showTracer end, function(v) Config.showTracer = v end)

-- botones inferiores
local function actionBtn(text, y, cb)
	local b = new("TextButton", {
		Size = UDim2.new(0.5, -6, 0, 30),
		Position = UDim2.new(0, 0, 0, y),
		BackgroundColor3 = BG2, Text = text,
		TextColor3 = Color3.fromRGB(210, 210, 220),
		Font = Enum.Font.GothamBold, TextSize = 11,
		AutoButtonColor = false, BorderSizePixel = 0,
	}, Scroll)
	corner(6)
	b.Activated:Connect(cb)
	return b
end

--────────────────────────────── PERSISTENCIA ──────────────────────────────
local function saveConfig()
	if not writefile then return notify("Este executor no soporta writefile") end
	local ok = pcall(writefile, FILE, HttpService:JSONEncode(Config))
	notify(ok and "Configuración guardada" or "Error al guardar")
end

local function loadConfig()
	if not (isfile and readfile) or not isfile(FILE) then return notify("No hay configuración guardada") end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(FILE)) end)
	if not ok or type(data) ~= "table" then return notify("Archivo corrupto") end
	for k, v in pairs(DEFAULTS) do
		if data[k] ~= nil and type(data[k]) == type(v) then Config[k] = data[k] end
	end
	sFov.set(Config.fov) sSm.set(Config.smoothing) sPred.set(Config.prediction)
	sSpd.set(Config.speed) sHit.set(Config.hitChance) sDist.set(Config.maxDistance)
	notify("Configuración cargada")
end

local BtnSave = actionBtn("GUARDAR", 6, saveConfig)
BtnSave.Position = UDim2.new(0, 0, 0, 6)
local BtnLoad = actionBtn("CARGAR", 6, loadConfig)
BtnLoad.Position = UDim2.new(0.5, 6, 0, 6)
local BtnUnload = actionBtn("DESCARGAR SCRIPT", 42, function()
	if G.VeniceSilentAim then G.VeniceSilentAim.Unload() end
end)
BtnUnload.Size = UDim2.new(1, -8, 0, 30)
BtnUnload.Position = UDim2.new(0, 0, 0, 42)
BtnUnload.TextColor3 = DANGER

--────────────────────────────── LÓGICA ────────────────────────────────────
local function setEnabled(v)
	State.enabled = v
	Config.enabled = v
	if v then
		installHooks()
		ToggleBtn.BackgroundColor3 = ACCENT
		ToggleBtn.TextColor3 = Color3.fromRGB(10, 12, 16)
		notify("Silent aim ACTIVADO")
	else
		removeHooks()
		State.target, State.aimPos = nil, nil
		ToggleBtn.BackgroundColor3 = BG
		ToggleBtn.TextColor3 = Color3.fromRGB(150, 150, 160)
		notify("Silent aim DESACTIVADO")
	end
end

-- tap vs drag del botón principal
do
	local downPos, moved = nil, false
	ToggleBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			downPos, moved = Vector2.new(i.Position.X, i.Position.Y), false
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if not downPos then return end
		if (Vector2.new(i.Position.X, i.Position.Y) - downPos).Magnitude > 9 then moved = true end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			if downPos and not moved then setEnabled(not State.enabled) end
			downPos = nil
		end
	end))
end

GearBtn.Activated:Connect(function() Panel.Visible = not Panel.Visible end)
CloseBtn.Activated:Connect(function() Panel.Visible = false end)

-- estado de "tocando la pantalla"
track(UserInputService.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		State.holding = true
	end
end))
track(UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		State.holding = false
	end
end))

track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if State.enabled then
		Camera = Workspace.CurrentCamera
		removeHooks()
		installHooks()
	end
end))

-- bucle principal (prioridad posterior a la cámara del juego)
RunService:BindToRenderStep("VeniceSilentAim_v3", Enum.RenderPriority.Camera.Value + 1, function(dt)
	Camera = Workspace.CurrentCamera
	if not Camera then return end

	local center = getCenter()
	if Ring then
		Ring.Position = center
		Ring.Radius = Config.fov
		Ring.Visible = State.enabled and Config.showFov
		Ring.Color = (State.target and paint(Config.lockColor)) or paint(Config.fovColor)
	end

	if not State.enabled then
		State.aimPos = nil
		if Box then Box.Visible = false end
		if Tracer then Tracer.Visible = false end
		return
	end

	-- adquisición con "stickiness" para evitar parpadeo entre objetivos
	local t = acquireTarget()
	local now = os.clock()
	if t then
		if t ~= State.target then
			State.rollMiss = math.random() * 100 > Config.hitChance
			State.stickTill = now + 0.2
		end
		State.target = t
	elseif State.target and now < State.stickTill then
		local c = State.target.Character
		if not (c and isAlive(c)) then State.target = nil end
	else
		State.target = nil
	end

	if not State.target then
		State.aimPos = nil
		if Box then Box.Visible = false end
		if Tracer then Tracer.Visible = false end
		return
	end

	State.aimPos = computeAimPos(State.target)

	-- lock de cámara
	if State.aimPos and (Config.mode == "Camera" or Config.mode == "Both") then
		local alpha = 1 - math.clamp(Config.smoothing, 0, 0.98)
		local desired = CFrame.lookAt(Camera.CFrame.Position, State.aimPos)
		Camera.CFrame = Camera.CFrame:Lerp(desired, alpha)
	end

	-- visuals
	if State.aimPos then
		local sp, on = Camera:WorldToViewportPoint(State.aimPos)
		if on and sp.Z > 0 then
			if Box and Config.showBox then
				Box.Position = Vector2.new(sp.X, sp.Y)
				Box.Size = Vector2.new(58, 88)
				Box.Visible = true
			elseif Box then
				Box.Visible = false
			end
			if Tracer and Config.showTracer then
				Tracer.From = Vector2.new(center.X, center.Y + 90)
				Tracer.To = Vector2.new(sp.X, sp.Y)
				Tracer.Color = paint(Config.lockColor)
				Tracer.Visible = true
			elseif Tracer then
				Tracer.Visible = false
			end
		end
	end
end)

--────────────────────────────── API PÚBLICA / CLEANUP ─────────────────────
local Api = {}

function Api.Toggle(v)
	setEnabled(if v == nil then not State.enabled else v)
end
function Api.SetConfig(t)
	for k, v in pairs(t) do
		if Config[k] ~= nil then Config[k] = v end
	end
	sFov.set(Config.fov) sSm.set(Config.smoothing) sPred.set(Config.prediction)
	sSpd.set(Config.speed) sHit.set(Config.hitChance) sDist.set(Config.maxDistance)
end
function Api.GetConfig() return Config end
function Api.Unload()
	pcall(function() RunService:UnbindFromRenderStep("VeniceSilentAim_v3") end)
	removeHooks()
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	Conns = {}
	for _, d in ipairs({ Ring, Box, Tracer }) do
		if d then pcall(function() d:Remove() end) end
	end
	if Gui then pcall(function() Gui:Destroy() end) end
	G.VeniceSilentAim = nil
end

G.VeniceSilentAim = Api

-- carga automática de la config si existe
if isfile and readfile and isfile(FILE) then pcall(loadConfig) end

notify("Venice Silent Aim cargado · toca SA para activar")