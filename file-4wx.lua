--[[ MenteSilentAim v3 — módulo de silent aim para Mente Lost Front
     Ejecutar DESPUÉS de main64.lua. No modifica el payload ofuscado.

     API: _G.MenteSilentAim.SetEnabled(bool) / Toggle() / SetFov(deg) / Profile() / Destroy()
     Tecla V · botón flotante en móvil · long-press en el botón = diagnóstico
]]

if _G.MenteSilentAim then pcall(function() _G.MenteSilentAim.Destroy() end) end

--============================================================ §1 · entorno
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

local isMobile = UIS.TouchEnabled and not UIS.MouseEnabled
local PATH = "MenteSilentAim_v3.json"

--============================================================ §2 · config
local Cfg = {
    Enabled      = true,
    FovDegrees   = 8.0,        -- cono angular, no píxeles
    Anchor       = isMobile and "auto" or "cursor", -- auto | center | touch | cursor
    Part         = "Head",
    WallCheck    = true,
    TeamCheck    = true,
    ForceFieldChk= true,
    Prediction   = 1.0,        -- 0..2 multiplicador de adelanto
    ProjectileSpd= 900,        -- studs/s; 0 = hitscan
    PingComp     = true,
    StickTime    = 0.22,       -- histéresis, segundos
    SwitchMargin = 1.8,        -- grados de ventaja para cambiar de objetivo
    HitChance    = 1.0,        -- 0..1
    JitterDeg    = 0.0,
    Smooth       = 0.0,        -- 0 = silencioso puro
    ShowDiag     = false,
    Profiles     = {},         -- [toolName] = {FovDegrees, Prediction, Enabled}
    Ignore       = {},
}

local function serialize()
    local out = {}
    for k, v in pairs(Cfg) do
        if k ~= "Ignore" and k ~= "Profiles" then out[k] = v end
    end
    out.Profiles = Cfg.Profiles
    return out
end

local savePending
local function save()
    if not HAS_FS or savePending then return end
    savePending = true
    task.delay(1, function()
        savePending = false
        pcall(writefile, PATH, HttpService:JSONEncode(serialize()))
    end)
end

if HAS_FS and isfile(PATH) then
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(PATH)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then Cfg[k] = v end
        end
    end
end

--============================================================ §3 · utilidades
local function cam()      return Workspace.CurrentCamera end
local function viewport() return cam().ViewportSize end

local function focal()
    local vp = viewport()
    return (vp.Y * 0.5) / math.tan(math.rad(cam().FieldOfView * 0.5))
end

local function pxToDeg(px) return math.deg(math.atan(px / focal())) end

local function ping()
    local ok, v = pcall(function()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and v or 0
end

local function isAlive(plr)
    local char = plr.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

--============================================================ §4 · ancla de entrada
local lastTouch, touchActive, aimPointer = Vector2.zero, false, nil
local diagOpen = false

local function anchorPoint()
    local vp = viewport()
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    if Cfg.Anchor == "center" then return center end
    if Cfg.Anchor == "touch"  then return lastTouch end
    if Cfg.Anchor == "auto"   then return touchActive and lastTouch or center end
    return UIS:GetMouseLocation() - Vector2.new(0, GuiService:GetGuiInset().Y)
end

UIS.TouchStarted:Connect(function(i)
    if aimPointer then return end          -- primer dedo gana: el otro es el disparo
    aimPointer, touchActive, lastTouch = i, true, i.Position
end)
UIS.TouchMoved:Connect(function(i)
    if i == aimPointer then lastTouch = i.Position end
end)
UIS.TouchEnded:Connect(function(i)
    if i == aimPointer then aimPointer, touchActive = nil, false end
end)

--============================================================ §5 · perfilador de remotes
local NEG = { "chat","teleport","buy","shop","purchase","inventory","equip","mount",
              "trade","sync","request","update","data","analytics","ping","camera","music" }
local POS = { "fire","shoot","bullet","ray","hit","shot","weapon","gun","proj",
              "trigger","mouse","attack","damage","blast","beam","swing","arrow" }

local Remotes = {}      -- [remote] = {score, armed, pattern, calls}

local function matches(name, list)
    local n = name:lower()
    for _, t in ipairs(list) do if n:find(t, 1, true) then return true end end
    return false
end

local function scoreRemote(r)
    local s, name = 0, r.Name
    if matches(name, POS) then s += 45 end
    if matches(name, NEG) then s -= 25 end
    local anc = r.Parent
    if anc and anc:IsA("Tool") then s += 30 end
    if anc and (anc.Name:lower():find("remote") or anc.Name:lower():find("net")) then s += 12 end
    if r:IsA("RemoteFunction") then s -= 5 end
    return s
end

local function classify(args)
    for i, a in ipairs(args) do
        local t = typeof(a)
        if t == "CFrame" then return "cframe", i end
        if t == "Vector3" then
            local prev = args[i - 1]
            if typeof(prev) == "Vector3" and prev.Magnitude > 50 then
                return "origin_dir", i
            end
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

local function profileRemotes()
    local t0 = clock()
    for _, d in ipairs(Workspace:GetDescendants()) do
        if clock() - t0 > 0.35 then break end
        if d:IsA("RemoteEvent") then
            Remotes[d] = { score = scoreRemote(d), armed = false, pattern = nil, calls = 0 }
        end
    end
    for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
        if d:IsA("RemoteEvent") and not Remotes[d] then
            Remotes[d] = { score = scoreRemote(d), armed = false, pattern = nil, calls = 0 }
        end
    end
end

profileRemotes()

--============================================================ §6 · selección de objetivo
local locked, lockedAt, lastSwitch = nil, 0, 0
local stats = { rewrites = 0, evaluated = 0, remote = "-", pattern = "-" }

local function aimPartOf(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp or hum.Health <= 0 then return nil end
    return char:FindFirstChild(Cfg.Part) or hrp
end

local function canSee(origin, pos)
    if not Cfg.WallCheck then return true end
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ign = { LP.Character, cam() }
    if locked and locked.Parent then ign[#ign + 1] = locked.Parent end
    p.FilterDescendantsInstances = ign
    p.IgnoreWater = true
    return Workspace:Raycast(origin, pos - origin, p) == nil
end

local function predict(part, dist)
    if Cfg.ProjectileSpd <= 0 then return part.Position end
    local t = (dist / Cfg.ProjectileSpd) * Cfg.Prediction
    if Cfg.PingComp then t += (ping() / 1000) * 0.5 end
    local v = part.AssemblyLinearVelocity
    if v.Magnitude > 250 then v = v.Unit * 250 end
    return part.Position + v * t
end

local function candidateScore(plr, part, anchor)
    local sp, on = cam():WorldToViewportPoint(part.Position)
    if not on or sp.Z <= 0 then return nil end
    local px = (Vector2.new(sp.X, sp.Y) - anchor).Magnitude
    local deg = pxToDeg(px)
    if deg > Cfg.FovDegrees then return nil end
    return deg, px
end

local function acquire()
    stats.evaluated = 0
    local anchor = anchorPoint()
    local origin = cam().CFrame.Position
    local now = clock()
    local best, bestDeg = nil, math.huge

    if locked and (not locked.Parent or not canSee(origin, locked.Position)) then locked = nil end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not Cfg.Ignore[plr] and isAlive(plr) then
            local teamOk = not Cfg.TeamCheck or plr.Team == nil or plr.Team ~= LP.Team
            local ffOk = not Cfg.ForceFieldChk or not plr.Character:FindFirstChildOfClass("ForceField")
            if teamOk and ffOk then
                local part = aimPartOf(plr.Character)
                if part then
                    local deg = candidateScore(plr, part, anchor)
                    if deg then
                        stats.evaluated += 1
                        if canSee(origin, part.Position) then
                            if part == locked then
                                deg = deg - Cfg.SwitchMargin
                                if now - lockedAt < Cfg.StickTime then deg = deg - 2 end
                            end
                            if deg < bestDeg then best, bestDeg = part, deg end
                        end
                    end
                end
            end
        end
    end

    if best and best ~= locked then locked, lockedAt = best, now end
    return locked, bestDeg
end

--============================================================ §7 · reescritura de argumentos
local function jitter(origin, aim)
    if Cfg.JitterDeg <= 0 then return aim end
    local r = math.rad(math.random() * Cfg.JitterDeg)
    local dist = (aim - origin).Magnitude
    local up = cam().CFrame.UpVector
    local right = cam().CFrame.RightVector
    return aim + (right * math.cos(r) + up * math.sin(r)) * (math.tan(r) * dist)
end

local function rewrite(args, pattern, idx, origin, aim)
    if pattern == "cframe" then
        local cf = args[idx]
        args[idx] = CFrame.lookAt(cf.Position, aim)
    elseif pattern == "origin_dir" then
        args[idx - 1] = origin
        args[idx] = (aim - origin).Unit
    elseif pattern == "dir" then
        args[idx] = (aim - origin).Unit
    elseif pattern == "pos" then
        args[idx] = aim
    elseif pattern == "tbl_dir" then
        local t = args[idx]
        local dir = (aim - origin).Unit
        if t.direction then t.direction = dir end
        if t.dir then t.dir = dir end
    elseif pattern == "tbl_pos" then
        local t = args[idx]
        if t.origin then t.origin = origin end
        if t.position then t.position = aim end
        if t.pos then t.pos = aim end
    end
end

--============================================================ §8 · hook
local mt, oldNamecall, hookOk, reentrant = nil, nil, false, false

local function install()
    if not HAS_MT then return false end
    local ok, raw = pcall(getrawmetatable, game)
    if not ok or type(raw) ~= "table" then return false end
    mt = raw
    oldNamecall = mt.__namecall
    pcall(setreadonly, mt, false)

    mt.__namecall = newcclosure(function(self, ...)
        if reentrant or not Cfg.Enabled or not checkcaller() then
            return oldNamecall(self, ...)
        end

        local method = getnamecallmethod()
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return oldNamecall(self, ...)
        end

        local rec = Remotes[self]
        if not rec or rec.score < 20 then return oldNamecall(self, ...) end

        local args = { ... }
        rec.calls += 1

        if not rec.pattern then
            local p, i = classify(args)
            if not p then return oldNamecall(self, ...) end
            rec.pattern, rec.armed = p, true
        end
        if not rec.armed then return oldNamecall(self, ...) end

        stats.remote, stats.pattern = self.Name, rec.pattern

        local ok2 = pcall(function()
            reentrant = true
            if math.random() > Cfg.HitChance then return end

            local part, deg = acquire()
            if not part then return end

            local origin = cam().CFrame.Position
            local aim = jitter(origin, predict(part, (part.Position - origin).Magnitude))

            if Cfg.Smooth > 0 then
                local a = math.clamp(Cfg.Smooth, 0, 0.95)
                local cur = cam().CFrame.LookVector
                aim = origin + (cur:Lerp((aim - origin).Unit, 1 - a)).Unit * (aim - origin).Magnitude
            end

            local _, idx = classify(args)
            if idx then
                rewrite(args, rec.pattern, idx, origin, aim)
                stats.rewrites += 1
            end
        end)
        reentrant = false
        if not ok2 then return oldNamecall(self, ...) end

        return oldNamecall(self, unpack(args))
    end)
    pcall(setreadonly, mt, true)
    hookOk = true
    return true
end

--============================================================ §9 · HUD
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "MenteSilentHUD", false, 999
gui.IgnoreGuiInset = false
gui.Parent = LP:WaitForChild("PlayerGui")

local reticle, reticleFrame
if HAS_DRAWING then
    reticle = Drawing.new("Circle")
    reticle.Thickness, reticle.Filled = 1, false
    reticle.Color, reticle.Transparency = Color3.fromRGB(255, 255, 255), 0.4
else
    reticleFrame = Instance.new("Frame")
    reticleFrame.BackgroundTransparency = 1
    reticleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    reticleFrame.Parent = gui
    local uc = Instance.new("UICorner")
    uc.CornerRadius = UDim.new(1, 0)
    uc.Parent = reticleFrame
    local us = Instance.new("UIStroke")
    us.Thickness, us.Transparency = 1, 0.6
    us.Color = Color3.fromRGB(255, 255, 255)
    us.Parent = reticleFrame
end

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

local diag = Instance.new("Frame")
diag.Size = UDim2.fromOffset(196, 96)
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
diagText.Text = ""
diagText.Parent = diag

local function paint()
    btn.Text = Cfg.Enabled and "SA" or "OFF"
    btn.BackgroundColor3 = Cfg.Enabled and Color3.fromRGB(24, 24, 28) or Color3.fromRGB(64, 64, 70)
end
paint()

RunService.RenderStepped:Connect(function()
    local a = anchorPoint()
    local r = focal() * math.tan(math.rad(Cfg.FovDegrees))
    if reticle then
        reticle.Position, reticle.Radius, reticle.Visible = a, r, Cfg.Enabled
    elseif reticleFrame then
        reticleFrame.Position = UDim2.fromOffset(a.X, a.Y)
        reticleFrame.Size = UDim2.fromOffset(r * 2, r * 2)
        reticleFrame.Visible = Cfg.Enabled
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(0.2)
        if not Cfg.ShowDiag then diagText.Text = "" else
            local part = locked
            diagText.Text = table.concat({
                ("remote  %s"):format(stats.remote),
                ("patron  %s"):format(stats.pattern),
                ("ping    %.0f ms"):format(ping()),
                ("cono    %.1f deg"):format(Cfg.FovDegrees),
                ("en cono %d"):format(stats.evaluated),
                ("objetivo %s"):format(part and part.Parent.Name or "-"),
                ("rewrites %d"):format(stats.rewrites),
                ("hook    %s"):format(hookOk and "ok" or "no"),
            }, "\n")
        end
    end
end)

-- botón: arrastre + tap + long-press
local dragging, dragFrom, startPos, moved, pressAt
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

-- perfiles por arma
local function watchTool(char)
    char.ChildAdded:Connect(function(c)
        if not c:IsA("Tool") then return end
        local p = Cfg.Profiles[c.Name]
        if p then
            if p.FovDegrees then Cfg.FovDegrees = p.FovDegrees end
            if p.Prediction then Cfg.Prediction = p.Prediction end
            if p.Enabled ~= nil then Cfg.Enabled = p.Enabled; paint() end
        end
    end)
end
if LP.Character then watchTool(LP.Character) end
LP.CharacterAdded:Connect(watchTool)

--============================================================ §10 · arranque y API
if not install() then
    warn("[MenteSA] sin getrawmetatable: modo pasivo, no reescribe remotes")
end

_G.MenteSilentAim = {
    Config = Cfg,
    Toggle = function() Cfg.Enabled = not Cfg.Enabled; paint(); save() end,
    SetEnabled = function(v) Cfg.Enabled = v and true or false; paint(); save() end,
    SetFov = function(d) Cfg.FovDegrees = math.clamp(d, 0.2, 60); save() end,
    AddIgnore = function(p) Cfg.Ignore[p] = true end,
    Profile = function() profileRemotes() end,
    Stats = stats,
    Destroy = function()
        if mt and oldNamecall then
            pcall(setreadonly, mt, false)
            mt.__namecall = oldNamecall
            pcall(setreadonly, mt, true)
        end
        if reticle then reticle:Remove() end
        gui:Destroy()
        _G.MenteSilentAim = nil
    end,
}