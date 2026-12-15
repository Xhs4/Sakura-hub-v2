--[[
	🌸 SAKURA UI KIT
	LocalScript  →  StarterPlayer > StarterPlayerScripts

	Incluye:
	  • Splash con pétalos cayendo y barra de progreso
	  • Pantalla de acceso por código (canjear códigos, VIP, etc.)
	  • Ventana con pestañas, borde animado y pétalos de fondo
	  • Componentes: Sección, Label, Botón, Toggle, Slider, Dropdown
	  • Notificaciones (toasts) y botón flotante arrastrable
	  • Atajo de teclado para abrir/cerrar (RightShift)

	La parte de DEMO está al final del archivo: ahí editas tus pestañas.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("SakuraUIKit")
if old then old:Destroy() end

------------------------------------------------------------------------
-- TEMA
------------------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)
local T = {
	Deep = Color3.fromRGB(20, 9, 18),
	Panel = Color3.fromRGB(33, 16, 30),
	Card = Color3.fromRGB(46, 24, 42),
	CardHover = Color3.fromRGB(62, 33, 56),
	Off = Color3.fromRGB(80, 50, 72),
	Accent = Color3.fromRGB(255, 120, 168),
	Accent2 = Color3.fromRGB(255, 190, 215),
	Rose = Color3.fromRGB(190, 70, 120),
	Text = Color3.fromRGB(255, 238, 245),
	Sub = Color3.fromRGB(205, 158, 184),
	Good = Color3.fromRGB(140, 228, 170),
	Bad = Color3.fromRGB(255, 104, 126),
	Petals = {
		Color3.fromRGB(255, 183, 206),
		Color3.fromRGB(255, 150, 186),
		Color3.fromRGB(255, 214, 228),
		Color3.fromRGB(246, 128, 170),
	},
	Font = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
	Title = Enum.Font.FredokaOne,
}

------------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------------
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

local function Corner(r) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function Stroke(color, thickness, transparency)
	return New("UIStroke", {
		Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function Grad(c0, c1, rot)
	return New("UIGradient", { Color = ColorSequence.new(c0, c1), Rotation = rot or 0 })
end

local function Tw(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function Label(parent, text, size, color, font, props)
	local l = New("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or T.Text,
		Font = font or T.Font, TextXAlignment = Enum.TextXAlignment.Left, Parent = parent,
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
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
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
-- SCREENGUI
------------------------------------------------------------------------
local Gui = New("ScreenGui", {
	Name = "SakuraUIKit", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100, Parent = PlayerGui,
})

------------------------------------------------------------------------
-- BLOOM: flor de cerezo dibujada con 5 pétalos (logo del kit)
------------------------------------------------------------------------
local function Bloom(parent, size, spinTime, alpha)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = parent,
	})
	local pw, ph, r = size * 0.36, size * 0.52, size * 0.2
	for i = 0, 4 do
		local a = math.rad(i * 72)
		New("Frame", {
			Size = UDim2.fromOffset(pw, ph), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r), Rotation = i * 72,
			BackgroundColor3 = WHITE, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Parent = holder,
		}, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Grad(T.Accent2, T.Accent, 90) })
	end
	New("Frame", {
		Size = UDim2.fromOffset(size * 0.16, size * 0.16), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 226, 140),
		BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Parent = holder,
	}, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	if spinTime then
		TweenService:Create(holder, TweenInfo.new(spinTime, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	end
	return holder
end

------------------------------------------------------------------------
-- PÉTALOS
------------------------------------------------------------------------
local function PetalField(parent, count, zindex)
	local holder = New("Frame", {
		Name = "Petals", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ClipsDescendants = true, ZIndex = zindex or 1, Parent = parent,
	})
	local field = { Active = count }
	local alive = true

	for i = 1, count do
		task.spawn(function()
			local size = math.random(8, 15)
			local outer = New("Frame", {
				Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
				Visible = false, Parent = holder,
			})
			local petal = New("Frame", {
				Size = UDim2.fromOffset(size, math.floor(size * 0.68)),
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = T.Petals[math.random(#T.Petals)],
				BackgroundTransparency = math.random(15, 45) / 100,
				BorderSizePixel = 0, Parent = outer,
			}, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })

			local side = math.random() < 0.5 and -1 or 1
			TweenService:Create(petal, TweenInfo.new(math.random(20, 35) / 10, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.new(0.5, math.random(14, 34) * side, 0.5, 0) }):Play()
			TweenService:Create(petal, TweenInfo.new(math.random(30, 60) / 10, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = 360 * -side }):Play()

			task.wait(math.random() * 6)
			while alive and outer.Parent do
				local x = math.random()
				outer.Visible = i <= field.Active
				outer.Position = UDim2.new(x, 0, 0, -20)
				local fall = Tw(outer, math.random(70, 130) / 10, { Position = UDim2.new(x, 0, 1, 20) }, Enum.EasingStyle.Linear)
				fall.Completed:Wait()
			end
		end)
	end

	function field:SetDensity(n) field.Active = n end
	function field:Destroy() alive = false holder:Destroy() end
	return field
end

------------------------------------------------------------------------
-- CASCARÓN DE PANEL (marco de vidrio rosado con borde animado)
------------------------------------------------------------------------
local function Shell(parent, w, h, z, glass)
	local wrap = New("Frame", {
		Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = z or 1, Parent = parent,
	})
	local fit = New("UIScale", { Parent = wrap })
	local function refit()
		local v = Gui.AbsoluteSize
		fit.Scale = math.clamp(math.min(v.X / (w + 40), v.Y / (h + 40)), 0.55, 1)
	end
	refit()
	Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	local body = New("CanvasGroup", {
		Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = WHITE, BackgroundTransparency = glass and 0.5 or 0, BorderSizePixel = 0, GroupTransparency = 1, Parent = wrap,
	}, { Corner(18), Grad(Color3.fromRGB(46, 21, 41), Color3.fromRGB(21, 9, 19), 125) })
	local pop = New("UIScale", { Scale = 0.9, Parent = body })

	local stroke = New("UIStroke", { Thickness = 1.6, Color = WHITE, Parent = body })
	local sg = New("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, T.Accent),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 46, 88)),
			ColorSequenceKeypoint.new(1, T.Accent2),
		}),
		Parent = stroke,
	})
	local spin = TweenService:Create(sg, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
	spin:Play()

	return wrap, body, pop, spin
end

local function ShellIn(body, pop)
	Tw(body, 0.35, { GroupTransparency = 0 })
	Tw(pop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function ShellOut(body, pop)
	Tw(body, 0.25, { GroupTransparency = 1 })
	Tw(pop, 0.25, { Scale = 0.92 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
end

------------------------------------------------------------------------
-- BOTÓN REUTILIZABLE
------------------------------------------------------------------------
local function MakeButton(parent, text, primary, size, pos)
	local b = New("TextButton", {
		Size = size, Position = pos or UDim2.new(), AutoButtonColor = false, Text = text,
		BackgroundColor3 = primary and WHITE or T.Card, BackgroundTransparency = primary and 0 or 0.45, BorderSizePixel = 0,
		Font = T.Bold, TextSize = 13, TextColor3 = primary and Color3.fromRGB(52, 14, 34) or T.Text,
		Parent = parent,
	}, { Corner(10) })
	if primary then
		b:FindFirstChildOfClass("UICorner").Parent = b
		New("UIGradient", { Color = ColorSequence.new(T.Accent, T.Accent2), Rotation = 20, Parent = b })
	else
		Stroke(T.Accent, 1, 0.7).Parent = b
	end
	local sc = New("UIScale", { Parent = b })
	b.MouseEnter:Connect(function() Tw(sc, 0.15, { Scale = 1.03 }) end)
	b.MouseLeave:Connect(function() Tw(sc, 0.15, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() Tw(sc, 0.1, { Scale = 0.96 }) end)
	b.MouseButton1Up:Connect(function() Tw(sc, 0.15, { Scale = 1.03 }, Enum.EasingStyle.Back) end)
	return b
end

------------------------------------------------------------------------
-- 1. SPLASH
------------------------------------------------------------------------
local function Splash()
	local blur = New("BlurEffect", { Size = 0, Parent = Lighting })
	Tw(blur, 0.6, { Size = 24 })

	local root = New("CanvasGroup", {
		Name = "Splash", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 60, Parent = Gui,
	})
	local field = PetalField(root, 30)

	local center = New("Frame", {
		Size = UDim2.fromOffset(320, 200), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5, Parent = root,
	})

	local logo = New("Frame", {
		Size = UDim2.fromOffset(84, 84), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 42),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = center,
	}, { Corner(42), Grad(T.Accent, T.Rose, 45), Stroke(T.Accent2, 2, 0.2) })
	Bloom(logo, 58, 16)
	TweenService:Create(logo, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.fromOffset(96, 96) }):Play()

	local title = Label(center, "SAKURA", 36, WHITE, T.Title, {
		Size = UDim2.new(1, 0, 0, 42), Position = UDim2.new(0, 0, 0, 100), TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = T.Deep, TextStrokeTransparency = 0.75,
	})
	New("UIGradient", { Color = ColorSequence.new(T.Accent, T.Accent2), Parent = title })

	local status = Label(center, "Iniciando...", 13, T.Sub, T.Font, {
		Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0, 148), TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = T.Deep, TextStrokeTransparency = 0.6,
	})

	local barBg = New("Frame", {
		Size = UDim2.new(0.8, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 178),
		BackgroundColor3 = Color3.fromRGB(52, 25, 44), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = center,
	}, { Corner(4) })
	local fill = New("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = barBg,
	}, { Corner(4), Grad(T.Accent, T.Accent2, 0) })

	local steps = {
		{ "Preparando pétalos...", 0.3, 0.9 },
		{ "Cargando recursos...", 0.72, 1.1 },
		{ "¡Todo listo!", 1, 0.6 },
	}
	task.wait(0.3)
	for _, s in ipairs(steps) do
		status.Text = s[1]
		Tw(fill, s[3], { Size = UDim2.fromScale(s[2], 1) }, Enum.EasingStyle.Quad).Completed:Wait()
		task.wait(0.12)
	end
	task.wait(0.3)

	Tw(root, 0.7, { GroupTransparency = 1 })
	Tw(blur, 0.7, { Size = 0 })
	task.wait(0.75)
	blur:Destroy()
	field:Destroy()
	root:Destroy()
end

------------------------------------------------------------------------
-- 2. ACCESO POR CÓDIGO
------------------------------------------------------------------------
local function CodeGate(o)
	o = o or {}
	local result = Instance.new("BindableEvent")

	local dim = New("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 4, 9),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 40, Parent = Gui,
	})
	Tw(dim, 0.4, { BackgroundTransparency = 0.78 })
	local gateBlur = New("BlurEffect", { Size = 0, Parent = Lighting })
	Tw(gateBlur, 0.4, { Size = 16 })

	local wrap, body, pop = Shell(dim, 340, 300, 41, true)
	PetalField(body, 8)
	ShellIn(body, pop)

	local logo = New("Frame", {
		Size = UDim2.fromOffset(58, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2, Parent = body,
	}, { Corner(29), Grad(T.Accent, T.Rose, 45), Stroke(T.Accent2, 1.5, 0.3) })
	Bloom(logo, 38, 18)

	Label(body, o.Title or "Código de acceso", 19, T.Text, T.Title, {
		Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 90), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2,
	})
	local status = Label(body, o.Subtitle or "Ingresa tu código para continuar", 12, T.Sub, T.Font, {
		Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 116), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2,
	})

	local boxWrap = New("Frame", {
		Size = UDim2.new(0.88, 0, 0, 44), Position = UDim2.new(0.06, 0, 0, 148),
		BackgroundColor3 = Color3.fromRGB(34, 15, 29), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 2, Parent = body,
	}, { Corner(10) })
	local boxStroke = Stroke(T.Accent, 1.2, 0.6)
	boxStroke.Parent = boxWrap
	local box = New("TextBox", {
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1,
		Text = "", PlaceholderText = "Escribe tu código…", PlaceholderColor3 = T.Sub, ClearTextOnFocus = false,
		Font = T.Font, TextSize = 14, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = boxWrap,
	})
	box.Focused:Connect(function() Tw(boxStroke, 0.2, { Transparency = 0 }) end)

	local submitBtn = MakeButton(body, "Verificar", true, UDim2.new(0.88, 0, 0, 40), UDim2.new(0.06, 0, 0, 204))
	local skipBtn = MakeButton(body, o.SecondaryText or "Omitir", false, UDim2.new(0.88, 0, 0, 34), UDim2.new(0.06, 0, 0, 252))
	submitBtn.ZIndex, skipBtn.ZIndex = 2, 2

	local function finish(ok)
		ShellOut(body, pop)
		Tw(dim, 0.35, { BackgroundTransparency = 1 })
		Tw(gateBlur, 0.35, { Size = 0 })
		task.wait(0.4)
		gateBlur:Destroy()
		dim:Destroy()
		result:Fire(ok)
	end

	local busy = false
	local function submit()
		if busy then return end
		if box.Text == "" then
			status.Text, status.TextColor3 = "Escribe un código primero", T.Bad
			Shake(wrap)
			return
		end
		busy = true
		status.Text, status.TextColor3 = "Verificando…", T.Accent2
		submitBtn.Text = "…"
		task.wait(0.4)
		local ok, msg = true, "Acceso concedido"
		if o.OnSubmit then ok, msg = o.OnSubmit(box.Text) end
		if ok then
			status.Text, status.TextColor3 = "✔ " .. tostring(msg or "Acceso concedido"), T.Good
			task.wait(0.5)
			finish(true)
		else
			status.Text, status.TextColor3 = "✖ " .. tostring(msg or "Código inválido"), T.Bad
			submitBtn.Text = "Verificar"
			Shake(wrap)
			busy = false
		end
	end

	submitBtn.Activated:Connect(submit)
	box.FocusLost:Connect(function(enter)
		Tw(boxStroke, 0.2, { Transparency = 0.6 })
		if enter then submit() end
	end)
	skipBtn.Activated:Connect(function()
		if not busy then busy = true finish(false) end
	end)

	return result.Event:Wait()
end

------------------------------------------------------------------------
-- 3. NOTIFICACIONES
------------------------------------------------------------------------
local Library = {}
local toastHolder

function Library:Notify(o)
	o = o or {}
	if not toastHolder then
		toastHolder = New("Frame", {
			Name = "Toasts", Size = UDim2.new(0, 280, 1, -24), Position = UDim2.new(1, -296, 0, 12),
			BackgroundTransparency = 1, ZIndex = 200, Parent = Gui,
		}, { New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local dur = o.Duration or 4
	local col = o.Type == "ok" and T.Good or o.Type == "error" and T.Bad or T.Accent
	local icon = o.Type == "ok" and "✔" or o.Type == "error" and "✖" or "🌸"

	local wrapper = New("Frame", { Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, Parent = toastHolder })
	local toast = New("CanvasGroup", {
		Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 40, 0, 0), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.3,
		GroupTransparency = 1, BorderSizePixel = 0, Parent = wrapper,
	}, { Corner(12), Stroke(col, 1.2, 0.35) })

	Label(toast, icon, 22, col, T.Bold, { Size = UDim2.fromOffset(44, 62), TextXAlignment = Enum.TextXAlignment.Center })
	Label(toast, o.Title or "Sakura", 14, T.Text, T.Bold, { Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(46, 10) })
	Label(toast, o.Text or "", 12, T.Sub, T.Font, {
		Size = UDim2.new(1, -56, 0, 30), Position = UDim2.fromOffset(46, 28), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
	})
	local bar = New("Frame", {
		Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = toast,
	})

	Tw(toast, 0.45, { Position = UDim2.new(0, 0, 0, 0), GroupTransparency = 0 }, Enum.EasingStyle.Back)
	Tw(bar, dur, { Size = UDim2.new(0, 0, 0, 3) }, Enum.EasingStyle.Linear)
	task.delay(dur, function()
		Tw(toast, 0.3, { Position = UDim2.new(1, 40, 0, 0), GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.wait(0.35)
		wrapper:Destroy()
	end)
end

------------------------------------------------------------------------
-- 4. VENTANA
------------------------------------------------------------------------
function Library:CreateWindow(cfg)
	cfg = cfg or {}
	local win = { Tabs = {}, Visible = false }
	local W, H = 580, 390

	local wrap, body, pop, spin = Shell(Gui, W, H, 10)
	wrap.Visible = false
	win.Petals = PetalField(body, 14)
	win.BorderSpin = spin
	local watermark = Bloom(body, 200, 90, 0.93)
	watermark.Position = UDim2.new(1, -50, 1, -40)

	-- Barra superior
	local top = New("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 2, Parent = body })
	local topLogo = New("Frame", { Size = UDim2.fromOffset(30, 46), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1, Parent = top })
	Bloom(topLogo, 26, 20)
	local ttl = Label(top, cfg.Title or "Sakura", 17, WHITE, T.Title, { Size = UDim2.fromOffset(120, 46), Position = UDim2.fromOffset(52, -6) })
	New("UIGradient", { Color = ColorSequence.new(T.Accent, T.Accent2), Parent = ttl })
	Label(top, cfg.Subtitle or "", 11, T.Sub, T.Font, { Size = UDim2.fromOffset(200, 16), Position = UDim2.fromOffset(52, 26) })

	local close = New("TextButton", {
		Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 23),
		BackgroundColor3 = T.Card, BackgroundTransparency = 0.2, AutoButtonColor = false, Text = "✕",
		Font = T.Bold, TextSize = 13, TextColor3 = T.Sub, BorderSizePixel = 0, Parent = top,
	}, { Corner(14) })
	close.MouseEnter:Connect(function() Tw(close, 0.15, { BackgroundColor3 = T.Bad, TextColor3 = WHITE }) end)
	close.MouseLeave:Connect(function() Tw(close, 0.15, { BackgroundColor3 = T.Card, TextColor3 = T.Sub }) end)

	New("Frame", {
		Size = UDim2.new(1, -28, 0, 1), Position = UDim2.new(0, 14, 0, 46), BackgroundColor3 = T.Accent,
		BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 2, Parent = body,
	})
	MakeDraggable(top, wrap, 0)

	-- Barra lateral
	local sidebar = New("Frame", {
		Size = UDim2.new(0, 150, 1, -47), Position = UDim2.fromOffset(0, 47), BackgroundTransparency = 1, ZIndex = 2, Parent = body,
	}, {
		New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6) }),
		New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	Label(body, cfg.Footer or "v1.0  ·  🌸", 11, T.Sub, T.Font, {
		Size = UDim2.fromOffset(140, 20), Position = UDim2.new(0, 12, 1, -26), ZIndex = 2,
	})

	local content = New("Frame", {
		Size = UDim2.new(1, -150, 1, -47), Position = UDim2.fromOffset(150, 47), BackgroundTransparency = 1, ZIndex = 2, Parent = body,
	}, { New("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14) }) })

	local function selectTab(tab)
		for _, t in ipairs(win.Tabs) do
			local on = t == tab
			t.Page.Visible = on
			Tw(t.Button, 0.25, { BackgroundTransparency = on and 0.68 or 1 })
			Tw(t.Pill, 0.25, { BackgroundTransparency = on and 0 or 1 })
			Tw(t.Name, 0.25, { TextColor3 = on and T.Text or T.Sub })
			if on then
				t.Page.Position = UDim2.fromOffset(0, 12)
				Tw(t.Page, 0.35, { Position = UDim2.fromOffset(0, 0) })
			end
		end
	end

	-- Abrir / cerrar
	function win:Open()
		if win.Visible then return end
		win.Visible, wrap.Visible = true, true
		ShellIn(body, pop)
	end
	function win:Close()
		if not win.Visible then return end
		win.Visible = false
		ShellOut(body, pop)
		task.delay(0.27, function() if not win.Visible then wrap.Visible = false end end)
	end
	function win:Toggle() if win.Visible then win:Close() else win:Open() end end
	close.Activated:Connect(function() win:Close() end)

	if cfg.ToggleKey then
		UserInputService.InputBegan:Connect(function(i, processed)
			if not processed and i.KeyCode == cfg.ToggleKey then win:Toggle() end
		end)
	end

	-- Botón flotante
	local fab = New("TextButton", {
		Name = "SakuraButton", Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0, 24, 0.5, -27),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, AutoButtonColor = false, Text = "", Font = T.Font,
		BorderSizePixel = 0, ZIndex = 20, Parent = Gui,
	}, { Corner(27), Grad(T.Accent, T.Rose, 45) })
	Bloom(fab, 32, 12)
	local fabStroke = Stroke(T.Accent2, 2, 0.1)
	fabStroke.Parent = fab
	TweenService:Create(fabStroke, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.8 }):Play()
	local fabScale = New("UIScale", { Parent = fab })
	fab.MouseEnter:Connect(function() Tw(fabScale, 0.15, { Scale = 1.1 }) end)
	fab.MouseLeave:Connect(function() Tw(fabScale, 0.15, { Scale = 1 }) end)
	MakeDraggable(fab, fab, 6, function() win:Toggle() end)

	---------------------------------------------------------------
	-- Pestañas
	---------------------------------------------------------------
	function win:AddTab(name, icon)
		local tab = {}
		local order = #win.Tabs + 1

		local btn = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = WHITE, BackgroundTransparency = 1, AutoButtonColor = false,
			Text = "", BorderSizePixel = 0, LayoutOrder = order, Parent = sidebar,
		}, { Corner(10), Grad(T.Accent, Color3.fromRGB(140, 56, 104), 0) })
		local pill = New("Frame", {
			Size = UDim2.fromOffset(3, 18), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
			BackgroundColor3 = T.Accent2, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = btn,
		}, { Corner(2) })
		Label(btn, icon or "✿", 16, WHITE, T.Font, { Size = UDim2.fromOffset(24, 38), Position = UDim2.fromOffset(14, 0), TextXAlignment = Enum.TextXAlignment.Center })
		local nameLbl = Label(btn, name, 13, T.Sub, T.Bold, { Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(44, 0) })

		btn.MouseEnter:Connect(function()
			if win.Active ~= tab then Tw(btn, 0.15, { BackgroundTransparency = 0.88 }) end
		end)
		btn.MouseLeave:Connect(function()
			if win.Active ~= tab then Tw(btn, 0.15, { BackgroundTransparency = 1 }) end
		end)

		local page = New("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = content,
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingRight = UDim.new(0, 6) }),
		})

		tab.Button, tab.Pill, tab.Name, tab.Page = btn, pill, nameLbl, page
		win.Tabs[order] = tab
		btn.Activated:Connect(function() win.Active = tab selectTab(tab) end)
		if order == 1 then win.Active = tab selectTab(tab) end

		-- Tarjeta base
		local function Card(h, clip)
			local st = Stroke(T.Accent, 1, 0.85)
			local c = New("Frame", {
				Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Card, BackgroundTransparency = 0.1,
				BorderSizePixel = 0, ClipsDescendants = clip or false, Parent = page,
			}, { Corner(10), st })
			c.MouseEnter:Connect(function() Tw(c, 0.15, { BackgroundColor3 = T.CardHover }) Tw(st, 0.15, { Transparency = 0.55 }) end)
			c.MouseLeave:Connect(function() Tw(c, 0.15, { BackgroundColor3 = T.Card }) Tw(st, 0.15, { Transparency = 0.85 }) end)
			return c
		end

		function tab:AddSection(text)
			return Label(page, string.upper(text), 11, T.Accent, T.Bold, { Size = UDim2.new(1, 0, 0, 20), TextYAlignment = Enum.TextYAlignment.Bottom })
		end

		function tab:AddLabel(text)
			local l = Label(page, text, 12, T.Sub, T.Font, {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			})
			return { Set = function(_, t) l.Text = t end }
		end

		function tab:AddButton(o)
			local b = MakeButton(page, o.Name or "Botón", true, UDim2.new(1, 0, 0, 38))
			b.Activated:Connect(function() if o.Callback then task.spawn(o.Callback) end end)
		end

		function tab:AddToggle(o)
			local state = o.Default or false
			local card = Card(42)
			Label(card, o.Name or "Toggle", 13, T.Text, T.Font, { Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(14, 0) })
			local sw = New("Frame", {
				Size = UDim2.fromOffset(42, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
				BackgroundColor3 = state and T.Accent or T.Off, BorderSizePixel = 0, Parent = card,
			}, { Corner(11) })
			local knob = New("Frame", {
				Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0, 0.5),
				Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
				BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = sw,
			}, { Corner(8) })
			local hit = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = card })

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
			local card = Card(58)
			Label(card, o.Name or "Slider", 13, T.Text, T.Font, { Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(14, 8) })
			local valLbl = Label(card, "", 12, T.Accent2, T.Bold, {
				Size = UDim2.new(0.4, -14, 0, 20), Position = UDim2.new(0.6, 0, 0, 8), TextXAlignment = Enum.TextXAlignment.Right,
			})
			local track = New("Frame", {
				Size = UDim2.new(1, -28, 0, 6), Position = UDim2.new(0, 14, 0, 41),
				BackgroundColor3 = Color3.fromRGB(72, 41, 66), BorderSizePixel = 0, Parent = card,
			}, { Corner(3) })
			local fill = New("Frame", {
				Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
			}, { Corner(3), Grad(T.Accent, T.Accent2, 0) })
			local knob = New("Frame", {
				Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
				BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Parent = track,
			}, { Corner(7), Stroke(T.Accent, 2, 0) })
			local hit = New("TextButton", {
				Size = UDim2.new(1, 0, 0, 28), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
				BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = track,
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
				local a = math.clamp((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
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
			local card = Card(42, true)
			Label(card, o.Name or "Dropdown", 13, T.Text, T.Font, { Size = UDim2.new(0.5, 0, 0, 42), Position = UDim2.fromOffset(14, 0) })
			local valLbl = Label(card, "", 12, T.Accent2, T.Bold, {
				Size = UDim2.new(0.5, -14, 0, 42), Position = UDim2.new(0.5, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right,
			})
			local head = New("TextButton", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Text = "", Parent = card })
			local list = New("Frame", {
				Size = UDim2.new(1, -16, 0, #options * 30), Position = UDim2.fromOffset(8, 46), BackgroundTransparency = 1, Parent = card,
			}, { New("UIListLayout", { Padding = UDim.new(0, 2) }) })

			local buttons = {}
			local function refresh()
				valLbl.Text = tostring(current) .. (open and "  ▴" or "  ▾")
				for name, b in pairs(buttons) do b.TextColor3 = (name == current) and T.Accent2 or T.Sub end
			end
			local function setOpen(v)
				open = v
				refresh()
				Tw(card, 0.3, { Size = UDim2.new(1, 0, 0, v and (52 + #options * 30) or 42) })
			end
			for _, name in ipairs(options) do
				local b = New("TextButton", {
					Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.CardHover, BackgroundTransparency = 1,
					AutoButtonColor = false, Text = tostring(name), Font = T.Font, TextSize = 13, TextColor3 = T.Sub, Parent = list,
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

		return tab
	end

	return win
end

------------------------------------------------------------------------
-- DEMO  ·  edita desde aquí tus propias pestañas y ajustes
------------------------------------------------------------------------
Splash()

CodeGate({
	Title = "Código de acceso",
	Subtitle = "Ingresa tu código para continuar",
	SecondaryText = "Omitir",
	OnSubmit = function(code)
		-- Aquí validas el código con tu propio sistema (RemoteFunction, DataStore, etc.)
		if string.upper(code) == "SAKURA" then
			return true, "Código canjeado"
		end
		return false, "Código inválido"
	end,
})

local Window = Library:CreateWindow({
	Title = "Sakura",
	Subtitle = "Menú del juego",
	Footer = "v1.0  ·  🌸",
	ToggleKey = Enum.KeyCode.RightShift,
})

local Home = Window:AddTab("Inicio", "🏠")
Home:AddSection("Bienvenida")
Home:AddLabel("Bienvenido al menú. Arrastra la barra superior para moverlo y pulsa RightShift o el botón 🌸 para abrirlo y cerrarlo.")
Home:AddButton({ Name = "Probar notificación", Callback = function()
	Library:Notify({ Title = "¡Hola!", Text = "Así se ven las notificaciones Sakura.", Type = "ok" })
end })
Home:AddToggle({ Name = "Música de fondo", Default = true, Callback = function(v)
	Library:Notify({ Title = "Música", Text = v and "Activada" or "Desactivada" })
end })

local Settings = Window:AddTab("Ajustes", "⚙️")
Settings:AddSection("Sonido")
Settings:AddSlider({ Name = "Volumen", Min = 0, Max = 100, Default = 70, Suffix = "%", Callback = function(v)
	-- game:GetService("SoundService").Volume = v / 100
end })
Settings:AddSection("Cámara")
Settings:AddSlider({ Name = "Campo de visión", Min = 60, Max = 110, Default = 70, Callback = function(v)
	workspace.CurrentCamera.FieldOfView = v
end })
Settings:AddDropdown({ Name = "Calidad gráfica", Options = { "Baja", "Media", "Alta", "Ultra" }, Default = "Alta", Callback = function(v)
	Library:Notify({ Title = "Calidad", Text = "Seleccionaste: " .. v })
end })

local Look = Window:AddTab("Apariencia", "🎀")
Look:AddSection("Pétalos")
Look:AddSlider({ Name = "Cantidad de pétalos", Min = 0, Max = 14, Default = 14, Callback = function(v)
	Window.Petals:SetDensity(v)
end })
Look:AddToggle({ Name = "Borde animado", Default = true, Callback = function(v)
	if v then Window.BorderSpin:Play() else Window.BorderSpin:Pause() end
end })

local Info = Window:AddTab("Info", "✨")
Info:AddSection("Acerca de")
Info:AddLabel("Sakura UI Kit. Ventanas, pestañas, toggles, sliders, dropdowns, notificaciones y pétalos animados, todo en un solo script.")

Window:Open()
Library:Notify({ Title = "Sakura", Text = "Menú cargado. Pulsa RightShift para abrir o cerrar.", Type = "ok" })
