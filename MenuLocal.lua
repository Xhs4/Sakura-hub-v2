-- MenuLocal.lua | Luau, cliente de Roblox · interfaz local.
-- Ejecutar el archivo completo. Empieza minimizado como en el vídeo.
-- Se puede ejecutar de nuevo para reiniciar la interfaz.
-- Configuración local, medidor de FPS, rendimiento y cambio de sala.
-- El guardado usa un JSON por cuenta cuando hay acceso a archivos.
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
if old and old:IsA("ScreenGui") then old:Destroy() task.wait() end

local off, vec = UDim2.fromOffset, Vector2.new
local mid = vec(.5,.5)
local function gray(v) return Color3.fromRGB(v,v,v) end
-- Paleta acromática. Las fotos conservan los colores de su contenido.
local ink,side,well=gray(0),gray(8),gray(14)
local head,edge,selected=gray(25),gray(54),gray(34)
local primaryText,secondary,muted=gray(251),gray(213),gray(177)
local accent,dark,black=gray(246),gray(4),gray(0)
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
local cleanupPerformance
local function disconnect()
    if disposed then return end
    disposed = true
    if cleanupPerformance then cleanupPerformance() end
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
-- Las fuentes conservan su tamaño de lectura al compactar los márgenes.
local typeSizes={}
local function registerText(obj,n)
    obj.TextScaled=false
    obj.AutoLocalize=false
    obj.TextSize=n
    typeSizes[obj]=n
    return obj
end
local function snapText(factor)
    for obj,base in pairs(typeSizes) do
        local physical=math.floor(base*factor+.5)
        obj.TextSize=math.clamp(math.max(10,physical)/factor,base-1,base+1)
    end
end
local function label(p,str,x,y,w,h,n,color,weight,center)
    return registerText(make("TextLabel",p,{Name="Label",Position=off(x,y),Size=off(w,h),
        BackgroundTransparency=1,Text=str,TextSize=n,Font=fonts[weight or 1],
        TextColor3=color or primaryText, TextTruncate=Enum.TextTruncate.AtEnd,
        TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left}),n)
end
local function field(p,name,x,y,w,h,hint)
    local f=box(p,name,x,y,w,h,dark,6,2,"TextBox")
    f.Text=""
    f.ClearTextOnFocus=false
    f.PlaceholderText=hint
    f.PlaceholderColor3=muted
    f.TextColor3=primaryText
    registerText(f,16)
    f.Font=fonts[2]
    f.TextXAlignment=Enum.TextXAlignment.Left
    local ring=stroke(f,edge)
    f.Focused:Connect(function() tween(ring,{Color=accent}) end)
    f.FocusLost:Connect(function() tween(ring,{Color=edge}) end)
    return f
end
local function gradient(p,a,b)
    p.BackgroundColor3=Color3.new(1,1,1)
    make("UIGradient",p,{Rotation=90,Color=ColorSequence.new(a,b)})
end
-- Iconos vectoriales en un espacio cuadrado de 24 unidades.
-- Cada tramo contiene un destino (x,y) o dos controles y el destino de una curva.
local function circle(x,y,r)
    local d=.552285*r
    return {{x+r,y},{x+r,y+d,x+d,y+r,x,y+r},{x-d,y+r,x-r,y+d,x-r,y},
        {x-r,y-d,x-d,y-r,x,y-r},{x+d,y-r,x+r,y-d,x+r,y}}
end
local gear={}
for i=0,7 do
    for _,v in ipairs({{-.36,7.9},{-.18,10.1},{.18,10.1},{.36,7.9}}) do
        local a=(i+v[1])*math.pi/4
        gear[#gear+1]={12+v[2]*math.cos(a),12+v[2]*math.sin(a)}
    end
end
gear[#gear+1]=gear[1]
local symbols={
    Experience={{{12,2},{21,7},{21,17},{12,22},{3,17},{3,7},{12,2}},
        {{3,7},{12,12},{21,7}},{{12,12},{12,22}}},
    Credit={{{12,21},{9,18.5,2,13.5,2,8.4},{2,3,8.1,1.1,12,6.2},
        {15.9,1.1,22,3,22,8.4},{22,13.5,15,18.5,12,21}}},
    FARM={{{3,12},{5.1,6.7},{5.6,5.4,6.2,5,7.5,5},{16.5,5},
        {17.8,5,18.4,5.4,18.9,6.7},{21,12},{3,12}},
        {{3,12},{2,13},{2,17},{3,18},{21,18},{22,17},{22,13},{21,12}},
        {{5,14.9},{7.3,14.9}},{{16.7,14.9},{19,14.9}},{{5,18},{5,20.6}},{{19,18},{19,20.6}}},
    Combat={circle(12,12,8.3),{{12,1},{12,7}},{{12,17},{12,23}},{{1,12},{7,12}},{{17,12},{23,12}}},
    Visual={{{1.5,12},{6,2.2,18,2.2,22.5,12},{18,21.8,6,21.8,1.5,12}},circle(12,12,3.25)},
    Weapon={{{16,18},{3,5},{2.5,2.5},{6,3},{18,15}},{{13,20},{20,13}},{{17,17},{22,22}},
        {{14,7},{18,3},{21.5,2.5},{21,6},{17,10}},{{4,13},{11,20}},{{2,22},{10,14}}},
    Police={{{12,2},{15,4,18,5,20,5.5},{20,11},{20,16,17,19.5,12,22},
        {7,19.5,4,16,4,11},{4,5.5},{6,5,9,4,12,2}}},
    ["Vehicle Modify"]={{{14,14},{7,21},{4,24,0,20,3,17},{10,10},
        {8.1,4.7,13.1,1.2,17,2.2},{13.5,5.8},{18.2,10.5},{21.8,7},
        {22.8,10.9,19.3,15.9,14,14}}},
    Setting={gear,circle(12,12,3.3)},
    Search={circle(10,10,7.3),{{15.2,15.2},{21.7,21.7}}},
    Chevron={{{8,5},{15,12},{8,19}}},
    Dock={{{2,14},{10,14},{10,22}},{{2,22},{10,14}},{{14,2},{14,10},{22,10}},{{14,10},{22,2}}},
    Resize={{{2,14},{2,22},{10,22}},{{2,22},{10,14}},{{14,2},{22,2},{22,10}},{{14,10},{22,2}}},
    Float={{{8,16},{4,16},{2,16,2,15,2,14},{2,5},{2,3,2,3,4,3},{17,3},
        {19,3,19,3,19,5},{19,8}},{{11,11},{22,11},{22,21},{11,21},{11,11}}},
}
-- Solo para clientes sin soporte de Path2D. Las imágenes siempre conservan su proporción.
local backup={
    Experience=7733970390,
    Credit=7733956134, FARM=7733708835, Combat=7733765307, Visual=7733774602,
    Weapon=10734975692, Police=7734056608, ["Vehicle Modify"]=7743878358,
    Setting=7734053495, Search=7734052925, Chevron=7733717755,
    Dock=7733997870, Resize=7733992901, Float=10709812159,
}
local function compilePath(parts)
    local points={}
    local x,y=parts[1][1],parts[1][2]
    local function add(u,v)
        points[#points+1]=Path2DControlPoint.new(UDim2.fromScale(u/24,v/24))
    end
    add(x,y)
    for j=2,#parts do
        local q=parts[j]
        if #q==6 then
            for step=1,8 do
                local t=step/8
                local a=1-t
                add(a^3*x+3*a*a*t*q[1]+3*a*t*t*q[3]+t^3*q[5],
                    a^3*y+3*a*a*t*q[2]+3*a*t*t*q[4]+t^3*q[6])
            end
            x,y=q[5],q[6]
        else
            x,y=q[1],q[2]
            add(x,y)
        end
    end
    local closed=x==parts[1][1] and y==parts[1][2]
    if closed then table.remove(points) end
    return {points=points,closed=closed}
end
local compiled={}
local function drawIcon(root,key,size,tint)
    if not compiled[key] then
        local shapes={}
        for _,path in ipairs(symbols[key]) do shapes[#shapes+1]=compilePath(path) end
        compiled[key]=shapes
    end
    for _,shape in ipairs(compiled[key]) do
        local path=make("Path2D",root,{Name="Stroke",Visible=true,Color3=tint,
            Thickness=math.max(1.55,size*.085),Closed=shape.closed,ZIndex=2})
        path:SetControlPoints(shape.points)
    end
end
local function icon(p,key,x,y,size,tint)
    local root=box(p,key,x,y,size,size)
    root.AnchorPoint=mid
    make("UIAspectRatioConstraint",root,{AspectRatio=1})
    local strokes=box(root,"Vector",0,0,size,size)
    strokes.Size=UDim2.fromScale(1,1)
    if not pcall(drawIcon,strokes,key,size,tint) then
        strokes:Destroy()
        local img=box(root,"Icon",0,0,size,size,nil,nil,2,"ImageLabel")
        img.Size=UDim2.fromScale(1,1)
        img.ScaleType=Enum.ScaleType.Fit
        img.ImageColor3=tint
        img.Image="rbxassetid://"..backup[key]
    end
    return root
end
-- Avatar de la cuenta local. Cada imagen tiene su propio estado de carga.
-- Mantener la anterior hasta que la siguiente se pueda mostrar de verdad.
local function makeAvatar(parent)
    local plate=box(parent,"Avatar",7,9,40,40,gray(56),20)
    stroke(plate,gray(83))
    local initial=label(plate,player.Name:sub(1,1):upper(),0,0,40,40,18,primaryText,3,true)
    local images={}
    local best=math.huge
    local lastTry=-math.huge
    local function alive()
        return not disposed and screen.Parent==gui and plate.Parent==parent
    end
    local function sync()
        if not alive() then return end
        local chosen
        best=math.huge
        for _,entry in pairs(images) do
            if entry.pic.IsLoaded and entry.rank<best then
                chosen=entry.pic
                best=entry.rank
            end
        end
        initial.Visible=chosen==nil
        for _,entry in pairs(images) do
            local pic=entry.pic
            pic.ImageTransparency=(pic==chosen or not pic.IsLoaded) and 0 or 1
            pic.ZIndex=pic==chosen and 3 or 2
        end
    end
    local function request(url,rank)
        if not alive() or type(url)~="string" or url=="" or rank>=best then return end
        local entry=images[url]
        if not entry then
            local pic=box(plate,"Headshot",0,0,40,40,nil,20,2,"ImageLabel")
            pic.ScaleType=Enum.ScaleType.Crop
            pic.ImageColor3=gray(255)
            entry={pic=pic,rank=rank}
            images[url]=entry
            pic:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
            pic.Image=url
        else
            entry.rank=math.min(entry.rank,rank)
        end
        sync()
        if entry.pic.IsLoaded or entry.loading then return end
        entry.loading=true
        task.spawn(function()
            pcall(function()
                game:GetService("ContentProvider"):PreloadAsync({entry.pic})
            end)
            entry.loading=false
            sync()
        end)
    end
    local function thumbnail(kind,size,rank)
        if not alive() or rank>=best then return end
        local ok,url,ready=pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId,kind,size)
        end)
        if ok and ready then request(url,rank) end
    end
    local function refresh()
        if not alive() or best<=1 or os.clock()-lastTry<12 then return end
        lastTry=os.clock()
        local id=player.UserId
        if id<=0 then return end
        request(("rbxthumb://type=AvatarHeadShot&id=%.0f&w=150&h=150"):format(id),3)
        -- Las alternativas no esperan a que responda la primera petición.
        task.delay(1.2,function()
            if not alive() or best<=1 then return end
            request(("rbxthumb://type=AvatarHeadShot&id=%.0f&w=420&h=420"):format(id),1)
            thumbnail(Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size352x352,2)
        end)
        task.delay(3,function()
            if not alive() or best<=3 then return end
            request(("rbxthumb://type=AvatarBust&id=%.0f&w=150&h=150"):format(id),5)
            thumbnail(Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100,4)
        end)
        thumbnail(Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size420x420,1)
    end
    return refresh
end
-- Las dos vistas comparten las mismas fuentes de imagen. Una fuente lenta
-- puede sustituir más tarde a su respaldo, sin dejar el círculo vacío.
local gameArt={slots={},url={},best=math.huge}
local function gameIcon(p,x,y,size,r)
    local plate=box(p,"GameIcon",x,y,size,size,head,r)
    stroke(plate,edge)
    local shape=icon(plate,"Experience",size/2,size/2,math.floor(size*.64),secondary)
    gameArt.slots[#gameArt.slots+1]={plate=plate,shape=shape,size=size,radius=r,images={}}
end
local function offerIcon(url,rank)
    if disposed or url=="" or gameArt.url[url] or rank>=gameArt.best then return end
    gameArt.url[url]=true
    local preload={}
    for _,slot in ipairs(gameArt.slots) do
        local image=box(slot.plate,"GameImage",0,0,slot.size,slot.size,nil,slot.radius,2,"ImageLabel")
        image.ScaleType=Enum.ScaleType.Crop
        image.ImageTransparency=0
        slot.images[rank]=image
        local function showLoaded()
            if disposed then return end
            local best=math.huge
            for priority,img in pairs(slot.images) do
                if img.IsLoaded then best=math.min(best,priority) end
            end
            slot.shape.Visible=best==math.huge
            for priority,img in pairs(slot.images) do
                -- Mantener las peticiones pendientes visibles para el cargador.
                img.ImageTransparency=(priority<=best) and 0 or 1
            end
            slot.best=best
            local slowest=0
            for _,other in ipairs(gameArt.slots) do
                slowest=math.max(slowest,other.best or math.huge)
            end
            gameArt.best=slowest
        end
        image:GetPropertyChangedSignal("IsLoaded"):Connect(showLoaded)
        image.Image=url
        showLoaded()
        preload[#preload+1]=image
    end
    task.spawn(function()
        pcall(function() game:GetService("ContentProvider"):PreloadAsync(preload) end)
    end)
end
local function requestGameArt()
    local function tryIcon()
        if disposed or game.GameId<=0 then return end
        offerIcon(("rbxthumb://type=GameIcon&id=%.0f&w=150&h=150"):format(game.GameId),1)
    end
    if game.GameId<=0 then watch(game:GetPropertyChangedSignal("GameId"),tryIcon) end
    tryIcon()
    task.delay(1.4,function()
        if disposed then return end
        tryIcon()
        if game.GameId>0 then
            offerIcon(("rbxthumb://type=GameIcon&id=%.0f&w=50&h=50"):format(game.GameId),3)
        end
        if game.PlaceId>0 then
            offerIcon(("rbxthumb://type=Asset&id=%.0f&w=420&h=420"):format(game.PlaceId),4)
        end
    end)
    task.delay(3.5,function()
        if disposed then return end
        tryIcon()
        if game.PlaceId>0 then
            offerIcon(("rbxthumb://type=GameThumbnail&id=%.0f&w=768&h=432"):format(game.PlaceId),5)
        end
    end)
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
local W,H=774,500
local portrait=false
local viewTop=70
local vw,vh=1280,572
local main=box(stage,"Menu",279,33,W,H,ink,10,4)
gradient(main,gray(5),ink)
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
            return game:GetService("TextService"):GetTextSize(t.Text,math.ceil(t.TextSize),t.Font,vec(10000,h))
        end)
        if ok and bounds then
            t.Size=off(math.max(w,math.ceil(bounds.X)+4),h)
        else
            t.AutomaticSize=Enum.AutomaticSize.X
        end
    end
    t:GetPropertyChangedSignal("Text"):Connect(measure)
    t:GetPropertyChangedSignal("TextSize"):Connect(measure)
    measure()
    table.insert(moving,{t=t,clip=clip,compact=compact,time=0,offset=0})
    return t
end
local sidebar=box(main,"Sidebar",0,0,194,H,side,10)
box(sidebar,"Fill",172,0,22,0,side).Size=UDim2.new(0,22,1,0)
box(sidebar,"Divider",193,0,1,0,edge).Size=UDim2.new(0,1,1,0)
gameIcon(sidebar,12,13,36,9)
local title="Roblox"
local sidebarTitle=titleLine(sidebar,"GameName",title,56,10,128,24,17,primaryText,3)
label(sidebar,"Sesión local",56,34,134,20,14,muted)
box(sidebar,"Separator",10,0,174,1,edge).Position=UDim2.new(0,10,1,-75)
local profile=box(sidebar,"Profile",8,0,178,59,well,9)
profile.Position=UDim2.new(0,8,1,-67)
stroke(profile,edge)
local loadAvatar=makeAvatar(profile)
main:GetPropertyChangedSignal("Visible"):Connect(function()
    if main.Visible then task.spawn(loadAvatar) end
end)
stroke(box(profile,"Online",36,40,10,10,gray(251),5,3),well,1.5)
titleLine(profile,"Username","@"..player.Name,54,7,117,23,16,primaryText,3)
local profileTitle=titleLine(profile,"Experience",title,54,30,117,21,14,secondary,2)

local function press(b,base)
    b.MouseEnter:Connect(function() tween(b,{BackgroundColor3=head},.12) end)
    b.MouseLeave:Connect(function() tween(b,{BackgroundColor3=base}) end)
    b.Activated:Connect(function()
        b.BackgroundColor3=gray(64)
        tween(b,{BackgroundColor3=base},.32)
    end)
end
local body=box(main,"Content",194,0,580,H)
local heading=box(body,"Heading",0,0,330,70)
local tabName=label(heading,"",54,9,270,32,23,primaryText,3)
local subtitle=label(heading,"",54,40,270,22,16,secondary)
local search=field(body,"Search",0,16,188,36,"Buscar")
search.BackgroundColor3=ink
make("UIPadding",search,{PaddingLeft=UDim.new(0,35),PaddingRight=UDim.new(0,6)})
local lens=icon(body,"Search",0,34,20,secondary)
lens.ZIndex=3
local mini=button(body,"Minimize",0,10,48,48)
mini.Position=UDim2.new(1,-53,0,10)
icon(mini,"Dock",24,24,22,secondary)
local view=scroll(body,"Pages",0,70,579,H-71)
view.Size=UDim2.new(1,-1,1,-71)
local empty=label(view,"Sin resultados",0,0,0,55,17,muted,1,true)
empty.Size=UDim2.new(1,0,0,55)
empty.Visible=false

local launch=button(stage,"Launcher",176,180,90,90,ink,18,30)
stroke(launch,gray(84),1.4)
local grid=box(launch,"Grid",45,45,42,42)
grid.AnchorPoint=mid
local tiles=box(grid,"Tiles",0,0,42,42)
local squares={}
for i=0,3 do
    squares[i+1]=stroke(box(tiles,"Tile",2+i%2*22,2+math.floor(i/2)*22,16,16,nil,4),primaryText,3)
end

local pill=button(stage,"Status",432,249,376,72,nil,36,6)
local badge=box(pill,"Capsule",188,36,376,72,well,36)
badge.AnchorPoint=mid
local zoom=make("UIScale",badge,{Scale=1})
gradient(badge,gray(19),gray(0))
gameIcon(badge,10,10,52,26)
local badgeTitle=titleLine(badge,"GameName",title,73,8,208,30,21,primaryText,3,true)
local activeText=label(badge,"",73,37,209,26,16,secondary,2)
local total=label(badge,"",316,12,52,48,20,primaryText,3,true)
local function countPlayers(leaving)
    local count=0
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=leaving then count=count+1 end
    end
    activeText.Text=tostring(count)..(count==1 and " jugador" or " jugadores")
    total.Text=tostring(count)
    total.TextSize=count>999 and 16 or 20
    typeSizes[total]=total.TextSize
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
            local imageId=tonumber(info.IconImageAssetId)
            if imageId and imageId>0 then
                offerIcon(("rbxassetid://%.0f"):format(imageId),2)
            end
            updateTitle(info.Name)
            return
        end
        if attempt<3 then task.wait(2*attempt) end
    end
    updateTitle("Roblox · "..id)
end
local bars={}
for i=1,4 do
    local bar=box(badge,"Level",280+i*8,36,4,22,accent,2)
    bar.AnchorPoint=mid
    bars[i]=bar
end
local open,busy=false,false
local current=1
local panels,controls={},{}
local cfg={fps=false,hidePlayers=false,light=false,shine=true,opacity=50}
local commands={}
local resetPositions
local applyPositions
local function addControl(key,name,desc,lo,hi)
    local item={key=key,name=name,desc=desc,kind=lo and "Slider" or "Toggle",
        lo=lo,hi=hi,h=lo and 64 or (desc and 74 or 44),value=cfg[key],initial=cfg[key]}
    controls[key]=item
    return item
end
local function action(key,name,desc)
    local item={name=name,desc=desc,key=key,kind="Button",h=desc and 93 or 50}
    commands[key]=item
    return item
end
-- Las demás pestañas conservan su comportamiento visual original.
-- Sus controles no se mezclan con las preferencias ni producen acciones en el juego.
local author="HOPPOPC3S"
local function toggle(name,value,desc)
    return {kind="Toggle",name=name,value=value,desc=desc,h=desc and 74 or 44}
end
local function slider(name,value,lo,hi)
    return {kind="Slider",name=name,value=value,lo=lo,hi=hi,h=64}
end
local function creditButton(name,desc)
    return {kind="Button",name=name,desc=desc,h=desc and 84 or 50}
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
        panel("Credit",{creditButton("Youtube",author),creditButton("Discord",author.." Community")},true)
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
    {"Configuración","Sesión y rendimiento",{
        panel("Interfaz",{
            addControl("fps","Mostrar FPS"),
            addControl("opacity","Opacidad de FPS (%)",nil,15,95),
            addControl("hidePlayers","Ocultar jugadores"),
            addControl("shine","Brillo plateado"),
        },false,1),
        panel("Gráficos del juego",{
            addControl("light","Modo ligero","Reduce sombras, reflejos, partículas y efectos 3D."),
        },false,1),
        panel("Servidor",{
            action("change","Cambiar de servidor","Busca otra sala pública de este juego con espacio libre."),
        },false,2),
        panel("Preferencias",{
            action("save","Guardar ajustes"),
            action("center","Centrar ventanas"),
            action("reset","Reiniciar ajustes","Restaura las opciones y posiciones originales."),
        },false,2),
    }},
}

-- La cápsula de FPS es independiente de la de jugadores y no abre el menú.
local fpsPod=button(stage,"FPS",0,0,166,52,black,26,32)
fpsPod.BackgroundTransparency=.5
fpsPod.Visible=false
stroke(fpsPod,gray(115),1).Transparency=.24
local fpsText=label(fpsPod,"— FPS",0,0,166,52,23,primaryText,3,true)
fpsText.TextStrokeTransparency=.66
fpsText.TextStrokeColor3=black
local saveHint
-- La posición pertenece únicamente al indicador. Abrir o mover el menú
-- nunca cambia sus coordenadas, su visibilidad ni su tamaño.
local fpsWidth,fpsHeight=166,52
local fpsCustom=false
local fpsHome=off(0,0)
fpsText.Size=UDim2.fromScale(1,1)
local function positionFPS()
    fpsPod.Position=fpsHome
    fpsPod.Visible=cfg.fps
end
-- Elegir una zona derecha una sola vez por resolución. Si el lateral es
-- estrecho, reservar la esquina superior derecha por encima del panel.
local function sizeFPS(left)
    local space=vw-(left+W)
    local wide=space>=196
    local tall=(vh-H)/2>=72
    local text
    if wide or tall then
        fpsWidth,fpsHeight,text=166,52,23
    elseif space>=133 then
        fpsWidth,fpsHeight,text=110,40,19
    else
        fpsWidth,fpsHeight,text=124,28,17
    end
    fpsPod.Size=off(fpsWidth,fpsHeight)
    typeSizes[fpsText]=text
    fpsText.TextSize=math.floor(text*scale.Scale+.5)/scale.Scale
    local y=math.max(20,vh*.19)
    if space<fpsWidth+22 then y=tall and 9 or 3 end
    return vw-fpsWidth-(wide and 20 or 12),y
end
-- Solo el indicador exterior muestra los FPS; no hay gráfica dentro del menú.
do
    local frames,elapsed=0,0
    watch(Run.RenderStepped,function(dt)
        if dt<=0 then return end
        frames,elapsed=frames+1,elapsed+dt
        if elapsed<.5 then return end
        local fps=math.floor(frames/elapsed+.5)
        frames,elapsed=0,0
        fpsText.Text=fps.." FPS"
    end)
end

-- Los cambios se aplican solo a la escena local y se revierten al desactivar
-- el modo. No se cambian la interfaz ni las preferencias globales de Roblox.
local performance={}
do
    local lighting=game:GetService("Lighting")
    local world=game:GetService("Workspace")
    local originals={}
    local bindings={}
    local cameraBindings={}
    local generation=0
    local previousCamera

    -- Guardar también el valor aplicado para respetar cambios posteriores del juego.
    local function lower(obj,property,value)
        if not obj then return end
        pcall(function()
            local state=originals[obj]
            if state and state[property] then return end
            local original=obj[property]
            if original==nil or original==value then return end
            obj[property]=value
            local applied=obj[property]
            if original~=applied then
                state=state or {}
                originals[obj]=state
                state[property]={old=original,applied=applied}
            end
        end)
    end
    local function restore(obj)
        local state=originals[obj]
        if not state then return end
        originals[obj]=nil
        for key,record in pairs(state) do
            pcall(function()
                if obj[key]==record.applied then obj[key]=record.old end
            end)
        end
    end
    local function disconnectAll(list)
        for i=#list,1,-1 do list[i]:Disconnect() list[i]=nil end
    end
    local function clear()
        generation=generation+1
        disconnectAll(cameraBindings)
        disconnectAll(bindings)
        previousCamera=nil
        for obj in pairs(originals) do restore(obj) end
    end
    local function listen(list,signal,callback)
        local token=generation
        list[#list+1]=signal:Connect(function(obj)
            if token==generation and not disposed and cfg.light then callback(obj) end
        end)
    end
    local function effect(obj)
        if obj:IsA("BloomEffect") or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect") then
            lower(obj,"Enabled",false)
        end
    end
    local function observeFX(root,list)
        if not root then return end
        listen(list,root.ChildAdded,effect)
        listen(list,root.ChildRemoved,restore)
        for _,obj in ipairs(root:GetChildren()) do effect(obj) end
    end
    local function cameraChanged()
        disconnectAll(cameraBindings)
        if previousCamera then
            for _,obj in ipairs(previousCamera:GetChildren()) do
                if obj:IsA("PostEffect") then restore(obj) end
            end
        end
        previousCamera=world.CurrentCamera
        observeFX(previousCamera,cameraBindings)
    end
    local function scene(obj)
        local kind=obj.ClassName
        if kind=="PointLight" or kind=="SpotLight" or kind=="SurfaceLight" then
            lower(obj,"Shadows",false)
        elseif kind=="ParticleEmitter" and obj.Enabled and obj.Rate>=12 then
            -- Limitar la emisión continua. Las ráfagas manuales siguen disponibles.
            lower(obj,"Rate",math.max(4,math.floor(obj.Rate*.35)))
        end
    end
    local function scan(token)
        -- Procesar por lotes una sola vez. Los objetos nuevos llegan por evento.
        local ok,list=pcall(function()
            return world:QueryDescendants("ParticleEmitter, PointLight, SpotLight, SurfaceLight")
        end)
        if not ok or type(list)~="table" then list=world:GetDescendants() end
        local start=os.clock()
        for i,obj in ipairs(list) do
            if token~=generation or disposed or not cfg.light then return end
            local kind=obj.ClassName
            if (kind=="PointLight" or kind=="SurfaceLight" or kind=="SpotLight" or kind=="ParticleEmitter")
                and obj:IsDescendantOf(world) then scene(obj) end
            if i%96==0 and os.clock()-start>=.0015 then
                task.wait()
                start=os.clock()
            end
        end
    end
    function performance.apply(enabled)
        clear()
        if not enabled then return end
        lower(lighting,"GlobalShadows",false)
        local terrain=world:FindFirstChildOfClass("Terrain")
        if terrain then
            lower(terrain,"WaterReflectance",0)
            lower(terrain,"WaterWaveSize",0)
        end
        observeFX(lighting,bindings)
        cameraChanged()
        listen(bindings,world:GetPropertyChangedSignal("CurrentCamera"),cameraChanged)
        listen(bindings,world.DescendantAdded,scene)
        listen(bindings,world.DescendantRemoving,restore)
        local token=generation
        task.spawn(function() scan(token) end)
    end
    cleanupPerformance=clear
end
local function applyPreference(key,v)
    if cfg[key]==v then return end
    cfg[key]=v
    if key=="fps" then
        positionFPS()
    elseif key=="opacity" then
        fpsPod.BackgroundTransparency=1-v/100
    elseif key=="hidePlayers" then
        if not busy then pill.Visible=not open and not v end
    elseif key=="light" then
        performance.apply(v)
    end
end
local clock=0
watch(Run.RenderStepped,function(dt)
    if not (main.Visible or pill.Visible) then return end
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

-- Arrastre con un dedo o con ratón.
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

-- Almacenamiento por cuenta. Se validan las opciones y las posiciones antes de usarlas.
local store={}
do
    local json=game:GetService("HttpService")
    local file="MenuLocal_"..player.UserId.."_v1.json"
    local attr="MenuLocalPreferencesV1"
    local movableItems={fps=fpsPod,players=pill,button=launch,menu=main}
    local function capture()
        local data={portrait=portrait,fpsCustom=fpsCustom}
        for key,obj in pairs(movableItems) do
            local p,size=obj.Position,obj.Size
            data[key]={x=p.X.Offset/math.max(1,vw-size.X.Offset),
                y=p.Y.Offset/math.max(1,vh-size.Y.Offset)}
        end
        return data
    end
    applyPositions=function(data)
        if type(data)~="table" or data.portrait~=portrait then return end
        for key,obj in pairs(movableItems) do
            local v=data[key]
            if type(v)=="table" and type(v.x)=="number" and type(v.y)=="number"
                and v.x>=0 and v.x<=1 and v.y>=0 and v.y<=1 then
                local size=obj.Size
                local x=math.max(2,vw-size.X.Offset-2)
                local y=math.max(2,vh-size.Y.Offset-2)
                local pos=off(math.clamp(v.x*(x+2),2,x),math.clamp(v.y*(y+2),2,y))
                if obj==fpsPod then
                    -- Compatibilidad con la posición inicial de la versión anterior.
                    local oldDefault=data.fpsCustom==nil
                        and math.abs(v.x*(vw-166)-(vw-190))<=1
                        and math.abs(v.y*(vh-52)-vh*.19)<=1
                    if data.fpsCustom~=false and not oldDefault then
                        fpsCustom=true
                        fpsHome=pos
                    end
                else
                    obj.Position=pos
                end
            end
        end
    end
    local function decode(data)
        if type(data)~="string" or #data>2048 then return end
        local ok,record=pcall(function() return json:JSONDecode(data) end)
        if ok and type(record)=="table" and record.version==1 and type(record.options)=="table" then
            return record
        end
    end
    function store.load()
        local options
        local ok,raw=pcall(function() return player:GetAttribute(attr) end)
        if ok then options=decode(raw) end
        if not options and type(readfile)=="function" then
            local found,data=pcall(readfile,file)
            if found then options=decode(data) end
        end
        if not options then return end
        applyPositions(options.positions)
        for k,r in pairs(controls) do
            local v=options.options[k]
            if type(v)==type(r.initial) and v==v then r.set(v) end
        end
        positionFPS()
        saveHint.Text="Ajustes cargados"
    end
    function store.save(reset)
        local ok,raw=pcall(function()return json:JSONEncode({version=1,options=cfg,positions=capture()})end)
        if not ok then saveHint.Text="No se pudo guardar." return end
        local session=pcall(function()player:SetAttribute(attr,raw)end)
        local disk=false
        if type(writefile)=="function" and type(readfile)=="function" then
            disk=pcall(function()
                writefile(file,raw)
                assert(readfile(file)==raw)
            end)
        end
        if disk then
            saveHint.Text=reset and "Ajustes reiniciados y guardados." or "Ajustes guardados en el dispositivo."
        elseif session then
            saveHint.Text=reset and "Reinicio solo para esta sesión." or "Guardado solo para esta sesión."
        else
            saveHint.Text="No se pudo guardar en este entorno."
        end
    end
end
commands.save.run=function() store.save(false) end
commands.center.run=function()
    resetPositions()
    saveHint.Text="Ventanas centradas"
end
commands.reset.run=function()
    for _,r in pairs(controls) do r.set(r.initial) end
    resetPositions()
    store.save(true)
end

-- Solo se consulta el listado público de Roblox para el lugar actual.
do
    local teleport=game:GetService("TeleportService")
    local json=game:GetService("HttpService")
    local change=commands.change
    local state,token,candidate="idle",0,nil
    local function status(phase,text,note)
        state=phase
        change.caption.Text=text
        change.note.Text=note
    end
    local function idle(note)
        token=token+1
        candidate=nil
        status("idle",change.name,note or change.desc)
    end
    local function lookup()
        local url="https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
        local raw=game:HttpGet(url)
        local result=json:JSONDecode(raw)
        assert(type(result.data)=="table")
        local matches={}
        for _,srv in ipairs(result.data) do
            local id=srv.id
            if type(id)=="string" and #id==36 and id:match("^[%x%-]+$") and id~=game.JobId
                and type(srv.playing)=="number" and type(srv.maxPlayers)=="number"
                and srv.playing<srv.maxPlayers then
                matches[#matches+1]=srv
            end
        end
        if #matches>0 then return matches[math.random(1,#matches)] end
    end
    watch(teleport.TeleportInitFailed,function(who,reason,_,placeId)
        if who==player and state=="joining" and (not placeId or placeId==game.PlaceId) then
            idle("No se pudo entrar. Prueba con otra sala.")
        end
    end)
    change.run=function()
        if state=="finding" or state=="joining" or disposed then return end
        token=token+1
        local ticket=token
        if state=="ready" or state=="match" then
            local target=candidate
            status("joining","Conectando…","Esperando respuesta de Roblox.")
            task.delay(18,function()
                if not disposed and ticket==token then idle("Sin respuesta. Vuelve a intentarlo.") end
            end)
            local ok=pcall(function()
                if target then teleport:TeleportToPlaceInstance(game.PlaceId,target.id,player)
                else teleport:Teleport(game.PlaceId,player) end
            end)
            if not ok and not disposed and token==ticket then idle("Roblox rechazó la conexión.") end
            return
        end
        status("finding","Buscando…","Consultando salas públicas con espacio.")
        task.delay(12,function()
            if not disposed and ticket==token and state=="finding" then idle("La búsqueda tardó demasiado.") end
        end)
        local ok,server=pcall(lookup)
        if disposed or token~=ticket then return end
        if ok and server then
            candidate=server
            status("ready","Confirmar cambio","Sala pública · "..server.playing.."/"..server.maxPlayers.." jugadores. Saldrás de la sala actual.")
        elseif ok then
            idle("Sin otra sala pública disponible. Prueba más tarde.")
            return
        else
            status("match","Reconectar con Roblox","Sin lista de salas. Roblox podría asignarte la misma.")
        end
        task.delay(15,function()
            if not disposed and ticket==token then idle() end
        end)
    end
end
local function description(p,text,y,width,height)
    local d=label(p,text,0,y,0,height,14,muted,2)
    d.Size=UDim2.new(1,-width,0,height)
    d.TextWrapped=true
    d.TextYAlignment=Enum.TextYAlignment.Top
    return d
end
local function buildRow(card,r)
    local f=box(card.list,r.name,0,0,236,r.h)
    f.Size=UDim2.new(1,-24,0,r.h)
    r.frame=f
    if r.kind=="Button" then
        local b=button(f,r.name,0,0,0,40,selected,7)
        b.Size=UDim2.new(1,0,0,40)
        stroke(b,edge)
        r.caption=label(b,r.name,0,0,0,40,16,primaryText,2,true)
        r.caption.Size=UDim2.fromScale(1,1)
        if r.desc then r.note=description(f,r.desc,44,0,46) end
        press(b,selected)
        if r.key=="reset" then saveHint=r.note end
        if r.key then
            b.Activated:Connect(function()
                if not disposed and not busy then r.run() end
            end)
        end
        return
    elseif r.kind=="Note" then
        label(f,r.name,0,2,0,23,16,primaryText,2).Size=UDim2.new(1,0,0,23)
        description(f,r.desc,30,0,110)
        return
    end
    local function caption(width,cy)
        local y=r.desc and 4 or cy-11
        label(f,r.name,0,y,0,23,16,primaryText,2).Size=UDim2.new(1,-width,0,23)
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
        local dot=box(track,"Thumb",3,3,18,18,secondary,10)
        r.set=function(value,animate)
            r.value=value
            if r.key then applyPreference(r.key,value) end
            local function apply(o,props)
                if animate then tween(o,props,.17) else for k,v in pairs(props) do o[k]=v end end
            end
            apply(track,{BackgroundColor3=value and accent or gray(50)})
            apply(border,{Color=value and gray(235) or edge})
            apply(dot,{Position=off(value and 23 or 3,3),BackgroundColor3=value and dark or secondary})
        end
        b.Activated:Connect(function() r.set(not r.value,true) end)
    else
        caption(56,15)
        local num=field(f,"Value",0,0,50,30,"")
        num.Position=UDim2.new(1,-50,0,0)
        num.TextColor3=accent
        num.TextXAlignment=Enum.TextXAlignment.Center
        num.ClearTextOnFocus=true
        local hit=button(f,"Slider",0,32,0,29)
        hit.Size=UDim2.new(1,0,0,29)
        local rail=box(hit,"Rail",0,11,0,5,gray(61),3)
        rail.Size=UDim2.new(1,0,0,5)
        local filled=box(rail,"Fill",0,0,0,5,accent,3)
        local thumb=box(rail,"Thumb",0,0,12,12,accent,6)
        thumb.AnchorPoint=mid
        r.set=function(v)
            if not v or v~=v then v=r.value end
            r.value=math.clamp(math.floor(v+.5),r.lo,r.hi)
            if r.key then applyPreference(r.key,r.value) end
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
    local function simplify(s)
        return (s:lower():gsub("á","a"):gsub("é","e"):gsub("í","i"):gsub("ó","o"):gsub("ú","u"))
    end
    local q=simplify(search.Text):match("^%s*(.-)%s*$")
    local any=false
    for _,c in ipairs(panels) do
        local active=c.page==current
        local floating=c.floating
        local matchAll=q=="" or simplify(c.name):find(q,1,true)
        local y=9
        for _,r in ipairs(c.rows) do
            local show=floating or matchAll or simplify(r.name.." "..(r.desc or "")):find(q,1,true)
            r.frame.Visible=not not show
            if show then
                r.frame.Position=off(12,y)
                y=y+r.h
            end
        end
        local visible=active and (y>9 or floating)
        local collapsed=c.closed and (q=="" or floating)
        local h=collapsed and 40 or (floating and c.h or y+42)
        local w=floating and c.w or 266
        local target={Size=off(w,h)}
        local column=portrait and 1 or c.col
        local x=column==1 and 18 or 296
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
    c.w,c.h=284,244
    c.floating=false
    table.insert(panels,c)
    local slot=button(view,c.name.."Slot",0,0,266,40,dark,9)
    c.slot=slot
    stroke(slot,edge)
    icon(slot,"Dock",133,20,20,secondary)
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
    label(top,c.name,14,0,0,40,17,primaryText,3).Size=UDim2.new(1,-14,0,40)
    local pop=button(cap,"Detach",0,0,36,40,nil,nil,3)
    pop.Position=UDim2.new(1,-74,0,0)
    c.pop=icon(pop,"Float",18,20,18,secondary)
    c.join=icon(pop,"Dock",18,20,18,secondary)
    pop.Activated:Connect(function() detach(c) end)
    local collapse=button(cap,"Collapse",0,0,38,40,nil,nil,3)
    collapse.Position=UDim2.new(1,-38,0,0)
    c.arrow=icon(collapse,"Chevron",17,20,20,primaryText)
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
    icon(c.grip,"Resize",14,14,16,secondary)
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
        tween(t.text,{TextColor3=on and primaryText or secondary})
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
    local b=button(sidebar,t[1],8,63+(i-1)*44,178,42,selected,8)
    b.BackgroundTransparency=1
    t.tab=b
    t.text=label(b,t[1],42,0,134,42,16,secondary,2)
    t.text.Size=UDim2.new(1,-44,1,0)
    t.indicator=box(b,"Selected",0,10,3,20,accent,2)
    t.outline=icon(b,t[1]=="Configuración" and "Setting" or t[1],21,21,22,secondary)
    t.active=icon(b,t[1]=="Configuración" and "Setting" or t[1],21,21,22,primaryText)
    t.mark=icon(heading,t[1]=="Configuración" and "Setting" or t[1],30,32,26,accent)
    b.Activated:Connect(function()
        if i~=current then selectPage(i) end
    end)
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
local guide=box(stage,"Guide",0,0,W,H,gray(63),12,31)
guide.BackgroundTransparency=.8
guide.Visible=false
stroke(guide,accent,1.5)
for _,sx in ipairs({1,-1}) do
    for _,sy in ipairs({1,-1}) do
        local a=box(guide,"Edge",0,0,24,2,accent,1)
        local b=box(guide,"Edge",0,0,2,24,accent,1)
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
    if inside(launch,p) or (fpsPod.Visible and inside(fpsPod,p)) then return end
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
local shellCorner=shell:FindFirstChildOfClass("UICorner")
-- Reflejo plateado. Segundos que tarda en completar una vuelta.
local MENU_LAP, PILL_LAP = 10, 5
local function silverTrim()
    -- Una sola capa cambia de padre al abrir, minimizar o animar el menú.
    local layer=box(badge,"SilverTrim",0,0,0,0,nil,nil,40)
    layer.Size=UDim2.fromScale(1,1)
    layer.Active=false
    local rounding=corner(layer,36)
    stroke(layer,gray(82),1.25)
    local phase=.13
    local pieces={}
    -- Posiciones relativas al punto más brillante, de la cola hacia la punta.
    local steps={-1,-.9,-.8,-.71,-.63,-.55,-.48,-.415,-.355,-.3,
        -.25,-.205,-.165,-.13,-.098,-.07,-.045,-.02,.015,.045,.08,.12,.17,.23,.30}
    local function brightness(u)
        local level=math.max(0,1-math.abs(u)/(u<0 and 1 or .30))
        return level*level*(3-2*level)
    end
    local function build()
        for i=1,#steps-1 do
            local a,b=steps[i],steps[i+1]
            local u=(a+b)*.5
            local light=brightness(u)
            local tint=gray(math.floor(82+173*light+.5))
            local width=1.25+light*.68+math.exp(-u*u*110)*.52
            local path=make("Path2D",layer,{Name="Reflection",Visible=true,
                Color3=tint,Thickness=width,Closed=false,ZIndex=2})
            local nodes={Path2DControlPoint.new(UDim2.fromScale(0,0)),
                Path2DControlPoint.new(UDim2.fromScale(1,0))}
            path:SetControlPoints(nodes)
            pieces[i]={a=a,b=b,path=path,nodes=nodes}
        end
    end
    -- Los clientes sin Path2D usan la misma curva con tramos más cortos.
    if not pcall(build) then
        for _,v in ipairs(layer:GetChildren()) do
            if v.Name=="Reflection" then v:Destroy() end
        end
        pieces={}
        for i=1,56 do
            local a=(i-1)*1.3/56-1
            local b=i*1.3/56-1
            local u=(a+b)/2
            local light=brightness(u)
            local f=box(layer,"Reflection",0,0,1,2,gray(math.floor(82+173*light)),2,2)
            f.AnchorPoint=mid
            pieces[i]={a=a,b=b,line=f,thickness=1.25+light}
        end
    end
    local glints={}
    for i,diameter in ipairs({22,15,10,6,3.5}) do
        local dot=box(layer,"Glint",0,0,diameter,diameter,gray(255),12,3)
        dot.AnchorPoint=mid
        dot.BackgroundTransparency=({.975,.955,.925,.84,.05})[i]
        glints[i]=dot
    end
    -- Se recorre media vuelta y se refleja en el centro para la otra mitad.
    -- Las coordenadas normalizadas evitan saltos al aplicar UIScale.
    local w,h,r,flat,vertical,arc,half
    local function at(d)
        d=d%(2*half)
        local back=d>=half
        if back then d=d-half end
        local x,y
        if d<flat then
            x,y=r+d,0
        elseif d<flat+arc then
            local angle=(d-flat)/r
            x,y=w-r+r*math.sin(angle),r-r*math.cos(angle)
        elseif d<flat+arc+vertical then
            x,y=w,r+d-flat-arc
        else
            local angle=(d-flat-arc-vertical)/r
            x,y=w-r+r*math.cos(angle),h-r+r*math.sin(angle)
        end
        if back then return w-x,h-y end
        return x,y
    end
    local function point(d)
        local x,y=at(d)
        return UDim2.fromScale(x/w,y/h)
    end
    local wasLit
    return function(dt)
        local owner,radius
        if main.Visible then owner,radius=main,10
        elseif pill.Visible then owner,radius=badge,36
        elseif shell.Visible then owner,radius=shell,shellCorner.CornerRadius.Offset
        else return end
        if layer.Parent~=owner then layer.Parent=owner end
        if wasLit~=cfg.shine then
            wasLit=cfg.shine
            for _,piece in ipairs(pieces) do
                local obj=piece.path or piece.line
                obj.Visible=wasLit
            end
            for _,dot in ipairs(glints) do dot.Visible=wasLit end
        end
        w,h=owner.Size.X.Offset,owner.Size.Y.Offset
        if w<2 or h<2 then return end
        r=math.clamp(radius,1,math.min(w,h)*.5)
        if rounding.CornerRadius.Offset~=r then rounding.CornerRadius=UDim.new(0,r) end
        if not cfg.shine then return end
        flat,vertical,arc=w-2*r,h-2*r,math.pi*r/2
        half=flat+vertical+2*arc
        local blend=math.clamp((h-72)/(H-72),0,1)
        local seconds=PILL_LAP+(MENU_LAP-PILL_LAP)*blend
        phase=(phase+dt/seconds)%1
        local headDistance=phase*2*half
        local length=math.min(320,.131*2*half)
        for _,piece in ipairs(pieces) do
            local a=headDistance+piece.a*length
            local b=headDistance+piece.b*length
            if piece.path then
                -- Solo subdividir cerca de las esquinas. Cada recta usa dos puntos.
                local t=a%half
                local endT=t+b-a
                local straight=endT<=flat or (t>=flat+arc and endT<=flat+arc+vertical)
                local n=straight and 1 or math.ceil((b-a)/math.max(2.5,r*.18))
                local nodes=piece.nodes
                for j=0,n do
                    nodes[j+1]=Path2DControlPoint.new(point(a+(b-a)*j/n))
                end
                for j=#nodes,n+2,-1 do nodes[j]=nil end
                piece.path:SetControlPoints(nodes)
            else
                local x,y=at(a)
                local u,v=at(b)
                local dx,dy=u-x,v-y
                piece.line.Position=UDim2.fromScale((x+u)/(2*w),(y+v)/(2*h))
                piece.line.Size=off(math.sqrt(dx*dx+dy*dy)+1,piece.thickness)
                piece.line.Rotation=math.deg(math.atan2(dy,dx))
            end
        end
        local tip=point(headDistance)
        for _,dot in ipairs(glints) do dot.Position=tip end
    end
end
local animateTrim=silverTrim()
animateTrim(0)
do
    local time=0
    watch(Run.RenderStepped,function(dt)
        if not (main.Visible or pill.Visible or shell.Visible) then return end
        time=time+dt
        if not shell.Visible and time+1e-5<1/60 then return end
        animateTrim(time)
        time=0
    end)
end

local function switch()
    if busy or gesture then return end
    busy=true
    open=not open
    if not open then
        local focus=Input:GetFocusedTextBox()
        if focus and focus:IsDescendantOf(screen) then focus:ReleaseFocus() end
    end
    for _,s in ipairs(squares) do tween(s,{Color=open and accent or primaryText}) end
    tween(launch,{BackgroundColor3=open and selected or ink})
    grid.Rotation=open and 24 or -24
    tween(grid,{Rotation=0},.37)
    shade.Visible=true
    tween(shade,{BackgroundTransparency=open and .48 or 1},.3)
    local anchor=cfg.hidePlayers and launch or pill
    local from,to=main,anchor
    if open then from,to=anchor,main end
    local radius=cfg.hidePlayers and 18 or 36
    shell.Position=from.Position
    shell.Size=from.Size
    shellCorner.CornerRadius=UDim.new(0,open and radius or 10)
    main.Visible=false
    pill.Visible=false
    shell.Visible=true
    animateTrim(0)
    for _,c in ipairs(panels) do if c.floating then c.frame.Visible=false end end
    tween(shellCorner,{CornerRadius=UDim.new(0,open and 10 or radius)},.3)
    local transition=tween(shell,{Position=to.Position,Size=to.Size},.32)
    transition.Completed:Once(function()
        if disposed or screen.Parent ~= gui then return end
        shell.Visible=false
        shade.Visible=open
        main.Visible=open
        pill.Visible=not open and not cfg.hidePlayers
        animateTrim(0)
        layout(false)
        busy=false
    end)
end
local function movable(b,w,h,grow)
    b.InputBegan:Connect(function(i)
        local pos=b.Position
        if begin(i,function(dx,dy)
            if b==fpsPod then
                fpsCustom=true
                fpsHome=place(pos.X.Offset+dx,pos.Y.Offset+dy,fpsWidth,fpsHeight)
                positionFPS()
            else
                b.Position=place(pos.X.Offset+dx,pos.Y.Offset+dy,w,h)
            end
        end,function(moved,cancel)
            if grow then tween(zoom,{Scale=1}) end
            if b~=fpsPod and not moved and not cancel then switch() end
        end) and grow then tween(zoom,{Scale=1.06},.12) end
    end)
end
movable(launch,90,90,false)
movable(pill,376,72,true)
movable(fpsPod,166,52,false)
mini.Activated:Connect(switch)

local initialized=false
local function fit()
    local size=viewport.AbsoluteSize
    if size.X<1 or size.Y<1 then return end
    endGesture(true)
    local oldW,oldH=vw,vh
    local prevW,prevH=W,H
    portrait=size.Y>size.X*1.13
    W=portrait and 496 or 774
    H=portrait and 588 or math.clamp(math.floor(size.Y*1.1),440,500)
    local minWidth=portrait and 558 or 944
    scale.Scale=math.min(size.X/minWidth,size.Y/(H+72))
    snapText(scale.Scale)
    main.Size=off(W,H)
    guide.Size=off(W,H)
    sidebar.Size=off(194,H)
    body.Size=off(W-194,H)
    local step=math.min(51,math.floor((H-142)/8))
    for i,t in ipairs(tabs) do
        t.tab.Position=off(8,63+(i-1)*step)
        t.tab.Size=off(178,step-2)
        local cy=math.floor((step-2)/2)
        t.active.Position=off(21,cy)
        t.outline.Position=off(21,cy)
        t.indicator.Position=off(0,cy-10)
    end
    viewTop=portrait and 117 or 70
    view.Position=off(0,viewTop)
    view.Size=UDim2.new(1,-1,1,-viewTop-1)
    search.Size=off(portrait and 266 or 176,36)
    search.Position=portrait and off(18,69) or off(346,16)
    lens.Position=portrait and off(36,87) or off(364,34)
    tabName.Size=off(portrait and 190 or 270,32)
    subtitle.Size=off(portrait and 190 or 270,22)
    vw,vh=size.X/scale.Scale,size.Y/scale.Scale
    stage.Size=off(vw,vh)
    local function adjust(f,w,h,x,y)
        if initialized then
            local a=f.Position
            x=(a.X.Offset+(f==main and prevW or w)/2)/oldW*vw-w/2
            y=(a.Y.Offset+(f==main and prevH or h)/2)/oldH*vh-h/2
        end
        f.Position=place(x,y,w,h)
    end
    local left=math.min(vw-W-2,(vw-W)/2+26)
    adjust(main,W,H,left,(vh-H)/2-3)
    adjust(pill,376,72,(vw-376)/2-29,(vh-72)/2-2)
    local prevWidth,prevHeight=fpsWidth,fpsHeight
    local fpsX,fpsY=sizeFPS(left)
    if initialized and fpsCustom then
        fpsX=fpsHome.X.Offset*(vw-fpsWidth)/math.max(1,oldW-prevWidth)
        fpsY=fpsHome.Y.Offset*(vh-fpsHeight)/math.max(1,oldH-prevHeight)
    end
    fpsHome=place(fpsX,fpsY,fpsWidth,fpsHeight)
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
    positionFPS()
    animateTrim(0)
    layout(false)
end
resetPositions=function()
    fpsCustom=false
    initialized=false
    for _,c in ipairs(panels) do
        if c.floating then
            c.floating=false
            c.frame.Parent=view
            c.frame.ZIndex=1
        end
        c.w,c.h=284,244
        if c.page==#tabs then c.closed=false end
    end
    floats={}
    search.Text=""
    view.CanvasPosition=vec(0,0)
    fit()
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
store.load()
animateTrim(0)
screen.Enabled=true
task.spawn(requestGameArt)
task.spawn(loadGameName)
task.spawn(loadAvatar)
