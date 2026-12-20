
-- Rs Hub | The Lost Front V7
-- Triggerbot completely removed

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local ENV = getgenv()

if ENV.RsLostFront and ENV.RsLostFront.Unload then
    pcall(ENV.RsLostFront.Unload)
end

local Hub = {
    Active = true,

    -- Combat
    Aimbot = false,
    Smoothness = 5,
    AimFOV = 180,
    ShowFOV = false,
    AimPart = "Head",
    VisibilityCheck = true,
    LockedTarget = nil,
    SmoothRotation = nil,

    -- Visuals
    EnemyESP = false,
    FriendlyESP = false,
    DroneESP = false,
    Tracers = false,
    Fullbright = false,
    RemoveGrass = false,
    RemoveFog = false,
    Optimization = false,

    -- Movement
    Speed = false,
    SpeedValue = 25,
    JumpHeight = false,
    JumpValue = 12,

    Connections = {},
    Highlights = {},
    Drones = {},
    Lines = {},
    Saved = {}
}

ENV.RsLostFront = Hub

-- RAYFIELD GUI

local Rayfield = loadstring(
    game:HttpGet("https://sirius.menu/rayfield")
)()

local Window = Rayfield:CreateWindow({
    Name = "Rs Hub | The Lost Front",
    LoadingTitle = "Rs Hub",
    LoadingSubtitle = "The Lost Front",
    Theme = "Default",
    ToggleUIKeybind = "K",

    ConfigurationSaving = {
        Enabled = false
    },

    KeySystem = false
})

local Combat = Window:CreateTab("Combat", 4483362458)
local Visuals = Window:CreateTab("Visuals", 4483362458)
local Movement = Window:CreateTab("Movement", 4483362458)
local Settings = Window:CreateTab("Settings", 4483362458)

local function bind(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Hub.Connections, connection)
    return connection
end

local function notify(message)
    if not Hub.Active then return end

    Rayfield:Notify({
        Title = "Rs Hub | The Lost Front",
        Content = message,
        Duration = 3,
        Image = 4483362458
    })
end

local function getHumanoid()
    return LP.Character and
        LP.Character:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    return LP.Character and
        LP.Character:FindFirstChild("HumanoidRootPart")
end

-- PROPERTY MANAGEMENT

local function change(group, object, property, value)
    if not object then return end

    pcall(function()
        Hub.Saved[group] = Hub.Saved[group] or {}

        local bucket = Hub.Saved[group]

        bucket[object] = bucket[object] or {}

        local properties = bucket[object]

        if properties[property] == nil then
            properties[property] = object[property]
        end

        if object[property] ~= value then
            object[property] = value
        end
    end)
end

local function restore(group)
    local bucket = Hub.Saved[group]

    if not bucket then return end

    for object, properties in pairs(bucket) do
        for property, value in pairs(properties) do
            pcall(function()
                object[property] = value
            end)
        end
    end

    Hub.Saved[group] = nil
end

-- GUI HELPERS

local function toggle(tab, name, key, callback)
    return tab:CreateToggle({
        Name = name,
        CurrentValue = false,
        Flag = "RsLFV7_" .. key,

        Callback = function(value)
            Hub[key] = value

            if callback then
                callback(value)
            end
        end
    })
end

local function slider(
    tab, name, key, min, max, step, suffix, callback
)
    return tab:CreateSlider({
        Name = name,
        Range = {min, max},
        Increment = step,
        CurrentValue = Hub[key],
        Suffix = suffix,
        Flag = "RsLFV7_" .. key,

        Callback = function(value)
            Hub[key] = value

            if callback then
                callback(value)
            end
        end
    })
end

-- TEAM DETECTION

local function isFriendly(player)
    if player == LP then return true end

    local own = LP.Character
    local other = player.Character

    if not own or not other then return nil end

    if not own.Parent or not other.Parent then
        return nil
    end

    local name = other.Parent.Name:lower()

    if name:find("spectator")
        or name:find("dead")
        or name:find("observer") then

        return nil
    end

    if LP.Team and player.Team then
        return LP.Team == player.Team
    end

    if own.Parent == Workspace
        or other.Parent == Workspace then

        return nil
    end

    return own.Parent == other.Parent
end

local function isAlive(player)
    local character = player.Character

    local humanoid = character and
        character:FindFirstChildOfClass("Humanoid")

    return humanoid ~= nil and humanoid.Health > 0
end

local function isEnemy(player)
    return player ~= nil
        and player ~= LP
        and isFriendly(player) == false
        and isAlive(player)
end

local function isAiming()
    return UIS:IsMouseButtonPressed(
        Enum.UserInputType.MouseButton2
    )
end

-- SCREEN OVERLAY

local Overlay = Instance.new("ScreenGui")

Overlay.Name = "RsHubOverlay"
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder = 100
Overlay.Parent = LP:WaitForChild("PlayerGui")

local White = Color3.new(1, 1, 1)
local Red = Color3.fromRGB(255, 45, 45)
local Green = Color3.fromRGB(0, 255, 100)
local Purple = Color3.fromRGB(190, 70, 255)

-- FOV CIRCLE

local FOVCircle = Instance.new("Frame")

FOVCircle.Name = "FOVCircle"
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.fromScale(0.5, 0.5)
FOVCircle.BackgroundTransparency = 1
FOVCircle.BorderSizePixel = 0
FOVCircle.Visible = false
FOVCircle.Parent = Overlay

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = FOVCircle

local Stroke = Instance.new("UIStroke")
Stroke.Color = White
Stroke.Thickness = 1.5
Stroke.Transparency = 0.15
Stroke.Parent = FOVCircle

local function updateFOV()
    FOVCircle.Visible = Hub.ShowFOV

    FOVCircle.Size = UDim2.fromOffset(
        Hub.AimFOV * 2,
        Hub.AimFOV * 2
    )

    Stroke.Color = Hub.LockedTarget and Red or White
end

local function clearTarget()
    Hub.LockedTarget = nil
    Hub.SmoothRotation = nil
    Stroke.Color = White
end

updateFOV()

-- VISIBILITY CHECK

local rayParams = RaycastParams.new()

rayParams.FilterType =
    Enum.RaycastFilterType.Exclude

rayParams.IgnoreWater = true

local function isVisible(character, part, camera)
    if not Hub.VisibilityCheck then
        return true
    end

    local excluded = {camera}

    if LP.Character then
        table.insert(excluded, LP.Character)
    end

    rayParams.FilterDescendantsInstances = excluded

    local origin = camera.CFrame.Position

    local result = Workspace:Raycast(
        origin,
        part.Position - origin,
        rayParams
    )

    return not result
        or result.Instance:IsDescendantOf(character)
end

-- =========================
-- AIMBOT
-- =========================

local function getAimPart(player)
    local character = player.Character

    if not character then return nil end

    return character:FindFirstChild(Hub.AimPart)
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("HumanoidRootPart")
end

local function validateTarget(player, camera, retaining)
    if not player or player.Parent ~= Players then
        return nil
    end

    if not isEnemy(player) then return nil end

    local part = getAimPart(player)

    if not part or not part:IsA("BasePart") then
        return nil
    end

    local point, onScreen =
        camera:WorldToViewportPoint(part.Position)

    if not onScreen or point.Z <= 0 then
        return nil
    end

    local distance = (
        Vector2.new(point.X, point.Y)
        - camera.ViewportSize / 2
    ).Magnitude

    local limit = Hub.AimFOV

    if retaining then
        limit *= 1.15
    end

    if distance > limit then return nil end

    if not isVisible(
        player.Character,
        part,
        camera
    ) then
        return nil
    end

    return part, distance
end

local function acquireTarget(camera)
    local bestDistance = math.huge
    local bestPlayer
    local bestPart

    for _, player in ipairs(Players:GetPlayers()) do
        local part, distance = validateTarget(
            player, camera, false
        )

        if part and distance < bestDistance then
            bestDistance = distance
            bestPlayer = player
            bestPart = part
        end
    end

    return bestPlayer, bestPart
end

local function updateAim(camera, dt)
    if not Hub.Aimbot or not isAiming() then
        clearTarget()
        return
    end

    local targetPart

    if Hub.LockedTarget then
        targetPart = validateTarget(
            Hub.LockedTarget,
            camera,
            true
        )
    end

    if not targetPart then
        local player, part = acquireTarget(camera)

        if player ~= Hub.LockedTarget then
            Hub.SmoothRotation = nil
        end

        Hub.LockedTarget = player
        targetPart = part
    end

    if not targetPart then
        clearTarget()
        return
    end

    Stroke.Color = Red

    local position = camera.CFrame.Position

    local desired = CFrame.lookAt(
        position,
        targetPart.Position
    ).Rotation

    Hub.SmoothRotation =
        Hub.SmoothRotation or camera.CFrame.Rotation

    if Hub.Smoothness <= 1 then
        Hub.SmoothRotation = desired
    else
        local alpha = 1 - math.exp(
            -math.clamp(dt, 0, 0.1)
            * (60 / Hub.Smoothness)
        )

        Hub.SmoothRotation =
            Hub.SmoothRotation:Lerp(
                desired,
                alpha
            )
    end

    camera.CFrame =
        CFrame.new(position) * Hub.SmoothRotation
end

-- AIMBOT UPDATE

local renderName = "RsLostFrontV7Combat"

RunService:BindToRenderStep(
    renderName,
    Enum.RenderPriority.Last.Value + 1,

    function(dt)
        if not Hub.Active or not Hub.Aimbot then
            return
        end

        local humanoid = getHumanoid()
        local camera = Workspace.CurrentCamera

        if UIS:GetFocusedTextBox()
            or UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter
            or not isAiming()
            or not humanoid
            or humanoid.Health <= 0
            or not camera then

            clearTarget()
            return
        end

        updateAim(camera, dt)
    end
)

-- COMBAT GUI

Combat:CreateSection("Aimbot")

toggle(
    Combat,
    "Enable Aimbot",
    "Aimbot",
    function(value)
        if not value then
            clearTarget()
        end
    end
)

slider(
    Combat,
    "Aim Smoothness",
    "Smoothness",
    1, 30, 1, ""
)

slider(
    Combat,
    "Aim FOV",
    "AimFOV",
    25, 600, 5, " px",
    updateFOV
)

toggle(
    Combat,
    "Show FOV",
    "ShowFOV",
    updateFOV
)

Combat:CreateDropdown({
    Name = "Aim Part",

    Options = {
        "Head",
        "UpperTorso",
        "HumanoidRootPart"
    },

    CurrentOption = {"Head"},
    MultipleOptions = false,
    Flag = "RsLFV7_AimPart",

    Callback = function(value)
        Hub.AimPart = type(value) == "table"
            and value[1] or value

        clearTarget()
    end
})

Combat:CreateToggle({
    Name = "Visibility Check",
    CurrentValue = true,
    Flag = "RsLFV7_VisibilityCheck",

    Callback = function(value)
        Hub.VisibilityCheck = value
        clearTarget()
    end
})

-- =========================
-- ESP TRACERS
-- =========================

local function removeLine(key)
    local line = Hub.Lines[key]

    if line then
        line:Destroy()
        Hub.Lines[key] = nil
    end
end

local function clearLines()
    for _, line in pairs(Hub.Lines) do
        line:Destroy()
    end

    table.clear(Hub.Lines)
end

local function drawTracer(key, camera, position, color)
    local point, onScreen =
        camera:WorldToViewportPoint(position)

    if not onScreen or point.Z <= 0 then
        if Hub.Lines[key] then
            Hub.Lines[key].Visible = false
        end

        return
    end

    local line = Hub.Lines[key]

    if not line then
        line = Instance.new("Frame")
        line.Name = "RsHubTracer"
        line.BorderSizePixel = 0
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BackgroundTransparency = 0.15
        line.Parent = Overlay

        Hub.Lines[key] = line
    end

    local start = Vector2.new(
        camera.ViewportSize.X / 2,
        camera.ViewportSize.Y - 3
    )

    local finish = Vector2.new(point.X, point.Y)
    local difference = finish - start
    local midpoint = (start + finish) / 2

    line.Position = UDim2.fromOffset(
        midpoint.X,
        midpoint.Y
    )

    line.Size = UDim2.fromOffset(
        difference.Magnitude,
        1.5
    )

    line.Rotation = math.deg(
        math.atan2(
            difference.Y,
            difference.X
        )
    )

    line.BackgroundColor3 = color
    line.Visible = true
end

-- =========================
-- PLAYER ESP
-- =========================

local function removeHighlight(player)
    local highlight = Hub.Highlights[player]

    if highlight then
        highlight:Destroy()
        Hub.Highlights[player] = nil
    end

    removeLine(player)
end

local function updateESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LP then continue end

        local friendly = isFriendly(player)

        local enabled =
            (friendly == true and Hub.FriendlyESP)
            or
            (friendly == false and Hub.EnemyESP)

        if enabled and isAlive(player) then
            local character = player.Character
            local highlight = Hub.Highlights[player]

            if not highlight
                or not highlight.Parent
                or highlight.Adornee ~= character then

                removeHighlight(player)

                highlight = Instance.new("Highlight")
                highlight.Name = "RsHubESP"
                highlight.Adornee = character

                highlight.DepthMode =
                    Enum.HighlightDepthMode.AlwaysOnTop

                highlight.FillTransparency = 0.55
                highlight.OutlineTransparency = 0
                highlight.Parent = character

                Hub.Highlights[player] = highlight
            end

            local color = friendly and Green or Red

            highlight.FillColor = color
            highlight.OutlineColor = color
        else
            removeHighlight(player)
        end
    end
end

bind(Players.PlayerRemoving, function(player)
    removeHighlight(player)

    if Hub.LockedTarget == player then
        clearTarget()
    end
end)

-- =========================
-- FPV DRONE ESP
-- =========================

local dronePartNames = {
    Blade_BL = true,
    Blade_BR = true,
    Blade_FL = true,
    Blade_FR = true,

    Rotator_BL = true,
    Rotator_BR = true,
    Rotator_FL = true,
    Rotator_FR = true,

    FPV = true
}

local function isCharacterObject(object)
    local model = object:FindFirstAncestorOfClass(
        "Model"
    )

    while model do
        if model:FindFirstChildOfClass("Humanoid") then
            return true
        end

        model = model:FindFirstAncestorOfClass("Model")
    end

    return false
end

local function removeDrone(model)
    local data = Hub.Drones[model]

    if data then
        data.Highlight:Destroy()
        data.Label:Destroy()

        Hub.Drones[model] = nil
    end

    removeLine(model)
end

local function clearDrones()
    local models = {}

    for model in pairs(Hub.Drones) do
        table.insert(models, model)
    end

    for _, model in ipairs(models) do
        removeDrone(model)
    end
end

local function registerDrone(object)
    if not Hub.Active or not Hub.DroneESP then
        return
    end

    if not object:IsA("BasePart")
        or not dronePartNames[object.Name] then

        return
    end

    local model = object.Parent

    if not model
        or not model:IsA("Model")
        or Hub.Drones[model]
        or isCharacterObject(object) then

        return
    end

    local camera = Workspace.CurrentCamera

    if camera and model:IsDescendantOf(camera) then
        return
    end

    local center =
        model:FindFirstChild("Explosive")
        or model:FindFirstChild("FPV")
        or model.PrimaryPart
        or object

    if not center:IsA("BasePart") then
        center = object
    end

    local highlight = Instance.new("Highlight")

    highlight.Name = "RsHubDroneESP"
    highlight.Adornee = model
    highlight.FillColor = Purple
    highlight.OutlineColor = Purple
    highlight.FillTransparency = 0.65
    highlight.OutlineTransparency = 0

    highlight.DepthMode =
        Enum.HighlightDepthMode.AlwaysOnTop

    highlight.Parent = model

    local billboard = Instance.new("BillboardGui")

    billboard.Name = "RsHubDroneLabel"
    billboard.Adornee = center
    billboard.Size = UDim2.fromOffset(170, 45)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 5000
    billboard.Parent = Overlay

    local text = Instance.new("TextLabel")

    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.TextColor3 = Purple
    text.TextStrokeTransparency = 0
    text.Font = Enum.Font.GothamBold
    text.TextSize = 13
    text.Text = "FPV DRONE"
    text.Parent = billboard

    Hub.Drones[model] = {
        Part = center,
        Highlight = highlight,
        Label = billboard,
        Text = text
    }
end

local function scanDrones()
    for _, object in ipairs(
        Workspace:GetDescendants()
    ) do

        if not Hub.Active or not Hub.DroneESP then
            return
        end

        registerDrone(object)
    end
end

local function updateDrones()
    local root = getRoot()

    for model, data in pairs(Hub.Drones) do
        if not model:IsDescendantOf(Workspace)
            or not data.Part.Parent then

            removeDrone(model)

        elseif root then
            local distance = (
                root.Position - data.Part.Position
            ).Magnitude

            data.Text.Text = string.format(
                "FPV DRONE\n%d studs",
                math.floor(distance)
            )
        end
    end
end

-- TRACER RENDERING

local tracerRender = "RsLostFrontV7Tracers"

RunService:BindToRenderStep(
    tracerRender,
    Enum.RenderPriority.Last.Value + 2,

    function()
        if not Hub.Active or not Hub.Tracers then
            return
        end

        local camera = Workspace.CurrentCamera

        if not camera then return end

        for player, highlight in pairs(
            Hub.Highlights
        ) do

            local character = player.Character

            local root = character and
                character:FindFirstChild(
                    "HumanoidRootPart"
                )

            if root and isAlive(player) then
                drawTracer(
                    player,
                    camera,
                    root.Position,
                    highlight.OutlineColor
                )
            else
                removeLine(player)
            end
        end

        if Hub.DroneESP then
            for model, data in pairs(Hub.Drones) do
                if data.Part.Parent then
                    drawTracer(
                        model,
                        camera,
                        data.Part.Position,
                        Purple
                    )
                end
            end
        end
    end
)

-- VISUALS GUI

Visuals:CreateSection("Player ESP")

toggle(
    Visuals,
    "Enemy ESP",
    "EnemyESP",
    updateESP
)

toggle(
    Visuals,
    "Friendly ESP",
    "FriendlyESP",
    updateESP
)

Visuals:CreateSection("Drone ESP")

toggle(
    Visuals,
    "FPV Drone ESP",
    "DroneESP",
    function(value)
        if value then
            scanDrones()
        else
            clearDrones()
        end
    end
)

Visuals:CreateSection("Tracers")

toggle(
    Visuals,
    "Enable Tracers",
    "Tracers",
    function(value)
        if not value then
            clearLines()
        end
    end
)

-- =========================
-- WORLD VISUALS
-- =========================

local function fullbright()
    change("Bright", Lighting, "Brightness", 3)
    change("Bright", Lighting, "ClockTime", 14)
    change("Bright", Lighting, "Ambient", White)
    change("Bright", Lighting, "OutdoorAmbient", White)
    change("Bright", Lighting, "GlobalShadows", false)
end

local function removeFog()
    change("Fog", Lighting, "FogStart", 0)
    change("Fog", Lighting, "FogEnd", 100000)

    for _, object in ipairs(Lighting:GetChildren()) do
        if object:IsA("Atmosphere") then
            change("Fog", object, "Density", 0)
            change("Fog", object, "Haze", 0)
            change("Fog", object, "Glare", 0)
        end
    end
end

local function isGrass(object)
    if not object:IsA("BasePart")
        or isCharacterObject(object) then

        return false
    end

    local current = object

    while current and current ~= Workspace do
        local name = current.Name:lower()

        if name:find("grass", 1, true)
            or name:find("bush", 1, true)
            or name:find("foliage", 1, true) then

            return true
        end

        current = current.Parent
    end

    return false
end

local function applyGrass(object)
    if Hub.RemoveGrass and isGrass(object) then
        change(
            "Grass",
            object,
            "LocalTransparencyModifier",
            1
        )
    end
end

-- FPS OPTIMIZATION

local function applyOptimization(object)
    if not Hub.Optimization then return end

    if object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("PostEffect")
        or object:IsA("Smoke")
        or object:IsA("Fire")
        or object:IsA("Sparkles") then

        change("FPS", object, "Enabled", false)

    elseif object:IsA("BasePart") then
        change("FPS", object, "CastShadow", false)

    elseif object:IsA("Light") then
        change("FPS", object, "Shadows", false)
    end
end

-- NEW OBJECT HANDLING

bind(Workspace.DescendantAdded, function(object)
    if not Hub.Active then return end

    if Hub.RemoveGrass then
        applyGrass(object)
    end

    if Hub.Optimization then
        applyOptimization(object)
    end

    if Hub.DroneESP
        and dronePartNames[object.Name] then

        task.defer(registerDrone, object)
    end
end)

bind(Lighting.DescendantAdded, function(object)
    if Hub.Active and Hub.Optimization then
        applyOptimization(object)
    end
end)

Visuals:CreateSection("World Visuals")

toggle(
    Visuals,
    "Fullbright",
    "Fullbright",
    function(value)
        if value then
            fullbright()
        else
            restore("Bright")
        end
    end
)

toggle(
    Visuals,
    "Remove Grass",
    "RemoveGrass",
    function(value)
        if value then
            change(
                "Grass",
                Workspace.Terrain,
                "Decoration",
                false
            )

            for _, object in ipairs(
                Workspace:GetDescendants()
            ) do
                applyGrass(object)
            end
        else
            restore("Grass")
        end
    end
)

toggle(
    Visuals,
    "Remove Fog",
    "RemoveFog",
    function(value)
        if value then
            removeFog()
        else
            restore("Fog")
        end
    end
)

Visuals:CreateSection("Performance")

toggle(
    Visuals,
    "FPS Optimization",
    "Optimization",
    function(value)
        if value then
            for _, object in ipairs(
                Workspace:GetDescendants()
            ) do
                applyOptimization(object)
            end

            for _, object in ipairs(
                Lighting:GetDescendants()
            ) do
                applyOptimization(object)
            end

            change(
                "FPS",
                Workspace.Terrain,
                "WaterWaveSize",
                0
            )

            change(
                "FPS",
                Workspace.Terrain,
                "WaterWaveSpeed",
                0
            )
        else
            restore("FPS")
        end
    end
)

-- =========================
-- MOVEMENT
-- =========================

local function updateMovement()
    local humanoid = getHumanoid()

    if not humanoid or humanoid.Health <= 0 then
        return
    end

    if Hub.Speed then
        change(
            "Speed",
            humanoid,
            "WalkSpeed",
            Hub.SpeedValue
        )
    end

    if Hub.JumpHeight then
        change(
            "Jump",
            humanoid,
            "UseJumpPower",
            false
        )

        change(
            "Jump",
            humanoid,
            "JumpHeight",
            Hub.JumpValue
        )
    end
end

Movement:CreateSection("Walk Speed")

toggle(
    Movement,
    "Enable Walk Speed",
    "Speed",
    function(value)
        if value then
            updateMovement()
        else
            restore("Speed")
        end
    end
)

slider(
    Movement,
    "Walk Speed",
    "SpeedValue",
    16, 150, 1, " studs/s",
    updateMovement
)

Movement:CreateSection("Jump Height")

toggle(
    Movement,
    "Enable Jump Height",
    "JumpHeight",
    function(value)
        if value then
            updateMovement()
        else
            restore("Jump")
        end
    end
)

slider(
    Movement,
    "Jump Height",
    "JumpValue",
    7, 100, 1, " studs",
    updateMovement
)

-- =========================
-- BACKGROUND UPDATES
-- =========================

local elapsed = 0

bind(RunService.Heartbeat, function(dt)
    if not Hub.Active then return end

    elapsed += dt

    if elapsed < 0.25 then return end

    elapsed = 0

    if Hub.EnemyESP or Hub.FriendlyESP then
        updateESP()
    end

    if Hub.DroneESP then
        updateDrones()
    end

    if Hub.Speed or Hub.JumpHeight then
        updateMovement()
    end

    if Hub.Fullbright then
        fullbright()
    end

    if Hub.RemoveFog then
        removeFog()
    end
end)

-- RESPAWN SUPPORT

bind(LP.CharacterRemoving, function()
    clearTarget()

    restore("Speed")
    restore("Jump")
end)

bind(LP.CharacterAdded, function()
    clearTarget()
end)

-- =========================
-- SETTINGS / UNLOAD
-- =========================

function Hub.Unload()
    if not Hub.Active then return end

    Hub.Active = false
    Hub.Aimbot = false

    clearTarget()

    RunService:UnbindFromRenderStep(
        renderName
    )

    RunService:UnbindFromRenderStep(
        tracerRender
    )

    for _, connection in ipairs(
        Hub.Connections
    ) do
        connection:Disconnect()
    end

    table.clear(Hub.Connections)

    for _, highlight in pairs(
        Hub.Highlights
    ) do
        highlight:Destroy()
    end

    table.clear(Hub.Highlights)

    clearDrones()
    clearLines()

    Overlay:Destroy()

    local groups = {}

    for group in pairs(Hub.Saved) do
        table.insert(groups, group)
    end

    for _, group in ipairs(groups) do
        restore(group)
    end

    if ENV.RsLostFront == Hub then
        ENV.RsLostFront = nil
    end

    pcall(function()
        Rayfield:Destroy()
    end)
end

Settings:CreateSection("Script Controls")

Settings:CreateButton({
    Name = "UNLOAD SCRIPT",

    Callback = function()
        Hub.Unload()
    end
})

notify("Rs Hub | The Lost Front V7 Loaded")
