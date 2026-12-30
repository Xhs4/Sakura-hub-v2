--[[ San Diego Roleplay — Silent Aim + Aimbot v3 (optimizado)
     Silent aim y aimbot independientes. Escaneo a tasa fija, no por frame. ]]

if getgenv().SD3 then pcall(function() getgenv().SD3.destroy() end) end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local WS         = game:GetService("Workspace")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera
local Mouse  = LP:GetMouse()
local nc     = newcclosure or function(f) return f end

WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if WS.CurrentCamera then Camera = WS.CurrentCamera end
end)

local cfg = {
    enabled = false, aimbot = false, silent = true,
    teamCheck = false, wallCheck = false, remoteHook = false, trigger = false,
    fov = 130, maxDist = 350, smooth = 0.35, prediction = 0.08,
    offX = 0, offY = 0, part = "Head", scanRate = 30, maxTargets = 10,
    keybind = Enum.KeyCode.LeftAlt,
}

local target, internalRay, firing = nil, false, false
local conns, statusLbl, hookLbl, targetLbl, camWraps = {}, nil, nil, nil, {}
local lastHookLbl = 0

local function addConn(c) table.insert(conns, c) return c end
local function center()
    return Camera.ViewportSize * 0.5 + Vector2.new(cfg.offX, cfg.offY)
end

-- ============================ GUI ============================
local pg
local okg, hui = pcall(gethui)
if okg and hui then pg = hui else
    local okc, cg = pcall(function() return game:GetService("CoreGui") end)
    pg = (okc and cg) or LP:WaitForChild("PlayerGui")
end

local BG, BG2, ACC = Color3.fromRGB(14,14,18), Color3.fromRGB(24,24,30), Color3.fromRGB(76,141,255)
local TXT, MUT, GRN = Color3.fromRGB(232,232,236), Color3.fromRGB(140,140,150), Color3.fromRGB(110,215,140)

local function new(c, p, par)
    local o = Instance.new(c)
    for k, v in pairs(p) do if k ~= "Parent" then o[k] = v end end
    if par then o.Parent = par end
    return o
end

local gui = new("ScreenGui", {Name="SD3", IgnoreGuiInset=true, DisplayOrder=999, ResetOnSpawn=false}, pg)
local main = new("Frame", {Size=UDim2.new(0,258,0,0), Position=UDim2.new(0,40,0,120),
    BackgroundColor3=BG, BorderSizePixel=0, AutomaticSize=Enum.AutomaticSize.Y}, gui)
new("UICorner", {CornerRadius=UDim.new(0,8)}, main)
new("UIStroke", {Color=Color3.fromRGB(40,40,52), Thickness=1}, main)

local bar = new("Frame", {Size=UDim2.new(1,0,0,30), BackgroundColor3=BG2, BorderSizePixel=0}, main)
new("UICorner", {CornerRadius=UDim.new(0,8)}, bar)
new("TextLabel", {Size=UDim2.new(1,-120,1,0), Position=UDim2.new(0,12,0,0), BackgroundTransparency=1,
    Text="SAN DIEGO  |  v3", Font=Enum.Font.GothamBold, TextSize=12, TextColor3=TXT,
    TextXAlignment=Enum.TextXAlignment.Left}, bar)
statusLbl = new("TextLabel", {Size=UDim2.new(0,66,1,0), Position=UDim2.new(1,-98,0,0), BackgroundTransparency=1,
    Text="OFF", Font=Enum.Font.GothamBold, TextSize=10, TextColor3=Color3.fromRGB(230,90,90),
    TextXAlignment=Enum.TextXAlignment.Right}, bar)
local minBtn = new("TextButton", {Size=UDim2.new(0,26,1,0), Position=UDim2.new(1,-30,0,0), BackgroundTransparency=1,
    Text="—", Font=Enum.Font.GothamBold, TextSize=14, TextColor3=MUT, AutoButtonColor=false}, bar)

local body = new("Frame", {Size=UDim2.new(1,0,0,0), BackgroundTransparency=1, AutomaticSize=Enum.AutomaticSize.Y}, main)
new("UIPadding", {PaddingTop=UDim.new(0,8), PaddingBottom=UDim.new(0,10), PaddingLeft=UDim.new(0,12), PaddingRight=UDim.new(0,12)}, body)
new("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, body)

local function setMaster(on)
    cfg.enabled = on
    statusLbl.Text = on and "ACTIVO" or "OFF"
    statusLbl.TextColor3 = on and GRN or Color3.fromRGB(230,90,90)
end

local toggles = {}
local function toggle(text, key, def, cb)
    local row = new("Frame", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1}, body)
    new("TextLabel", {Size=UDim2.new(1,-44,1,0), BackgroundTransparency=1, Text=text, Font=Enum.Font.Gotham,
        TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left}, row)
    local pill = new("TextButton", {Size=UDim2.new(0,34,0,17), Position=UDim2.new(1,-34,0.5,-8),
        BackgroundColor3=Color3.fromRGB(45,45,55), Text="", AutoButtonColor=false, BorderSizePixel=0}, row)
    new("UICorner", {CornerRadius=UDim.new(0,9)}, pill)
    local knob = new("Frame", {Size=UDim2.new(0,13,0,13), Position=UDim2.new(0,2,0.5,-6),
        BackgroundColor3=TXT, BorderSizePixel=0}, pill)
    new("UICorner", {CornerRadius=UDim.new(0,7)}, knob)
    cfg[key] = (def == true)
    local function render()
        local on = cfg[key]
        pill.BackgroundColor3 = on and ACC or Color3.fromRGB(45,45,55)
        knob.Position = on and UDim2.new(1,-15,0.5,-6) or UDim2.new(0,2,0.5,-6)
    end
    pill.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]; render()
        if cb then cb(cfg[key]) end
    end)
    render()
    toggles[key] = render
end

local sliders = {}
local function slider(text, key, min, max, step, fmt)
    local row = new("Frame", {Size=UDim2.new(1,0,0,30), BackgroundTransparency=1}, body)
    new("TextLabel", {Size=UDim2.new(1,-60,0,14), BackgroundTransparency=1, Text=text, Font=Enum.Font.Gotham,
        TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left}, row)
    local val = new("TextLabel", {Size=UDim2.new(0,60,0,14), Position=UDim2.new(1,-60,0,0), BackgroundTransparency=1,
        Text=fmt(cfg[key]), Font=Enum.Font.Gotham, TextSize=12, TextColor3=ACC, TextXAlignment=Enum.TextXAlignment.Right}, row)
    local track = new("Frame", {Size=UDim2.new(1,0,0,4), Position=UDim2.new(0,0,0,18),
        BackgroundColor3=Color3.fromRGB(40,40,50), BorderSizePixel=0}, row)
    new("UICorner", {CornerRadius=UDim.new(0,2)}, track)
    local fill = new("Frame", {Size=UDim2.new(0,0,1,0), BackgroundColor3=ACC, BorderSizePixel=0}, track)
    new("UICorner", {CornerRadius=UDim.new(0,2)}, fill)
    local function render()
        fill.Size = UDim2.new((cfg[key] - min) / (max - min), 0, 1, 0)
        val.Text = fmt(cfg[key])
    end
    local drag = false
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true end
    end)
    addConn(UIS.InputChanged:Connect(function(i)
        if not drag then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local r = math.clamp((i.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        cfg[key] = math.floor((min + (max - min) * r) / step + 0.5) * step
        render()
    end))
    addConn(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end))
    render()
    sliders[key] = { set = function(v) cfg[key] = v; render() end }
end

local mRow = new("Frame", {Size=UDim2.new(1,0,0,26), BackgroundTransparency=1}, body)
local mBtn = new("TextButton", {Size=UDim2.new(1,0,1,0), BackgroundColor3=ACC, Text="ACTIVAR / DESACTIVAR",
    Font=Enum.Font.GothamBold, TextSize=12, TextColor3=Color3.fromRGB(10,10,12), AutoButtonColor=false, BorderSizePixel=0}, mRow)
new("UICorner", {CornerRadius=UDim.new(0,5)}, mBtn)
mBtn.MouseButton1Click:Connect(function() setMaster(not cfg.enabled) end)

toggle("Silent Aim", "silent", true)
toggle("Aimbot (cámara)", "aimbot", false)
toggle("Trigger bot", "trigger", false)
toggle("Hook remotes", "remoteHook", false)
toggle("Chequeo equipo", "teamCheck", false)
toggle("Chequeo paredes", "wallCheck", false)

local partRow = new("Frame", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1}, body)
new("TextLabel", {Size=UDim2.new(1,-140,1,0), BackgroundTransparency=1, Text="Hueso", Font=Enum.Font.Gotham,
    TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left}, partRow)
local pbtns = {}
for i, n in ipairs({"Head", "Torso", "Cercano"}) do
    local b = new("TextButton", {Size=UDim2.new(0,42,1,0), Position=UDim2.new(1,-132+(i-1)*44,0,0),
        BackgroundColor3=Color3.fromRGB(30,30,38), Text=n, Font=Enum.Font.Gotham, TextSize=10,
        TextColor3=MUT, AutoButtonColor=false, BorderSizePixel=0}, partRow)
    new("UICorner", {CornerRadius=UDim.new(0,4)}, b)
    pbtns[n] = b
    b.MouseButton1Click:Connect(function()
        cfg.part = n
        for k, bb in pairs(pbtns) do
            bb.BackgroundColor3 = (k == n) and ACC or Color3.fromRGB(30,30,38)
            bb.TextColor3 = (k == n) and Color3.fromRGB(10,10,12) or MUT
        end
    end)
end
pbtns["Head"].BackgroundColor3 = ACC
pbtns["Head"].TextColor3 = Color3.fromRGB(10,10,12)

slider("FOV", "fov", 20, 600, 10, tostring)
slider("Suavidad", "smooth", 0.05, 1, 0.05, function(v) return string.format("%.2f", v) end)
slider("Distancia", "maxDist", 50, 1200, 10, tostring)
slider("Predicción", "prediction", 0, 0.4, 0.01, function(v) return string.format("%.2f", v) end)
slider("Tasa de escaneo", "scanRate", 10, 60, 5, tostring)
slider("Offset X", "offX", -200, 200, 5, tostring)
slider("Offset Y", "offY", -200, 200, 5, tostring)

local keyRow = new("Frame", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1}, body)
new("TextLabel", {Size=UDim2.new(1,-60,1,0), BackgroundTransparency=1, Text="Tecla", Font=Enum.Font.Gotham,
    TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left}, keyRow)
local keyBtn = new("TextButton", {Size=UDim2.new(0,56,0,20), Position=UDim2.new(1,-56,0.5,-10),
    BackgroundColor3=Color3.fromRGB(30,30,38), Text=cfg.keybind.Name, Font=Enum.Font.GothamBold,
    TextSize=10, TextColor3=ACC, AutoButtonColor=false, BorderSizePixel=0}, keyRow)
new("UICorner", {CornerRadius=UDim.new(0,4)}, keyBtn)
local waitKey = false
keyBtn.MouseButton1Click:Connect(function() waitKey = true; keyBtn.Text = "..." end)
addConn(UIS.InputBegan:Connect(function(i, gp)
    if not waitKey or gp then return end
    if i.KeyCode ~= Enum.KeyCode.Unknown then
        cfg.keybind = i.KeyCode; keyBtn.Text = i.KeyCode.Name; waitKey = false
    end
end))

hookLbl = new("TextLabel", {Size=UDim2.new(1,0,0,16), BackgroundTransparency=1,
    Text="hooks: -", Font=Enum.Font.Code, TextSize=10, TextColor3=MUT,
    TextXAlignment=Enum.TextXAlignment.Left}, body)
targetLbl = new("TextLabel", {Size=UDim2.new(1,0,0,16), BackgroundTransparency=1,
    Text="objetivo: -", Font=Enum.Font.Code, TextSize=10, TextColor3=MUT,
    TextXAlignment=Enum.TextXAlignment.Left}, body)

local liteBtn = new("TextButton", {Size=UDim2.new(1,0,0,22), BackgroundColor3=Color3.fromRGB(30,30,38),
    Text="Modo ligero", Font=Enum.Font.Gotham, TextSize=11, TextColor3=Color3.fromRGB(255,190,90),
    AutoButtonColor=false, BorderSizePixel=0}, body)
new("UICorner", {CornerRadius=UDim.new(0,4)}, liteBtn)
liteBtn.MouseButton1Click:Connect(function()
    cfg.aimbot = false; cfg.wallCheck = false; cfg.remoteHook = false; cfg.trigger = false
    cfg.maxTargets = 6
    sliders.fov.set(100); sliders.maxDist.set(220); sliders.scanRate.set(20); sliders.prediction.set(0.04)
    for k in pairs(toggles) do toggles[k]() end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    minBtn.Text = minimized and "+" or "—"
    main.AutomaticSize = minimized and Enum.AutomaticSize.None or Enum.AutomaticSize.Y
    main.Size = minimized and UDim2.new(0,258,0,30) or UDim2.new(0,258,0,0)
end)

local drag, dStart, sPos = false, nil, nil
bar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag, dStart, sPos = true, i.Position, main.Position
    end
end)
addConn(UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dStart
        main.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
    end
end))
addConn(UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
end))

-- ============================ OBJETIVOS ============================
local function aimPart(char)
    if cfg.part == "Head" then return char:FindFirstChild("Head") end
    if cfg.part == "Torso" then
        return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function valid(plr)
    if plr == LP then return false end
    if cfg.teamCheck and plr.Team and plr.Team == LP.Team then return false end
    local ch = plr.Character
    if not ch or not ch.Parent then return false end
    local h = ch:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
end

local function aimPosOf(t)
    if not t or not t.part or not t.part.Parent then return nil end
    local v = t.part.AssemblyLinearVelocity
    if not v then return t.part.Position end
    return t.part.Position + v * cfg.prediction
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function scan()
    local camPos = Camera.CFrame.Position
    local look = Camera.CFrame.LookVector
    local c = center()

    -- 1) recolectar cercanos (barato, sin proyección)
    local near = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if valid(plr) then
            local part = aimPart(plr.Character)
            if part then
                local d = (part.Position - camPos).Magnitude
                if d <= cfg.maxDist then
                    table.insert(near, {player = plr, part = part, world = d})
                end
            end
        end
    end
    if #near == 0 then return nil end
    table.sort(near, function(a, b) return a.world < b.world end)
    if #near > cfg.maxTargets then
        for i = #near, cfg.maxTargets + 1, -1 do table.remove(near, i) end
    end

    -- 2) proyectar solo esos y quedarse con el mejor
    local best, bestD
    for _, t in ipairs(near) do
        local pos = t.part.Position
        local rel = pos - camPos
        if rel.Magnitude > 0.1 and rel.Unit:Dot(look) > 0 then
            local sp, on = Camera:WorldToViewportPoint(pos)
            if on then
                local d = (Vector2.new(sp.X, sp.Y) - c).Magnitude
                if d <= cfg.fov and (not bestD or d < bestD) then best, bestD = t, d end
            end
        end
    end
    if not best then return nil end

    -- 3) paredes solo para el mejor
    if cfg.wallCheck then
        local filter = {best.player.Character}
        if LP.Character then table.insert(filter, LP.Character) end
        rayParams.FilterDescendantsInstances = filter
        internalRay = true
        local hit = WS:Raycast(camPos, best.part.Position - camPos, rayParams)
        internalRay = false
        if hit then return nil end
    end

    best.dist = bestD
    return best
end

-- ============================ HOOKS ============================
local hooked = {mouse=false, cam=false, ray=false, remote=false}
local mt
if getrawmetatable then
    local ok, r = pcall(getrawmetatable, game)
    if ok then mt = r end
end

local function refreshHookLbl()
    hookLbl.Text = string.format("hooks  mouse:%s cam:%s ray:%s remote:%s",
        hooked.mouse and "S" or "-", hooked.cam and "S" or "-",
        hooked.ray and "S" or "-", hooked.remote and "S" or "-")
end

local oldIndex, oldNamecall

if mt then
    local okIdx = pcall(function() return mt.__index end)
    if okIdx then
        oldIndex = mt.__index
        pcall(setreadonly, mt, false)
        mt.__index = nc(function(self, key)
            if cfg.enabled and cfg.silent and target then
                if self == Mouse then
                    local ap = aimPosOf(target)
                    if ap then
                        if key == "Hit" then return ap end
                        if key == "Target" then return target.part end
                        if key == "UnitRay" then
                            local o = Camera.CFrame.Position
                            return Ray.new(o, (ap - o).Unit * 3000)
                        end
                        if key == "X" or key == "Y" then
                            local sp, on = Camera:WorldToViewportPoint(ap)
                            if on then return (key == "X") and sp.X or sp.Y end
                        end
                    end
                elseif self == Camera then
                    if key == "ScreenPointToRay" or key == "ViewportPointToRay" then
                        local cache = camWraps[Camera]
                        if not cache then cache = {}; camWraps[Camera] = cache end
                        local w = cache[key]
                        if not w then
                            local orig = oldIndex(Camera, key)
                            w = nc(function(cs, ...)
                                if cfg.enabled and cfg.silent and target then
                                    local ap = aimPosOf(target)
                                    if ap then
                                        local sp, on = cs:WorldToViewportPoint(ap)
                                        if on then return orig(cs, sp.X, sp.Y) end
                                    end
                                end
                                return orig(cs, ...)
                            end)
                            cache[key] = w
                        end
                        return w
                    end
                end
            end
            return oldIndex(self, key)
        end)
        pcall(setreadonly, mt, true)
        hooked.mouse, hooked.cam = true, true
    end

    local okNc = pcall(function() return mt.__namecall end)
    if okNc then
        oldNamecall = mt.__namecall
        pcall(setreadonly, mt, false)
        mt.__namecall = nc(function(self, ...)
            local m = getnamecallmethod()

            if m == "Raycast" or m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist" then
                if self == WS and cfg.enabled and cfg.silent and target and not internalRay then
                    local ap = aimPosOf(target)
                    if ap then
                        local a, d = ...
                        if typeof(a) == "Vector3" and typeof(d) == "Vector3" then
                            local nd = ap - a
                            if nd.Magnitude > 0.1 then
                                if not hooked.ray then hooked.ray = true end
                                local args = table.pack(...)
                                args[2] = nd
                                return oldNamecall(self, table.unpack(args, 1, args.n))
                            end
                        end
                    end
                end
            elseif m == "FireServer" then
                if cfg.remoteHook and firing and cfg.enabled and cfg.silent and target then
                    local nm = string.lower(self.Name)
                    local match = false
                    for _, f in ipairs({"fire","shoot","bullet","gun","hit","damage","ray","weapon","shot","aim"}) do
                        if string.find(nm, f, 1, true) then match = true break end
                    end
                    if match then
                        local ap = aimPosOf(target)
                        if ap then
                            local cp = Camera.CFrame.Position
                            local look = Camera.CFrame.LookVector
                            local args = table.pack(...)
                            local changed = false
                            for i = 1, args.n do
                                local v = args[i]
                                if typeof(v) == "Vector3" then
                                    local d = v - cp
                                    if d.Magnitude > 0.5 and d.Unit:Dot(look) > 0.6 then
                                        args[i] = ap - cp; changed = true
                                    end
                                elseif typeof(v) == "CFrame" and v.LookVector:Dot(look) > 0.6 then
                                    args[i] = CFrame.lookAt(v.Position, ap); changed = true
                                end
                            end
                            if changed then
                                if not hooked.remote then hooked.remote = true end
                                return oldNamecall(self, table.unpack(args, 1, args.n))
                            end
                        end
                    end
                end
            end
            return oldNamecall(self, ...)
        end)
        pcall(setreadonly, mt, true)
    end
end
refreshHookLbl()

-- ============================ FOV ============================
local circle
if Drawing then
    circle = Drawing.new("Circle")
    circle.Thickness, circle.Numbers, circle.Filled, circle.Color = 1.2, 32, false, ACC
end

-- ============================ ESCANEO (tasa fija) ============================
task.spawn(function()
    while true do
        if not cfg.enabled or (not cfg.aimbot and not cfg.silent and not cfg.trigger) then
            target = nil
            if circle then circle.Visible = false end
            targetLbl.Text = "objetivo: -"
            task.wait(0.1)
        else
            target = scan()
            targetLbl.Text = "objetivo: " .. (target and (target.player.Name .. " [" .. math.floor(target.dist) .. "px]") or "-")
            if circle then
                circle.Position = center()
                circle.Radius = cfg.fov
                circle.Visible = true
            end
            if target and cfg.trigger and target.dist < 10 and mouse1click then
                pcall(mouse1click)
            end
            task.wait(1 / math.clamp(cfg.scanRate, 5, 60))
        end
    end
end)

-- ============================ CÁMARA (solo si aimbot) ============================
addConn(RunService.RenderStepped:Connect(function()
    if cfg.enabled and cfg.aimbot and target then
        local ap = aimPosOf(target)
        if ap then
            local goal = CFrame.lookAt(Camera.CFrame.Position, ap)
            Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(cfg.smooth, 0.02, 1))
        end
    end
end))

-- ============================ ESTADO DE DISPARO ============================
addConn(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.UserInputType == Enum.UserInputType.MouseButton1 then firing = true end
    if i.KeyCode == cfg.keybind then setMaster(not cfg.enabled) end
end))
addConn(UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then firing = false end
end))

-- ============================ DESTROY ============================
local function destroy()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if mt then
        pcall(setreadonly, mt, false)
        if oldIndex then mt.__index = oldIndex end
        if oldNamecall then mt.__namecall = oldNamecall end
        pcall(setreadonly, mt, true)
    end
    if circle then pcall(function() circle:Remove() end) end
    gui:Destroy()
    getgenv().SD3 = nil
end
getgenv().SD3 = {destroy = destroy}
print("[SD3] cargado.")