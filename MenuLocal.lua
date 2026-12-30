-- MenuLocal.lua | Luau, cliente de Roblox · interfaz local.
-- Ejecutar el archivo completo. Empieza minimizado como en el vídeo.
-- Se puede ejecutar de nuevo para reiniciar la interfaz.
-- Réplica visual. Todo el estado pertenece a este cliente y se descarta al salir.
-- Los campos son de demostración: no introduzcas datos privados.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local Run = game:GetService("RunService")
local Market = game:GetService("MarketplaceService")
-- El cliente puede estar cargando cuando se inicia el archivo.
local player = Players.LocalPlayer
while not player do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end
local gui = player:WaitForChild("PlayerGui", 30)
if not gui then
    warn("MenuLocal: PlayerGui aún no está disponible. Vuelve a ejecutar tras entrar.")
    return
end
local uiName = "SanDiegoMenuUI"
local old = gui:FindFirstChild(uiName)
if old and old:IsA("ScreenGui") then old:Destroy() end

local rgb, off, vec = Color3.fromRGB, UDim2.fromOffset, Vector2.new
local mid = vec(.5,.5)
local ink, side, well = rgb(29,11,2), rgb(42,17,5), rgb(55,23,5)
local head, edge, warm = rgb(99,40,4), rgb(126,52,5), rgb(78,31,3)
local cream, peach, muted = rgb(255,237,220), rgb(236,173,122), rgb(236,171,120)
local orange, dark, black = rgb(255,112,0), rgb(40,16,4), rgb(0,0,0)
local fonts = {Enum.Font.BuilderSans, Enum.Font.BuilderSansMedium, Enum.Font.BuilderSansBold}
local function make(class,parent,props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local screen = make("ScreenGui",gui,{
    Enabled=false,
    Name=uiName, ResetOnSpawn=false, IgnoreGuiInset=true,
    DisplayOrder=80, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
-- Los eventos globales no deben quedar activos tras retirar la ventana.
local connections = {}
local disposed = false
local function disconnect()
    if disposed then return end
    disposed = true
    for _,c in ipairs(connections) do c:Disconnect() end
end
local function watch(signal,fn)
    table.insert(connections,signal:Connect(function(...)
        if disposed then return end
        if screen.Parent ~= gui then disconnect() return end
        fn(...)
    end))
end
screen.Destroying:Connect(disconnect)
local function tween(o,props,time)
    local t = Tween:Create(o,TweenInfo.new(time or .16,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
    t:Play()
    return t
end
local function corner(o,r)
    return make("UICorner",o,{CornerRadius=UDim.new(0,r)})
end
local function stroke(o,color,n)
    return make("UIStroke",o,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
        Color=color,Thickness=n or 1})
end
local function box(p,name,x,y,w,h,color,r,z,kind)
    local f = make(kind or "Frame",p,{Name=name,Position=off(x,y),Size=off(w,h),
        BorderSizePixel=0,BackgroundColor3=color or ink,
        BackgroundTransparency=color and 0 or 1,ZIndex=z or 1})
    if r then corner(f,r) end
    return f
end
local function button(p,name,x,y,w,h,bg,r,z)
    local b=box(p,name,x,y,w,h,bg,r,z,"TextButton")
    b.Text=""
    b.AutoButtonColor=false
    return b
end
local function label(p,str,x,y,w,h,n,color,weight,center)
    return make("TextLabel",p,{Name="Label",Position=off(x,y),Size=off(w,h),
        BackgroundTransparency=1,Text=str,TextSize=n,Font=fonts[weight or 1],
        TextColor3=color or cream, TextTruncate=Enum.TextTruncate.AtEnd,
        TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left})
end
local function field(p,name,x,y,w,h,hint)
    local f=box(p,name,x,y,w,h,dark,6,2,"TextBox")
    f.Text=""
    f.ClearTextOnFocus=false
    f.PlaceholderText=hint
    f.PlaceholderColor3=muted
    f.TextColor3=cream
    f.TextSize=16
    f.Font=fonts[1]
    f.TextXAlignment=Enum.TextXAlignment.Left
    local ring=stroke(f,edge)
    f.Focused:Connect(function() tween(ring,{Color=orange}) end)
    f.FocusLost:Connect(function() tween(ring,{Color=edge}) end)
    return f
end
local function gradient(p,a,b)
    p.BackgroundColor3=Color3.new(1,1,1)
    make("UIGradient",p,{Rotation=90,Color=ColorSequence.new(a,b)})
end
local function line(p,x,y,u,v,c,t)
    local dx,dy=u-x,v-y
    local f=box(p,"Line",(x+u)/2,(y+v)/2,math.sqrt(dx*dx+dy*dy)+.7,t or 1.4,c,2)
    f.AnchorPoint=mid
    f.Rotation=math.deg(math.atan2(dy,dx))
    return f
end
-- Trazos locales en una cuadrícula de 16 x 16.
local paths={
    Credit={{8,14,2,8.5,1,6,1.6,3.8,3.5,2.2,6,2.2,8,4,10,2.2,12.5,2.2,14.4,3.8,15,6,14,8.5,8,14}},
    FARM={{1,11,1,7,3,4,8,4,11,6.5,14,7,15,8,15,11,13,11},{6,11,10,11}},
    Combat={{8,1,8,5},{8,11,8,15},{1,8,5,8},{11,8,15,8}},
    Visual={{.6,8,3,5,5.5,3.7,8,3,10.5,3.7,13,5,15.4,8,13,11,10.5,12.3,8,13,5.5,12.3,3,11,.6,8}},
    Weapon={{11,12,2,4,1.5,1.5,4,2,12,11},{9,13,13,9},{11.5,11.5,14.5,14.5},
        {9,5,12,2,14.5,1.5,14,4,11,7},{3,9,7,13},{1.5,14.5,6.5,9.5}},
    Police={{8,1,14,3.5,13.6,9.5,12,12,8,15,4,12,2.4,9.5,2,3.5,8,1}},
    ["Vehicle Modify"]={{12,1,9,1.8,7,4,7,7,1,13,1.5,14.5,3,15,9,9,12,9,14,7.5,15,4,12,6,10,4,12,1}},
    Search={{10.5,10.5,14.5,14.5}}, Chevron={{6,3,11,8,6,13}},
    Dock={{1,15,6,10,2,10},{6,10,6,14},{15,1,10,6,14,6},{10,6,10,2}},
    Resize={{2,10,2,14,6,14},{2,14,6,10},{14,6,14,2,10,2},{14,2,10,6}},
    Float={{6,12,1,12,1,2,13,2,13,5}},
}
local function fallbackIcon(p,key,x,y,s,c)
    local f=box(p,key,x,y,s,s)
    f.AnchorPoint=mid
    local k=s/16
    local t=math.max(1.2,k*1.48)
    local function ring(a,b,w,h)
        stroke(box(f,"Outline",a*k,b*k,w*k,h*k,nil,math.min(w,h)*k/2),c,t)
    end
    if key=="Setting" then
        local pts={}
        for i=0,24 do
            local a=i*math.pi/12
            local r=(i%4<2) and 7.4 or 5.7
            table.insert(pts,8+r*math.cos(a))
            table.insert(pts,8+r*math.sin(a))
        end
        paths.Setting={pts}
        ring(5.6,5.6,4.8,4.8)
    elseif key=="Combat" then ring(1,1,14,14)
    elseif key=="FARM" then ring(2.5,9.5,3.5,3.5) ring(10,9.5,3.5,3.5)
    elseif key=="Visual" then ring(5.5,5.5,5,5)
    elseif key=="Search" then ring(1,1,10.5,10.5)
    elseif key=="Float" then stroke(box(f,"Pane",7*k,8*k,8*k,6*k,nil,1),c,t)
    end
    for _,pts in ipairs(paths[key] or {}) do
        for i=1,#pts-2,2 do
            line(f,pts[i]*k,pts[i+1]*k,pts[i+2]*k,pts[i+3]*k,c,t)
        end
    end
    return f
end
-- Lucide (https://lucide.dev/license), imágenes alojadas en Roblox.
-- La forma local sirve de respaldo si la textura tarda o no se puede cargar.
local assets={
    Credit=7733956134, FARM=7733708835, Combat=7733765307, Visual=7733774602,
    Weapon=10734975692, Police=7734056608, ["Vehicle Modify"]=7743878358,
    Setting=7734053495, Search=7734052925, Chevron=7733717755,
    Dock=7733997870, Resize=7733992901, Float=10709812159, Grid=7733970390,
}
local function texture(p,key,size,tint,placeholder)
    local img=box(p,"Icon",0,0,size,size,nil,nil,2,"ImageLabel")
    img.ImageColor3=tint
    img.ScaleType=Enum.ScaleType.Fit
    local function sync()
        placeholder.Visible=not img.IsLoaded
        img.ImageTransparency=img.IsLoaded and 0 or 1
    end
    img:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
    img.Image="rbxassetid://"..assets[key]
    sync()
    return img
end
local function icon(p,key,x,y,size,tint)
    local outer=box(p,key,x,y,size,size)
    outer.AnchorPoint=mid
    local shape=fallbackIcon(outer,key,size/2,size/2,size,tint)
    texture(outer,key,size,tint,shape)
    return outer
end
local function photo(parent,name,x,y,size,radius,initial,uri)
    local plate=box(parent,name,x,y,size,size,head,radius)
    stroke(plate,edge)
    local fallback=label(plate,initial,0,0,size,size,math.floor(size*.47),cream,3,true)
    local pic=box(plate,"Thumbnail",0,0,size,size,nil,radius,2,"ImageLabel")
    pic.ScaleType=Enum.ScaleType.Crop
    local function sync()
        fallback.Visible=not pic.IsLoaded
    end
    pic:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
    pic.Image=uri
    sync()
    return pic
end
local function gameIcon(p,x,y,size,r)
    local id=game.GameId
    local url=id>0 and ("rbxthumb://type=GameIcon&id="..id.."&w=150&h=150") or ""
    return photo(p,"GameIcon",x,y,size,r,"R",url)
end
local function scroll(p,name,x,y,w,h)
    local s=box(p,name,x,y,w,h,nil,nil,1,"ScrollingFrame")
    s.ScrollingDirection=Enum.ScrollingDirection.Y
    s.ScrollBarThickness=2
    s.ScrollBarImageColor3=edge
    s.ScrollBarImageTransparency=.38
    s.CanvasSize=off(0,0)
    s.ClipsDescendants=true
    s.ElasticBehavior=Enum.ElasticBehavior.Never
    return s
end

local viewport=box(screen,"Viewport",0,0,0,0)
viewport.Size=UDim2.fromScale(1,1)
local shade=button(viewport,"Dim",0,0,0,0,black)
shade.Size=UDim2.fromScale(1,1)
shade.BackgroundTransparency=1
shade.Visible=false
local stage=box(viewport,"Stage",0,0,1280,572,nil,nil,2)
local scale=make("UIScale",stage,{Scale=1})
local W,H=842,535
local portrait=false
local viewTop=70
local vw,vh=1280,572
local main=box(stage,"Menu",279,16,W,H,ink,10,4)
stroke(main,edge)
gradient(main,rgb(34,14,3),ink)
main.Visible=false
main.Active=true
-- Los títulos largos se desplazan en su propia zona sin reducir la fuente.
local moving={}
local function titleLine(p,key,str,x,y,w,h,n,c,weight,compact)
    local clip=box(p,key,x,y,w,h)
    clip.ClipsDescendants=true
    local t=label(clip,str,0,0,w,h,n,c,weight)
    t.TextTruncate=Enum.TextTruncate.None
    t.AutoLocalize=false
    -- Medir solo al cambiar el texto evita depender de los límites de AutomaticSize.
    local function measure()
        local ok,bounds=pcall(function()
            return game:GetService("TextService"):GetTextSize(t.Text,n,t.Font,vec(10000,h))
        end)
        if ok and bounds then
            t.Size=off(math.max(w,math.ceil(bounds.X)+4),h)
        else
            t.AutomaticSize=Enum.AutomaticSize.X
        end
    end
    t:GetPropertyChangedSignal("Text"):Connect(measure)
    measure()
    table.insert(moving,{t=t,clip=clip,compact=compact,time=0,offset=0})
    return t
end
local sidebar=box(main,"Sidebar",0,0,214,H,side,10)
box(sidebar,"Fill",192,0,22,0,side).Size=UDim2.new(0,22,1,0)
box(sidebar,"Divider",213,0,1,0,edge).Size=UDim2.new(0,1,1,0)
gameIcon(sidebar,13,13,39,10)
local author="HOPPOPC3S"
local title="Roblox"
local sidebarTitle=titleLine(sidebar,"GameName",title,61,10,142,24,17,cream,3)
label(sidebar,"2.03 | "..author,61,34,148,20,14,muted)
box(sidebar,"Separator",10,0,194,1,edge).Position=UDim2.new(0,10,1,-75)
local profile=button(sidebar,"Profile",8,0,198,59,well,9)
profile.Position=UDim2.new(0,8,1,-67)
stroke(profile,edge)
local face=photo(profile,"Avatar",7,8,43,22,player.Name:sub(1,1):upper(),
    "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=420&h=420")
stroke(box(profile,"Online",39,41,10,10,rgb(127,224,147),5,3),well,1.5)
titleLine(profile,"Username","@"..player.Name,58,7,119,23,16,cream,3)
local profileTitle=titleLine(profile,"Experience",title,58,30,119,21,14,peach,2)
icon(profile,"Chevron",185,30,16,peach)
local function press(b,base)
    b.MouseEnter:Connect(function() tween(b,{BackgroundColor3=head},.12) end)
    b.MouseLeave:Connect(function() tween(b,{BackgroundColor3=base}) end)
    b.Activated:Connect(function()
        b.BackgroundColor3=rgb(150,63,7)
        tween(b,{BackgroundColor3=base},.32)
    end)
end
press(profile,well)
local body=box(main,"Content",214,0,628,H)
local heading=box(body,"Heading",0,0,330,70)
local tabName=label(heading,"",59,9,280,32,24,cream,3)
local subtitle=label(heading,"",59,40,280,22,16,peach)
local search=field(body,"Search",0,16,188,36,"Search")
search.BackgroundColor3=ink
make("UIPadding",search,{PaddingLeft=UDim.new(0,35),PaddingRight=UDim.new(0,6)})
local lens=icon(body,"Search",0,34,19,peach)
lens.ZIndex=3
local mini=button(body,"Minimize",0,10,48,48)
mini.Position=UDim2.new(1,-53,0,10)
icon(mini,"Dock",24,24,23,peach)
local view=scroll(body,"Pages",0,70,627,H-71)
view.Size=UDim2.new(1,-1,1,-71)
local empty=label(view,"No results",0,0,0,55,17,muted,1,true)
empty.Size=UDim2.new(1,0,0,55)
empty.Visible=false

local launch=button(stage,"Launcher",176,180,90,90,ink,18,30)
stroke(launch,rgb(181,76,3),1.4)
local grid=box(launch,"Grid",45,45,42,42)
grid.AnchorPoint=mid
local tiles=box(grid,"Tiles",0,0,42,42)
local squares={}
for i=0,3 do
    squares[i+1]=stroke(box(tiles,"Tile",3+i%2*21,3+math.floor(i/2)*21,15,15,nil,3),cream,3)
end
local gridIcon=texture(grid,"Grid",42,cream,tiles)
local pill=button(stage,"Status",432,249,414,80,nil,40,6)
local badge=box(pill,"Capsule",207,40,414,80,well,40)
badge.AnchorPoint=mid
local zoom=make("UIScale",badge,{Scale=1})
stroke(badge,edge,1.2)
gradient(badge,rgb(57,25,5),rgb(45,17,3))
gameIcon(badge,11,11,58,29)
local badgeTitle=titleLine(badge,"GameName",title,81,10,233,32,22,cream,3,true)
local activeText=label(badge,"",81,42,226,26,17,peach,2)
local total=label(badge,"",353,16,52,48,21,cream,3,true)
local function countPlayers(leaving)
    local count=0
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=leaving then count=count+1 end
    end
    activeText.Text=tostring(count).." active"
    total.Text=tostring(count)
    total.TextSize=count>999 and 18 or 21
end
-- PlayerRemoving puede dispararse antes de que se actualice GetPlayers.
watch(Players.PlayerAdded,function() countPlayers() end)
watch(Players.PlayerRemoving,countPlayers)
watch(Players.ChildRemoved,function() countPlayers() end)
countPlayers()
local function updateTitle(value)
    if disposed or screen.Parent~=gui then return end
    title=value
    sidebarTitle.Text=value
    profileTitle.Text=value
    badgeTitle.Text=value
end
local function loadGameName()
    local id=game.PlaceId
    if id<=0 then return end
    for attempt=1,3 do
        if disposed then return end
        local ok,info=pcall(function()
            return Market:GetProductInfoAsync(id,Enum.InfoType.Asset)
        end)
        if not ok then
            ok,info=pcall(function() return Market:GetProductInfo(id,Enum.InfoType.Asset) end)
        end
        if ok and type(info)=="table" and type(info.Name)=="string" and info.Name:find("%S") then
            updateTitle(info.Name)
            return
        end
        if attempt<3 then task.wait(2*attempt) end
    end
    updateTitle("Roblox · "..id)
end
local function loadAvatar()
    for attempt=1,3 do
        if disposed then return end
        local ok,url,ready=pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,
                Enum.ThumbnailSize.Size420x420)
        end)
        if disposed or screen.Parent~=gui then return end
        if ok and ready and type(url)=="string" and #url>0 then
            face.Image=url
            return
        end
        if attempt<3 then task.wait(1.5*attempt) end
    end
end
local bars={}
for i=1,4 do
    local bar=box(badge,"Level",316+i*8,40,4,22,orange,2)
    bar.AnchorPoint=mid
    bars[i]=bar
end
local clock=0
watch(Run.RenderStepped,function(dt)
    for _,item in ipairs(moving) do
        local x=0
        if (item.compact and pill.Visible) or (not item.compact and main.Visible) then
            local extra=(item.t.AbsoluteSize.X-item.clip.AbsoluteSize.X)/scale.Scale
            if extra>1 then
                local travel=extra/34
                local duration=travel+1.9
                item.time=(item.time+dt)%(duration*2)
                local phase=duration-math.abs(duration-item.time)
                x=math.floor(math.clamp(phase-1,0,travel)*34+.5)
            end
        else
            item.time=0
        end
        if x~=item.offset then
            item.t.Position=off(-x,0)
            item.offset=x
        end
    end
    if not pill.Visible then return end
    clock=clock+dt
    for i,b in ipairs(bars) do
        local v=.5+.5*math.cos(clock*5.4+i*.81+math.sin(clock*3+i))
        b.Size=off(4,5+19*v)
    end
end)

-- Datos de las páginas. El cuarto parámetro de cada tarjeta indica la columna.
local function toggle(name,value,desc)
    return {kind="Toggle",name=name,value=value,desc=desc,h=desc and 74 or 44}
end
local function slider(name,value,lo,hi)
    return {kind="Slider",name=name,value=value,lo=lo,hi=hi,h=64}
end
local function action(name,desc)
    return {kind="Button",name=name,desc=desc,h=desc and 84 or 50}
end
local function input(name,desc,hint)
    return {kind="Field",name=name,desc=desc,hint=hint,value="",h=94}
end
local function panel(name,rows,closed,col)
    return {name=name,rows=rows,closed=closed or false,col=col or 1}
end
-- El interior de estas cuatro pestañas no aparece en el vídeo.
local function sample(name)
    return {name,"",{panel(name,{toggle("Enable "..name,false)},true)}}
end
local tabs={
    {"Credit",author,{
        panel("Credit",{action("Youtube",author),action("Discord",author.." Community")},true)
    }},
    sample("FARM"), sample("Combat"), sample("Visual"), sample("Weapon"),
    {"Police","Arrest / Jail",{
        panel("Auto Arrest / Jail",{
            toggle("Auto Arrest",true),toggle("Auto Jail After Arrest",true),
            slider("Arrest / Jail Range (studs)",30,5,60),
        }),
        panel("Lock Wanted",{
            toggle("Bring Wanted Player",false),slider("Lock Offset (studs)",5,0,40),
            slider("Lock Max Range (studs)",1500,100,1800),
        },false,2)
    }},
    {"Vehicle Modify","",{
        panel("Vehicle Modify",{
            {kind="Note",name="Manual driving only",h=145,
                desc="Applies to the vehicle you are sitting in. Turns itself off and restores stock values while AUTO FARM is running, so farm jobs always use their own speed."},
            toggle("Enable Vehicle Modify",false,"Ignored while AUTO FARM is on."),
            slider("Top Speed x",100,0,700),slider("Power / Accel x",100,0,700),
            slider("Brake Force x",100,0,500),slider("Steering Lock x",100,0,200),
            slider("Steering Speed x",100,0,200),
        }),
    }},
    {"Setting","Save / Load / Options",{
        panel("Setting",{
            toggle("Hide Name",false),
            toggle("Boost Fps",false,"Low graphics for more FPS"),
            toggle("Boost: Light Map",true,"Deletes buildings and props (roads and floors..."),
            slider("View Distance (studs)",600,50,5000),
            toggle("Boost With Auto Farm",true,"Turn Boost Fps on and off together with..."),
            slider("FPS Limit",60,15,360),
            toggle("Set Fps",false,"On = lock the game at FPS Limit, off = unlocked"),
            toggle("AFK Black Screen",true,"Follows AUTO FARM and turns Boost Fps on..."),
        }),
        panel("Private Server",{
            input("Private Server Code","The in-game server...","0123456789abcdef..."),
            toggle("Auto Join Private Server",false,"On script start, hop to that private server"),
            action("Check Server Code"),action("Join Private Server Now"),
        }),
        panel("Config",{
            toggle("Auto Save",true),action("Save Setting"),action("Load Config"),
            action("Reset Setting","Turn every function off now (Auto Save stays on)"),
        }),
        panel("Webhook",{
            input("Webhook URL","Paste a Discord...","https://discord.com/api..."),
            toggle("Webhook Report",false),slider("Report Every (minutes)",10,1,60),
            action("Send Webhook Now"),
            toggle("Mod Alert",false,"A Safe Mode name joins: ping the webhook..."),
        },false,2),
        panel("Safe Mode",{
            toggle("Safe Mode",true,"Leave the server when a listed player is in it..."),
            toggle("Kick If Have Player",false,"Leave when anyone else is in the server"),
            toggle("Own Kick",false,"Your private server: kick everyone who joins"),
            toggle("Safe Speed",false,"With AUTO FARM: if speed gets detected..."),
        },false,2),
    }},
}

-- Un único gesto activo evita que un segundo dedo desplace otro control.
local open,busy=false,false
local current=1
local panels,controls={},{}
local gesture
local function inside(o,p)
    local a,b=o.AbsolutePosition,o.AbsoluteSize
    return p.X>=a.X and p.X<=a.X+b.X and p.Y>=a.Y and p.Y<=a.Y+b.Y
end
local function primary(i)
    return i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1
end
local function begin(i,move,finish)
    if gesture or busy or not primary(i) then return false end
    gesture={input=i,start=i.Position,move=move,finish=finish,moved=false}
    return true
end
local function endGesture(cancel)
    local g=gesture
    gesture=nil
    if g and g.finish then g.finish(g.moved,cancel) end
end
watch(Input.InputChanged,function(i)
    local g=gesture
    if not g then return end
    if g.input.UserInputType==Enum.UserInputType.Touch then
        if i~=g.input then return end
    elseif i.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local dx,dy=i.Position.X-g.start.X,i.Position.Y-g.start.Y
    if dx*dx+dy*dy>16 then g.moved=true end
    if g.moved then g.move(dx/scale.Scale,dy/scale.Scale,i.Position) end
end)
watch(Input.InputEnded,function(i)
    if gesture and (gesture.input==i or
        (gesture.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1)) then
        endGesture(i.UserInputState==Enum.UserInputState.Cancel)
    end
end)
watch(Input.WindowFocusReleased,function() endGesture(true) end)

-- Valores visuales guardados exclusivamente en la memoria de esta interfaz.
local function config(name)
    for _,r in ipairs(controls) do
        if name=="Save Setting" then r.snapshot=r.value
        elseif name=="Load Config" then r.set(r.snapshot)
        elseif name=="Reset Setting" then
            if r.kind=="Toggle" then r.set(r.name=="Auto Save") else r.set(r.initial) end
        end
    end
end
local function description(p,text,y,width,height)
    local d=label(p,text,0,y,0,height,14,muted)
    d.Size=UDim2.new(1,-width,0,height)
    d.TextWrapped=true
    d.TextYAlignment=Enum.TextYAlignment.Top
    return d
end
local function buildRow(card,r)
    local f=box(card.list,r.name,0,0,236,r.h)
    f.Size=UDim2.new(1,-28,0,r.h)
    r.frame=f
    if r.kind=="Button" then
        local b=button(f,r.name,0,0,0,40,warm,7)
        b.Size=UDim2.new(1,0,0,40)
        stroke(b,edge)
        label(b,r.name,0,0,0,40,16,cream,2,true).Size=UDim2.fromScale(1,1)
        if r.desc then description(f,r.desc,44,0,36) end
        press(b,warm)
        if card.name=="Config" then b.Activated:Connect(function() config(r.name) end) end
        return
    elseif r.kind=="Note" then
        label(f,r.name,0,2,0,23,16,cream,2).Size=UDim2.new(1,0,0,23)
        description(f,r.desc,30,0,110)
        return
    end
    r.initial,r.snapshot=r.value,r.value
    table.insert(controls,r)
    local function caption(width,cy)
        local y=r.desc and 4 or cy-11
        label(f,r.name,0,y,0,23,16,cream,2).Size=UDim2.new(1,-width,0,23)
        if r.desc then description(f,r.desc,y+24,width,38) end
    end
    if r.kind=="Toggle" then
        local cy=r.desc and 31 or 19
        caption(52,cy)
        local b=button(f,"Switch",0,0,0,0,nil,nil,2)
        b.Size=UDim2.fromScale(1,1)
        local track=box(b,"Track",0,0,44,24,head,13)
        track.Position=UDim2.new(1,-44,0,cy-12)
        local border=stroke(track,edge)
        local dot=box(track,"Thumb",3,3,18,18,peach,10)
        r.set=function(value,animate)
            r.value=value
            local function apply(o,props)
                if animate then tween(o,props,.17) else for k,v in pairs(props) do o[k]=v end end
            end
            apply(track,{BackgroundColor3=value and orange or head})
            apply(border,{Color=value and rgb(174,70,2) or edge})
            apply(dot,{Position=off(value and 23 or 3,3),BackgroundColor3=value and dark or peach})
        end
        b.Activated:Connect(function() r.set(not r.value,true) end)
    elseif r.kind=="Field" then
        label(f,r.name,0,0,0,23,16,cream,2).Size=UDim2.new(1,0,0,23)
        description(f,r.desc,23,0,19)
        local text=field(f,"DemoInput",0,45,0,36,r.hint)
        text.Size=UDim2.new(1,0,0,36)
        text.ClipsDescendants=true
        make("UIPadding",text,{PaddingLeft=UDim.new(0,7),PaddingRight=UDim.new(0,4)})
        r.set=function(v) r.value=v text.Text=v end
        text.FocusLost:Connect(function() r.set(text.Text) end)
    else
        caption(59,15)
        local num=field(f,"Value",0,0,52,30,"")
        num.Position=UDim2.new(1,-52,0,0)
        num.TextColor3=orange
        num.TextXAlignment=Enum.TextXAlignment.Center
        num.ClearTextOnFocus=true
        local hit=button(f,"Slider",0,32,0,29)
        hit.Size=UDim2.new(1,0,0,29)
        local rail=box(hit,"Rail",0,11,0,5,head,3)
        rail.Size=UDim2.new(1,0,0,5)
        local filled=box(rail,"Fill",0,0,0,5,orange,3)
        local thumb=box(rail,"Thumb",0,0,12,12,orange,6)
        thumb.AnchorPoint=mid
        r.set=function(v)
            if not v or v~=v then v=r.value end
            r.value=math.clamp(math.floor(v+.5),r.lo,r.hi)
            num.Text=tostring(r.value)
            local ratio=(r.value-r.lo)/(r.hi-r.lo)
            filled.Size=UDim2.fromScale(ratio,1)
            thumb.Position=UDim2.fromScale(ratio,.5)
        end
        num.FocusLost:Connect(function() r.set(tonumber(num.Text)) end)
        hit.InputBegan:Connect(function(i)
            local function update(pos)
                local a=(pos.X-rail.AbsolutePosition.X)/math.max(1,rail.AbsoluteSize.X)
                r.set(r.lo+math.clamp(a,0,1)*(r.hi-r.lo))
            end
            local s=card.floating and card.list or view
            if begin(i,function(_,_,pos) update(pos) end,function()
                s.ScrollingEnabled=true
                tween(thumb,{Size=off(12,12)})
            end) then
                s.ScrollingEnabled=false
                tween(thumb,{Size=off(15,15)})
                update(i.Position)
            end
        end)
    end
    r.set(r.value)
end

local function place(x,y,w,h)
    return off(math.clamp(x,2,math.max(2,vw-w-2)),math.clamp(y,2,math.max(2,vh-h-2)))
end
local function layout(animate)
    local heights={2,2}
    local q=search.Text:lower():match("^%s*(.-)%s*$")
    local any=false
    for _,c in ipairs(panels) do
        local active=c.page==current
        local floating=c.floating
        local matchAll=q=="" or c.name:lower():find(q,1,true)
        local y=9
        for _,r in ipairs(c.rows) do
            local show=floating or matchAll or (r.name.." "..(r.desc or "")):lower():find(q,1,true)
            r.frame.Visible=not not show
            if show then
                r.frame.Position=off(14,y)
                y=y+r.h
            end
        end
        local visible=active and (y>9 or floating)
        local collapsed=c.closed and (q=="" or floating)
        local h=collapsed and 40 or (floating and c.h or y+42)
        local w=floating and c.w or 286
        local target={Size=off(w,h)}
        local column=portrait and 1 or c.col
        local x=column==1 and 22 or 320
        c.frame.Visible=not not (floating and open or not floating and visible)
        c.slot.Visible=not not (floating and visible)
        if visible then
            any=true
            local pos=off(x,heights[column])
            if floating then c.slot.Position=pos else target.Position=pos end
            heights[column]=heights[column]+(floating and 40 or h)+10
        end
        if floating then
            local p=c.frame.Position
            target.Position=place(p.X.Offset,p.Y.Offset,w,h)
        end
        local rot=collapsed and 0 or 90
        c.list.CanvasSize=off(0,y+(floating and 18 or 2))
        c.list.Active=floating
        c.list.ScrollingEnabled=floating
        c.list.ScrollBarThickness=floating and 2 or 0
        if not floating then c.list.CanvasPosition=vec(0,0) end
        c.grip.Visible=floating and not collapsed
        c.join.Visible=floating
        c.pop.Visible=not floating
        c.band.Visible=not collapsed
        c.list.Visible=not collapsed
        if animate and c.frame.Visible then
            tween(c.frame,target,.2)
            tween(c.arrow,{Rotation=rot})
        else
            c.arrow.Rotation=rot
            for k,v in pairs(target) do c.frame[k]=v end
        end
    end
    empty.Visible=not any
    view.CanvasSize=off(0,math.max(heights[1],heights[2])+16)
end

-- El panel más reciente recibe los gestos cuando hay ventanas superpuestas.
local floats={}
local function bringFront(c)
    for idx,other in ipairs(floats) do
        if other==c then
            table.remove(floats,idx)
            break
        end
    end
    if c.floating then table.insert(floats,c) end
    for idx,other in ipairs(floats) do
        other.frame.ZIndex=5+idx
    end
end
local function detach(c)
    if busy or gesture then return end
    local f=c.frame
    local p=(f.AbsolutePosition-stage.AbsolutePosition)/scale.Scale
    c.floating=not c.floating
    bringFront(c)
    if c.floating then
        f.Parent=stage
        f.Position=place(p.X+22,p.Y-14,c.w,c.closed and 40 or c.h)
    else
        f.Parent=view
        f.ZIndex=1
    end
    layout(false)
end
local function buildCard(c,page)
    c.page=page
    c.w,c.h=310,260
    c.floating=false
    table.insert(panels,c)
    local slot=button(view,c.name.."Slot",0,0,286,40,dark,9)
    c.slot=slot
    stroke(slot,edge)
    icon(slot,"Dock",143,20,20,peach)
    slot.Activated:Connect(function() detach(c) end)
    local f=box(view,c.name,0,0,264,40,well,9)
    c.frame=f
    f.Active=true
    f.ClipsDescendants=true
    stroke(f,edge)
    local cap=box(f,"Header",0,0,264,40,head,9,2)
    cap.Size=UDim2.new(1,0,0,40)
    c.band=box(cap,"Bottom",0,30,264,10,head)
    c.band.Size=UDim2.new(1,0,0,10)
    local top=button(cap,"Title",0,0,0,40,nil,nil,2)
    top.Size=UDim2.new(1,-74,0,40)
    label(top,c.name,14,0,0,40,17,cream,3).Size=UDim2.new(1,-14,0,40)
    local pop=button(cap,"Detach",0,0,36,40,nil,nil,3)
    pop.Position=UDim2.new(1,-74,0,0)
    c.pop=icon(pop,"Float",18,20,18,peach)
    c.join=icon(pop,"Dock",18,20,18,peach)
    pop.Activated:Connect(function() detach(c) end)
    local collapse=button(cap,"Collapse",0,0,38,40,nil,nil,3)
    collapse.Position=UDim2.new(1,-38,0,0)
    c.arrow=icon(collapse,"Chevron",17,20,20,cream)
    local function fold()
        if not c.floating and search.Text~="" then search.Text="" end
        c.closed=not c.closed
        layout(true)
    end
    collapse.Activated:Connect(fold)
    top.Activated:Connect(function() if not c.floating then fold() end end)
    c.list=scroll(f,"Controls",0,40,264,0)
    c.list.Size=UDim2.new(1,0,1,-40)
    for _,r in ipairs(c.rows) do buildRow(c,r) end
    c.grip=button(f,"Resize",0,0,26,26,nil,nil,5)
    c.grip.Position=UDim2.new(1,-26,1,-26)
    icon(c.grip,"Resize",14,14,15,peach)
    top.InputBegan:Connect(function(i)
        if not c.floating then return end
        local p=f.Position
        begin(i,function(dx,dy)
            f.Position=place(p.X.Offset+dx,p.Y.Offset+dy,c.w,c.closed and 40 or c.h)
        end)
    end)
end
local function selectPage(index)
    current=index
    search.Text=""
    view.CanvasPosition=vec(0,0)
    for i,t in ipairs(tabs) do
        local on=i==index
        tween(t.tab,{BackgroundTransparency=on and 0 or 1})
        tween(t.text,{TextColor3=on and cream or peach})
        t.indicator.Visible=on
        t.outline.Visible=not on
        t.active.Visible=on
        t.mark.Visible=on
    end
    local t=tabs[index]
    tabName.Text=t[1]
    subtitle.Text=t[2]
    heading.Position=off(0,5)
    tween(heading,{Position=off(0,0)})
    view.Position=off(0,viewTop+10)
    tween(view,{Position=off(0,viewTop)},.23)
    layout(false)
end
for i,t in ipairs(tabs) do
    local b=button(sidebar,t[1],8,63+(i-1)*45,198,43,warm,8)
    b.BackgroundTransparency=1
    t.tab=b
    t.text=label(b,t[1],46,0,150,43,17,peach,2)
    t.text.Size=UDim2.new(1,-48,1,0)
    t.indicator=box(b,"Selected",0,10,3,20,orange,2)
    t.outline=icon(b,t[1],23,21,23,peach)
    t.active=icon(b,t[1],23,21,23,cream)
    t.mark=icon(heading,t[1],33,32,26,orange)
    b.Activated:Connect(function() if i~=current then selectPage(i) end end)
    b.MouseEnter:Connect(function() if i~=current then tween(b,{BackgroundTransparency=.48}) end end)
    b.MouseLeave:Connect(function() if i~=current then tween(b,{BackgroundTransparency=1}) end end)
    for _,c in ipairs(t[3]) do buildCard(c,i) end
end
search:GetPropertyChangedSignal("Text"):Connect(function()
    view.CanvasPosition=vec(0,0)
    layout(false)
end)
selectPage(1)

-- La ventana se mueve con una guía de cuatro esquinas, como en la grabación.
local guide=box(stage,"Guide",0,0,W,H,rgb(110,44,2),12,31)
guide.BackgroundTransparency=.8
guide.Visible=false
stroke(guide,orange,1.5)
for _,sx in ipairs({1,-1}) do
    for _,sy in ipairs({1,-1}) do
        local a=box(guide,"Edge",0,0,24,2,orange,1)
        local b=box(guide,"Edge",0,0,2,24,orange,1)
        a.Position=UDim2.new(sx==1 and 0 or 1,sx==1 and 12 or -36,sy==1 and 0 or 1,sy==1 and 12 or -14)
        b.Position=UDim2.new(sx==1 and 0 or 1,sx==1 and 12 or -14,sy==1 and 0 or 1,sy==1 and 12 or -36)
    end
end
local function startMain(i)
    local p=main.Position
    begin(i,function(dx,dy)
        guide.Visible=true
        guide.Position=off(p.X.Offset+dx,p.Y.Offset+dy)
    end,function(moved,cancel)
        guide.Visible=false
        if moved and not cancel then
            local to=guide.Position
            tween(main,{Position=place(to.X.Offset,to.Y.Offset,W,H)},.17)
        end
    end)
end
local function hitFloating(c,i)
    local f=c.frame
    local p=i.Position
    local d=(vec(p.X,p.Y)-f.AbsolutePosition)/scale.Scale
    local right=math.abs(d.X-c.w)<7
    local bottom=math.abs(d.Y-c.h)<7
    local within=d.X>=0 and d.X<=c.w+6 and d.Y>=0 and d.Y<=c.h+6
    if within and not c.closed and (inside(c.grip,p) or bottom or (right and d.Y>40)) then
        local w,h=c.w,c.h
        local both=inside(c.grip,p)
        local maxW=vw-f.Position.X.Offset-2
        local maxH=vh-f.Position.Y.Offset-2
        begin(i,function(dx,dy)
            if right or both then c.w=math.clamp(w+dx,math.min(278,maxW),maxW) end
            if bottom or both then c.h=math.clamp(h+dy,math.min(110,maxH),maxH) end
            f.Size=off(c.w,c.h)
        end)
        return true
    end
    return inside(f,p)
end
watch(Input.InputBegan,function(i)
    if busy or not open or gesture or not primary(i) then return end
    local p=i.Position
    if inside(launch,p) then return end
    for j=#floats,1,-1 do
        local c=floats[j]
        if hitFloating(c,i) then bringFront(c) return end
    end
    if not inside(main,p) or inside(search,p) or inside(mini,p) or inside(profile,p) then return end
    for _,t in ipairs(tabs) do if inside(t.tab,p) then return end end
    if inside(view,p) then
        for _,c in ipairs(tabs[current][3]) do
            local area=c.floating and c.slot or c.frame
            if area.Visible and inside(area,p) then return end
        end
        if view.AbsoluteCanvasSize.Y>view.AbsoluteSize.Y+1 then return end
    end
    startMain(i)
end)

local shell=box(stage,"Transition",0,0,W,H,ink,12,29)
shell.Visible=false
stroke(shell,edge,1.25)
local shellCorner=shell:FindFirstChildOfClass("UICorner")
local function switch()
    if busy or gesture then return end
    busy=true
    open=not open
    if not open then
        local focus=Input:GetFocusedTextBox()
        if focus and focus:IsDescendantOf(screen) then focus:ReleaseFocus() end
    end
    for _,s in ipairs(squares) do tween(s,{Color=open and orange or cream}) end
    tween(gridIcon,{ImageColor3=open and orange or cream})
    grid.Rotation=open and 24 or -24
    tween(grid,{Rotation=0},.37)
    shade.Visible=true
    tween(shade,{BackgroundTransparency=open and .48 or 1},.3)
    local from,to=main,pill
    if open then from,to=pill,main end
    shell.Position=from.Position
    shell.Size=from.Size
    shellCorner.CornerRadius=UDim.new(0,open and 36 or 10)
    main.Visible=false
    pill.Visible=false
    shell.Visible=true
    for _,c in ipairs(panels) do if c.floating then c.frame.Visible=false end end
    tween(shellCorner,{CornerRadius=UDim.new(0,open and 10 or 36)},.3)
    local transition=tween(shell,{Position=to.Position,Size=to.Size},.32)
    transition.Completed:Once(function()
        if disposed or screen.Parent ~= gui then return end
        shell.Visible=false
        shade.Visible=open
        main.Visible=open
        pill.Visible=not open
        layout(false)
        busy=false
    end)
end
local function movable(b,w,h,grow)
    b.InputBegan:Connect(function(i)
        local pos=b.Position
        if begin(i,function(dx,dy)
            b.Position=place(pos.X.Offset+dx,pos.Y.Offset+dy,w,h)
        end,function(moved,cancel)
            if grow then tween(zoom,{Scale=1}) end
            if not moved and not cancel then switch() end
        end) and grow then tween(zoom,{Scale=1.06},.12) end
    end)
end
movable(launch,90,90,false)
movable(pill,414,80,true)
mini.Activated:Connect(switch)

local initialized=false
local function fit()
    local size=viewport.AbsoluteSize
    if size.X<1 or size.Y<1 then return end
    endGesture(true)
    local oldW,oldH=vw,vh
    portrait=size.Y>size.X*1.13
    W=portrait and 544 or 842
    H=portrait and 636 or math.clamp(math.floor(size.Y*1.15),452,535)
    local minWidth=portrait and 566 or 964
    scale.Scale=math.min(size.X/minWidth,size.Y/(H+37))
    main.Size=off(W,H)
    guide.Size=off(W,H)
    sidebar.Size=off(214,H)
    body.Size=off(W-214,H)
    local step=math.min(51,math.floor((H-142)/8))
    for i,t in ipairs(tabs) do
        t.tab.Position=off(8,63+(i-1)*step)
        t.tab.Size=off(198,step-2)
        local cy=math.floor((step-2)/2)
        t.active.Position=off(23,cy)
        t.outline.Position=off(23,cy)
        t.indicator.Position=off(0,cy-10)
    end
    viewTop=portrait and 117 or 70
    view.Position=off(0,viewTop)
    view.Size=UDim2.new(1,-1,1,-viewTop-1)
    search.Size=off(portrait and 286 or 188,36)
    search.Position=portrait and off(22,69) or off(382,16)
    lens.Position=portrait and off(40,87) or off(400,34)
    tabName.Size=off(portrait and 215 or 280,32)
    subtitle.Size=off(portrait and 215 or 280,22)
    vw,vh=size.X/scale.Scale,size.Y/scale.Scale
    stage.Size=off(vw,vh)
    local function adjust(f,w,h,x,y)
        if initialized then
            local a=f.Position
            x=(a.X.Offset+w/2)/oldW*vw-w/2
            y=(a.Y.Offset+h/2)/oldH*vh-h/2
        end
        f.Position=place(x,y,w,h)
    end
    local left=math.min(vw-W-2,(vw-W)/2+26)
    adjust(main,W,H,left,(vh-H)/2-3)
    adjust(pill,414,80,(vw-414)/2-29,(vh-80)/2-2)
    adjust(launch,90,90,math.min(vw*.1375,left-103),vh*.315)
    if portrait and launch.Position.X.Offset+90>main.Position.X.Offset then
        launch.Position=place(6,math.max(6,main.Position.Y.Offset-100),90,90)
    end
    for _,c in ipairs(panels) do
        c.w=math.min(c.w,vw-4)
        c.h=math.min(c.h,vh-4)
        if c.floating then adjust(c.frame,c.w,c.closed and 40 or c.h,0,0) end
    end
    initialized=true
    layout(false)
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
screen.Enabled=true
task.spawn(loadGameName)
task.spawn(loadAvatar)
