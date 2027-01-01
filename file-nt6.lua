--═══════════════════════════════════════════════════════════════════════════
--  VENICE // SILENT AIM — MOBILE EDITION  v3.3 (fix de UI)
--  Hooks: Camera.ViewportPointToRay / ScreenPointToRay /
--  UserInputService.GetMouseLocation / Mouse.Hit / Mouse.UnitRay
--  Sin dependencia de Drawing. UI 100% táctil.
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

local FILE   = "venice_silent_aim.json"
local ACCENT = Color3.fromRGB(120, 200, 255)
local DANGER = Color3.fromRGB(255, 70, 90)
local BG     = Color3.fromRGB(16, 17, 21)
local BG2    = Color3.fromRGB(26, 28, 34)
local TXT    = Color3.fromRGB(195, 195, 205)

local DEFAULTS = {
	enabled = false, mode = "Silent", fov = 220, smoothing = 0.30,
	prediction = 0.12, speed = 900, hitChance = 100, maxDistance = 900,
	part = "Head", wallCheck = true, teamCheck = true, requireTouch = false,
	showFov = true, showBox = true, showTracer = true,
	fovColor = { 120, 200, 255 }, lockColor = { 255, 70, 90 },
	centerOffset = { 0, 0 },
}
local Config = {}
for k, v in pairs(DEFAULTS) do
	Config[k] = (type(v) == "table") and { unpack(v) } or v
end

local State = { enabled = false, holding = false, target = nil, aimPos = nil, stickTill = 0, rollMiss = false }
local Conns = {}
local function track(c) table.insert(Conns, c) return c end
local function notify(t)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Venice Silent Aim", Text = t, Duration = 3 })
	end)
	print("[Venice SA] " .. tostring(t))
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
	if mode == "Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") end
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
	local center, myChar, myTeam = getCenter(), LocalPlayer.Character, LocalPlayer.Team
	local best, bestScore = nil, math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			if char and char.Parent and isAlive(char) and not char:FindFirstChildOfClass("ForceField") then
				local teamOk = true
				if Config.teamCheck and myChar and plr.Team and myTeam and plr.Team == myTeam then teamOk = false end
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
									if (not Config.wallCheck) or isVisible(part, char) then best, bestScore = plr, d end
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
		pos = pos + root.AssemblyLinearVelocity * ((dist / math.max(Config.speed, 1)) * Config.prediction)
	end
	if State.rollMiss then
		local s = part.Size
		pos = pos + Vector3.new((math.random() - 0.5) * s.X * 1.5, (math.random() - 0.5) * s.Y * 1.5, (math.random() - 0.5) * s.Z * 1.5)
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
	if not hookfunction or not orig then return false end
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
	removeHooks()
	local cam = Workspace.CurrentCamera
	if cam then
		local oV, oS = cam.ViewportPointToRay, cam.ScreenPointToRay
		if oV then hookFn(oV, makeRayHook(oV)) end
		if oS then hookFn(oS, makeRayHook(oS)) end
	end
	local gml = UserInputService.GetMouseLocation
	if gml then
		hookFn(gml, function(self)
			local sp = aimScreenPoint()
			if sp then return sp end
			return gml(self)
		end)
	end
	pcall(function()
		if not getrawmetatable then return end
		local mt = getrawmetatable(game)
		setreadonly(mt, false)
		oldIndex = mt.__index
		mt.__index = function(self, key)
			if typeof(self) == "Instance" and self:IsA("Mouse") and isFiring() then
				if key == "Hit" then return CFrame.new(State.aimPos) end
				if key == "UnitRay" then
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

function removeHooks()
	for _, pair in ipairs(hooked) do pcall(hookfunction, pair.h, pair.o) end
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

--────────────────────────────── BOOT ──────────────────────────────────────
local Api = {}

local function boot()
	local playerGui = LocalPlayer:WaitForChild("PlayerGui")

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props or {}) do o[k] = v end
		if parent then o.Parent = parent end
		return o
	end
	local function corner(r, parent)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r)
		c.Parent = parent
		return c
	end
	local function stroke(parent, thickness, color, transparency)
		local s = Instance.new("UIStroke")
		s.Thickness = thickness
		s.Color = color
		s.Transparency = transparency or 0
		s.Parent = parent
		return s
	end
	local function paint(t) return Color3.fromRGB(t[1], t[2], t[3]) end

	local Gui = new("ScreenGui", {
		Name = "VeniceSilentAim", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 9999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	-- FOV ring
	local RingFx = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		BorderSizePixel = 0, Visible = false, ZIndex = 2,
		Size = UDim2.fromOffset(440, 440),
	}, Gui)
	corner(4000, RingFx)
	local RingStroke = stroke(RingFx, 1.6, paint(Config.fovColor), 0.5)

	-- caja de objetivo
	local BoxFx = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		BorderSizePixel = 0, Visible = false, ZIndex = 3,
		Size = UDim2.fromOffset(58, 88),
	}, Gui)
	stroke(BoxFx, 1.2, paint(Config.lockColor), 0.25)

	-- trazadora
	local TracerFx = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1,
		BorderSizePixel = 0, Visible = false, ZIndex = 2,
		BackgroundColor3 = paint(Config.lockColor), Size = UDim2.fromOffset(0, 1),
	}, Gui)

	-- dock
	local Dock = new("Frame", {
		Size = UDim2.fromOffset(104, 36), Position = UDim2.fromOffset(14, 92),
		BackgroundTransparency = 1, ZIndex = 6,
	}, Gui)

	local ToggleBtn = new("TextButton", {
		Size = UDim2.fromOffset(64, 36), BackgroundColor3 = BG, Text = "SA",
		TextColor3 = Color3.fromRGB(150, 150, 160), Font = Enum.Font.GothamBold,
		TextSize = 15, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 6,
	}, Dock)
	corner(8, ToggleBtn)
	stroke(ToggleBtn, 1, ACCENT, 0.55)

	local GearBtn = new("TextButton", {
		Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(68, 0),
		BackgroundColor3 = BG, Text = "⚙", TextColor3 = TXT,
		Font = Enum.Font.GothamBold, TextSize = 17,
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 6,
	}, Dock)
	corner(8, GearBtn)
	stroke(GearBtn, 1, ACCENT, 0.55)

	-- panel
	local Panel = new("Frame", {
		Size = UDim2.fromOffset(248, 320), Position = UDim2.fromOffset(14, 134),
		BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false, ZIndex = 10,
	}, Gui)
	corner(12, Panel)
	stroke(Panel, 1, ACCENT, 0.6)

	local Title = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = BG2,
		Text = "  VENICE // SILENT AIM", TextColor3 = ACCENT,
		Font = Enum.Font.GothamBold, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
		Active = true, ZIndex = 10,
	}, Panel)
	corner(12, Title)

	local CloseBtn = new("TextButton", {
		Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -34, 0, 0),
		BackgroundTransparency = 1, Text = "×", TextColor3 = TXT,
		Font = Enum.Font.GothamBold, TextSize = 20, ZIndex = 11,
	}, Panel)

	local Scroll = new("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -44), Position = UDim2.fromOffset(8, 40),
		BackgroundTransparency = 1, ScrollBarThickness = 3,
		ScrollBarImageColor3 = ACCENT, BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ZIndex = 10,
	}, Panel)
	local sp = Instance.new("UIPadding")
	sp.PaddingBottom = UDim.new(0, 12)
	sp.Parent = Scroll

	-- arrastre del dock
	local function makeDraggable(handle, target)
		local dragging, startPos, startTarget = false, nil, nil
		handle.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging, startPos = true, Vector2.new(i.Position.X, i.Position.Y)
				startTarget = target.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(i)
			if not dragging then return end
			if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local d = Vector2.new(i.Position.X, i.Position.Y) - startPos
			target.Position = UDim2.fromOffset(startTarget.X.Offset + d.X, startTarget.Y.Offset + d.Y)
		end))
		track(UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
		end))
	end
	makeDraggable(ToggleBtn, Dock)
	makeDraggable(GearBtn, Dock)
	makeDraggable(Title, Panel)

	-- widgets
	local function slider(label, min, max, dec, getter, setter)
		local row = new("Frame", { Size = UDim2.new(1, -8, 0, 34), BackgroundTransparency = 1, ZIndex = 10 }, Scroll)
		local lbl = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = label,
			TextColor3 = TXT, Font = Enum.Font.Gotham, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10,
		}, row)
		local bar = new("Frame", {
			Size = UDim2.new(1, 0, 0, 6), Position = UDim2.fromOffset(0, 22),
			BackgroundColor3 = BG2, BorderSizePixel = 0, Active = true, ZIndex = 10,
		}, row)
		corner(3, bar)
		local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 11 }, bar)
		corner(3, fill)

		local value = getter()
		local function set(v, silent)
			value = math.clamp(v, min, max)
			fill.Size = UDim2.new((value - min) / math.max(max - min, 1e-6), 0, 1, 0)
			lbl.Text = string.format("%s  ·  %." .. dec .. "f", label, value)
			if not silent then setter(value) end
		end
		local dragging = false
		local function fromX(ax)
			set(min + ((ax - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)) * (max - min))
		end
		bar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true
				fromX(i.Position.X)
			end
		end)
		track(UserInputService.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
				fromX(i.Position.X)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
		end))
		set(value, true)
		return { set = set }
	end

	local function toggle(label, getter, setter)
		local row = new("TextButton", {
			Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = BG2, Text = "  " .. label,
			TextColor3 = TXT, Font = Enum.Font.Gotham, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 10,
		}, Scroll)
		corner(6, row)
		local dot = new("Frame", {
			Size = UDim2.fromOffset(8, 8), Position = UDim2.new(1, -16, 0.5, -4),
			BackgroundColor3 = Color3.fromRGB(90, 90, 100), BorderSizePixel = 0, ZIndex = 11,
		}, row)
		corner(4, dot)
		local function refresh()
			local on = getter()
			dot.BackgroundColor3 = on and ACCENT or Color3.fromRGB(90, 90, 100)
			row.TextColor3 = on and Color3.fromRGB(235, 235, 245) or TXT
		end
		row.Activated:Connect(function() setter(not getter()); refresh() end)
		refresh()
		return { refresh = refresh }
	end

	local function cycle(label, options, getter, setter)
		local row = new("TextButton", {
			Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = BG2, Text = "",
			TextColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 10,
		}, Scroll)
		corner(6, row)
		local function refresh() row.Text = "  " .. label .. ":  " .. tostring(getter()) end
		row.Activated:Connect(function()
			local idx = 1
			for i, v in ipairs(options) do
				if v == getter() then idx = i; break end
			end
			setter(options[(idx % #options) + 1])
			refresh()
		end)
		refresh()
		return { refresh = refresh }
	end

	cycle("Modo", { "Silent", "Camera", "Both" }, function() return Config.mode end, function(v) Config.mode = v end)
	local sFov  = slider("FOV", 20, 600, 0, function() return Config.fov end, function(v) Config.fov = v end)
	local sSm   = slider("Suavizado", 0, 0.95, 2, function() return Config.smoothing end, function(v) Config.smoothing = v end)
	local sPred = slider("Predicción", 0, 1, 2, function() return Config.prediction end, function(v) Config.prediction = v end)
	local sSpd  = slider("Vel. proyectil", 50, 4000, 0, function() return Config.speed end, function(v) Config.speed = v end)
	local sHit  = slider("Hit chance %", 0, 100, 0, function() return Config.hitChance end, function(v) Config.hitChance = v end)
	local sDist = slider("Distancia máx", 50, 2500, 0, function() return Config.maxDistance end, function(v) Config.maxDistance = v end)
	cycle("Parte", { "Head", "Torso", "Nearest", "Random" }, function() return Config.part end, function(v) Config.part = v end)
	toggle("Comprobar paredes", function() return Config.wallCheck end, function(v) Config.wallCheck = v end)
	toggle("Ignorar equipo", function() return Config.teamCheck end, function(v) Config.teamCheck = v end)
	toggle("Solo al tocar", function() return Config.requireTouch end, function(v) Config.requireTouch = v end)
	toggle("Círculo FOV", function() return Config.showFov end, function(v) Config.showFov = v end)
	toggle("Caja objetivo", function() return Config.showBox end, function(v) Config.showBox = v end)
	toggle("Trazadora", function() return Config.showTracer end, function(v) Config.showTracer = v end)

	local function actionBtn(text, cb)
		local b = new("TextButton", {
			Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = BG2, Text = text,
			TextColor3 = TXT, Font = Enum.Font.GothamBold, TextSize = 11,
			AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 10,
		}, Scroll)
		corner(6, b)
		b.Activated:Connect(cb)
		return b
	end
	local saveRow = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, ZIndex = 10 }, Scroll)
	local bSave = actionBtn("GUARDAR", function()
		if not writefile then return notify("Sin writefile en este executor") end
		local ok = pcall(writefile, FILE, HttpService:JSONEncode(Config))
		notify(ok and "Configuración guardada" or "Error al guardar")
	end)
	bSave.Parent = saveRow
	bSave.Size = UDim2.new(0.5, -3, 1, 0)
	local bLoad = actionBtn("CARGAR", function()
		if not (isfile and readfile and isfile(FILE)) then return notify("No hay config guardada") end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(FILE)) end)
		if not ok or type(data) ~= "table" then return notify("Archivo corrupto") end
		for k, v in pairs(DEFAULTS) do
			if data[k] ~= nil and type(data[k]) == type(v) then Config[k] = data[k] end
		end
		sFov.set(Config.fov) sSm.set(Config.smoothing) sPred.set(Config.prediction)
		sSpd.set(Config.speed) sHit.set(Config.hitChance) sDist.set(Config.maxDistance)
		notify("Configuración cargada")
	end)
	bLoad.Parent = saveRow
	bLoad.Position = UDim2.new(0.5, 3, 0, 0)
	bLoad.Size = UDim2.new(0.5, -3, 1, 0)
	local bUnload = actionBtn("DESCARGAR SCRIPT", function()
		if G.VeniceSilentAim then G.VeniceSilentAim.Unload() end
	end)
	bUnload.TextColor3 = DANGER

	-- activación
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

	local downPos, moved = nil, false
	ToggleBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			downPos, moved = Vector2.new(i.Position.X, i.Position.Y), false
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if downPos and (Vector2.new(i.Position.X, i.Position.Y) - downPos).Magnitude > 9 then moved = true end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			if downPos and not moved then setEnabled(not State.enabled) end
			downPos = nil
		end
	end))

	GearBtn.Activated:Connect(function() Panel.Visible = not Panel.Visible end)
	CloseBtn.Activated:Connect(function() Panel.Visible = false end)

	track(UserInputService.InputBegan:Connect(function(i, gp)
		if gp then return end
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.holding = true end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.holding = false end
	end))
	track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		if State.enabled then Camera = Workspace.CurrentCamera; installHooks() end
	end))

	-- bucle
	RunService:BindToRenderStep("VeniceSilentAim_v3", Enum.RenderPriority.Camera.Value + 1, function()
		Camera = Workspace.CurrentCamera
		if not Camera then return end
		local center = getCenter()

		RingFx.Position = UDim2.fromOffset(center.X, center.Y)
		RingFx.Size = UDim2.fromOffset(Config.fov * 2, Config.fov * 2)
		RingFx.Visible = State.enabled and Config.showFov
		RingStroke.Color = State.target and paint(Config.lockColor) or paint(Config.fovColor)

		if not State.enabled then
			State.aimPos = nil
			BoxFx.Visible = false
			TracerFx.Visible = false
			return
		end

		local t = acquireTarget()
		local now = os.clock()
		if t then
			if t ~= State.target then
				State.rollMiss = math.random() * 100 > Config.hitChance
				State.stickTill = now + 0.2
			end
			State.target = t
		elseif State.target and now < State.stickTill and isAlive(State.target.Character or {}) then
			-- mantiene
		else
			State.target = nil
		end

		if not State.target then
			State.aimPos = nil
			BoxFx.Visible = false
			TracerFx.Visible = false
			return
		end

		State.aimPos = computeAimPos(State.target)

		if State.aimPos and (Config.mode == "Camera" or Config.mode == "Both") then
			local alpha = 1 - math.clamp(Config.smoothing, 0, 0.98)
			Camera.CFrame = Camera.CFrame:Lerp(CFrame.lookAt(Camera.CFrame.Position, State.aimPos), alpha)
		end

		local sp2, on = Camera:WorldToViewportPoint(State.aimPos)
		if State.aimPos and on and sp2.Z > 0 then
			BoxFx.Position = UDim2.fromOffset(sp2.X, sp2.Y)
			BoxFx.Visible = Config.showBox
			local origin = Vector2.new(center.X, center.Y + 90)
			local d = Vector2.new(sp2.X, sp2.Y) - origin
			TracerFx.Position = UDim2.fromOffset(origin.X, origin.Y)
			TracerFx.Size = UDim2.fromOffset(d.Magnitude, 1)
			TracerFx.Rotation = math.deg(math.atan2(d.Y, d.X))
			TracerFx.Visible = Config.showTracer
		else
			BoxFx.Visible = false
			TracerFx.Visible = false
		end
	end)

	-- API
	function Api.Toggle(v)
		if v == nil then v = not State.enabled end
		setEnabled(v)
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
		if Gui then pcall(function() Gui:Destroy() end) end
		G.VeniceSilentAim = nil
	end

	if isfile and readfile and isfile(FILE) then pcall(function()
		local data = HttpService:JSONDecode(readfile(FILE))
		for k, v in pairs(DEFAULTS) do
			if data[k] ~= nil and type(data[k]) == type(v) then Config[k] = data[k] end
		end
		sFov.set(Config.fov) sSm.set(Config.smoothing) sPred.set(Config.prediction)
		sSpd.set(Config.speed) sHit.set(Config.hitChance) sDist.set(Config.maxDistance)
	end) end

	G.VeniceSilentAim = Api
	notify("Cargado · toca SA para activar")
end

local ok, err = xpcall(boot, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not ok then
	warn("[Venice Silent Aim] ERROR:\n" .. err)
	notify("ERROR — revisa la consola")
end