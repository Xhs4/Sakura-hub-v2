--!native
--50/50 this breaks but it's a beta for a reason!

if getgenv().SimpleSpyExecuted and type(getgenv().SimpleSpyShutdown) == "function" then
    pcall(getgenv().SimpleSpyShutdown)
end

local realconfigs = {
    logcheckcaller = false,
    autoblock = false,
    funcEnabled = true,
    advancedinfo = false,
    --logreturnvalues = false,
    supersecretdevtoggle = false
}

local configs = newproxy(true)
local configsmetatable = getmetatable(configs)

configsmetatable.__index = function(self, index)
    return realconfigs[index]
end

local oth = syn and syn.oth
local unhook = oth and oth.unhook
local hook = oth and oth.hook

local lower = string.lower
local byte = string.byte
local char = string.char
local sub = string.sub
local rep = string.rep
local format = string.format
local floor = math.floor
local running = coroutine.running
local resume = coroutine.resume
local status = coroutine.status
local yield = coroutine.yield
local close = coroutine.close
local OldDebugId = game.GetDebugId
local info = debug.info

local IsA = game.IsA
local tostring = tostring
local tonumber = tonumber
local delay = task.delay
local spawn = task.spawn
local clear = table.clear
local clone = table.clone
local insert = table.insert
local remove = table.remove
local find = table.find

local function blankfunction(...)
    return ...
end

local get_thread_identity = (syn and syn.get_thread_identity) or getidentity or getthreadidentity
local set_thread_identity = (syn and syn.set_thread_identity) or setidentity
local islclosure = islclosure or is_l_closure

local getinfo = getinfo or blankfunction
local getupvalues = getupvalues or debug.getupvalues or blankfunction
local getconstants = getconstants or debug.getconstants or blankfunction

local getcustomasset = getsynasset or getcustomasset
local getcallingscript = getcallingscript or blankfunction
local newcclosure = newcclosure or blankfunction
local clonefunction = clonefunction or blankfunction
local cloneref = cloneref or blankfunction
local request = request or (syn and syn.request)
local makewritable = makewriteable or function(tbl)
    if setreadonly then
        setreadonly(tbl, false)
    end
end
local makereadonly = makereadonly or function(tbl)
    if setreadonly then
        setreadonly(tbl, true)
    end
end
local isreadonly = isreadonly or table.isfrozen

local setclipboard = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set) or function(...)
    return ErrorPrompt("Attempted to set clipboard: " .. tostring((...)), true)
end

local hookmetamethod = hookmetamethod or (makewriteable and makereadonly and getrawmetatable) and function(obj, metamethod, func)
    local old = getrawmetatable(obj)
    if not old then
        return nil
    end
    if hookfunction then
        return hookfunction(old[metamethod], func)
    else
        local oldmetamethod = old[metamethod]
        makewritable(old)
        old[metamethod] = func
        makereadonly(old)
        return oldmetamethod
    end
end

local function Create(instance, properties, children)
    local obj = Instance.new(instance)

    for i, v in next, properties or {} do
        obj[i] = v
    end
    for _, child in next, children or {} do
        if typeof(child) == "Instance" then
            child.Parent = obj
        end
    end
    return obj
end

local function SafeGetService(service)
    local ok, svc = pcall(function()
        return game:GetService(service)
    end)
    if not ok or not svc then
        return nil
    end
    return cloneref(svc)
end

local function IsCyclicTable(tbl)
    if type(tbl) ~= "table" then
        return false
    end
    local active = {}
    local checked = {}

    local function dfs(current)
        if checked[current] then
            return false
        end
        if active[current] then
            return true
        end
        active[current] = true
        for k, v in next, current do
            if type(k) == "table" and dfs(k) then
                return true
            end
            if type(v) == "table" and dfs(v) then
                return true
            end
        end
        active[current] = nil
        checked[current] = true
        return false
    end

    return dfs(tbl)
end

local function deepclone(args, copies)
    copies = copies or {}

    if type(args) == "table" then
        if copies[args] then
            return copies[args]
        end
        local copy = {}
        copies[args] = copy
        for i, v in next, args do
            copy[deepclone(i, copies)] = deepclone(v, copies)
        end
        return copy
    elseif typeof(args) == "Instance" then
        return cloneref(args)
    end
    return args
end

local function rawtostring(userdata)
    if type(userdata) == "table" or typeof(userdata) == "userdata" then
        local ok, mt = pcall(getrawmetatable, userdata)
        local cachedstring = ok and mt and rawget(mt, "__tostring")

        if cachedstring then
            local wasreadonly = isreadonly and isreadonly(mt)
            if wasreadonly then
                pcall(makewritable, mt)
            end
            pcall(rawset, mt, "__tostring", nil)
            local _, safestring = pcall(tostring, userdata)
            pcall(rawset, mt, "__tostring", cachedstring)
            if wasreadonly then
                pcall(makereadonly, mt)
            end
            if safestring ~= nil then
                return tostring(safestring)
            end
        end
    end
    local _, str = pcall(tostring, userdata)
    return str or ""
end

local CoreGui = SafeGetService("CoreGui")
local Players = SafeGetService("Players")
local RunService = SafeGetService("RunService")
local UserInputService = SafeGetService("UserInputService")
local TweenService = SafeGetService("TweenService")
local TextService = SafeGetService("TextService")
local http = SafeGetService("HttpService")
local GuiService = SafeGetService("GuiService")
local GuiInset = (GuiService and GuiService:GetGuiInset()) or Vector2.new(0, 36)

local function jsone(str)
    local ok, encoded = pcall(http.JSONEncode, http, str)
    return ok and encoded or "{}"
end

local function jsond(str)
    if type(str) ~= "string" then
        return false
    end
    local suc, err = pcall(http.JSONDecode, http, str)
    return suc and err or false
end

function ErrorPrompt(Message, state)
    local msg = rawtostring(Message)
    if getrenv and CoreGui then
        local ok, promptModule = pcall(function()
            return getrenv().require(CoreGui:WaitForChild("RobloxGui"):WaitForChild("Modules"):WaitForChild("ErrorPrompt"))
        end)
        if ok and promptModule and promptModule.new then
            local prompt = promptModule.new("Default", { HideErrorCode = true })
            local ErrorStorage = Create("ScreenGui", { Parent = CoreGui, ResetOnSpawn = false })
            local thread = state and running()
            prompt:setParent(ErrorStorage)
            prompt:setErrorTitle("Simple Spy V3 Error")
            prompt:updateButtons({
                {
                    Text = "Proceed",
                    Callback = function()
                        pcall(function()
                            prompt:_close()
                        end)
                        ErrorStorage:Destroy()
                        if thread and status(thread) == "suspended" then
                            resume(thread)
                        end
                    end,
                    Primary = true
                }
            }, "Default")
            pcall(function()
                prompt:_open(msg)
            end)
            if thread then
                yield(thread)
            end
            return
        end
    end
    warn(msg)
end

local function safeLoadRemote(url, localFile)
    if isfile and loadfile and localFile and isfile(localFile) then
        local ok, res = pcall(function()
            return loadfile(localFile)()
        end)
        if ok and res then
            return res
        end
    end
    local ok, src = pcall(game.HttpGet, game, url)
    if not ok or type(src) ~= "string" then
        return nil
    end
    local chunk, compileErr = loadstring(src)
    if not chunk then
        warn("SimpleSpy load error: " .. tostring(compileErr))
        return nil
    end
    local runOk, result = pcall(chunk)
    if not runOk then
        warn("SimpleSpy exec error: " .. tostring(result))
        return nil
    end
    return result
end

local Highlight = safeLoadRemote("https://raw.githubusercontent.com/78n/SimpleSpy/main/Highlight.lua", "Highlight.lua")
local LazyFix = safeLoadRemote("https://raw.githubusercontent.com/78n/Roblox/refs/heads/main/Lua/Libraries/DataToCode/DataToCode.luau", nil)

local SimpleSpy3 = Create("ScreenGui", { ResetOnSpawn = false })
local Storage = Create("Folder", {})
local Background = Create("Frame", { Parent = SimpleSpy3, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 500, 0, 200), Size = UDim2.new(0, 450, 0, 268) })
local LeftPanel = Create("Frame", { Parent = Background, BackgroundColor3 = Color3.fromRGB(53, 52, 55), BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 19), Size = UDim2.new(0, 131, 0, 249) })
local LogList = Create("ScrollingFrame", { Parent = LeftPanel, Active = true, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 9), Size = UDim2.new(0, 131, 0, 232), CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4 })
local UIListLayout = Create("UIListLayout", { Parent = LogList, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
local RightPanel = Create("Frame", { Parent = Background, BackgroundColor3 = Color3.fromRGB(37, 36, 38), BorderSizePixel = 0, Position = UDim2.new(0, 131, 0, 19), Size = UDim2.new(0, 319, 0, 249) })
local CodeBox = Create("Frame", { Parent = RightPanel, BackgroundColor3 = Color3.new(0.0823529, 0.0745098, 0.0784314), BorderSizePixel = 0, Size = UDim2.new(0, 319, 0, 119) })
local ScrollingFrame = Create("ScrollingFrame", { Parent = RightPanel, Active = true, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0.5, -9), CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4 })
local UIGridLayout = Create("UIGridLayout", { Parent = ScrollingFrame, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, CellPadding = UDim2.new(0, 0, 0, 0), CellSize = UDim2.new(0, 94, 0, 27) })
local TopBar = Create("Frame", { Parent = Background, BackgroundColor3 = Color3.fromRGB(37, 35, 38), BorderSizePixel = 0, Size = UDim2.new(0, 450, 0, 19) })
local Simple = Create("TextButton", { Parent = TopBar, BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0, 0), Size = UDim2.new(0, 57, 0, 18), Font = Enum.Font.SourceSansBold, Text = "SimpleSpy", TextColor3 = Color3.new(1, 1, 1), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
local CloseButton = Create("TextButton", { Parent = TopBar, BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902), BorderSizePixel = 0, Position = UDim2.new(1, -19, 0, 0), Size = UDim2.new(0, 19, 0, 19), Font = Enum.Font.SourceSans, Text = "", TextColor3 = Color3.new(0, 0, 0), TextSize = 14 })
local ImageLabel = Create("ImageLabel", { Parent = CloseButton, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0, 5), Size = UDim2.new(0, 9, 0, 9), Image = "http://www.roblox.com/asset/?id=5597086202" })
local MaximizeButton = Create("TextButton", { Parent = TopBar, BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902), BorderSizePixel = 0, Position = UDim2.new(1, -38, 0, 0), Size = UDim2.new(0, 19, 0, 19), Font = Enum.Font.SourceSans, Text = "", TextColor3 = Color3.new(0, 0, 0), TextSize = 14 })
local ImageLabel_2 = Create("ImageLabel", { Parent = MaximizeButton, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0, 5), Size = UDim2.new(0, 9, 0, 9), Image = "http://www.roblox.com/asset/?id=5597108117" })
local MinimizeButton = Create("TextButton", { Parent = TopBar, BackgroundColor3 = Color3.new(0.145098, 0.141176, 0.14902), BorderSizePixel = 0, Position = UDim2.new(1, -57, 0, 0), Size = UDim2.new(0, 19, 0, 19), Font = Enum.Font.SourceSans, Text = "", TextColor3 = Color3.new(0, 0, 0), TextSize = 14 })
local ImageLabel_3 = Create("ImageLabel", { Parent = MinimizeButton, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0, 5), Size = UDim2.new(0, 9, 0, 9), Image = "http://www.roblox.com/asset/?id=5597105827" })

local ToolTip = Create("Frame", { Parent = SimpleSpy3, BackgroundColor3 = Color3.fromRGB(26, 26, 26), BackgroundTransparency = 0.1, BorderColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, 200, 0, 50), ZIndex = 3, Visible = false })
local TextLabel = Create("TextLabel", { Parent = ToolTip, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 2, 0, 2), Size = UDim2.new(0, 196, 0, 46), ZIndex = 3, Font = Enum.Font.SourceSans, Text = "This is some slightly longer text.", TextColor3 = Color3.new(1, 1, 1), TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })

-------------------------------------------------------------------------------

local selectedColor = Color3.new(0.321569, 0.333333, 1)
local deselectedColor = Color3.new(0.8, 0.8, 0.8)
--- So things are descending
local layoutOrderNum = 999999999
--- Whether or not the gui is closing
local mainClosing = false
--- Whether or not the gui is closed (defaults to false)
local closed = false
--- Whether or not the sidebar is closing
local sideClosing = false
--- Whether or not the sidebar is closed
local sideClosed = false
--- Whether or not the code box is maximized (defaults to false)
local maximized = false
--- Whether logging new entries is currently paused
local logsStopped = false
--- The event logs to be read from
local logs = {}
--- The event currently selected.Log (defaults to nil)
local selected = nil
--- The blacklist (can be a string name or the Remote Instance)
local blacklist = {}
--- The block list (can be a string name or the Remote Instance)
local blocklist = {}
--- Whether or not to add getNil function
local getNil = false
--- True = hookfunction/hook active, false = unhooked
local toggle = false
--- used to prevent recursives
local prevTables = {}
--- holds logs (for deletion)
local remoteLogs = {}
--- used for hookfunction
getgenv().SIMPLESPYCONFIG_MaxRemotes = 300
local indent = 4
local scheduled = {}
local schedulerconnect
local SimpleSpy = {}
local topstr = ""
local bottomstr = ""
local remotesFadeIn
local rightFadeIn
local codebox
local getnilrequired = false
local hooksActive = false

-- autoblock variables
local history = {}
local excluding = {}

-- if mouse inside gui
local mouseInGui = false

local connections = {}
local DecompiledScripts = {}
local generation = {}
local running_threads = {}
local originalnamecall

local remoteEvent = Instance.new("RemoteEvent", Storage)
local unreliableRemoteEvent = Instance.new("UnreliableRemoteEvent")
local remoteFunction = Instance.new("RemoteFunction", Storage)
local GetDebugIdHandler = Instance.new("BindableFunction", Storage)

local originalEvent = remoteEvent.FireServer
local originalUnreliableEvent = unreliableRemoteEvent.FireServer
local originalFunction = remoteFunction.InvokeServer
local GetDebugIDInvoke = GetDebugIdHandler.Invoke

function GetDebugIdHandler.OnInvoke(obj)
    if typeof(obj) ~= "Instance" then
        return ""
    end
    local ok, id = pcall(OldDebugId, obj)
    return ok and id or ""
end

local function ThreadGetDebugId(obj)
    if typeof(obj) ~= "Instance" then
        return ""
    end
    local ok, id = pcall(GetDebugIDInvoke, GetDebugIdHandler, obj)
    if ok and id then
        return id
    end
    local fallbackOk, fallbackId = pcall(OldDebugId, obj)
    return fallbackOk and fallbackId or ""
end

local synv3 = false
if syn and identifyexecutor then
    local _, version = pcall(identifyexecutor)
    if type(version) == "string" and version:sub(1, 2) == "v3" then
        synv3 = true
    end
end

xpcall(function()
    if isfile and readfile and isfolder and makefolder then
        local cachedconfigs = isfile("SimpleSpy//Settings.json") and jsond(readfile("SimpleSpy//Settings.json"))

        if type(cachedconfigs) == "table" then
            for i, v in next, realconfigs do
                if cachedconfigs[i] == nil then
                    cachedconfigs[i] = v
                end
            end
            realconfigs = cachedconfigs
        end

        if not isfolder("SimpleSpy") then
            makefolder("SimpleSpy")
        end
        if not isfolder("SimpleSpy//Assets") then
            makefolder("SimpleSpy//Assets")
        end
        if not isfile("SimpleSpy//Settings.json") then
            writefile("SimpleSpy//Settings.json", jsone(realconfigs))
        end

        configsmetatable.__newindex = function(self, index, newindex)
            realconfigs[index] = newindex
            pcall(writefile, "SimpleSpy//Settings.json", jsone(realconfigs))
        end
    else
        configsmetatable.__newindex = function(self, index, newindex)
            realconfigs[index] = newindex
        end
    end
end, function(err)
    ErrorPrompt(("An error has occured: (%s)"):format(rawtostring(err)))
end)

local function logthread(thread)
    if type(thread) == "thread" then
        insert(running_threads, thread)
    end
end

local function getMaxRemotes()
    local max = getgenv().SIMPLESPYCONFIG_MaxRemotes
    if type(max) ~= "number" or max ~= max or floor(max) ~= max or max < 1 then
        return 500
    end
    return max
end

--- Prevents remote spam from causing lag
function clean()
    local max = getMaxRemotes()
    if #remoteLogs > max then
        local overflow = #remoteLogs - max
        for _ = 1, overflow do
            local oldest = remoteLogs[#remoteLogs]
            remove(remoteLogs, #remoteLogs)
            if type(oldest) == "table" then
                if typeof(oldest[1]) == "RBXScriptConnection" then
                    pcall(function()
                        oldest[1]:Disconnect()
                    end)
                end
                if typeof(oldest[2]) == "Instance" then
                    for idx, logEntry in next, logs do
                        if logEntry.Log == oldest[2] then
                            if selected == logEntry then
                                selected = nil
                            end
                            remove(logs, idx)
                            break
                        end
                    end
                    pcall(function()
                        oldest[2]:Destroy()
                    end)
                end
            end
        end
    end
end

local function ThreadIsNotDead(thread)
    return type(thread) == "thread" and status(thread) ~= "dead"
end

--- Scales the ToolTip to fit containing text
function scaleToolTip()
    if not TextService then
        return
    end
    local size = TextService:GetTextSize(TextLabel.Text, TextLabel.TextSize, TextLabel.Font, Vector2.new(196, math.huge))
    TextLabel.Size = UDim2.new(0, size.X, 0, size.Y)
    ToolTip.Size = UDim2.new(0, size.X + 4, 0, size.Y + 4)
end

--- Executed when the toggle button (the SimpleSpy logo) is hovered over
function onToggleButtonHover()
    if not toggle then
        TweenService:Create(Simple, TweenInfo.new(0.5), { TextColor3 = Color3.fromRGB(252, 51, 51) }):Play()
    else
        TweenService:Create(Simple, TweenInfo.new(0.5), { TextColor3 = Color3.fromRGB(68, 206, 91) }):Play()
    end
end

--- Executed when the toggle button is unhovered over
function onToggleButtonUnhover()
    TweenService:Create(Simple, TweenInfo.new(0.5), { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
end

--- Executed when the X button is hovered over
function onXButtonHover()
    TweenService:Create(CloseButton, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(255, 60, 60) }):Play()
end

--- Executed when the X button is unhovered over
function onXButtonUnhover()
    TweenService:Create(CloseButton, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(37, 36, 38) }):Play()
end

--- Toggles the remote spy method (when button clicked)
function onToggleButtonClick()
    if toggle then
        TweenService:Create(Simple, TweenInfo.new(0.5), { TextColor3 = Color3.fromRGB(252, 51, 51) }):Play()
    else
        TweenService:Create(Simple, TweenInfo.new(0.5), { TextColor3 = Color3.fromRGB(68, 206, 91) }):Play()
    end
    toggleSpyMethod()
end

--- Reconnects bringBackOnResize if the current viewport changes and also connects it initially
function connectResize()
    if not workspace.CurrentCamera then
        workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
    end
    local lastCam = workspace.CurrentCamera and workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(bringBackOnResize)
    insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        if lastCam then
            lastCam:Disconnect()
            lastCam = nil
        end
        if workspace.CurrentCamera then
            lastCam = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(bringBackOnResize)
        end
    end))
end

--- Brings gui back if it gets lost offscreen (connected to the camera viewport changing)
function bringBackOnResize()
    validateSize()
    if sideClosed then
        minimizeSize()
    else
        maximizeSize()
    end
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end
    local currentX = Background.AbsolutePosition.X
    local currentY = Background.AbsolutePosition.Y
    local viewportSize = cam.ViewportSize
    local maxX = math.max(0, viewportSize.X - (sideClosed and 131 or Background.AbsoluteSize.X))
    local maxY = math.max(0, viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y)
    currentX = math.clamp(currentX, 0, maxX)
    currentY = math.clamp(currentY, 0, maxY)
    TweenService:Create(Background, TweenInfo.new(0.1), { Position = UDim2.new(0, currentX, 0, currentY) }):Play()
end

--- Drags gui (so long as mouse is held down)
function onBarInput(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local lastPos = UserInputService:GetMouseLocation()
        local mainPos = Background.AbsolutePosition
        local offset = mainPos - lastPos
        local currentPos = offset + lastPos
        if not connections["drag"] then
            connections["drag"] = RunService.RenderStepped:Connect(function()
                local cam = workspace.CurrentCamera
                if not cam then
                    return
                end
                local newPos = UserInputService:GetMouseLocation()
                if newPos ~= lastPos then
                    local currentX = (offset + newPos).X
                    local currentY = (offset + newPos).Y
                    local viewportSize = cam.ViewportSize
                    local limitX = math.max(0, viewportSize.X - (sideClosed and 131 or TopBar.AbsoluteSize.X))
                    local limitY = math.max(0, viewportSize.Y - (closed and 19 or Background.AbsoluteSize.Y) - GuiInset.Y)
                    currentX = math.clamp(currentX, 0, limitX)
                    currentY = math.clamp(currentY, 0, limitY)
                    currentPos = Vector2.new(currentX, currentY)
                    lastPos = newPos
                    TweenService:Create(Background, TweenInfo.new(0.1), { Position = UDim2.new(0, currentPos.X, 0, currentPos.Y) }):Play()
                end
            end)
        end
        insert(connections, UserInputService.InputEnded:Connect(function(inputE)
            if input == inputE then
                if connections["drag"] then
                    connections["drag"]:Disconnect()
                    connections["drag"] = nil
                end
            end
        end))
    end
end

--- Fades out the table of elements (and makes them invisible), returns a function to make them visible again
function fadeOut(elements)
    local data = {}
    for _, v in next, elements do
        if typeof(v) == "Instance" and v:IsA("GuiObject") and v.Visible then
            spawn(function()
                data[v] = {
                    BackgroundTransparency = v.BackgroundTransparency
                }
                TweenService:Create(v, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
                if v:IsA("TextBox") or v:IsA("TextButton") or v:IsA("TextLabel") then
                    data[v].TextTransparency = v.TextTransparency
                    TweenService:Create(v, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
                elseif v:IsA("ImageButton") or v:IsA("ImageLabel") then
                    data[v].ImageTransparency = v.ImageTransparency
                    TweenService:Create(v, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
                end
                delay(0.5, function()
                    if not v or not v.Parent then
                        return
                    end
                    v.Visible = false
                    if type(data[v]) == "table" then
                        for prop, val in next, data[v] do
                            v[prop] = val
                        end
                    end
                    data[v] = true
                end)
            end)
        end
    end
    return function()
        for elem, saved in next, data do
            if typeof(elem) == "Instance" and elem:IsA("GuiObject") then
                spawn(function()
                    local targetBg = (type(saved) == "table" and saved.BackgroundTransparency) or elem.BackgroundTransparency
                    elem.BackgroundTransparency = 1
                    TweenService:Create(elem, TweenInfo.new(0.5), { BackgroundTransparency = targetBg }):Play()
                    if elem:IsA("TextBox") or elem:IsA("TextButton") or elem:IsA("TextLabel") then
                        local targetTxt = (type(saved) == "table" and saved.TextTransparency) or elem.TextTransparency
                        elem.TextTransparency = 1
                        TweenService:Create(elem, TweenInfo.new(0.5), { TextTransparency = targetTxt }):Play()
                    elseif elem:IsA("ImageButton") or elem:IsA("ImageLabel") then
                        local targetImg = (type(saved) == "table" and saved.ImageTransparency) or elem.ImageTransparency
                        elem.ImageTransparency = 1
                        TweenService:Create(elem, TweenInfo.new(0.5), { ImageTransparency = targetImg }):Play()
                    end
                    elem.Visible = true
                end)
            end
        end
    end
end

--- Expands and minimizes the gui (closed is the toggle boolean)
function toggleMinimize(override)
    if (mainClosing and not override) or maximized then
        return
    end
    mainClosing = true
    closed = not closed
    if closed then
        if not sideClosed then
            toggleSideTray(true)
        end
        LeftPanel.Visible = true
        remotesFadeIn = fadeOut(LeftPanel:GetDescendants())
        TweenService:Create(LeftPanel, TweenInfo.new(0.5), { Size = UDim2.new(0, 131, 0, 0) }):Play()
        task.wait(0.5)
    else
        TweenService:Create(LeftPanel, TweenInfo.new(0.5), { Size = UDim2.new(0, 131, 0, 249) }):Play()
        task.wait(0.5)
        if remotesFadeIn then
            remotesFadeIn()
            remotesFadeIn = nil
        end
        bringBackOnResize()
    end
    mainClosing = false
end

--- Expands and minimizes the sidebar (sideClosed is the toggle boolean)
function toggleSideTray(override)
    if (sideClosing and not override) or maximized then
        return
    end
    sideClosing = true
    sideClosed = not sideClosed
    if sideClosed then
        rightFadeIn = fadeOut(RightPanel:GetDescendants())
        task.wait(0.5)
        minimizeSize(0.5)
        task.wait(0.5)
        RightPanel.Visible = false
    else
        if closed then
            toggleMinimize(true)
        end
        RightPanel.Visible = true
        maximizeSize(0.5)
        task.wait(0.5)
        if rightFadeIn then
            rightFadeIn()
        end
        bringBackOnResize()
    end
    sideClosing = false
end

--- Expands code box to fit screen for more convenient viewing
function toggleMaximize()
    if not sideClosed and not maximized then
        maximized = true
        local disable = Instance.new("TextButton")
        local prevSize = UDim2.new(0, CodeBox.AbsoluteSize.X, 0, CodeBox.AbsoluteSize.Y)
        local prevPos = UDim2.new(0, CodeBox.AbsolutePosition.X, 0, CodeBox.AbsolutePosition.Y)
        disable.Size = UDim2.new(1, 0, 1, 0)
        disable.BackgroundColor3 = Color3.new()
        disable.BorderSizePixel = 0
        disable.Text = ""
        disable.ZIndex = 3
        disable.BackgroundTransparency = 1
        disable.AutoButtonColor = false
        disable.Parent = SimpleSpy3
        CodeBox.ZIndex = 4
        CodeBox.Position = prevPos
        CodeBox.Size = prevSize
        TweenService:Create(CodeBox, TweenInfo.new(0.5), { Size = UDim2.new(0.5, 0, 0.5, 0), Position = UDim2.new(0.25, 0, 0.25, 0) }):Play()
        TweenService:Create(disable, TweenInfo.new(0.5), { BackgroundTransparency = 0.5 }):Play()
        local conn
        conn = disable.MouseButton1Click:Connect(function()
            local mouseLoc = UserInputService:GetMouseLocation()
            if mouseLoc.Y + GuiInset.Y >= CodeBox.AbsolutePosition.Y and mouseLoc.Y + GuiInset.Y <= CodeBox.AbsolutePosition.Y + CodeBox.AbsoluteSize.Y and mouseLoc.X >= CodeBox.AbsolutePosition.X and mouseLoc.X <= CodeBox.AbsolutePosition.X + CodeBox.AbsoluteSize.X then
                return
            end
            if conn then
                conn:Disconnect()
            end
            TweenService:Create(CodeBox, TweenInfo.new(0.5), { Size = prevSize, Position = prevPos }):Play()
            TweenService:Create(disable, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
            task.wait(0.5)
            disable:Destroy()
            CodeBox.Size = UDim2.new(1, 0, 0.5, 0)
            CodeBox.Position = UDim2.new(0, 0, 0, 0)
            CodeBox.ZIndex = 0
            maximized = false
        end)
    end
end

--- Checks if cursor is within resize range
function isInResizeRange(p)
    local relativeP = p - Background.AbsolutePosition
    local range = 5
    if relativeP.X >= TopBar.AbsoluteSize.X - range and relativeP.Y >= Background.AbsoluteSize.Y - range
        and relativeP.X <= TopBar.AbsoluteSize.X and relativeP.Y <= Background.AbsoluteSize.Y then
        return true, "B"
    elseif relativeP.X >= TopBar.AbsoluteSize.X - range and relativeP.X <= Background.AbsoluteSize.X then
        return true, "X"
    elseif relativeP.Y >= Background.AbsoluteSize.Y - range and relativeP.Y <= Background.AbsoluteSize.Y then
        return true, "Y"
    end
    return false
end

--- Checks if cursor is within dragging range
function isInDragRange(p)
    local relativeP = p - Background.AbsolutePosition
    local topbarAS = TopBar.AbsoluteSize
    return (relativeP.X <= topbarAS.X - CloseButton.AbsoluteSize.X * 3 and relativeP.X >= 0 and relativeP.Y <= topbarAS.Y and relativeP.Y >= 0) or false
end

--- Called when mouse enters SimpleSpy
local customCursor = Create("ImageLabel", { Parent = SimpleSpy3, Visible = false, Size = UDim2.fromOffset(200, 200), ZIndex = 1e9, BackgroundTransparency = 1, Image = "" })
function mouseEntered()
    local con = connections["SIMPLESPY_CURSOR"]
    if con then
        con:Disconnect()
        connections["SIMPLESPY_CURSOR"] = nil
    end
    connections["SIMPLESPY_CURSOR"] = RunService.RenderStepped:Connect(function()
        UserInputService.MouseIconEnabled = not mouseInGui
        customCursor.Visible = mouseInGui
        if mouseInGui and getgenv().SimpleSpyExecuted then
            local mouseLocation = UserInputService:GetMouseLocation() - GuiInset
            customCursor.Position = UDim2.fromOffset(mouseLocation.X - customCursor.AbsoluteSize.X / 2, mouseLocation.Y - customCursor.AbsoluteSize.Y / 2)
            local inRange, resizeType = isInResizeRange(mouseLocation)
            if inRange and not closed then
                if not sideClosed then
                    customCursor.Image = resizeType == "B" and "rbxassetid://6065821980" or resizeType == "X" and "rbxassetid://6065821086" or resizeType == "Y" and "rbxassetid://6065821596" or "rbxassetid://6065775281"
                elseif resizeType == "Y" or resizeType == "B" then
                    customCursor.Image = "rbxassetid://6065821596"
                end
            elseif customCursor.Image ~= "rbxassetid://6065775281" then
                customCursor.Image = "rbxassetid://6065775281"
            end
        else
            if connections["SIMPLESPY_CURSOR"] then
                connections["SIMPLESPY_CURSOR"]:Disconnect()
                connections["SIMPLESPY_CURSOR"] = nil
            end
        end
    end)
end

--- Adjusts the ui elements to the 'Maximized' size
function maximizeSize(speed)
    speed = speed or 0.05
    TweenService:Create(LeftPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(RightPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(Background.AbsoluteSize.X - LeftPanel.AbsoluteSize.X, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(TopBar, TweenInfo.new(speed), { Size = UDim2.fromOffset(Background.AbsoluteSize.X, TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(ScrollingFrame, TweenInfo.new(speed), { Size = UDim2.fromOffset(Background.AbsoluteSize.X - LeftPanel.AbsoluteSize.X, 110), Position = UDim2.fromOffset(0, Background.AbsoluteSize.Y - 119 - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(CodeBox, TweenInfo.new(speed), { Size = UDim2.fromOffset(Background.AbsoluteSize.X - LeftPanel.AbsoluteSize.X, Background.AbsoluteSize.Y - 119 - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(LogList, TweenInfo.new(speed), { Size = UDim2.fromOffset(LogList.AbsoluteSize.X, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y - 18) }):Play()
end

--- Adjusts the ui elements to close the side
function minimizeSize(speed)
    speed = speed or 0.05
    TweenService:Create(LeftPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(RightPanel, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(TopBar, TweenInfo.new(speed), { Size = UDim2.fromOffset(LeftPanel.AbsoluteSize.X, TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(ScrollingFrame, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, 119), Position = UDim2.fromOffset(0, Background.AbsoluteSize.Y - 119 - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(CodeBox, TweenInfo.new(speed), { Size = UDim2.fromOffset(0, Background.AbsoluteSize.Y - 119 - TopBar.AbsoluteSize.Y) }):Play()
    TweenService:Create(LogList, TweenInfo.new(speed), { Size = UDim2.fromOffset(LogList.AbsoluteSize.X, Background.AbsoluteSize.Y - TopBar.AbsoluteSize.Y - 18) }):Play()
end

--- Ensures size is within screensize limitations
function validateSize()
    local x, y = Background.AbsoluteSize.X, Background.AbsoluteSize.Y
    local cam = workspace.CurrentCamera
    if cam then
        local screenSize = cam.ViewportSize
        if x + Background.AbsolutePosition.X > screenSize.X then
            x = math.max(450, screenSize.X - Background.AbsolutePosition.X)
        end
        if y + Background.AbsolutePosition.Y > screenSize.Y then
            y = math.max(268, screenSize.Y - Background.AbsolutePosition.Y)
        end
    end
    Background.Size = UDim2.fromOffset(math.max(450, x), math.max(268, y))
end

--- Called on user input while mouse in 'Background' frame
function backgroundUserInput(input)
    local mousePos = UserInputService:GetMouseLocation() - GuiInset
    local inResizeRange, resizeType = isInResizeRange(mousePos)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and inResizeRange then
        local lastPos = UserInputService:GetMouseLocation()
        local offset = Background.AbsoluteSize - lastPos
        local currentPos = lastPos + offset
        if not connections["SIMPLESPY_RESIZE"] then
            connections["SIMPLESPY_RESIZE"] = RunService.RenderStepped:Connect(function()
                local newPos = UserInputService:GetMouseLocation()
                if newPos ~= lastPos then
                    local currentX = math.max(450, (newPos + offset).X)
                    local currentY = math.max(268, (newPos + offset).Y)
                    currentPos = Vector2.new(currentX, currentY)
                    Background.Size = UDim2.fromOffset(
                        (not sideClosed and not closed and (resizeType == "X" or resizeType == "B")) and currentPos.X or Background.AbsoluteSize.X,
                        (not closed and (resizeType == "Y" or resizeType == "B")) and currentPos.Y or Background.AbsoluteSize.Y
                    )
                    validateSize()
                    if sideClosed then
                        minimizeSize()
                    else
                        maximizeSize()
                    end
                    lastPos = newPos
                end
            end)
        end
        insert(connections, UserInputService.InputEnded:Connect(function(inputE)
            if input == inputE then
                if connections["SIMPLESPY_RESIZE"] then
                    connections["SIMPLESPY_RESIZE"]:Disconnect()
                    connections["SIMPLESPY_RESIZE"] = nil
                end
            end
        end))
    elseif isInDragRange(mousePos) then
        onBarInput(input)
    end
end

--- Gets the player an instance is descended from
function getPlayerFromInstance(instance)
    if typeof(instance) ~= "Instance" or not Players then
        return nil
    end
    for _, v in next, Players:GetPlayers() do
        if v.Character and (instance:IsDescendantOf(v.Character) or instance == v.Character) then
            return v
        end
    end
    return nil
end

--- Runs on MouseButton1Click of an event frame
function eventSelect(frame)
    if selected and selected.Log then
        if selected.Button then
            spawn(function()
                if selected.Button and selected.Button.Parent then
                    TweenService:Create(selected.Button, TweenInfo.new(0.5), { BackgroundColor3 = Color3.fromRGB(0, 0, 0) }):Play()
                end
            end)
        end
        selected = nil
    end
    for _, v in next, logs do
        if frame == v.Log then
            selected = v
            break
        end
    end
    if selected and selected.Log then
        spawn(function()
            if frame and frame.Button and frame.Button.Parent then
                TweenService:Create(frame.Button, TweenInfo.new(0.5), { BackgroundColor3 = Color3.fromRGB(92, 126, 229) }):Play()
            end
        end)
        if codebox and codebox.setRaw then
            codebox:setRaw(selected.GenScript or "")
        end
    end
    if sideClosed then
        toggleSideTray()
    end
end

--- Updates the canvas size to fit the current amount of function buttons
function updateFunctionCanvas()
    ScrollingFrame.CanvasSize = UDim2.fromOffset(UIGridLayout.AbsoluteContentSize.X, UIGridLayout.AbsoluteContentSize.Y)
end

--- Updates the canvas size to fit the amount of current remotes
function updateRemoteCanvas()
    LogList.CanvasSize = UDim2.fromOffset(UIListLayout.AbsoluteContentSize.X, UIListLayout.AbsoluteContentSize.Y)
end

--- Allows for toggling of the tooltip and easy setting of description
function makeToolTip(enable, text)
    if enable and text then
        if ToolTip.Visible then
            ToolTip.Visible = false
            local tooltip = connections["ToolTip"]
            if tooltip then
                tooltip:Disconnect()
                connections["ToolTip"] = nil
            end
        end
        local first = true
        connections["ToolTip"] = RunService.RenderStepped:Connect(function()
            local cam = workspace.CurrentCamera
            if not cam then
                return
            end
            local MousePos = UserInputService:GetMouseLocation()
            local topLeft = MousePos + Vector2.new(20, -15)
            local bottomRight = topLeft + ToolTip.AbsoluteSize
            local ViewportSize = cam.ViewportSize

            if topLeft.X < 0 then
                topLeft = Vector2.new(0, topLeft.Y)
            elseif bottomRight.X > ViewportSize.X then
                topLeft = Vector2.new(ViewportSize.X - ToolTip.AbsoluteSize.X, topLeft.Y)
            end
            if topLeft.Y < 0 then
                topLeft = Vector2.new(topLeft.X, 0)
            elseif bottomRight.Y > ViewportSize.Y - 35 then
                topLeft = Vector2.new(topLeft.X, ViewportSize.Y - ToolTip.AbsoluteSize.Y - 35)
            end
            if topLeft.X <= MousePos.X and topLeft.Y <= MousePos.Y then
                topLeft = Vector2.new(MousePos.X - ToolTip.AbsoluteSize.X - 2, MousePos.Y - ToolTip.AbsoluteSize.Y - 2)
            end
            if first then
                ToolTip.Position = UDim2.fromOffset(topLeft.X, topLeft.Y)
                first = false
            else
                ToolTip:TweenPosition(UDim2.fromOffset(topLeft.X, topLeft.Y), "Out", "Linear", 0.1)
            end
        end)
        TextLabel.Text = tostring(text)
        TextLabel.TextScaled = true
        ToolTip.Visible = true
    else
        if ToolTip.Visible then
            ToolTip.Visible = false
        end
        local tooltip = connections["ToolTip"]
        if tooltip then
            tooltip:Disconnect()
            connections["ToolTip"] = nil
        end
    end
end

--- Creates new function button (below codebox)
function newButton(name, description, onClick)
    local FunctionTemplate = Create("Frame", { Name = "FunctionTemplate", Parent = ScrollingFrame, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.new(0, 117, 0, 23) })
    local ColorBar = Create("Frame", { Name = "ColorBar", Parent = FunctionTemplate, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.new(0, 7, 0, 10), Size = UDim2.new(0, 7, 0, 18), ZIndex = 3 })
    local Text = Create("TextLabel", { Text = name, Name = "Text", Parent = FunctionTemplate, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 19, 0, 10), Size = UDim2.new(0, 69, 0, 18), ZIndex = 2, Font = Enum.Font.SourceSans, TextColor3 = Color3.new(1, 1, 1), TextSize = 14, TextStrokeColor3 = Color3.new(0.145098, 0.141176, 0.14902), TextXAlignment = Enum.TextXAlignment.Left })
    local Button = Create("TextButton", { Name = "Button", Parent = FunctionTemplate, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.69999998807907, BorderColor3 = Color3.new(1, 1, 1), Position = UDim2.new(0, 7, 0, 10), Size = UDim2.new(0, 80, 0, 18), AutoButtonColor = false, Font = Enum.Font.SourceSans, Text = "", TextColor3 = Color3.new(0, 0, 0), TextSize = 14 })

    insert(connections, Button.MouseEnter:Connect(function()
        local desc = type(description) == "function" and description() or tostring(description or "")
        makeToolTip(true, desc)
    end))
    insert(connections, Button.MouseLeave:Connect(function()
        makeToolTip(false)
    end))
    insert(connections, FunctionTemplate.AncestryChanged:Connect(function()
        if not FunctionTemplate.Parent then
            makeToolTip(false)
        end
    end))
    insert(connections, Button.MouseButton1Click:Connect(function(...)
        logthread(running())
        onClick(FunctionTemplate, Text, ColorBar, Button, ...)
    end))
    updateFunctionCanvas()
    return FunctionTemplate, Text, ColorBar, Button
end

--- Adds new Remote to logs
function newRemote(remoteType, data)
    if logsStopped then
        return
    end
    if type(data) ~= "table" or typeof(data.remote) ~= "Instance" then
        return
    end
    if layoutOrderNum < 1 then
        layoutOrderNum = 999999999
    end
    local remote = data.remote
    local callingscript = data.callingscript
    local isBlocked = not not data.blocked

    local RemoteTemplate = Create("Frame", { LayoutOrder = layoutOrderNum, Name = "RemoteTemplate", Parent = LogList, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.new(0, 117, 0, 27) })
    Create("Frame", { Name = "ColorBar", Parent = RemoteTemplate, BackgroundColor3 = (remoteType == "event" and Color3.fromRGB(255, 242, 0)) or Color3.fromRGB(99, 86, 245), BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 1), Size = UDim2.new(0, 7, 0, 18), ZIndex = 2 })
    Create("TextLabel", { TextTruncate = Enum.TextTruncate.AtEnd, Name = "Text", Parent = RemoteTemplate, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 1), Size = UDim2.new(0, 105, 0, 18), ZIndex = 2, Font = Enum.Font.SourceSans, Text = tostring(remote.Name), TextColor3 = Color3.new(1, 1, 1), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
    local Button = Create("TextButton", { Name = "Button", Parent = RemoteTemplate, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.75, BorderColor3 = Color3.new(1, 1, 1), Position = UDim2.new(0, 0, 0, 1), Size = UDim2.new(0, 117, 0, 18), AutoButtonColor = false, Font = Enum.Font.SourceSans, Text = "", TextColor3 = Color3.new(0, 0, 0), TextSize = 14 })

    local log = {
        Name = remote.Name,
        Function = data.infofunc or "--Function Info is disabled",
        Remote = remote,
        DebugId = data.id,
        metamethod = data.metamethod,
        args = data.args or {},
        Log = RemoteTemplate,
        Button = Button,
        Blocked = isBlocked,
        Source = callingscript,
        returnvalue = data.returnvalue,
        GenScript = "-- Generating, please wait...\n-- (If this message persists, the remote args are likely extremely long)"
    }

    logs[#logs + 1] = log
    local connect = Button.MouseButton1Click:Connect(function()
        logthread(running())
        eventSelect(RemoteTemplate)
        log.GenScript = genScript(log.Remote, log.args)
        if log.Blocked then
            log.GenScript = "-- THIS REMOTE WAS PREVENTED FROM FIRING TO THE SERVER BY SIMPLESPY\n\n" .. log.GenScript
        end
        if selected == log and RemoteTemplate and RemoteTemplate.Parent then
            eventSelect(RemoteTemplate)
        end
    end)
    layoutOrderNum -= 1
    insert(remoteLogs, 1, { connect, RemoteTemplate })
    clean()
    updateRemoteCanvas()
end

--- Generates a script from the provided arguments
function genScript(remote, args)
    if typeof(remote) ~= "Instance" then
        return "-- Invalid remote instance"
    end
    args = type(args) == "table" and args or {}
    prevTables = {}
    local gen = ""
    local hasLazyFix = LazyFix and type(LazyFix.Convert) == "function" and type(LazyFix.ConvertKnown) == "function"

    if #args > 0 then
        xpcall(function()
            if hasLazyFix then
                gen = "local args = " .. LazyFix.Convert(args, true) .. "\n"
            else
                gen = "local args = " .. t2s(args) .. "\n"
            end
        end, function(err)
            gen ..= "-- An error has occured:\n--" .. rawtostring(err) .. "\n-- TableToString failure! Reverting to legacy functionality (results may vary)\nlocal args = {"
            xpcall(function()
                for i, v in next, args do
                    local keyStr
                    if type(i) == "string" then
                        keyStr = '["' .. i .. '"]'
                    elseif typeof(i) == "Instance" then
                        keyStr = "[game." .. i:GetFullName() .. "]"
                    elseif type(i) == "userdata" then
                        keyStr = "[" .. format("nil --[[%s]]", typeof(i)) .. "]"
                    else
                        keyStr = "[object]"
                    end

                    local valStr
                    if type(v) == "string" then
                        valStr = '"' .. v .. '"'
                    elseif typeof(v) == "Instance" then
                        valStr = "game." .. v:GetFullName()
                    elseif type(v) == "userdata" then
                        valStr = format("nil --[[%s]]", typeof(v))
                    else
                        valStr = "object"
                    end
                    gen ..= "\n    " .. keyStr .. " = " .. valStr .. ","
                end
                gen ..= "\n}\n\n"
            end, function()
                gen ..= "}\n-- Legacy tableToString failure! Unable to decompile."
            end)
        end)

        local okDesc, isDesc = pcall(function()
            return remote:IsDescendantOf(game)
        end)
        if okDesc and not isDesc and not getnilrequired then
            gen = "function getNil(name,class) for _,v in next, getnilinstances()do if v.ClassName==class and v.Name==name then return v;end end end\n\n" .. gen
        end

        local remotePath = hasLazyFix and LazyFix.ConvertKnown("Instance", remote) or i2p(remote, generation[ThreadGetDebugId(remote)])
        if remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
            gen ..= remotePath .. ":FireServer(unpack(args))"
        elseif remote:IsA("RemoteFunction") then
            gen ..= remotePath .. ":InvokeServer(unpack(args))"
        end
    else
        local remotePath = hasLazyFix and LazyFix.ConvertKnown("Instance", remote) or i2p(remote, generation[ThreadGetDebugId(remote)])
        if remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
            gen ..= remotePath .. ":FireServer()"
        elseif remote:IsA("RemoteFunction") then
            gen ..= remotePath .. ":InvokeServer()"
        end
    end
    prevTables = {}
    return gen
end

local CustomGeneration = {
    Vector3 = (function()
        local temp = {}
        for i, v in next, Vector3 do
            if type(v) == "vector" then
                temp[v] = `Vector3.{i}`
            end
        end
        return temp
    end)(),
    Vector2 = (function()
        local temp = {}
        for i, v in next, Vector2 do
            if type(v) == "userdata" then
                temp[v] = `Vector2.{i}`
            end
        end
        return temp
    end)(),
    CFrame = {
        [CFrame.identity] = "CFrame.identity"
    }
}

local number_table = {
    ["inf"] = "math.huge",
    ["-inf"] = "-math.huge",
    ["nan"] = "0/0"
}

local ufunctions
ufunctions = {
    TweenInfo = function(u)
        return `TweenInfo.new({u.Time}, {u.EasingStyle}, {u.EasingDirection}, {u.RepeatCount}, {u.Reverses}, {u.DelayTime})`
    end,
    Ray = function(u)
        local Vector3tostring = ufunctions["Vector3"]
        return `Ray.new({Vector3tostring(u.Origin)}, {Vector3tostring(u.Direction)})`
    end,
    BrickColor = function(u)
        return `BrickColor.new({u.Number})`
    end,
    NumberRange = function(u)
        return `NumberRange.new({u.Min}, {u.Max})`
    end,
    Region3 = function(u)
        local center = u.CFrame.Position
        local halfSize = u.Size / 2
        local Vector3tostring = ufunctions["Vector3"]
        return `Region3.new({Vector3tostring(center - halfSize)}, {Vector3tostring(center + halfSize)})`
    end,
    Faces = function(u)
        local faces = {}
        if u.Top then insert(faces, "Enum.NormalId.Top") end
        if u.Bottom then insert(faces, "Enum.NormalId.Bottom") end
        if u.Left then insert(faces, "Enum.NormalId.Left") end
        if u.Right then insert(faces, "Enum.NormalId.Right") end
        if u.Back then insert(faces, "Enum.NormalId.Back") end
        if u.Front then insert(faces, "Enum.NormalId.Front") end
        return `Faces.new({table.concat(faces, ", ")})`
    end,
    EnumItem = function(u)
        return tostring(u)
    end,
    Enums = function(u)
        return "Enum"
    end,
    Enum = function(u)
        return `Enum.{u}`
    end,
    Vector3 = function(u)
        return CustomGeneration.Vector3[u] or `Vector3.new({u})`
    end,
    Vector2 = function(u)
        return CustomGeneration.Vector2[u] or `Vector2.new({u})`
    end,
    CFrame = function(u)
        return CustomGeneration.CFrame[u] or `CFrame.new({table.concat({ u:GetComponents() }, ", ")})`
    end,
    PathWaypoint = function(u)
        return `PathWaypoint.new({ufunctions["Vector3"](u.Position)}, {u.Action}, "{u.Label}")`
    end,
    UDim = function(u)
        return `UDim.new({u})`
    end,
    UDim2 = function(u)
        return `UDim2.new({u})`
    end,
    Rect = function(u)
        local Vector2tostring = ufunctions["Vector2"]
        return `Rect.new({Vector2tostring(u.Min)}, {Vector2tostring(u.Max)})`
    end,
    Color3 = function(u)
        return `Color3.new({u.R}, {u.G}, {u.B})`
    end,
    RBXScriptSignal = function()
        return "RBXScriptSignal --[[RBXScriptSignal's are not supported]]"
    end,
    RBXScriptConnection = function()
        return "RBXScriptConnection --[[RBXScriptConnection's are not supported]]"
    end,
}

local typeofv2sfunctions = {
    number = function(v)
        local numberStr = tostring(v)
        return number_table[numberStr] or numberStr
    end,
    boolean = function(v)
        return tostring(v)
    end,
    string = function(v, l)
        return formatstr(v, l)
    end,
    ["function"] = function(v)
        return f2s(v)
    end,
    table = function(v, l, p, n, vtv, i, pt, path, tables, tI)
        return t2s(v, l, p, n, vtv, i, pt, path, tables, tI)
    end,
    Instance = function(v)
        local DebugId = ThreadGetDebugId(v)
        return i2p(v, generation[DebugId])
    end,
    userdata = function(v)
        if configs.advancedinfo and getrawmetatable then
            return getrawmetatable(v) and "newproxy(true)" or "newproxy(false)"
        end
        return "newproxy(true)"
    end
}

local typev2sfunctions = {
    userdata = function(v, vtypeof)
        if ufunctions[vtypeof] then
            return ufunctions[vtypeof](v)
        end
        return `{vtypeof}({rawtostring(v)}) --[[Generation Failure]]`
    end,
    vector = ufunctions["Vector3"]
}

function v2s(v, l, p, n, vtv, i, pt, path, tables, tI)
    local vtypeof = typeof(v)
    local vtypeoffunc = typeofv2sfunctions[vtypeof]
    local vtypefunc = typev2sfunctions[type(v)]
    if not tI then
        tI = { 0 }
    else
        tI[1] += 1
    end

    if vtypeoffunc then
        return vtypeoffunc(v, l, p, n, vtv, i, pt, path, tables, tI)
    elseif vtypefunc then
        return vtypefunc(v, vtypeof)
    end
    return `{vtypeof}({rawtostring(v)}) --[[Generation Failure]]`
end

--- value-to-variable
function v2v(t)
    topstr = ""
    bottomstr = ""
    getnilrequired = false
    local ret = ""
    local count = 1
    if type(t) ~= "table" then
        return ""
    end
    for i, v in next, t do
        if type(i) == "string" and i:match("^[%a_][%w_]*$") then
            ret ..= "local " .. i .. " = " .. v2s(v, nil, nil, i, true) .. "\n"
        elseif rawtostring(i):match("^[%a_][%w_]*$") then
            local varName = lower(rawtostring(i)) .. "_" .. rawtostring(count)
            ret ..= "local " .. varName .. " = " .. v2s(v, nil, nil, varName, true) .. "\n"
        else
            local varName = type(v) .. "_" .. rawtostring(count)
            ret ..= "local " .. varName .. " = " .. v2s(v, nil, nil, varName, true) .. "\n"
        end
        count += 1
    end
    if getnilrequired then
        topstr = "function getNil(name,class) for _,v in next, getnilinstances() do if v.ClassName==class and v.Name==name then return v;end end end\n" .. topstr
    end
    if #topstr > 0 then
        ret = topstr .. "\n" .. ret
    end
    if #bottomstr > 0 then
        ret ..= bottomstr
    end
    return ret
end

--- table-to-string
function t2s(t, l, p, n, vtv, i, pt, path, tables, tI)
    if type(t) ~= "table" then
        return v2s(t)
    end
    local globalIndex = find(getgenv(), t)
    if type(globalIndex) == "string" then
        return globalIndex
    end
    if not tI then
        tI = { 0 }
    end
    if not path then
        path = ""
    end
    if not l then
        l = 0
        tables = {}
    end
    if not p then
        p = t
    end
    for _, v in next, tables do
        if n and rawequal(v, t) then
            local _, relPath = v2p(v, p)
            bottomstr ..= "\n" .. rawtostring(n) .. rawtostring(path) .. " = " .. rawtostring(n) .. rawtostring(relPath)
            return "{} --[[DUPLICATE]]"
        end
    end
    insert(tables, t)
    local s = "{"
    local size = 0
    l += indent
    local maxTableSize = getgenv().SimpleSpyMaxTableSize or 1000
    for k, v in next, t do
        size += 1
        if size > maxTableSize then
            s ..= "\n" .. rep(" ", l) .. "-- MAXIMUM TABLE SIZE REACHED, CHANGE 'getgenv().SimpleSpyMaxTableSize' TO ADJUST MAXIMUM SIZE "
            break
        end
        if rawequal(k, t) then
            local selfKey = rawtostring(n) .. rawtostring(path)
            bottomstr ..= `\n{selfKey}[{selfKey}] = {(rawequal(v, k) and selfKey or v2s(v, l, p, n, vtv, k, t, `{path}[{selfKey}]`, tables, tI))}`
            size -= 1
            continue
        end
        local currentPath
        if type(k) == "string" and k:match("^[%a_][%w_]*$") then
            currentPath = path .. "." .. k
        else
            currentPath = path .. "[" .. v2s(k, l, p, n, vtv, k, t, path, tables, tI) .. "]"
        end
        if size % 250 == 0 then
            scheduleWait()
        end
        s ..= "\n" .. rep(" ", l) .. "[" .. v2s(k, l, p, n, vtv, k, t, currentPath, tables, tI) .. "] = " .. v2s(v, l, p, n, vtv, k, t, currentPath, tables, tI) .. ","
    end
    if #s > 1 then
        s = sub(s, 1, #s - 1)
    end
    if size > 0 then
        s ..= "\n" .. rep(" ", math.max(0, l - indent))
    end
    return s .. "}"
end

--- function-to-string
function f2s(f)
    for k, x in next, getgenv() do
        local isgucci, gpath
        if rawequal(x, f) then
            isgucci, gpath = true, ""
        elseif type(x) == "table" then
            isgucci, gpath = v2p(f, x)
        end
        if isgucci and type(k) ~= "function" then
            if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                return k .. gpath
            else
                return "getgenv()[" .. v2s(k) .. "]" .. gpath
            end
        end
    end

    if configs.funcEnabled then
        local okName, funcname = pcall(info, f, "n")
        if okName and type(funcname) == "string" and funcname:match("^[%a_][%w_]*$") then
            return `function {funcname}() end -- Function Called: {funcname}`
        end
    end
    return rawtostring(f)
end

--- instance-to-path
function i2p(inst, customgen)
    if customgen then
        return customgen
    end
    if typeof(inst) ~= "Instance" then
        return "nil"
    end
    local player = getplayer(inst)
    local parent = inst
    local out = ""
    local localPlayer = Players and Players.LocalPlayer

    if player then
        local steps = 0
        while parent and steps < 100 do
            steps += 1
            if parent == player.Character then
                if localPlayer and player == localPlayer then
                    return 'game:GetService("Players").LocalPlayer.Character' .. out
                else
                    return i2p(player) .. ".Character" .. out
                end
            end
            local pName = tostring(parent.Name)
            if pName:match("^[%a_][%w_]*$") then
                out = "." .. pName .. out
            else
                out = ":FindFirstChild(" .. formatstr(pName) .. ")" .. out
            end
            parent = parent.Parent
        end
    elseif inst ~= game then
        local steps = 0
        while parent and steps < 100 do
            steps += 1
            if parent.Parent == game then
                local pClass = tostring(parent.ClassName)
                local pName = tostring(parent.Name)
                if SafeGetService(pClass) then
                    if lower(pClass) == "workspace" then
                        return `workspace{out}`
                    else
                        return 'game:GetService("' .. pClass .. '")' .. out
                    end
                else
                    if pName:match("^[%a_][%w_]*$") then
                        return "game." .. pName .. out
                    else
                        return "game:FindFirstChild(" .. formatstr(pName) .. ")" .. out
                    end
                end
            elseif not parent.Parent then
                getnilrequired = true
                return 'getNil(' .. formatstr(tostring(parent.Name)) .. ', "' .. tostring(parent.ClassName) .. '")' .. out
            else
                local pName = tostring(parent.Name)
                if pName:match("^[%a_][%w_]*$") then
                    out = ':WaitForChild("' .. pName .. '")' .. out
                else
                    out = ":WaitForChild(" .. formatstr(pName) .. ")" .. out
                end
            end
            if localPlayer and pcall(function() return inst:IsDescendantOf(localPlayer) end) and inst:IsDescendantOf(localPlayer) then
                return 'game:GetService("Players").LocalPlayer' .. out
            end
            parent = parent.Parent
        end
    else
        return "game"
    end
    return "nil"
end

--- Gets the player an instance is descended from
function getplayer(instance)
    if typeof(instance) ~= "Instance" or not Players then
        return nil
    end
    for _, v in next, Players:GetPlayers() do
        if v.Character and (instance:IsDescendantOf(v.Character) or instance == v.Character) then
            return v
        end
    end
    return nil
end

--- value-to-path (in table)
function v2p(x, t, path, prev)
    path = path or ""
    prev = prev or {}
    if rawequal(x, t) then
        return true, ""
    end
    for _, seen in next, prev do
        if rawequal(seen, t) then
            return false, ""
        end
    end
    local nextPrev = clone(prev)
    insert(nextPrev, t)
    for i, v in next, t do
        if rawequal(v, x) then
            if type(i) == "string" and i:match("^[%a_][%w_]*$") then
                return true, path .. "." .. i
            else
                return true, path .. "[" .. v2s(i) .. "]"
            end
        end
        if type(v) == "table" then
            local found, subPath = v2p(x, v, "", nextPrev)
            if found then
                if type(i) == "string" and i:match("^[%a_][%w_]*$") then
                    return true, path .. "." .. i .. subPath
                else
                    return true, path .. "[" .. v2s(i) .. "]" .. subPath
                end
            end
        end
    end
    return false, ""
end

--- format s: string
function formatstr(s, indentation)
    indentation = indentation or 0
    local handled, reachedMax = handlespecials(s, indentation)
    return '"' .. handled .. '"' .. (reachedMax and " --[[ MAXIMUM STRING SIZE REACHED, CHANGE 'getgenv().SimpleSpyMaxStringSize' TO ADJUST MAXIMUM SIZE ]]" or "")
end

local specialstrings = {
    ["\n"] = "\\n",
    ["\t"] = "\\t",
    ["\\"] = "\\\\",
    ['"'] = '\\"'
}

function handlespecials(s, indentation)
    s = tostring(s or "")
    local maxLen = getgenv().SimpleSpyMaxStringSize or 10000
    local reachedMax = false
    if #s > maxLen then
        s = sub(s, 1, maxLen)
        reachedMax = true
    end

    local parts = {}
    local lineLen = 0
    local chunkExtra = '" ..\n' .. rep(" ", (indentation or 0) + indent) .. '"'

    for idx = 1, #s do
        local c = sub(s, idx, idx)
        local encoded
        if specialstrings[c] then
            encoded = specialstrings[c]
        else
            local b = byte(c)
            if b and (b > 126 or b < 32) then
                encoded = "\\" .. tostring(b)
            else
                encoded = c
            end
        end
        insert(parts, encoded)
        lineLen += #encoded
        if lineLen >= 100 then
            insert(parts, chunkExtra)
            lineLen = 0
        end
    end

    return table.concat(parts), reachedMax
end

--- finds script from 'src' from getinfo, returns nil if not found
function getScriptFromSrc(src)
    if type(src) ~= "string" or #src == 0 then
        return nil
    end
    local realPath
    local runningTest
    local s, e
    local match = false
    if sub(src, 1, 1) == "=" then
        realPath = game
        s = 2
    else
        runningTest = sub(src, 2, e and e - 1 or -1)
        if getnilinstances then
            for _, v in next, getnilinstances() do
                if v.Name == runningTest then
                    realPath = v
                    break
                end
            end
        end
        s = #runningTest + 1
    end
    if realPath then
        e = sub(src, s, -1):find("%.")
        local i = 0
        repeat
            i += 1
            if not e then
                runningTest = sub(src, s, -1)
                local test = realPath:FindFirstChild(runningTest)
                if test then
                    realPath = test
                end
                match = true
            else
                runningTest = sub(src, s, e)
                local test = realPath:FindFirstChild(runningTest)
                local yeOld = e
                if test then
                    realPath = test
                end
                s = e + 2
                local nextDot = sub(src, e + 2, -1):find("%.")
                e = nextDot and (nextDot + yeOld) or nil
            end
        until match or i >= 50
    end
    return realPath
end

--- schedules the provided function (and calls it with any args after)
function schedule(f, ...)
    if logsStopped then
        return
    end
    insert(scheduled, { f, ... })
end

--- yields the current thread until the scheduler gives the ok
function scheduleWait()
    local thread = running()
    insert(scheduled, {
        function()
            if status(thread) == "suspended" then
                resume(thread)
            end
        end
    })
    yield()
end

--- task scheduler for queued remote logs and serialization yields
local function taskscheduler()
    if logsStopped then
        clear(scheduled)
        return
    end
    local maxQueue = getMaxRemotes() + 100
    while #scheduled > maxQueue do
        remove(scheduled, #scheduled)
    end
    if #scheduled > 0 then
        local currentf = scheduled[1]
        remove(scheduled, 1)
        if type(currentf) == "table" and type(currentf[1]) == "function" then
            pcall(unpack, currentf)
        end
    end
end

local function tablecheck(tabletocheck, instance, id)
    if type(tabletocheck) ~= "table" then
        return false
    end
    return tabletocheck[id] or (typeof(instance) == "Instance" and tabletocheck[instance.Name])
end

function remoteHandler(data)
    if logsStopped or type(data) ~= "table" or typeof(data.remote) ~= "Instance" then
        return
    end
    if configs.autoblock then
        local id = data.id
        local now = os.clock()

        if excluding[id] then
            return
        end
        if not history[id] then
            history[id] = { badOccurances = 0, lastCall = now }
        end
        if now - history[id].lastCall < 1 then
            history[id].badOccurances += 1
            if history[id].badOccurances > 3 then
                excluding[id] = true
            end
            return
        else
            history[id].badOccurances = 0
        end
        history[id].lastCall = now
    end

    local methodName = type(data.method) == "string" and lower(data.method) or ""
    if (data.remote:IsA("RemoteEvent") or data.remote:IsA("UnreliableRemoteEvent")) and methodName == "fireserver" then
        newRemote("event", data)
    elseif data.remote:IsA("RemoteFunction") and methodName == "invokeserver" then
        newRemote("function", data)
    end
end

local newindex = function(method, originalfunction, ...)
    local firstArg = (...)
    if typeof(firstArg) == "Instance" then
        local remote = cloneref(firstArg)

        if remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction") or remote:IsA("UnreliableRemoteEvent") then
            if checkcaller and not configs.logcheckcaller and checkcaller() then
                return originalfunction(...)
            end
            local id = ThreadGetDebugId(remote)
            local blockcheck = tablecheck(blocklist, remote, id)
            if not logsStopped and not tablecheck(blacklist, remote, id) then
                local args = { select(2, ...) }
                if not IsCyclicTable(args) then
                    local infofunc, callingscript
                    if configs.funcEnabled then
                        local okInfo, f = pcall(info, 3, "f")
                        infofunc = okInfo and f or nil
                        local okCall, calling = pcall(getcallingscript)
                        callingscript = (okCall and calling) and cloneref(calling) or nil
                    end
                    local data = {
                        method = method,
                        remote = remote,
                        args = deepclone(args),
                        infofunc = infofunc,
                        callingscript = callingscript,
                        metamethod = "__index",
                        blockcheck = blockcheck,
                        id = id,
                        returnvalue = {}
                    }
                    schedule(remoteHandler, data)
                end
            end
            if blockcheck then
                return nil
            end
        end
    end
    return originalfunction(...)
end

local newnamecall = newcclosure(function(...)
    local method = getnamecallmethod and getnamecallmethod()

    if method and (method == "FireServer" or method == "fireServer" or method == "InvokeServer" or method == "invokeServer") then
        local firstArg = (...)
        if typeof(firstArg) == "Instance" then
            local remote = cloneref(firstArg)

            if IsA(remote, "RemoteEvent") or IsA(remote, "RemoteFunction") or IsA(remote, "UnreliableRemoteEvent") then
                if checkcaller and not configs.logcheckcaller and checkcaller() then
                    return originalnamecall(...)
                end
                local id = ThreadGetDebugId(remote)
                local blockcheck = tablecheck(blocklist, remote, id)
                if not logsStopped and not tablecheck(blacklist, remote, id) then
                    local args = { select(2, ...) }
                    if not IsCyclicTable(args) then
                        local infofunc, callingscript
                        if configs.funcEnabled then
                            local okInfo, f = pcall(info, 2, "f")
                            infofunc = okInfo and f or nil
                            local okCall, calling = pcall(getcallingscript)
                            callingscript = (okCall and calling) and cloneref(calling) or nil
                        end
                        local data = {
                            method = method,
                            remote = remote,
                            args = deepclone(args),
                            infofunc = infofunc,
                            callingscript = callingscript,
                            metamethod = "__namecall",
                            blockcheck = blockcheck,
                            id = id,
                            returnvalue = {}
                        }
                        schedule(remoteHandler, data)
                    end
                end
                if blockcheck then
                    return nil
                end
            end
        end
    end
    return originalnamecall(...)
end)

local newFireServer = newcclosure(function(...)
    return newindex("FireServer", originalEvent, ...)
end)

local newUnreliableFireServer = newcclosure(function(...)
    return newindex("FireServer", originalUnreliableEvent, ...)
end)

local newInvokeServer = newcclosure(function(...)
    return newindex("InvokeServer", originalFunction, ...)
end)

local function disablehooks()
    if not hooksActive then
        return
    end
    pcall(function()
        if synv3 and unhook then
            if originalnamecall then
                unhook(getrawmetatable(game).__namecall, originalnamecall)
            end
            unhook(Instance.new("RemoteEvent").FireServer, originalEvent)
            unhook(Instance.new("RemoteFunction").InvokeServer, originalFunction)
            unhook(Instance.new("UnreliableRemoteEvent").FireServer, originalUnreliableEvent)
            if restorefunction then
                if originalnamecall then restorefunction(originalnamecall) end
                restorefunction(originalEvent)
                restorefunction(originalFunction)
            end
        else
            if originalnamecall then
                if hookmetamethod then
                    hookmetamethod(game, "__namecall", originalnamecall)
                elseif hookfunction then
                    hookfunction(getrawmetatable(game).__namecall, originalnamecall)
                end
            end
            if hookfunction then
                hookfunction(Instance.new("RemoteEvent").FireServer, originalEvent)
                hookfunction(Instance.new("RemoteFunction").InvokeServer, originalFunction)
                hookfunction(Instance.new("UnreliableRemoteEvent").FireServer, originalUnreliableEvent)
            end
        end
    end)
    hooksActive = false
end

--- Toggles on and off the remote spy hooks
function toggleSpy()
    if not toggle then
        local oldnamecall
        if synv3 and hook then
            oldnamecall = hook(getrawmetatable(game).__namecall, clonefunction(newnamecall))
            originalEvent = hook(Instance.new("RemoteEvent").FireServer, clonefunction(newFireServer))
            originalFunction = hook(Instance.new("RemoteFunction").InvokeServer, clonefunction(newInvokeServer))
            originalUnreliableEvent = hook(Instance.new("UnreliableRemoteEvent").FireServer, clonefunction(newUnreliableFireServer))
        else
            if hookmetamethod then
                oldnamecall = hookmetamethod(game, "__namecall", clonefunction(newnamecall))
            elseif hookfunction then
                oldnamecall = hookfunction(getrawmetatable(game).__namecall, clonefunction(newnamecall))
            end
            if hookfunction then
                originalEvent = hookfunction(Instance.new("RemoteEvent").FireServer, clonefunction(newFireServer))
                originalFunction = hookfunction(Instance.new("RemoteFunction").InvokeServer, clonefunction(newInvokeServer))
                originalUnreliableEvent = hookfunction(Instance.new("UnreliableRemoteEvent").FireServer, clonefunction(newUnreliableFireServer))
            end
        end
        originalnamecall = originalnamecall or oldnamecall or function(...)
            return ...
        end
        hooksActive = true
    else
        disablehooks()
    end
end

--- Toggles between the two remotespy methods
function toggleSpyMethod()
    toggleSpy()
    toggle = not toggle
end

--- Shuts down the remote spy
local function shutdown()
    getgenv().SimpleSpyExecuted = false
    makeToolTip(false)
    if schedulerconnect then
        schedulerconnect:Disconnect()
        schedulerconnect = nil
    end
    for key, connection in next, connections do
        if typeof(connection) == "RBXScriptConnection" then
            pcall(function()
                connection:Disconnect()
            end)
        end
        connections[key] = nil
    end
    for _, v in next, running_threads do
        if ThreadIsNotDead(v) then
            pcall(close, v)
        end
    end
    clear(running_threads)
    clear(scheduled)
    clear(logs)
    clear(remoteLogs)
    disablehooks()
    pcall(function()
        SimpleSpy3:Destroy()
    end)
    pcall(function()
        Storage:Destroy()
    end)
    UserInputService.MouseIconEnabled = true
end

-- main
if not getgenv().SimpleSpyExecuted then
    local succeeded, err = pcall(function()
        if not RunService:IsClient() then
            error("SimpleSpy cannot run on the server!")
        end
        getgenv().SimpleSpyShutdown = shutdown
        onToggleButtonClick()
        if not hookmetamethod then
            ErrorPrompt("Simple Spy V3 will not function to it's fullest capablity due to your executor not supporting hookmetamethod.", true)
        end
        if Highlight and type(Highlight.new) == "function" then
            codebox = Highlight.new(CodeBox)
        end
        logthread(spawn(function()
            local suc, res = pcall(game.HttpGet, game, "https://raw.githubusercontent.com/78n/SimpleSpy/main/UpdateLog.lua")
            if codebox and codebox.setRaw then
                codebox:setRaw((suc and type(res) == "string" and res) or "")
            end
        end))
        getgenv().SimpleSpy = SimpleSpy
        getgenv().getNil = function(name, class)
            if not getnilinstances then
                return nil
            end
            for _, v in next, getnilinstances() do
                if v.ClassName == class and v.Name == name then
                    return v
                end
            end
            return nil
        end
        insert(connections, Background.MouseEnter:Connect(function()
            mouseInGui = true
            mouseEntered()
        end))
        insert(connections, Background.MouseLeave:Connect(function()
            mouseInGui = false
            mouseEntered()
        end))
        insert(connections, TextLabel:GetPropertyChangedSignal("Text"):Connect(scaleToolTip))
        insert(connections, MinimizeButton.MouseButton1Click:Connect(toggleMinimize))
        insert(connections, MaximizeButton.MouseButton1Click:Connect(toggleSideTray))
        insert(connections, Simple.MouseButton1Click:Connect(onToggleButtonClick))
        insert(connections, CloseButton.MouseEnter:Connect(onXButtonHover))
        insert(connections, CloseButton.MouseLeave:Connect(onXButtonUnhover))
        insert(connections, Simple.MouseEnter:Connect(onToggleButtonHover))
        insert(connections, Simple.MouseLeave:Connect(onToggleButtonUnhover))
        insert(connections, CloseButton.MouseButton1Click:Connect(shutdown))
        insert(connections, UserInputService.InputBegan:Connect(backgroundUserInput))
        connectResize()
        SimpleSpy3.Enabled = true
        logthread(spawn(function()
            task.wait(1)
            onToggleButtonUnhover()
        end))
        schedulerconnect = RunService.Heartbeat:Connect(taskscheduler)
        bringBackOnResize()
        SimpleSpy3.Parent = (gethui and gethui()) or (syn and syn.protect_gui and syn.protect_gui(SimpleSpy3)) or CoreGui
        logthread(spawn(function()
            local lp = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer
            if lp then
                local okMouse, mouseObj = pcall(function()
                    return lp:GetMouse()
                end)
                generation = {
                    [ThreadGetDebugId(lp)] = 'game:GetService("Players").LocalPlayer',
                    [okMouse and mouseObj and ThreadGetDebugId(mouseObj) or ""] = 'game:GetService("Players").LocalPlayer:GetMouse()',
                    [ThreadGetDebugId(game)] = "game",
                    [ThreadGetDebugId(workspace)] = "workspace"
                }
            end
        end))
    end)
    if succeeded then
        getgenv().SimpleSpyExecuted = true
    else
        shutdown()
        ErrorPrompt("An error has occured:\n" .. rawtostring(err))
        return
    end
else
    SimpleSpy3:Destroy()
    return
end

function SimpleSpy:newButton(name, description, onClick)
    return newButton(name, description, onClick)
end

----- ADD ONS -----
-- Copies the contents of the codebox
newButton(
    "Copy Code",
    function() return "Click to copy code" end,
    function()
        setclipboard(codebox and codebox:getString() or "")
        TextLabel.Text = "Copied successfully!"
    end
)

--- Copies the source script (that fired the remote)
newButton(
    "Copy Remote",
    function() return "Click to copy the path of the remote" end,
    function()
        if selected and selected.Remote then
            setclipboard(v2s(selected.Remote))
            TextLabel.Text = "Copied!"
        end
    end
)

-- Executes the contents of the codebox
newButton(
    "Run Code",
    function() return "Click to execute code" end,
    function()
        local Remote = selected and selected.Remote
        if Remote then
            TextLabel.Text = "Executing..."
            xpcall(function()
                local returnvalue
                local callArgs = type(selected.args) == "table" and selected.args or {}
                if Remote:IsA("RemoteEvent") or Remote:IsA("UnreliableRemoteEvent") then
                    returnvalue = Remote:FireServer(unpack(callArgs))
                elseif Remote:IsA("RemoteFunction") then
                    returnvalue = Remote:InvokeServer(unpack(callArgs))
                end

                TextLabel.Text = ("Executed successfully!\n%s"):format(v2s(returnvalue))
            end, function(err)
                TextLabel.Text = ("Execution error!\n%s"):format(rawtostring(err))
            end)
            return
        end
        TextLabel.Text = "Source not found"
    end
)

--- Gets the calling script
newButton(
    "Get Script",
    function() return "Click to copy calling script to clipboard\nWARNING: Not super reliable, nil == could not find" end,
    function()
        if selected then
            if not selected.Source and type(selected.Function) == "function" then
                local okEnv, env = pcall(getfenv, selected.Function)
                if okEnv and type(env) == "table" then
                    selected.Source = rawget(env, "script")
                end
            end
            setclipboard(v2s(selected.Source))
            TextLabel.Text = "Done!"
        end
    end
)

--- Inspects calling function information
newButton(
    "Function Info",
    function() return "Click to view calling function information" end,
    function()
        local func = selected and selected.Function
        if func then
            local typeoffunc = typeof(func)

            if typeoffunc ~= "string" then
                if codebox and codebox.setRaw then
                    codebox:setRaw("--[[Generating Function Info please wait]]")
                end
                RunService.Heartbeat:Wait()
                local lclosure = islclosure(func)
                local SourceScript
                if type(func) == "function" then
                    local okEnv, env = pcall(getfenv, func)
                    if okEnv and type(env) == "table" then
                        SourceScript = rawget(env, "script")
                    end
                end
                local CallingScript = selected.Source or nil
                local infoTbl = {
                    info = getinfo(func),
                    constants = lclosure and deepclone(getconstants(func)) or "N/A --Lua Closure expected got C Closure",
                    upvalues = deepclone(getupvalues(func)),
                    script = {
                        SourceScript = SourceScript or "nil",
                        CallingScript = CallingScript or "nil"
                    }
                }

                if configs.advancedinfo then
                    local Remote = selected.Remote

                    infoTbl["advancedinfo"] = {
                        Metamethod = selected.metamethod,
                        DebugId = {
                            SourceScriptDebugId = SourceScript and typeof(SourceScript) == "Instance" and ThreadGetDebugId(SourceScript) or "N/A",
                            CallingScriptDebugId = CallingScript and typeof(CallingScript) == "Instance" and ThreadGetDebugId(CallingScript) or "N/A",
                            RemoteDebugId = Remote and ThreadGetDebugId(Remote) or "N/A"
                        },
                        Protos = (lclosure and getprotos and getprotos(func)) or "N/A --Lua Closure expected got C Closure"
                    }

                    if Remote then
                        if Remote:IsA("RemoteFunction") then
                            infoTbl["advancedinfo"]["OnClientInvoke"] = getcallbackmember and (getcallbackmember(Remote, "OnClientInvoke") or "N/A") or "N/A --Missing function getcallbackmember"
                        elseif getconnections then
                            infoTbl["advancedinfo"]["OnClientEvents"] = {}

                            for i, v in next, getconnections(Remote.OnClientEvent) do
                                infoTbl["advancedinfo"]["OnClientEvents"][i] = {
                                    Function = v.Function or "N/A",
                                    State = v.State or "N/A"
                                }
                            end
                        end
                    end
                end
                if codebox and codebox.setRaw then
                    codebox:setRaw("--[[Converting table to string please wait]]")
                end
                selected.Function = v2v({ functionInfo = infoTbl })
            end
            if codebox and codebox.setRaw then
                codebox:setRaw("-- Calling function info\n-- Generated by the SimpleSpy V3 serializer\n\n" .. selected.Function)
            end
            TextLabel.Text = "Done! Function info generated by the SimpleSpy V3 Serializer."
        else
            TextLabel.Text = "Error! Selected function was not found."
        end
    end
)

--- Stops or resumes adding new remote logs
newButton(
    "Stop Logs",
    function()
        return format("[%s] Stop or resume logging new remotes", logsStopped and "STOPPED" or "LOGGING")
    end,
    function(_, label, colorBar)
        logsStopped = not logsStopped
        if logsStopped then
            clear(scheduled)
            if label then
                label.Text = "Resume Logs"
            end
            if colorBar then
                colorBar.BackgroundColor3 = Color3.fromRGB(252, 51, 51)
            end
            TextLabel.Text = "Logs stopped!"
        else
            if label then
                label.Text = "Stop Logs"
            end
            if colorBar then
                colorBar.BackgroundColor3 = Color3.new(1, 1, 1)
            end
            TextLabel.Text = "Logs resumed!"
        end
    end
)

--- Clears the Remote logs
newButton(
    "Clr Logs",
    function() return "Click to clear logs" end,
    function()
        TextLabel.Text = "Clearing..."
        clear(logs)
        for _, entry in next, remoteLogs do
            if type(entry) == "table" and typeof(entry[1]) == "RBXScriptConnection" then
                pcall(function()
                    entry[1]:Disconnect()
                end)
            end
        end
        clear(remoteLogs)
        clear(scheduled)
        for _, v in next, LogList:GetChildren() do
            if not v:IsA("UIListLayout") then
                v:Destroy()
            end
        end
        if codebox and codebox.setRaw then
            codebox:setRaw("")
        end
        selected = nil
        TextLabel.Text = "Logs cleared!"
    end
)

--- Excludes the selected.Log Remote from the RemoteSpy
newButton(
    "Exclude (i)",
    function() return "Click to exclude this Remote.\nExcluding a remote makes SimpleSpy ignore it, but it will continue to be usable." end,
    function()
        if selected and selected.Remote then
            blacklist[ThreadGetDebugId(selected.Remote)] = true
            TextLabel.Text = "Excluded!"
        end
    end
)

--- Excludes all Remotes that share the same name as the selected.Log remote from the RemoteSpy
newButton(
    "Exclude (n)",
    function() return "Click to exclude all remotes with this name.\nExcluding a remote makes SimpleSpy ignore it, but it will continue to be usable." end,
    function()
        if selected and selected.Name then
            blacklist[selected.Name] = true
            TextLabel.Text = "Excluded!"
        end
    end
)

--- clears blacklist
newButton(
    "Clr Blacklist",
    function() return "Click to clear the blacklist.\nExcluding a remote makes SimpleSpy ignore it, but it will continue to be usable." end,
    function()
        blacklist = {}
        TextLabel.Text = "Blacklist cleared!"
    end
)

--- Prevents the selected.Log Remote from firing the server (still logged)
newButton(
    "Block (i)",
    function() return "Click to stop this remote from firing.\nBlocking a remote won't remove it from SimpleSpy logs, but it will not continue to fire the server." end,
    function()
        if selected and selected.Remote then
            blocklist[ThreadGetDebugId(selected.Remote)] = true
            TextLabel.Text = "Blocked!"
        end
    end
)

--- Prevents all remotes from firing that share the same name as the selected.Log remote from the RemoteSpy (still logged)
newButton(
    "Block (n)",
    function() return "Click to stop remotes with this name from firing.\nBlocking a remote won't remove it from SimpleSpy logs, but it will not continue to fire the server." end,
    function()
        if selected and selected.Name then
            blocklist[selected.Name] = true
            TextLabel.Text = "Blocked!"
        end
    end
)

--- clears blocklist
newButton(
    "Clr Blocklist",
    function() return "Click to stop blocking remotes.\nBlocking a remote won't remove it from SimpleSpy logs, but it will not continue to fire the server." end,
    function()
        blocklist = {}
        TextLabel.Text = "Blocklist cleared!"
    end
)

--- Attempts to decompile the source script
newButton(
    "Decompile",
    function() return "Decompile source script" end,
    function()
        if decompile then
            if selected and selected.Source then
                local Source = selected.Source
                if not DecompiledScripts[Source] then
                    if codebox and codebox.setRaw then
                        codebox:setRaw("--[[Decompiling]]")
                    end

                    xpcall(function()
                        local decompiledsource = decompile(Source):gsub("-- Decompiled with the Synapse X Luau decompiler.", "")
                        local Sourcev2s = v2s(Source)
                        if decompiledsource:find("script") and Sourcev2s then
                            DecompiledScripts[Source] = ("local script = %s\n%s"):format(Sourcev2s, decompiledsource)
                        end
                    end, function(err)
                        if codebox and codebox.setRaw then
                            codebox:setRaw(("--[[\nAn error has occured\n%s\n]]"):format(rawtostring(err)))
                        end
                    end)
                end
                if codebox and codebox.setRaw then
                    codebox:setRaw(DecompiledScripts[Source] or "--No Source Found")
                end
                TextLabel.Text = "Done!"
            else
                TextLabel.Text = "Source not found!"
            end
        else
            TextLabel.Text = "Missing function (decompile)"
        end
    end
)

newButton(
    "Disable Info",
    function() return format("[%s] Toggle function info (because it can cause lag in some games)", configs.funcEnabled and "ENABLED" or "DISABLED") end,
    function()
        configs.funcEnabled = not configs.funcEnabled
        TextLabel.Text = format("[%s] Toggle function info (because it can cause lag in some games)", configs.funcEnabled and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Autoblock",
    function() return format("[%s] [BETA] Intelligently detects and excludes spammy remote calls from logs", configs.autoblock and "ENABLED" or "DISABLED") end,
    function()
        configs.autoblock = not configs.autoblock
        TextLabel.Text = format("[%s] [BETA] Intelligently detects and excludes spammy remote calls from logs", configs.autoblock and "ENABLED" or "DISABLED")
        history = {}
        excluding = {}
    end
)

newButton(
    "Logcheckcaller",
    function() return ("[%s] Log remotes fired by the client"):format(configs.logcheckcaller and "ENABLED" or "DISABLED") end,
    function()
        configs.logcheckcaller = not configs.logcheckcaller
        TextLabel.Text = ("[%s] Log remotes fired by the client"):format(configs.logcheckcaller and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Advanced Info",
    function() return ("[%s] Display more remoteinfo"):format(configs.advancedinfo and "ENABLED" or "DISABLED") end,
    function()
        configs.advancedinfo = not configs.advancedinfo
        TextLabel.Text = ("[%s] Display more remoteinfo"):format(configs.advancedinfo and "ENABLED" or "DISABLED")
    end
)

newButton(
    "Join Discord",
    function() return "Joins The Simple Spy Discord" end,
    function()
        setclipboard("https://discord.com/invite/AWS6ez9")
        TextLabel.Text = "Copied invite to your clipboard"
        if request and http then
            pcall(request, {
                Url = "http://127.0.0.1:6463/rpc?v=1",
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json", Origin = "https://discord.com" },
                Body = http:JSONEncode({ cmd = "INVITE_BROWSER", nonce = http:GenerateGUID(false), args = { code = "AWS6ez9" } })
            })
        end
    end
)

if configs.supersecretdevtoggle then
    newButton(
        "Load SSV2.2",
        function() return "Load's Simple Spy V2.2" end,
        function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua"))()
        end
    )
    newButton(
        "Load SSV3",
        function() return "Load's Simple Spy V3" end,
        function()
            loadstring(game:HttpGet("https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpySource.lua"))()
        end
    )
    local SuperSecretFolder = Create("Folder", { Parent = SimpleSpy3 })
    newButton(
        "SUPER SECRET BUTTON",
        function() return "You dont need a discription you already know what it does" end,
        function()
            SuperSecretFolder:ClearAllChildren()
            if listfiles and getsynasset then
                local ok, files = pcall(listfiles, "Music")
                if ok and type(files) == "table" and #files > 0 then
                    local NotSound = Create("Sound", { Parent = SuperSecretFolder, Looped = false, Volume = math.random(1, 5), SoundId = getsynasset(files[math.random(1, #files)]) })
                    NotSound:Play()
                end
            end
        end
    )
end