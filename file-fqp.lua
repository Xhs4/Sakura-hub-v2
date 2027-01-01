--[[ MenteSilentAim v4 — silent aim móvil. Ejecutar DESPUÉS de main64.lua.

     Cambios frente a v3: un solo espacio de coordenadas (píxeles de pantalla),
     ancla centrada por defecto, FOV vertical efectivo (Diagonal/MaxAxis),
     dedo de apuntado real, remotes aprendidos en caliente, SelfTest().

     API: _G.MenteSA.SetEnabled / Toggle / SetFov / SelfTest / Profile / Destroy
     V = toggle · long-press en el botón = diagnóstico · doble long-press = SelfTest
]]

if _G.MenteSA then pcall(function() _G.MenteSA.Destroy() end) end

--=========================================================== §1 entorno
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")
local UIS        = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local HttpService= game:GetService("HttpService")

local LP = Players.LocalPlayer
local unpack = table.unpack or unpack
local clock  = os.clock

local HAS_DRAWING = (type(Drawing) == "table" and Drawing.new ~= nil)
local HAS_MT      = (type(getrawmetatable) == "function")
local HAS_FS      = (type(writefile) == "function" and type(isfile) == "function")
local HAS_CALLER  = pcall(function() return checkcaller() end)
local isMobile    = UIS.TouchEnabled and not UIS.MouseEnabled
local PATH        = "MenteSA_v4.json"

local INSET = Vector2.new(0, GuiService:GetGuiInset().Y)

--=========================================================== §2 config
local Cfg = {
    Enabled       = true,
    Anchor        = "center",   -- center | touch | cursor
    FovDegrees    = 10.0,       -- semiángulo vertical del cono
    Part          = "Head",
    WallCheck     = true,
    TeamCheck     = true,
    ForceFieldChk = true,
    Prediction    = 1.0,
    ProjectileSpd = 0,          -- 0 = hitscan
    PingComp      = true,
    StickTime     = 0.22,
    SwitchMargin  = 1.8,
    HitChance     = 1.0,
    JitterDeg     = 0.0,
    TouchInsetFix = true,       -- corrige el inset del toque si tu executor lo incluye
    ShowDiag      = false,
    AllRemotes    = false,
    Profiles      = {},
    Ignore        = {},
}

local function save()
    if not HAS_FS then return end
    local out = {}
    for k, v in pairs(Cfg) do
        if k ~= "Ignore" then out[k] = v end
    end
    pcall(writefile, PATH, HttpService:JSONEncode(out))
end

if HAS_FS and isfile(PATH) then
    local ok, d = pcall(function() return HttpService:JSONDecode(readfile(PATH)) end)
    if ok and type(d) == "table" then
        for k, v in pairs(d) do
            if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then Cfg[k] = v end
        end
    end
end

--=========================================================== §3 cámara y FOV
local function cam() return Workspace.CurrentCamera end

local function vp()
    local c = cam()
    return c and c.ViewportSize or Vector2.new(1, 1)
end

-- FOV vertical efectivo: FieldOfView cambia de eje según FieldOfViewMode.
local function fovY()
    local c = cam()
    if not c then return 70 end
    local size = vp()
    if size.X < 1 or size.Y < 1 then return c.FieldOfView end
    local mode = c.FieldOfViewMode
    if mode == Enum.FieldOfViewMode.Vertical then return c.FieldOfView end
    if mode == Enum.FieldOfViewMode.Diagonal then
        local diag = math.sqrt(size.X * size.X + size.Y * size.Y)
        return math.deg(2 * math.atan(math.tan(math.rad(c.FieldOfView) * 0.5) * size.Y / diag))
    end
    -- MaxAxis: el FOV aplica al eje mayor
    if size.X >= size.Y then
        return math.deg(2 * math.atan(math.tan(math.rad(c.FieldOfView) * 0.5) * size.Y / size.X))
    end
    return c.FieldOfView
end

local function focal()
    local size = vp()
    return (size.Y * 0.5) / math.tan(math.rad(fovY()) * 0.5)
end

local function pxToDeg(px) return math.deg(math.atan(px / focal())) end
local function degToPx(deg) return math.tan(math.rad(deg)) * focal() end

local function ping()
    local ok, v = pcall(function()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and v or 0
end

--=========================================================== §4 ancla (píxeles de pantalla)
local lastTouch, touchActive, aimPointer = Vector2.zero, false, nil
local toScreen = function(p) return Cfg.TouchInsetFix and (p - INSET) or p end

local function centerPx()
    local size = vp()
    return Vector2.new(size.X * 0.5, size.Y * 0.5)
end

local function anchor()
    if Cfg.Anchor == "center" then return centerPx() end
    if Cfg.Anchor == "touch" then
        return touchActive and lastTouch or centerPx()
    end
    return UIS:GetMouseLocation() - INSET
end

-- rectángulo del botón, para no robarle el toque
local btnRect = Rect.new(0, 0, 0, 0)

local function overButton(p)
    return p.X >= btnRect.Min.X and p.X <= btnRect.Max.X
       and p.Y >= btnRect.Min.Y and p.Y <= btnRect.Max.Y
end

UIS.TouchStarted:Connect(function(i)
    local p = toScreen(i.Position)
    if overButton(p) then return end
    if aimPointer then return end
    aimPointer, touchActive, lastTouch = i, true, p
end)
UIS.TouchMoved:Connect(function(i)
    if i == aimPointer then lastTouch = toScreen(i.Position) end
end)
UIS.TouchEnded:Connect(function(i)
    if i == aimPointer then aimPointer, touchActive = nil, false end
end)

--=========================================================== §5 remotes
local POS = { "fire","shoot","bullet","ray","hit","shot","weapon","gun","proj",
              "trigger","mouse","attack","damage","blast","beam","swing","arrow" }
local NEG = { "chat","teleport","buy","shop","purchase","inventory","equip","mount",
              "trade","sync","request","update","data","analytics","ping","music" }

local Remotes = {}

local function has(name, list)
    local n = name:lower()
    for _, t in ipairs(list) do if n:find(t, 1, true) then return true end end
    return false
end

local function score(r)
    local s = 0
    if has(r.Name, POS) then s += 45 end
    if has(r.Name, NEG) then s -= 25 end
    if r:FindFirstAncestorOfClass("Tool") then s += 35 end
    local p = r.Parent
    if p and (p.Name:lower():find("remote") or p.Name:lower():find("net")) then s += 12 end
    if r:IsA("RemoteFunction") then s -= 5 end
    return s
end

local function register(r)
    if Remotes[r] or not r:IsA("RemoteEvent") then return Remotes[r] end
    Remotes[r] = { score = score(r), armed = false, pattern = nil, idx = nil, calls = 0 }
    return Remotes[r]
end

local function scan()
    task.spawn(function()
        local t0 = clock()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if clock() - t0 > 0.4 then break end
            register(d)
        end
        for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
            if clock() - t0 > 0.8 then break end
            register(d)
        end
    end)
end
scan()

-- reconoce la forma de los argumentos una sola vez por remote
local function classify(args)
    for i, a in ipairs(args) do
        local t = typeof(a)
        if t == "CFrame" then return "cframe", i end
        if t == "Vector3" then
            local prev = args[i - 1]
            if typeof(prev) == "Vector3" and prev.Magnitude > 50 then return "origin_dir", i end
            if a.Magnitude < 5 then return "dir", i end
            if a.Magnitude > 50 then return "pos", i end
        end
        if t == "table" then
            if a.direction or a.dir then return "tbl_dir", i end
            if a.origin or a.position or a.pos then return "tbl_pos", i end
        end
    end
    return nil
end

--=========================================================== §6 objetivo
local locked, lockedAt = nil, 0
local stats = { rewrites = 0, cone = 0, remote = "-", pattern = "-", armed = 0 }

local function alive(p)
    local c = p.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end

local function aimPart(c)
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return c:FindFirstChild(Cfg.Part) or c:FindFirstChild("HumanoidRootPart")
end

local function canSee(origin, pos, ignore)
    if not Cfg.WallCheck then return true end
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    p.IgnoreWater = true
    p.FilterDescendantsInstances = { LP.Character, cam(), ignore }
    return Workspace:Raycast(origin, pos - origin, p) == nil
end

local function lead(part, dist)
    local t = 0
    if Cfg.ProjectileSpd > 0 then
        t = (dist / Cfg.ProjectileSpd) * Cfg.Prediction
    end
    if Cfg.PingComp then t += (ping() / 1000) * 0.5 end
    if t <= 0 then return part.Position end
    local v = part.AssemblyLinearVelocity
    if v.Magnitude > 250 then v = v.Unit * 250 end
    return part.Position + v * t
end

local function acquire()
    stats.cone = 0
    local a = anchor()
    local origin = cam().CFrame.Position
    local now = clock()
    local best, bestDeg = nil, math.huge

    if locked and (not locked.Parent or not canSee(origin, locked.Position, nil)) then
        locked = nil
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not Cfg.Ignore[plr] and alive(plr) then
            local teamOk = not Cfg.TeamCheck or plr.Team == nil or plr.Team ~= LP.Team
            local ffOk = not Cfg.ForceFieldChk
                      or not plr.Character:FindFirstChildOfClass("ForceField")
            if teamOk and ffOk then
                local part = aimPart(plr.Character)
                if part then
                    local sp, on = cam():WorldToViewportPoint(part.Position)
                    if on and sp.Z > 0 then
                        local deg = pxToDeg((Vector2.new(sp.X, sp.Y) - a).Magnitude)
                        if deg <= Cfg.FovDegrees then
                            stats.cone += 1
                            if canSee(origin, part.Position, part.Parent) then
                                if part == locked then
                                    deg -= Cfg.SwitchMargin
                                    if now - lockedAt < Cfg.StickTime then deg -= 2 end
                                end
                                if deg < bestDeg then best, bestDeg = part, deg end
                            end
                        end
                    end
                end
            end
        end
    end

    locked = best
    if best then lockedAt = now end
    return best, bestDeg
end

--=========================================================== §7 reescritura
local function jitter(origin, aim)
    if Cfg.JitterDeg <= 0 then return aim end
    local r = math.rad(math.random() * Cfg.JitterDeg)
    local d = (aim - origin).Magnitude
    local cf = cam().CFrame
    return aim + (cf.RightVector * math.cos(r) + cf.UpVector * math.sin(r)) * (math.tan(r) * d)
end

local function apply(args, pattern, idx, origin, aim)
    if pattern == "cframe" then
        args[idx] = CFrame.lookAt(args[idx].Position, aim)
    elseif pattern == "origin_dir" then
        args[idx - 1] = origin
        args[idx] = (aim - origin).Unit
    elseif pattern == "dir" then
        args[idx] = (aim - origin).Unit
    elseif pattern == "pos" then
        args[idx] = aim
    elseif pattern == "tbl_dir" then
        local t = args[idx]
        local d = (aim - origin).Unit
        if t.direction then t.direction = d end
        if t.dir then t.dir = d end
    elseif pattern == "tbl_pos" then
        local t = args[idx]
        if t.origin then t.origin = origin end
        if t.position then t.position = aim end
        if t.pos then t.pos = aim end
    end
end

--=========================================================== §8 hook
local mt, oldNamecall, hookOk, busy = nil, nil, false, false

local function install()
    if not HAS_MT then return false end
    local ok, raw = pcall(getrawmetatable, game)
    if not ok or type(raw) ~= "table" then return false end
    mt, oldNamecall = raw, raw.__namecall
    pcall(setreadonly, mt, false)

    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return oldNamecall(self, ...)
        end
        if busy or not Cfg.Enabled or not typeof(self) == "Instance" then
            return oldNamecall(self, ...)
        end
        if HAS_CALLER and not checkcaller() then
            return oldNamecall(self, ...)
        end

        local rec = Remotes[self] or register(self)
        if not rec then return oldNamecall(self, ...) end

        local args = { ... }
        rec.calls += 1

        if not rec.pattern then
            local p, i = classify(args)
            if not p then return oldNamecall(self, ...) end
            rec.pattern, rec.idx = p, i
        end
        if not rec.armed then
            -- arma solo si el remote es plausible o el arma está equipada
            if rec.score >= 20 or Cfg.AllRemotes
                or self:FindFirstAncestorOfClass("Tool") then
                rec.armed = true
                stats.armed += 1
            else
                return oldNamecall(self, ...)
            end
        end

        stats.remote, stats.pattern = self.Name, rec.pattern
        if math.random() > Cfg.HitChance then return oldNamecall(self, ...) end

        busy = true
        local ok2 = pcall(function()
            local part = acquire()
            if not part then return end
            local origin = cam().CFrame.Position
            local aim = jitter(origin, lead(part, (part.Position - origin).Magnitude))
            apply(args, rec.pattern, rec.idx, origin, aim)
            stats.rewrites += 1
        end)
        busy = false
        if not ok2 then return oldNamecall(self, ...) end

        return oldNamecall(self, unpack(args))
    end)

    pcall(setreadonly, mt, true)
    hookOk = true
    return true
end

--=========================================================== §9 HUD
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "MenteSA", false, 1000
gui.IgnoreGuiInset = false
gui.Parent = LP:WaitForChild("PlayerGui")

local reticle, reticleGui
if HAS_DRAWING then
    reticle = Drawing.new("Circle")
    reticle.Thickness, reticle.Filled = 1, false
    reticle.Color, reticle.Transparency = Color3.fromRGB(255, 255, 255), 0.35
else
    reticleGui = Instance.new("Frame")
    reticleGui.AnchorPoint = Vector2.new(0.5, 0.5)
    reticleGui.BackgroundTransparency = 1
    reticleGui.Parent = gui
    Instance.new("UICorner", reticleGui).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke", reticleGui)
    st.Thickness, st.Transparency, st.Color = 1, 0.5, Color3.fromRGB(255, 255, 255)
end

local centerDot = Instance.new("Frame")
centerDot.Size = UDim2.fromOffset(4, 4)
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
centerDot.BorderSizePixel = 0
centerDot.Parent = gui
Instance.new("UICorner", centerDot).CornerRadius = UDim.new(1, 0)

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(48, 48)
btn.Position = UDim2.fromOffset(12, 96)
btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
btn.BackgroundTransparency = 0.2
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font, btn.TextSize = Enum.Font.GothamMedium, 13
btn.AutoButtonColor, btn.Text = false, "SA"
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
btn:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
    local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
    btnRect = Rect.new(ap.X, ap.Y, ap.X + as.X, ap.Y + as.Y)
end)

local diag = Instance.new("Frame")
diag.Size = UDim2.fromOffset(200, 104)
diag.Position = UDim2.fromOffset(12, 150)
diag.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
diag.BackgroundTransparency = 0.15
diag.Visible = Cfg.ShowDiag
diag.Parent = gui
Instance.new("UICorner", diag).CornerRadius = UDim.new(0, 8)

local diagText = Instance.new("TextLabel")
diagText.Size = UDim2.fromScale(1, 1)
diagText.BackgroundTransparency = 1
diagText.Font, diagText.TextSize = Enum.Font.Code, 11
diagText.TextXAlignment, diagText.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
diagText.TextColor3 = Color3.fromRGB(220, 220, 225)
diagText.Parent = diag

local function paint()
    btn.Text = Cfg.Enabled and "SA" or "OFF"
    btn.BackgroundColor3 = Cfg.Enabled and Color3.fromRGB(24, 24, 28) or Color3.fromRGB(64, 64, 70)
end
paint()

-- la retícula se dibuja en píxeles de pantalla, igual que el cálculo
RunService.RenderStepped:Connect(function()
    local a = anchor()
    local r = degToPx(Cfg.FovDegrees)
    local size = vp()
    if reticle then
        reticle.Position = a
        reticle.Radius = r
        reticle.Visible = Cfg.Enabled
    elseif reticleGui then
        reticleGui.Position = UDim2.fromOffset(a.X, a.Y + INSET.Y)
        reticleGui.Size = UDim2.fromOffset(r * 2, r * 2)
        reticleGui.Visible = Cfg.Enabled
    end
    centerDot.Position = UDim2.fromOffset(size.X * 0.5, size.Y * 0.5 + INSET.Y)
end)

task.spawn(function()
    while gui.Parent do
        task.wait(0.2)
        if Cfg.ShowDiag then
            diagText.Text = table.concat({
                ("remote   %s"):format(stats.remote),
                ("patron   %s"):format(stats.pattern),
                ("armados  %d"):format(stats.armed),
                ("ping     %.0f ms"):format(ping()),
                ("cono     %.1f deg"):format(Cfg.FovDegrees),
                ("en cono  %d"):format(stats.cone),
                ("objetivo %s"):format(locked and locked.Parent.Name or "-"),
                ("rewrites %d"):format(stats.rewrites),
                ("hook     %s"):format(hookOk and "ok" or "no"),
            }, "\n")
        else
            diagText.Text = ""
        end
    end
end)

local function selfTest()
    local a = anchor()
    local r = degToPx(Cfg.FovDegrees)
    if reticle then
        reticle.Color = Color3.fromRGB(90, 255, 140)
        reticle.Transparency = 0.1
        task.delay(3, function()
            reticle.Color = Color3.fromRGB(255, 255, 255)
            reticle.Transparency = 0.35
        end)
    end
    print(("[MenteSA] SelfTest ancla=(%.0f,%.0f) centro=(%.0f,%.0f) radio=%.0f px fovY=%.1f")
        :format(a.X, a.Y, vp().X * 0.5, vp().Y * 0.5, r, fovY()))
end

-- botón: arrastre, tap, long-press
local dragging, dragFrom, startPos, moved, pressAt = false, nil, nil, 0, 0
btn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging, dragFrom, startPos, moved, pressAt = true, i.Position, btn.Position, 0, clock()
    end
end)
UIS.InputChanged:Connect(function(i)
    if not dragging then return end
    if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragFrom
        moved = math.max(moved, d.Magnitude)
        btn.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType ~= Enum.UserInputType.Touch
        and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    if dragging and moved < 8 then
        if clock() - pressAt > 0.55 then
            Cfg.ShowDiag = not Cfg.ShowDiag
            diag.Visible = Cfg.ShowDiag
            if clock() - pressAt > 1.4 then selfTest() end
        else
            Cfg.Enabled = not Cfg.Enabled
            paint()
        end
        save()
    end
    dragging = false
end)

UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.V then
        Cfg.Enabled = not Cfg.Enabled
        paint()
        save()
    end
end)

--=========================================================== §10 arranque
if not install() then
    warn("[MenteSA] sin getrawmetatable: no se pueden reescribir remotes")
end

_G.MenteSA = {
    Config = Cfg,
    Stats = stats,
    Toggle = function() Cfg.Enabled = not Cfg.Enabled; paint(); save() end,
    SetEnabled = function(v) Cfg.Enabled = v and true or false; paint(); save() end,
    SetFov = function(d) Cfg.FovDegrees = math.clamp(d, 0.2, 60); save() end,
    AddIgnore = function(p) Cfg.Ignore[p] = true end,
    Profile = scan,
    SelfTest = selfTest,
    Destroy = function()
        if mt and oldNamecall then
            pcall(setreadonly, mt, false)
            mt.__namecall = oldNamecall
            pcall(setreadonly, mt, true)
        end
        if reticle then reticle:Remove() end
        gui:Destroy()
        _G.MenteSA = nil
    end,
}