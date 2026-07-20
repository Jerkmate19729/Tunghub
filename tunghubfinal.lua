local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local UserInputService = game:GetService('UserInputService')
local Workspace = game:GetService('Workspace')
local Lighting = game:GetService('Lighting')
local TeleportService = game:GetService('TeleportService')
local HttpService = game:GetService('HttpService')
local LogService = game:GetService('LogService')
local VirtualUser = game:GetService('VirtualUser')
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()
local WindUI = loadstring(game:HttpGet(
[[https://github.com/Footagesus/WindUI/releases/latest/download/main.lua]]))()
local Window = WindUI:CreateWindow({
    Title = 'Tung Hub',
    Icon = 'sparkles',
    Author = 'Tung Hub',
    Folder = 'TungHub',
    Size = UDim2.fromOffset(620, 480),
    Transparent = true,
    Theme = 'Dark',
    Resizable = true,
    SideBarWidth = 200,
})
local Tabs = {
    Movement = Window:Tab({
        Title = 'Movement',
        Icon = 'footprints',
    }),
    Teleport = Window:Tab({
        Title = 'Teleport',
        Icon = 'map-pin',
    }),
    Visuals = Window:Tab({
        Title = 'Visuals',
        Icon = 'eye',
    }),
    Player = Window:Tab({
        Title = 'Player',
        Icon = 'user',
    }),
    ServerHopper = Window:Tab({
        Title = 'Server Hopper',
        Icon = 'server',
    }),
    Extras = Window:Tab({
        Title = 'Extras',
        Icon = 'wand-sparkles',
    }),
    Scripts = Window:Tab({
        Title = 'Scripts',
        Icon = 'code',
    }),
    Misc = Window:Tab({
        Title = 'Misc',
        Icon = 'wrench',
    }),
}

local function Notify(title, content, icon)
    WindUI:Notify({
        Title = title,
        Content = content,
        Duration = 4,
        Icon = icon or 'info',
    })
end

local State = {
    Fly = false,
    FlySpeed = 50,
    WalkSpeed = 16,
    JumpPower = 50,
    InfiniteJump = false,
    Noclip = false,
    WalkOnWater = false,
    Spin = false,
    ClickTP = false,
    SavedCFrame = nil,
    Fullbright = false,
    ESPNames = false,
    ESPBoxes = false,
    GodMode = false,
    AutoHeal = false,
    Resize = 1,
    Freeze = false,
    AntiAFK = false,
    AutoRejoin = false,
    FPSUnlock = false,
    Ghost = 0,
}
local Connections = {}
local NameESPCache = {}
local BoxESPCache = {}
local BringTarget

local function AddConn(name, conn)
    if Connections[name] then
        Connections[name]:Disconnect()
    end

    Connections[name] = conn
end
local function DisconnectConn(name)
    if Connections[name] then
        Connections[name]:Disconnect()

        Connections[name] = nil
    end
end
local function GetChar()
    return LocalPlayer.Character
end
local function GetHum()
    local c = GetChar()

    return c and c:FindFirstChildOfClass('Humanoid')
end
local function GetRoot()
    local c = GetChar()

    return c and c:FindFirstChild('HumanoidRootPart')
end
local function GetOtherPlayerNames()
    local names = {}

    for _, p in ipairs(Players:GetPlayers())do
        if p ~= LocalPlayer then
            table.insert(names, p.Name)
        end
    end

    if #names == 0 then
        table.insert(names, 'None')
    end

    return names
end

local FlyBV, FlyBAV
local FlyMobileGui
local FlyMobileUp, FlyMobileDown = false, false

local function CreateMobileFlyButtons()
    if not UserInputService.TouchEnabled then
        return
    end

    local playerGui = LocalPlayer:WaitForChild('PlayerGui')
    local gui = Instance.new('ScreenGui')

    gui.Name = 'TungHubFlyControls'
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = playerGui

    local function makeButton(text, position, onDown, onUp)
        local button = Instance.new('TextButton')

        button.Text = text
        button.Font = Enum.Font.GothamBold
        button.TextScaled = true
        button.TextColor3 = Color3.new(1, 1, 1)
        button.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        button.BackgroundTransparency = 0.25
        button.Size = UDim2.new(0, 70, 0, 70)
        button.Position = position
        button.Parent = gui

        local corner = Instance.new('UICorner')

        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = button

        button.MouseButton1Down:Connect(onDown)
        button.MouseButton1Up:Connect(onUp)
        button.TouchLongPress:Connect(function(_, state)
            if state == Enum.UserInputState.Begin then
                onDown()
            elseif state == Enum.UserInputState.End then
                onUp()
            end
        end)

        return button
    end

    makeButton('Up', UDim2.new(1, -100, 1, -220), function()
        FlyMobileUp = true
    end, function()
        FlyMobileUp = false
    end)
    makeButton('Down', UDim2.new(1, -100, 1, -140), function()
        FlyMobileDown = true
    end, function()
        FlyMobileDown = false
    end)

    FlyMobileGui = gui
end
local function DestroyMobileFlyButtons()
    if FlyMobileGui then
        FlyMobileGui:Destroy()

        FlyMobileGui = nil
    end

    FlyMobileUp, FlyMobileDown = false, false
end
local function StartFly()
    local root, hum = GetRoot(), GetHum()

    if not root or not hum then
        return
    end

    hum.PlatformStand = true
    FlyBV = Instance.new('BodyVelocity')
    FlyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    FlyBV.Velocity = Vector3.new()
    FlyBV.Parent = root
    FlyBAV = Instance.new('BodyAngularVelocity')
    FlyBAV.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    FlyBAV.AngularVelocity = Vector3.new()
    FlyBAV.Parent = root

    CreateMobileFlyButtons()
    AddConn('Fly', RunService.RenderStepped:Connect(function()
        if not State.Fly or not FlyBV then
            return
        end

        local dir = Vector3.new()
        local cf = Camera.CFrame

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            dir += cf.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            dir -= cf.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            dir -= cf.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            dir += cf.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            dir += Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            dir -= Vector3.new(0, 1, 0)
        end

        local currentHum = GetHum()

        if currentHum and currentHum.MoveDirection.Magnitude > 0 then
            dir += currentHum.MoveDirection
        end
        if FlyMobileUp then
            dir += Vector3.new(0, 1, 0)
        end
        if FlyMobileDown then
            dir -= Vector3.new(0, 1, 0)
        end
        if dir.Magnitude > 0 then
            dir = dir.Unit
        end

        FlyBV.Velocity = dir * State.FlySpeed
    end))
end
local function StopFly()
    DisconnectConn('Fly')

    local hum = GetHum()

    if hum then
        hum.PlatformStand = false
    end
    if FlyBV then
        FlyBV:Destroy()

        FlyBV = nil
    end
    if FlyBAV then
        FlyBAV:Destroy()

        FlyBAV = nil
    end

    DestroyMobileFlyButtons()
end

Tabs.Movement:Toggle({
    Title = 'Fly',
    Default = false,
    Callback = function(state)
        State.Fly = state

        if state then
            StartFly()
        else
            StopFly()
        end
    end,
})
Tabs.Movement:Slider({
    Title = 'Fly Speed',
    Value = {
        Min = 10,
        Max = 250,
        Default = 50,
    },
    Callback = function(v)
        State.FlySpeed = v
    end,
})
Tabs.Movement:Slider({
    Title = 'Walk Speed',
    Value = {
        Min = 16,
        Max = 300,
        Default = 16,
    },
    Callback = function(v)
        State.WalkSpeed = v

        local hum = GetHum()

        if hum then
            hum.WalkSpeed = v
        end
    end,
})
Tabs.Movement:Slider({
    Title = 'Jump Power',
    Value = {
        Min = 50,
        Max = 300,
        Default = 50,
    },
    Callback = function(v)
        State.JumpPower = v

        local hum = GetHum()

        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = v
        end
    end,
})
Tabs.Movement:Toggle({
    Title = 'Infinite Jump',
    Callback = function(state)
        State.InfiniteJump = state
    end,
})
Tabs.Movement:Toggle({
    Title = 'Noclip',
    Callback = function(state)
        State.Noclip = state
    end,
})
Tabs.Movement:Toggle({
    Title = 'Walk On Water',
    Callback = function(state)
        State.WalkOnWater = state
    end,
})
Tabs.Movement:Toggle({
    Title = 'Spin',
    Callback = function(state)
        State.Spin = state
    end,
})
Tabs.Teleport:Toggle({
    Title = 'Click TP',
    Callback = function(state)
        State.ClickTP = state
    end,
})
Tabs.Teleport:Dropdown({
    Title = 'TP to Player',
    Values = GetOtherPlayerNames(),
    Value = GetOtherPlayerNames()[1],
    Callback = function(name)
        local target = Players:FindFirstChild(name)
        local root = GetRoot()

        if target and target.Character and root then
            local targetRoot = target.Character:FindFirstChild('HumanoidRootPart')

            if targetRoot then
                root.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0)

                Notify('Teleport', 'Teleported to ' .. name)
            end
        end
    end,
})
Tabs.Teleport:Dropdown({
    Title = 'Bring Target',
    Values = GetOtherPlayerNames(),
    Value = GetOtherPlayerNames()[1],
    Callback = function(name)
        BringTarget = name
    end,
})
Tabs.Teleport:Button({
    Title = 'Bring Player',
    Desc = 'May be corrected by games with strict network ownership',
    Callback = function()
        local target = BringTarget and Players:FindFirstChild(BringTarget)
        local root = GetRoot()

        if target and target.Character and root then
            local targetRoot = target.Character:FindFirstChild('HumanoidRootPart')

            if targetRoot then
                targetRoot.CFrame = root.CFrame + root.CFrame.LookVector * 3
            end
        end
    end,
})
Tabs.Teleport:Button({
    Title = 'Save Position',
    Callback = function()
        local root = GetRoot()

        if root then
            State.SavedCFrame = root.CFrame

            Notify('Saved', 'Current position saved.')
        end
    end,
})
Tabs.Teleport:Button({
    Title = 'Load Position',
    Callback = function()
        local root = GetRoot()

        if root and State.SavedCFrame then
            root.CFrame = State.SavedCFrame

            Notify('Loaded', 'Teleported to saved position.')
        end
    end,
})
Tabs.Teleport:Button({
    Title = 'TP to Spawn',
    Callback = function()
        local spawnPoint = Workspace:FindFirstChildOfClass('SpawnLocation')
        local root = GetRoot()

        if spawnPoint and root then
            root.CFrame = spawnPoint.CFrame + Vector3.new(0, 3, 0)
        end
    end,
})

local origAmbient, origOutdoorAmbient, origBrightness

Tabs.Visuals:Toggle({
    Title = 'Fullbright',
    Callback = function(state)
        State.Fullbright = state

        if state then
            origAmbient, origOutdoorAmbient, origBrightness = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            Lighting.Brightness = 2
            Lighting.GlobalShadows = false
        else
            Lighting.Ambient = origAmbient or Lighting.Ambient
            Lighting.OutdoorAmbient = origOutdoorAmbient or Lighting.OutdoorAmbient
            Lighting.Brightness = origBrightness or Lighting.Brightness
            Lighting.GlobalShadows = true
        end
    end,
})

local origFogEnd, origFogStart

Tabs.Visuals:Toggle({
    Title = 'Remove Fog',
    Callback = function(state)
        if state then
            origFogEnd, origFogStart = Lighting.FogEnd, Lighting.FogStart
            Lighting.FogEnd = 1e8
            Lighting.FogStart = 0
        else
            Lighting.FogEnd = origFogEnd or 100000
            Lighting.FogStart = origFogStart or 0
        end
    end,
})

local function AddNameESP(player)
    if player == LocalPlayer or NameESPCache[player] then
        return
    end

    local gui = Instance.new('BillboardGui')

    gui.Name = 'UniversalNameESP'
    gui.Size = UDim2.new(0, 150, 0, 16)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true

    local label = Instance.new('TextLabel')

    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 1, 0)
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.Font = Enum.Font.Gotham
    label.TextScaled = true
    label.Text = player.Name
    label.Parent = gui

    local function bind(char)
        local root = char:FindFirstChild('HumanoidRootPart')

        if root then
            gui.Adornee = root
            gui.Parent = root
        end
    end

    if player.Character then
        bind(player.Character)
    end

    local conn = player.CharacterAdded:Connect(bind)

    NameESPCache[player] = {
        GUI = gui,
        Conn = conn,
    }
end
local function RemoveNameESP(player)
    local data = NameESPCache[player]

    if data then
        if data.Conn then
            data.Conn:Disconnect()
        end
        if data.GUI then
            data.GUI:Destroy()
        end

        NameESPCache[player] = nil
    end
end

Tabs.Visuals:Toggle({
    Title = 'ESP Names',
    Callback = function(state)
        State.ESPNames = state

        if state then
            for _, p in ipairs(Players:GetPlayers())do
                AddNameESP(p)
            end

            AddConn('ESPNamesAdded', Players.PlayerAdded:Connect(AddNameESP))
        else
            for p in pairs(NameESPCache)do
                RemoveNameESP(p)
            end

            DisconnectConn('ESPNamesAdded')
        end
    end,
})

local function AddBoxESP(player)
    if player == LocalPlayer or BoxESPCache[player] then
        return
    end

    local entry = {
        Highlight = nil,
        Conn = nil,
    }

    local function apply(char)
        local hl = Instance.new('Highlight')

        hl.FillColor = Color3.fromRGB(255, 0, 0)
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.FillTransparency = 0.5
        hl.OutlineTransparency = 0
        hl.Parent = char
        entry.Highlight = hl
    end

    if player.Character then
        apply(player.Character)
    end

    entry.Conn = player.CharacterAdded:Connect(apply)
    BoxESPCache[player] = entry
end
local function RemoveBoxESP(player)
    local data = BoxESPCache[player]

    if data then
        if data.Highlight then
            data.Highlight:Destroy()
        end
        if data.Conn then
            data.Conn:Disconnect()
        end

        BoxESPCache[player] = nil
    end
end

Tabs.Visuals:Toggle({
    Title = 'ESP Boxes',
    Callback = function(state)
        State.ESPBoxes = state

        if state then
            for _, p in ipairs(Players:GetPlayers())do
                AddBoxESP(p)
            end

            AddConn('ESPBoxesAdded', Players.PlayerAdded:Connect(AddBoxESP))
        else
            for p in pairs(BoxESPCache)do
                RemoveBoxESP(p)
            end

            DisconnectConn('ESPBoxesAdded')
        end
    end,
})

local savedCamType

Tabs.Visuals:Toggle({
    Title = 'Freecam',
    Callback = function(state)
        if state then
            savedCamType = Camera.CameraType
            Camera.CameraType = Enum.CameraType.Scriptable

            AddConn('Freecam', RunService.RenderStepped:Connect(function(dt)
                local dir = Vector3.new()

                if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                    dir += Camera.CFrame.LookVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                    dir -= Camera.CFrame.LookVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                    dir -= Camera.CFrame.RightVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                    dir += Camera.CFrame.RightVector
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.E) then
                    dir += Vector3.new(0, 1, 0)
                end
                if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
                    dir -= Vector3.new(0, 1, 0)
                end
                if dir.Magnitude > 0 then
                    Camera.CFrame = Camera.CFrame + dir.Unit * 60 * dt
                end
            end))
        else
            DisconnectConn('Freecam')

            Camera.CameraType = savedCamType or Enum.CameraType.Custom
        end
    end,
})
Tabs.Visuals:Slider({
    Title = 'Field of View',
    Value = {
        Min = 30,
        Max = 120,
        Default = 70,
    },
    Callback = function(v)
        Camera.FieldOfView = v
    end,
})
Tabs.Visuals:Slider({
    Title = 'Time of Day',
    Value = {
        Min = 0,
        Max = 24,
        Default = 14,
    },
    Callback = function(v)
        Lighting.ClockTime = v
    end,
})
Tabs.Visuals:Toggle({
    Title = 'FPS Boost',
    Desc = 'Disables particles, trails and shadows',
    Callback = function(state)
        for _, obj in ipairs(Workspace:GetDescendants())do
            if obj:IsA('ParticleEmitter') or obj:IsA('Trail') or obj:IsA('Smoke') or obj:IsA('Fire') or obj:IsA('Sparkles') then
                obj.Enabled = not state
            end
        end

        Lighting.GlobalShadows = not state
    end,
})
Tabs.Visuals:Slider({
    Title = 'Ghost Mode (Transparency %)',
    Value = {
        Min = 0,
        Max = 100,
        Default = 0,
    },
    Callback = function(v)
        State.Ghost = v / 100

        local char = GetChar()

        if char then
            for _, part in ipairs(char:GetDescendants())do
                if part:IsA('BasePart') or part:IsA('Decal') then
                    part.Transparency = State.Ghost
                end
            end
        end
    end,
})
Tabs.Player:Toggle({
    Title = 'God Mode',
    Desc = 'Only affects client-side health; server may override',
    Callback = function(state)
        State.GodMode = state

        local hum = GetHum()

        if hum then
            if state then
                hum.MaxHealth = 1e9
                hum.Health = 1e9
            else
                hum.MaxHealth = 100
                hum.Health = 100
            end
        end
    end,
})
Tabs.Player:Toggle({
    Title = 'Auto Heal',
    Callback = function(state)
        State.AutoHeal = state
    end,
})
Tabs.Player:Slider({
    Title = 'Character Size (%)',
    Value = {
        Min = 50,
        Max = 300,
        Default = 100,
    },
    Callback = function(v)
        State.Resize = v / 100

        local hum = GetHum()

        if hum then
            pcall(function()
                hum.HeadScale = State.Resize
                hum.BodyDepthScale = State.Resize
                hum.BodyWidthScale = State.Resize
                hum.BodyHeightScale = State.Resize
            end)
        end
    end,
})
Tabs.Player:Toggle({
    Title = 'Freeze',
    Callback = function(state)
        State.Freeze = state

        local root = GetRoot()

        if root then
            root.Anchored = state
        end
    end,
})
Tabs.Player:Button({
    Title = 'Sit',
    Callback = function()
        local hum = GetHum()

        if hum then
            hum.Sit = true
        end
    end,
})
Tabs.Player:Button({
    Title = 'Respawn',
    Callback = function()
        LocalPlayer:LoadCharacter()
    end,
})
pcall(function()
    Tabs.Misc:Section({
        Title = 'Appearance',
    })
end)
Tabs.Misc:Dropdown({
    Title = 'UI Theme',
    Values = {
        'Dark',
        'Light',
    },
    Value = 'Dark',
    Callback = function(v)
        local applied = pcall(function()
            WindUI:SetTheme(v)
        end)

        if not applied then
            applied = pcall(function()
                Window:SetTheme(v)
            end)
        end
        if not applied then
            Notify('Theme', "Your WindUI version doesn't support live theme switching.", 'alert-triangle')
        end
    end,
})
Tabs.Misc:Colorpicker({
    Title = 'UI Accent Color',
    Default = Color3.fromRGB(85, 170, 255),
    Callback = function(color)
        local applied = pcall(function()
            WindUI:SetAccentColor(color)
        end)

        if not applied then
            applied = pcall(function()
                Window:SetAccentColor(color)
            end)
        end
        if not applied then
            applied = pcall(function()
                WindUI:SetTheme({Accent = color})
            end)
        end
        if applied then
            Notify('Theme', 'Accent color updated.')
        else
            Notify('Theme', "Your WindUI version doesn't support live accent changes.", 'alert-triangle')
        end
    end,
})
pcall(function()
    Tabs.Misc:Section({
        Title = 'General',
    })
end)
Tabs.Misc:Toggle({
    Title = 'Anti AFK',
    Callback = function(state)
        State.AntiAFK = state
    end,
})
Tabs.Misc:Toggle({
    Title = 'Auto Rejoin on Kick',
    Desc = 'Best-effort; not all disconnect types are catchable',
    Callback = function(state)
        State.AutoRejoin = state
    end,
})
Tabs.Misc:Toggle({
    Title = 'Unlock FPS Cap',
    Callback = function(state)
        State.FPSUnlock = state

        if setfpscap then
            pcall(setfpscap, state and 0 or 60)
        else
            Notify('Unsupported', "Your executor doesn't support setfpscap.", 'alert-triangle')
        end
    end,
})

local HopperSortMode = 'Lowest Players'
local CachedServers = {}

local function ShuffleServers(list)
    for i = #list, 2, -1 do
        local j = math.random(i)

        list[i], list[j] = list[j], list[i]
    end
end
local function SortServers(list)
    if HopperSortMode == 'Random' then
        ShuffleServers(list)

        return
    end

    table.sort(list, function(a, b)
        if HopperSortMode == 'Highest Players' then
            return (a.playing or 0) > (b.playing or 0)
        end

        return (a.playing or 0) < (b.playing or 0)
    end)
end
local function FetchServers()
    local ok, body = pcall(function()
        return game:HttpGet(string.format(
[[https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true]], game.PlaceId))
    end)

    if not ok or not body then
        return nil, 'HTTP request failed (executor may not support it).'
    end

    local decodeOk, data = pcall(HttpService.JSONDecode, HttpService, body)

    if not decodeOk or type(data) ~= 'table' or not data.data then
        return nil, 'Failed to parse server list response.'
    end

    local list = {}

    for _, server in ipairs(data.data)do
        if server.id ~= game.JobId and server.playing and server.maxPlayers and server.playing < server.maxPlayers then
            table.insert(list, server)
        end
    end

    return list
end
local function JoinServerId(jobId)
    if not jobId or jobId == '' then
        return
    end

    pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer)
    end)
end

Tabs.ServerHopper:Dropdown({
    Title = 'Sort Mode',
    Values = {
        'Lowest Players',
        'Highest Players',
        'Random',
    },
    Value = 'Lowest Players',
    Callback = function(v)
        HopperSortMode = v
    end,
})
Tabs.ServerHopper:Button({
    Title = 'Refresh Server List',
    Callback = function()
        local list, err = FetchServers()

        if not list then
            Notify('Server Hopper', err, 'alert-triangle')

            return
        end

        CachedServers = list

        Notify('Server Hopper', 'Found ' .. #list .. ' available server(s).')
    end,
})
Tabs.ServerHopper:Button({
    Title = 'Fast Hop',
    Desc = 'Joins the best server for the selected sort mode',
    Callback = function()
        if #CachedServers == 0 then
            local list, err = FetchServers()

            if not list then
                Notify('Server Hopper', err, 'alert-triangle')

                return
            end

            CachedServers = list
        end
        if #CachedServers == 0 then
            Notify('Server Hopper', 'No available servers found.', 'alert-triangle')

            return
        end

        SortServers(CachedServers)
        JoinServerId(CachedServers[1].id)
    end,
})
Tabs.ServerHopper:Button({
    Title = 'Random Hop',
    Callback = function()
        if #CachedServers == 0 then
            local list, err = FetchServers()

            if not list then
                Notify('Server Hopper', err, 'alert-triangle')

                return
            end

            CachedServers = list
        end
        if #CachedServers == 0 then
            Notify('Server Hopper', 'No available servers found.', 'alert-triangle')

            return
        end

        JoinServerId(CachedServers[math.random(1, #CachedServers)].id)
    end,
})
Tabs.ServerHopper:Input({
    Title = 'Join by Server ID',
    Placeholder = 'Paste a JobId here',
    Callback = function(text)
        JoinServerId(text)
    end,
})
Tabs.ServerHopper:Button({
    Title = 'Rejoin Same Server',
    Callback = function()
        JoinServerId(game.JobId)
    end,
})
Tabs.ServerHopper:Button({
    Title = 'Copy Current JobId',
    Callback = function()
        if setclipboard then
            setclipboard(game.JobId)
            Notify('Copied', 'JobId copied to clipboard.')
        else
            Notify('Unsupported', "Your executor doesn't support setclipboard.", 'alert-triangle')
        end
    end,
})

local BtoolsActive = false
local GrabbedPart
local GrabbedOriginalCollide

local function MakeToolBase(name)
    local tool = Instance.new('Tool')

    tool.Name = name
    tool.RequiresHandle = false
    tool.CanBeDropped = false

    return tool
end
local function ReleaseGrabbedPart()
    if GrabbedPart and GrabbedOriginalCollide ~= nil then
        pcall(function()
            GrabbedPart.CanCollide = GrabbedOriginalCollide
        end)
    end

    GrabbedPart = nil
    GrabbedOriginalCollide = nil
end
local function GiveBtools()
    local backpack = LocalPlayer:FindFirstChild('Backpack')

    if not backpack then
        return
    end

    local cloneTool = MakeToolBase('Clone Tool')

    cloneTool.Activated:Connect(function()
        local target = Mouse.Target
        local char = GetChar()

        if target and target:IsA('BasePart') and (not char or not target:IsDescendantOf(char)) then
            local clone = target:Clone()

            clone.Parent = Workspace
            clone.CFrame = target.CFrame + Vector3.new(0, 2, 0)
        end
    end)

    cloneTool.Parent = backpack

    local deleteTool = MakeToolBase('Delete Tool')

    deleteTool.Activated:Connect(function()
        local target = Mouse.Target
        local char = GetChar()

        if target and target:IsA('BasePart') and (not char or not target:IsDescendantOf(char)) then
            target:Destroy()
        end
    end)

    deleteTool.Parent = backpack

    local grabTool = MakeToolBase('Grab Tool')

    grabTool.Activated:Connect(function()
        if GrabbedPart then
            ReleaseGrabbedPart()

            return
        end

        local target = Mouse.Target
        local char = GetChar()

        if target and target:IsA('BasePart') and (not char or not target:IsDescendantOf(char)) then
            GrabbedPart = target
            GrabbedOriginalCollide = target.CanCollide
            target.CanCollide = false
        end
    end)

    grabTool.Parent = backpack

    AddConn('GrabTool', RunService.RenderStepped:Connect(function()
        if GrabbedPart and Mouse.Hit then
            GrabbedPart.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 2, 0))
        end
    end))
end
local function RemoveBtools()
    ReleaseGrabbedPart()
    DisconnectConn('GrabTool')

    local names = {
        ['Clone Tool'] = true,
        ['Delete Tool'] = true,
        ['Grab Tool'] = true,
    }
    local backpack = LocalPlayer:FindFirstChild('Backpack')

    if backpack then
        for _, t in ipairs(backpack:GetChildren())do
            if names[t.Name] then
                t:Destroy()
            end
        end
    end

    local char = GetChar()

    if char then
        for _, t in ipairs(char:GetChildren())do
            if t:IsA('Tool') and names[t.Name] then
                t:Destroy()
            end
        end
    end
end

AddConn('BtoolsReleaseOnRespawn', LocalPlayer.CharacterAdded:Connect(function(
    char
)
    ReleaseGrabbedPart()

    local hum = char:WaitForChild('Humanoid', 5)

    if hum then
        hum.Died:Connect(ReleaseGrabbedPart)
    end
end))

do
    local existingChar = GetChar()
    local existingHum = existingChar and existingChar:FindFirstChildOfClass('Humanoid')

    if existingHum then
        existingHum.Died:Connect(ReleaseGrabbedPart)
    end
end

Tabs.Extras:Toggle({
    Title = 'Btools (Clone / Delete / Grab)',
    Desc = 
[[Classic building tools; only affects unanchored parts you can touch]],
    Callback = function(state)
        BtoolsActive = state

        if state then
            GiveBtools()
            Notify('Btools', 'Tools added to your backpack.')
        else
            RemoveBtools()
            Notify('Btools', 'Tools removed.')
        end
    end,
})

local SpectateTarget

Tabs.Extras:Dropdown({
    Title = 'Spectate Target',
    Values = GetOtherPlayerNames(),
    Value = GetOtherPlayerNames()[1],
    Callback = function(name)
        SpectateTarget = name
    end,
})
Tabs.Extras:Toggle({
    Title = 'Spectate',
    Callback = function(state)
        if state then
            local target = SpectateTarget and Players:FindFirstChild(SpectateTarget)

            if not target then
                Notify('Spectate', 'Pick a target first.', 'alert-triangle')

                return
            end

            AddConn('Spectate', RunService.RenderStepped:Connect(function()
                local char = target.Character
                local head = char and char:FindFirstChild('Head')

                if head then
                    Camera.CameraType = Enum.CameraType.Scriptable
                    Camera.CFrame = head.CFrame * CFrame.new(0, 0, 5) * CFrame.Angles(0, math.pi, 0)
                end
            end))
        else
            DisconnectConn('Spectate')

            Camera.CameraType = Enum.CameraType.Custom
        end
    end,
})
Tabs.Extras:Input({
    Title = 'Fake Chat Bubble',
    Placeholder = 'Type a message and press enter',
    Callback = function(text)
        local char = GetChar()

        if char and text and #text > 0 then
            pcall(function()
                game:GetService('Chat'):Chat(char:FindFirstChild('Head') or char.PrimaryPart, text)
            end)
        end
    end,
})
Tabs.Extras:Toggle({
    Title = 'Rainbow Character',
    Callback = function(state)
        if state then
            AddConn('Rainbow', RunService.Heartbeat:Connect(function()
                local char = GetChar()

                if not char then
                    return
                end

                local color = Color3.fromHSV((tick() % 5) / 5, 1, 1)

                for _, part in ipairs(char:GetDescendants())do
                    if part:IsA('BasePart') then
                        part.Color = color
                    end
                end
            end))
        else
            DisconnectConn('Rainbow')
        end
    end,
})
Tabs.Extras:Button({
    Title = 'Naked',
    Desc = 'Removes your own accessories and clothing locally',
    Callback = function()
        local char = GetChar()

        if not char then
            return
        end

        for _, item in ipairs(char:GetChildren())do
            if item:IsA('Accessory') or item:IsA('Clothing') then
                item:Destroy()
            end
        end
    end,
})

local MusicSound

Tabs.Extras:Input({
    Title = 'Play Sound (Sound ID)',
    Placeholder = 'e.g. 1840777912',
    Callback = function(text)
        local id = tonumber(text)

        if not id then
            Notify('Music', 'Enter a valid numeric sound id.', 'alert-triangle')

            return
        end
        if MusicSound then
            MusicSound:Destroy()
        end

        MusicSound = Instance.new('Sound')
        MusicSound.SoundId = 'rbxassetid://' .. id
        MusicSound.Looped = true
        MusicSound.Volume = 1
        MusicSound.Parent = GetRoot() or Camera

        MusicSound:Play()
    end,
})
Tabs.Extras:Button({
    Title = 'Stop Sound',
    Callback = function()
        if MusicSound then
            MusicSound:Stop()
            MusicSound:Destroy()

            MusicSound = nil
        end
    end,
})
Tabs.Extras:Button({
    Title = 'Explode Effect',
    Desc = 'Cosmetic only, does not damage anything',
    Callback = function()
        local root = GetRoot()

        if not root then
            return
        end

        local explosion = Instance.new('Explosion')

        explosion.Position = root.Position
        explosion.BlastRadius = 0
        explosion.BlastPressure = 0
        explosion.Parent = Workspace
    end,
})
Tabs.Extras:Button({
    Title = 'Copy Player List',
    Callback = function()
        local names = {}

        for _, p in ipairs(Players:GetPlayers())do
            table.insert(names, p.Name .. ' (' .. p.UserId .. ')')
        end

        local text = table.concat(names, '\n')

        if setclipboard then
            setclipboard(text)
            Notify('Copied', 'Player list copied to clipboard.')
        else
            print(text)
            Notify('Player List', 'Printed to console (no clipboard support).')
        end
    end,
})

local lastInfiniteJumpTick = 0

AddConn('InfiniteJump', UserInputService.JumpRequest:Connect(function()
    if not State.InfiniteJump then
        return
    end

    local now = os.clock()

    if now - lastInfiniteJumpTick < 0.2 then
        return
    end

    lastInfiniteJumpTick = now

    local hum = GetHum()

    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

local PhysicsService = game:GetService('PhysicsService')
local NOCLIP_GROUP = 'TungHubNoclip'

pcall(function()
    PhysicsService:RegisterCollisionGroup(NOCLIP_GROUP)
    PhysicsService:CollisionGroupSetCollidable(NOCLIP_GROUP, 'Default', false)
    PhysicsService:CollisionGroupSetCollidable(NOCLIP_GROUP, NOCLIP_GROUP, false)
end)
AddConn('Noclip', RunService.Stepped:Connect(function()
    local char = GetChar()

    if not char then
        return
    end

    for _, part in ipairs(char:GetDescendants())do
        if part:IsA('BasePart') then
            if State.Noclip then
                part.CanCollide = false

                pcall(function()
                    part.CollisionGroup = NOCLIP_GROUP
                end)
            else
                part.CanCollide = true

                pcall(function()
                    part.CollisionGroup = 'Default'
                end)
            end
        end
    end
end))
AddConn('WalkOnWater', RunService.Stepped:Connect(function()
    if not State.WalkOnWater then
        return
    end

    local root = GetRoot()
    local char = GetChar()

    if not root or not char then
        return
    end

    local params = RaycastParams.new()

    params.FilterDescendantsInstances = {char}
    params.FilterType = Enum.RaycastFilterType.Exclude

    local result = Workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)

    if result and result.Material == Enum.Material.Water then
        root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z)
        root.CFrame = CFrame.new(root.Position.X, result.Position.Y + 3, root.Position.Z) * (root.CFrame - root.CFrame.Position)
    end
end))
AddConn('Spin', RunService.RenderStepped:Connect(function()
    if not State.Spin then
        return
    end

    local root = GetRoot()

    if root then
        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(10), 0)
    end
end))
AddConn('ClickTP', Mouse.Button1Down:Connect(function()
    if not State.ClickTP then
        return
    end

    local target = Mouse.Hit
    local root = GetRoot()

    if target and root then
        root.CFrame = CFrame.new(target.Position + Vector3.new(0, 3, 0))
    end
end))
AddConn('AutoHeal', RunService.Heartbeat:Connect(function()
    if not State.AutoHeal then
        return
    end

    local hum = GetHum()

    if hum and hum.Health < hum.MaxHealth then
        hum.Health = hum.MaxHealth
    end
end))
AddConn('AntiAFK', LocalPlayer.Idled:Connect(function()
    if not State.AntiAFK then
        return
    end

    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end))
AddConn('AutoRejoin', LogService.MessageOut:Connect(function(message, msgType)
    if not State.AutoRejoin then
        return
    end
    if msgType == Enum.MessageType.MessageError then
        local lower = string.lower(message)

        if string.find(lower, 'disconnect') or string.find(lower, 'kick') then
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end
    end
end))
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)

    local hum = char:FindFirstChildOfClass('Humanoid')

    if hum then
        hum.WalkSpeed = State.WalkSpeed
        hum.UseJumpPower = true
        hum.JumpPower = State.JumpPower

        if State.GodMode then
            hum.MaxHealth = 1e9
            hum.Health = 1e9
        end

        pcall(function()
            hum.HeadScale = State.Resize
            hum.BodyDepthScale = State.Resize
            hum.BodyWidthScale = State.Resize
            hum.BodyHeightScale = State.Resize
        end)
    end
    if State.Ghost > 0 then
        for _, part in ipairs(char:GetDescendants())do
            if part:IsA('BasePart') then
                part.Transparency = State.Ghost
            end
        end
    end
end)

local ScriptList = {
    {
        Name = '+1 Backflip Obby Escape',
        Url = 
[[https://raw.githubusercontent.com/Jerkmate19729/Tung-Hub-bf-obby-/refs/heads/main/Script]],
    },
}

for _, entry in ipairs(ScriptList)do
    Tabs.Scripts:Button({
        Title = entry.Name,
        Desc = 'Runs third-party code from an external URL \u{2014} only enable scripts you trust',
        Callback = function()
            Notify('Scripts', 'Loading ' .. entry.Name .. '...')

            local ok, err = pcall(function()
                loadstring(game:HttpGet(entry.Url))()
            end)

            if not ok then
                Notify('Scripts', 'Failed to load ' .. entry.Name .. ': ' .. tostring(err), 'alert-triangle')
            end
        end,
    })
end

Tabs.Misc:Button({
    Title = 'Unload Script',
    Callback = function()
        for _, conn in pairs(Connections)do
            conn:Disconnect()
        end
        for p in pairs(NameESPCache)do
            RemoveNameESP(p)
        end
        for p in pairs(BoxESPCache)do
            RemoveBoxESP(p)
        end

        RemoveBtools()

        Camera.CameraType = Enum.CameraType.Custom

        if MusicSound then
            MusicSound:Destroy()
        end
        if FlyBV then
            FlyBV:Destroy()
        end
        if FlyBAV then
            FlyBAV:Destroy()
        end

        DestroyMobileFlyButtons()

        local hum = GetHum()

        if hum then
            hum.PlatformStand = false
        end

        pcall(function()
            Window:Destroy()
        end)
    end,
})
Notify('Tung Hub', 'Loaded successfully.', 'check')
