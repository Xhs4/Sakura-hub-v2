local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer

-- Limpieza de interfaces previas
if CoreGui:FindFirstChild("SakuraMasterUI") then CoreGui.SakuraMasterUI:Destroy() end
if LP:WaitForChild("PlayerGui"):FindFirstChild("SakuraMasterUI") then LP.PlayerGui.SakuraMasterUI:Destroy() end

-- ====================== JUNKIE CONFIG ======================
local Junkie = loadstring(game:HttpGet("https://jnkie.com/sdk/library.lua"))()
Junkie.service = "Sakura Hub"
Junkie.identifier = "1170353"
Junkie.provider = "Sakura Hub"
-- ===========================================================

local Config = {
    DiscordInvite = "https://discord.gg/MfcZYtxuS",
}

local KeyFileName = "Sakura_SavedKey.txt"
local IsAuthenticated = false

-- Guardado / Carga de Key
local function SaveKey(key)
    if writefile then pcall(function() writefile(KeyFileName, key) end) end
end

local function LoadSavedKey()
    if isfile and readfile and isfile(KeyFileName) then
        local success, result = pcall(function() return readfile(KeyFileName) end)
        if success and result then return result end
    end
    return nil
end

local function DeleteSavedKey()
    if isfile and delfile and isfile(KeyFileName) then
        pcall(function() delfile(KeyFileName) end)
    end
end

-- ScreenGui Principal
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name, ScreenGui.ResetOnSpawn, ScreenGui.IgnoreGuiInset, ScreenGui.ZIndexBehavior = "SakuraMasterUI", false, true, Enum.ZIndexBehavior.Sibling
local success, _ = pcall(function() ScreenGui.Parent = CoreGui end)
if not success then ScreenGui.Parent = LP:WaitForChild("PlayerGui") end

local function MakeDraggable(frame, threshold)
    threshold = threshold or 0
    local dragging, dragStart, startPos, hasMoved = false, nil, nil, false
    frame.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos, hasMoved = true, i.Position, frame.Position, false
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            if not hasMoved then
                if d.Magnitude < threshold then return end
                hasMoved = true
            end
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, hasMoved = false, false
        end
    end)
end

------------------------------------------------------------------------
-- 1. SPLASH SCREEN
------------------------------------------------------------------------
local blur = Instance.new("BlurEffect")
blur.Size, blur.Parent = 0, Lighting
TweenService:Create(blur, TweenInfo.new(0.4), {Size = 20}):Play()

local MainFrame = Instance.new("Frame")
MainFrame.Name = "SplashBackground"
MainFrame.Size = UDim2.new(1, 0, 1, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 10, 16)
MainFrame.BackgroundTransparency = 0.15
MainFrame.BorderSizePixel = 0
MainFrame.ZIndex = 100
MainFrame.Parent = ScreenGui

local CenterContainer = Instance.new("Frame")
CenterContainer.Name = "CenterContainer"
CenterContainer.Size = UDim2.new(0, 280, 0, 120)
CenterContainer.AnchorPoint = Vector2.new(0.5, 0.5)
CenterContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
CenterContainer.BackgroundTransparency = 1
CenterContainer.ZIndex = 101
CenterContainer.Parent = MainFrame

local SplashTitle = Instance.new("TextLabel")
SplashTitle.Size = UDim2.new(1, 0, 0, 30)
SplashTitle.BackgroundTransparency = 1
SplashTitle.Text = "🌸 SAKURA HUB"
SplashTitle.TextColor3 = Color3.fromRGB(255, 180, 210)
SplashTitle.TextSize = 22
SplashTitle.Font = Enum.Font.FredokaOne
SplashTitle.ZIndex = 101
SplashTitle.Parent = CenterContainer

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, 0, 0, 24)
StatusLabel.Position = UDim2.new(0, 0, 0, 40)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Cargando..."
StatusLabel.TextColor3 = Color3.fromRGB(255, 230, 242)
StatusLabel.TextSize = 13
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.ZIndex = 101
StatusLabel.Parent = CenterContainer

local ProgressBarBackground = Instance.new("Frame")
ProgressBarBackground.Name = "ProgressBarBackground"
ProgressBarBackground.Size = UDim2.new(1, 0, 0, 8)
ProgressBarBackground.Position = UDim2.new(0, 0, 0, 75)
ProgressBarBackground.BackgroundColor3 = Color3.fromRGB(45, 20, 35)
ProgressBarBackground.BorderSizePixel = 0
ProgressBarBackground.ZIndex = 101
ProgressBarBackground.Parent = CenterContainer
Instance.new("UICorner", ProgressBarBackground).CornerRadius = UDim.new(1, 0)

local ProgressBarFill = Instance.new("Frame")
ProgressBarFill.Name = "ProgressBarFill"
ProgressBarFill.Size = UDim2.new(0, 0, 1, 0)
ProgressBarFill.BackgroundColor3 = Color3.fromRGB(255, 110, 160)
ProgressBarFill.BorderSizePixel = 0
ProgressBarFill.ZIndex = 102
ProgressBarFill.Parent = ProgressBarBackground
Instance.new("UICorner", ProgressBarFill).CornerRadius = UDim.new(1, 0)

------------------------------------------------------------------------
-- 2. PANEL DE LOGIN / VERIFICACIÓN
------------------------------------------------------------------------
local LoginFrame = Instance.new("Frame")
LoginFrame.Name = "LoginFrame"
LoginFrame.Size = UDim2.new(0, 340, 0, 280)
LoginFrame.AnchorPoint = Vector2.new(0.5, 0.5)
LoginFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
LoginFrame.BackgroundColor3 = Color3.fromRGB(20, 10, 16)
LoginFrame.BackgroundTransparency = 0.1
LoginFrame.Visible = false
LoginFrame.Parent = ScreenGui
Instance.new("UICorner", LoginFrame).CornerRadius = UDim.new(0, 18)
local LS = Instance.new("UIStroke", LoginFrame) LS.Color, LS.Thickness = Color3.fromRGB(255, 140, 180), 1.5
MakeDraggable(LoginFrame)

local LogoFrame = Instance.new("Frame")
LogoFrame.Size, LogoFrame.AnchorPoint, LogoFrame.Position, LogoFrame.BackgroundColor3, LogoFrame.BackgroundTransparency, LogoFrame.Parent = UDim2.new(0,50,0,50), Vector2.new(0.5,0.5), UDim2.new(0.5,0,0,22), Color3.fromRGB(255, 110, 150), 0.2, LoginFrame
Instance.new("UICorner", LogoFrame).CornerRadius = UDim.new(1,0)

local LogoIcon = Instance.new("TextLabel")
LogoIcon.Size, LogoIcon.BackgroundTransparency, LogoIcon.Text, LogoIcon.TextSize, LogoIcon.Parent = UDim2.new(1,0,1,0), 1, "🌸", 24, LogoFrame

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size, TitleLbl.Position, TitleLbl.BackgroundTransparency, TitleLbl.Text, TitleLbl.TextColor3, TitleLbl.Font, TitleLbl.TextSize, TitleLbl.Parent = UDim2.new(1,0,0,22), UDim2.new(0,0,0,52), 1, "Sakura Verification", Color3.fromRGB(255, 220, 235), Enum.Font.FredokaOne, 16, LoginFrame

local StatusText = Instance.new("TextLabel")
StatusText.Size, StatusText.Position, StatusText.BackgroundTransparency, StatusText.Text, StatusText.TextColor3, StatusText.Font, StatusText.TextSize, StatusText.Parent = UDim2.new(1,0,0,20), UDim2.new(0,0,0,78), 1, "Ingresa tu Key para continuar", Color3.fromRGB(220, 170, 195), Enum.Font.GothamMedium, 11, LoginFrame

local KeyContainer = Instance.new("Frame")
KeyContainer.Size, KeyContainer.Position, KeyContainer.BackgroundColor3, KeyContainer.BackgroundTransparency, KeyContainer.Parent = UDim2.new(0.88,0,0,42), UDim2.new(0.06,0,0,108), Color3.fromRGB(35, 15, 28), 0.4, LoginFrame
Instance.new("UICorner", KeyContainer).CornerRadius = UDim.new(0,8)
local KeyStroke = Instance.new("UIStroke", KeyContainer) KeyStroke.Color, KeyStroke.Thickness = Color3.fromRGB(255, 140, 180), 1

local KeyBox = Instance.new("TextBox")
KeyBox.Size, KeyBox.Position, KeyBox.BackgroundTransparency, KeyBox.Text, KeyBox.PlaceholderText, KeyBox.TextColor3, KeyBox.PlaceholderColor3, KeyBox.Font, KeyBox.TextSize, KeyBox.ClearTextOnFocus, KeyBox.Parent = UDim2.new(1,-20,1,0), UDim2.new(0,10,0,0), 1, "", "Key aquí...", Color3.fromRGB(255, 230, 240), Color3.fromRGB(160, 110, 135), Enum.Font.Code, 11, false, KeyContainer

local GetKeyBtn = Instance.new("TextButton")
GetKeyBtn.Size, GetKeyBtn.Position, GetKeyBtn.BackgroundColor3, GetKeyBtn.BackgroundTransparency, GetKeyBtn.Text, GetKeyBtn.TextColor3, GetKeyBtn.Font, GetKeyBtn.TextSize, GetKeyBtn.Parent = UDim2.new(0.42,0,0,38), UDim2.new(0.06,0,0,165), Color3.fromRGB(45, 20, 36), 0.3, "🔑 Get Key", Color3.fromRGB(255, 160, 190), Enum.Font.GothamBold, 11, LoginFrame
Instance.new("UICorner", GetKeyBtn).CornerRadius = UDim.new(0,8)
local GKS = Instance.new("UIStroke", GetKeyBtn) GKS.Color, GKS.Thickness = Color3.fromRGB(255, 140, 180), 1

local CheckBtn = Instance.new("TextButton")
CheckBtn.Size, CheckBtn.Position, CheckBtn.BackgroundColor3, CheckBtn.BackgroundTransparency, CheckBtn.Text, CheckBtn.TextColor3, CheckBtn.Font, CheckBtn.TextSize, CheckBtn.Parent = UDim2.new(0.44,0,0,38), UDim2.new(0.50,0,0,165), Color3.fromRGB(255, 110, 150), 0.2, "🛡️ Check Key", Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold, 11, LoginFrame
Instance.new("UICorner", CheckBtn).CornerRadius = UDim.new(0,8)

------------------------------------------------------------------------
-- 3. INTERFAZ PRINCIPAL (sin funciones, solo ventana base + créditos)
------------------------------------------------------------------------
local MF = Instance.new("Frame")
MF.Size, MF.Position, MF.BackgroundColor3, MF.Active, MF.Visible, MF.Parent = UDim2.new(0,350,0,200), UDim2.new(0.5,-175,0.5,-100), Color3.fromRGB(22,12,18), true, false, ScreenGui
Instance.new("UICorner", MF).CornerRadius = UDim.new(0,14)
local MS = Instance.new("UIStroke", MF) MS.Color, MS.Thickness = Color3.fromRGB(255,140,180), 1.8
MakeDraggable(MF)

local TB = Instance.new("Frame") TB.Size, TB.BackgroundColor3, TB.Parent = UDim2.new(1,0,0,38), Color3.fromRGB(35,18,28), MF
Instance.new("UICorner", TB).CornerRadius = UDim.new(0,14)
local TBT = Instance.new("TextLabel") TBT.Size, TBT.Position, TBT.BackgroundTransparency, TBT.Text, TBT.TextColor3, TBT.Font, TBT.TextSize, TBT.TextXAlignment, TBT.Parent = UDim2.new(1,-90,1,0), UDim2.new(0,12,0,0), 1, "🌸 SAKURA HUB", Color3.fromRGB(255,192,210), Enum.Font.FredokaOne, 13, Enum.TextXAlignment.Left, TB

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size, OpenBtn.Position, OpenBtn.BackgroundColor3, OpenBtn.Text, OpenBtn.TextColor3, OpenBtn.Font, OpenBtn.TextSize, OpenBtn.Visible, OpenBtn.Parent = UDim2.new(0,44,0,44), UDim2.new(0,12,0.5,-22), Color3.fromRGB(35,18,28), "🌸", Color3.fromRGB(255,160,190), Enum.Font.GothamBold, 16, false, ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(1,0)
local OS = Instance.new("UIStroke", OpenBtn) OS.Color, OS.Thickness = Color3.fromRGB(255,140,180), 2

local MinBtn = Instance.new("TextButton") MinBtn.Size, MinBtn.Position, MinBtn.BackgroundColor3, MinBtn.Text, MinBtn.TextColor3, MinBtn.Font, MinBtn.TextSize, MinBtn.Parent = UDim2.new(0,26,0,26), UDim2.new(1,-60,0.5,-13), Color3.fromRGB(50,28,40), "—", Color3.fromRGB(255,190,210), Enum.Font.GothamBold, 11, TB
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0,5)
local CloseBtn = Instance.new("TextButton") CloseBtn.Size, CloseBtn.Position, CloseBtn.BackgroundColor3, CloseBtn.Text, CloseBtn.TextColor3, CloseBtn.Font, CloseBtn.TextSize, CloseBtn.Parent = UDim2.new(0,26,0,26), UDim2.new(1,-30,0.5,-13), Color3.fromRGB(255,110,150), "🌸", Color3.fromRGB(255,255,255), Enum.Font.GothamBold, 11, TB
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0,5)

local function ToggleGUI(s) MF.Visible, OpenBtn.Visible = s, not s end
MinBtn.MouseButton1Click:Connect(function() ToggleGUI(false) end)
CloseBtn.MouseButton1Click:Connect(function() ToggleGUI(false) end)
OpenBtn.MouseButton1Click:Connect(function() ToggleGUI(true) end)

-- Contenido: créditos + Discord
local PC = Instance.new("Frame") PC.Size, PC.Position, PC.BackgroundTransparency, PC.Parent = UDim2.new(1,-20,1,-58), UDim2.new(0,10,0,48), 1, MF

local CTX = Instance.new("TextLabel") CTX.Size, CTX.BackgroundTransparency, CTX.Text, CTX.TextColor3, CTX.Font, CTX.TextSize, CTX.Parent = UDim2.new(1,0,0,40), 1, "🌸 SAKURA HUB v5.1\nCreated by: ColorOzz | Aim by Zelan", Color3.fromRGB(255,200,220), Enum.Font.FredokaOne, 11, PC

local DCB = Instance.new("TextButton") DCB.Size, DCB.Position, DCB.BackgroundColor3, DCB.Text, DCB.TextColor3, DCB.Font, DCB.TextSize, DCB.Parent = UDim2.new(1,0,0,32), UDim2.new(0,0,0,48), Color3.fromRGB(255,110,150), "Copy Discord Invite", Color3.fromRGB(255,255,255), Enum.Font.GothamBold, 10, PC
Instance.new("UICorner", DCB).CornerRadius = UDim.new(0,6)
DCB.MouseButton1Click:Connect(function()
    if setclipboard then
        setclipboard(Config.DiscordInvite)
        DCB.Text = "Copied!"
        task.wait(2)
        DCB.Text = "Copy Discord Invite"
    end
end)

UserInputService.InputBegan:Connect(function(i, g)
    if IsAuthenticated and not g and i.KeyCode == Enum.KeyCode.K then
        ToggleGUI(not MF.Visible)
    end
end)

------------------------------------------------------------------------
-- 4. LÓGICA DE VERIFICACIÓN (JUNKIE)
------------------------------------------------------------------------
local function UnlockScript()
    IsAuthenticated = true

    TweenService:Create(LoginFrame, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
    for _, v in ipairs(LoginFrame:GetDescendants()) do
        if v:IsA("TextLabel") or v:IsA("TextBox") or v:IsA("TextButton") then
            TweenService:Create(v, TweenInfo.new(0.3), {TextTransparency = 1, BackgroundTransparency = 1}):Play()
        elseif v:IsA("Frame") then
            TweenService:Create(v, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
        end
    end
    task.wait(0.3)
    pcall(function() LoginFrame:Destroy() end)

    MF.Visible = true
end

local function VerifyKey(enteredKey, isAutoLogin)
    if enteredKey == "" or not enteredKey then return end

    StatusText.Text = "🔄 Verificando..."
    StatusText.TextColor3 = Color3.fromRGB(255, 200, 120)
    CheckBtn.Text = "Checking..."

    task.wait(0.3)

    local result = Junkie.check_key(enteredKey)

    if result and result.valid then
        SaveKey(enteredKey)
        StatusText.Text = "✔ Acceso concedido"
        StatusText.TextColor3 = Color3.fromRGB(130, 225, 160)
        task.wait(0.3)
        UnlockScript()
    else
        DeleteSavedKey()
        local errorMsg = (result and (result.error or result.message)) or "Key inválida"

        if isAutoLogin then
            StatusText.Text = "⚠️ Key expirada o inválida"
        else
            StatusText.Text = "❌ " .. tostring(errorMsg)
        end
        StatusText.TextColor3 = Color3.fromRGB(255, 100, 120)
        CheckBtn.Text = "🛡️ Check Key"
    end
end

-- Botón Get Key (genera link de Junkie)
GetKeyBtn.MouseButton1Click:Connect(function()
    GetKeyBtn.Text = "Generando..."

    local link, err = Junkie.get_key_link()

    if link then
        if setclipboard then
            setclipboard(link)
            GetKeyBtn.Text = "¡Link Copiado!"
            StatusText.Text = "Link copiado al portapapeles"
            StatusText.TextColor3 = Color3.fromRGB(130, 225, 160)
        else
            GetKeyBtn.Text = "Error"
            StatusText.Text = "No se pudo copiar el link"
            StatusText.TextColor3 = Color3.fromRGB(255, 100, 120)
        end
    else
        GetKeyBtn.Text = "Espera..."
        StatusText.Text = (err == "RATE_LIMITED") and "Espera 5 minutos" or "Error al generar link"
        StatusText.TextColor3 = Color3.fromRGB(255, 100, 120)
    end

    task.wait(2)
    GetKeyBtn.Text = "🔑 Get Key"
end)

CheckBtn.MouseButton1Click:Connect(function()
    VerifyKey(KeyBox.Text, false)
end)

------------------------------------------------------------------------
-- 5. EJECUCIÓN SECUENCIAL
------------------------------------------------------------------------
local sequence = {
    {text = "Loading resources...", progress = 0.35, duration = 1.0},
    {text = "Connecting to server...", progress = 0.75, duration = 1.2},
    {text = "Ready!", progress = 1.0, duration = 0.6}
}

task.spawn(function()
    task.wait(0.2)
    for _, step in ipairs(sequence) do
        StatusLabel.Text = step.text

        local tweenProgress = TweenService:Create(
            ProgressBarFill,
            TweenInfo.new(step.duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size = UDim2.new(step.progress, 0, 1, 0)}
        )
        tweenProgress:Play()
        tweenProgress.Completed:Wait()

        task.wait(0.1)
    end

    task.wait(0.4)

    -- Desvanecimiento
    local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(blur, fadeInfo, {Size = 0}):Play()
    TweenService:Create(MainFrame, fadeInfo, {BackgroundTransparency = 1}):Play()
    TweenService:Create(SplashTitle, fadeInfo, {TextTransparency = 1}):Play()
    TweenService:Create(StatusLabel, fadeInfo, {TextTransparency = 1}):Play()
    TweenService:Create(ProgressBarBackground, fadeInfo, {BackgroundTransparency = 1}):Play()
    TweenService:Create(ProgressBarFill, fadeInfo, {BackgroundTransparency = 1}):Play()

    task.wait(0.4)

    blur:Destroy()
    MainFrame:Destroy()

    LoginFrame.Visible = true

    local savedKey = LoadSavedKey()
    if savedKey and savedKey ~= "" then
        KeyBox.Text = savedKey
        VerifyKey(savedKey, true)
    end
end)
