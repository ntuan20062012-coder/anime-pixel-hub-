-- anime_pixel_hub.lua — Luau — Roblox Executor
-- Anime Pixel Huyền Thoại

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser       = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP  = Char:WaitForChild("HumanoidRootPart")
local Hum  = Char:WaitForChild("Humanoid")

local CONFIG = {
    FarmWaypoints = {
        Vector3.new(120, 10, 80),
        Vector3.new(140, 10, 90),
        Vector3.new(100, 10, 60),
    },
    Bosses = {
        { name = "Quỷ Súng",         pos = Vector3.new(250, 12, 180) },
        { name = "Golem",            pos = Vector3.new(320, 12, 240) },
        { name = "Ác Quỷ Song Sinh", pos = Vector3.new(400, 15, 300) },
    },
    Difficulties = { "Dễ", "Thường", "Khó", "Địa Ngục" },
    GearTypes    = { "Tất cả", "Vũ khí", "Giáp", "Nhẫn", "Phụ kiện" },
    SpeedMultipliers = { ["1x"] = 1, ["2x"] = 2, ["3x"] = 3 },
    BaseAttackDelay  = 0.16,
    BaseFarmDelay    = 0.35,
    BossAttackRange  = 18,
    RemotePaths = {
        StartBoss     = { "Remotes", "StartBoss" },
        ClaimLoot     = { "Remotes", "ClaimLoot" },
        SetDifficulty = { "Remotes", "SetDifficulty" },
    },
    AttackKey = Enum.KeyCode.E,
}

local State = {
    AutoFarm = false, AutoBoss = false, AntiAFK = true,
    BossIndex = 1, DifficultyIdx = 1, GearIndex = 1,
    SpeedKey = "1x", Running = true,
}

local function getSpeed() return CONFIG.SpeedMultipliers[State.SpeedKey] or 1 end

local function getRemote(path)
    local obj = ReplicatedStorage
    for _, seg in ipairs(path) do
        if not obj then return nil end
        obj = obj:FindFirstChild(seg)
    end
    return obj
end

local function fireRemote(path, ...)
    local r = getRemote(path)
    if r and r:IsA("RemoteEvent") then r:FireServer(...); return true
    elseif r and r:IsA("RemoteFunction") then return pcall(function() return r:InvokeServer(...) end) end
    return false
end

local function pressKey(code)
    VirtualInputManager:SendKeyEvent(true, code, false, game)
    task.wait(0.02)
    VirtualInputManager:SendKeyEvent(false, code, false, game)
end

local function clickAttack()
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
    task.wait(0.01)
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
end

local function moveTo(pos) if HRP and Hum then Hum:MoveTo(pos) end end
local function teleportNear(pos, off) if HRP then HRP.CFrame = CFrame.new(pos + (off or Vector3.new(0,0,8))) end end

LP.Idled:Connect(function()
    if not State.AntiAFK then return end
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
    pressKey(Enum.KeyCode.Space)
end)

task.spawn(function()
    while State.Running do
        if State.AutoFarm or State.AutoBoss then
            if State.AutoBoss then pressKey(CONFIG.AttackKey) else clickAttack() end
            task.wait(CONFIG.BaseAttackDelay / getSpeed())
        else task.wait(0.1) end
    end
end)

task.spawn(function()
    local i = 1
    while State.Running do
        if State.AutoFarm and not State.AutoBoss then
            moveTo(CONFIG.FarmWaypoints[i])
            i = i % #CONFIG.FarmWaypoints + 1
            task.wait(CONFIG.BaseFarmDelay / getSpeed())
        else task.wait(0.1) end
    end
end)

task.spawn(function()
    while State.Running do
        if State.AutoBoss then
            local boss = CONFIG.Bosses[State.BossIndex]
            local diff = CONFIG.Difficulties[State.DifficultyIdx]
            local gear = CONFIG.GearTypes[State.GearIndex]
            if boss then
                teleportNear(boss.pos, Vector3.new(0, 0, 10))
                fireRemote(CONFIG.RemotePaths.SetDifficulty, diff)
                fireRemote(CONFIG.RemotePaths.StartBoss, boss.name, diff, gear)
                fireRemote(CONFIG.RemotePaths.ClaimLoot, gear)
                for _, d in ipairs(Workspace:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and d.Enabled then
                        local p = d.Parent
                        if p and p:IsA("BasePart") and (p.Position - boss.pos).Magnitude < CONFIG.BossAttackRange then
                            fireproximityprompt(d)
                        end
                    end
                end
            end
            task.wait(0.5 / getSpeed())
        else task.wait(0.15) end
    end
end)

local function makeUI()
    local parent = (gethui and gethui()) or game:GetService("CoreGui")
    local old = parent:FindFirstChild("AnimePixelHub")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "AnimePixelHub"; gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.Parent = parent

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 320, 0, 460)
    main.Position = UDim2.new(0, 40, 0, 60)
    main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
    main.BorderSizePixel = 0; main.Active = true; main.Draggable = true
    main.Parent = gui

    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = main
    local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255, 90, 44); s.Parent = main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 42); title.BackgroundTransparency = 1
    title.Text = "  ANIME PIXEL HUB"; title.TextColor3 = Color3.fromRGB(255, 90, 44)
    title.Font = Enum.Font.GothamBold; title.TextSize = 15
    title.TextXAlignment = Enum.TextXAlignment.Left; title.Parent = main

    local div = Instance.new("Frame")
    div.Size = UDim2.new(1, -20, 0, 1); div.Position = UDim2.new(0, 10, 0, 42)
    div.BackgroundColor3 = Color3.fromRGB(44, 51, 61); div.BorderSizePixel = 0; div.Parent = main

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -20, 1, -54); scroll.Position = UDim2.new(0, 10, 0, 48)
    scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4; scroll.CanvasSize = UDim2.new(0, 0, 0, 520)
    scroll.Parent = main

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 8); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = scroll

    local function addToggle(text, key, order)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 40); row.BackgroundColor3 = Color3.fromRGB(28, 33, 40)
        row.BorderSizePixel = 0; row.LayoutOrder = order or 1; row.Parent = scroll
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = text
        lbl.TextColor3 = Color3.fromRGB(215, 222, 231); lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 46, 0, 22); btn.Position = UDim2.new(1, -56, 0.5, -11)
        btn.BackgroundColor3 = State[key] and Color3.fromRGB(255, 90, 44) or Color3.fromRGB(42, 49, 60)
        btn.Text = State[key] and "ON" or "OFF"
        btn.TextColor3 = Color3.fromRGB(255, 255, 255); btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11; btn.BorderSizePixel = 0; btn.Parent = row
        local cb = Instance.new("UICorner"); cb.CornerRadius = UDim.new(0, 11); cb.Parent = btn

        btn.MouseButton1Click:Connect(function()
            State[key] = not State[key]
            btn.Text = State[key] and "ON" or "OFF"
            btn.BackgroundColor3 = State[key] and Color3.fromRGB(255, 90, 44) or Color3.fromRGB(42, 49, 60)
        end)
    end

    local function addSelector(text, options, getIdx, setIdx, order)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 68); row.BackgroundColor3 = Color3.fromRGB(28, 33, 40)
        row.BorderSizePixel = 0; row.LayoutOrder = order or 2; row.Parent = scroll
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -16, 0, 22); lbl.Position = UDim2.new(0, 12, 0, 6)
        lbl.BackgroundTransparency = 1; lbl.Text = text
        lbl.TextColor3 = Color3.fromRGB(123, 134, 149); lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row

        local prev = Instance.new("TextButton")
        prev.Size = UDim2.new(0, 34, 0, 28); prev.Position = UDim2.new(0, 10, 0, 32)
        prev.BackgroundColor3 = Color3.fromRGB(42, 49, 60); prev.Text = "<"
        prev.TextColor3 = Color3.fromRGB(255, 255, 255); prev.Font = Enum.Font.GothamBold
        prev.BorderSizePixel = 0; prev.Parent = row
        local cp = Instance.new("UICorner"); cp.CornerRadius = UDim.new(0, 5); cp.Parent = prev

        local val = Instance.new("TextLabel")
        val.Size = UDim2.new(1, -100, 0, 28); val.Position = UDim2.new(0, 50, 0, 32)
        val.BackgroundColor3 = Color3.fromRGB(20, 24, 30); val.Text = options[getIdx()] or "—"
        val.TextColor3 = Color3.fromRGB(255, 90, 44); val.Font = Enum.Font.GothamBold
        val.TextSize = 12; val.BorderSizePixel = 0; val.Parent = row
        local cv = Instance.new("UICorner"); cv.CornerRadius = UDim.new(0, 5); cv.Parent = val

        local nxt = Instance.new("TextButton")
        nxt.Size = UDim2.new(0, 34, 0, 28); nxt.Position = UDim2.new(1, -44, 0, 32)
        nxt.BackgroundColor3 = Color3.fromRGB(42, 49, 60); nxt.Text = ">"
        nxt.TextColor3 = Color3.fromRGB(255, 255, 255); nxt.Font = Enum.Font.GothamBold
        nxt.BorderSizePixel = 0; nxt.Parent = row
        local cn = Instance.new("UICorner"); cn.CornerRadius = UDim.new(0, 5); cn.Parent = nxt

        local function refresh() val.Text = options[getIdx()] or "—" end

        prev.MouseButton1Click:Connect(function()
            local i = getIdx() - 1; if i < 1 then i = #options end; setIdx(i); refresh()
        end)
        nxt.MouseButton1Click:Connect(function()
            local i = getIdx() + 1; if i > #options then i = 1 end; setIdx(i); refresh()
        end)
    end

    addToggle("Auto Farm", "AutoFarm", 1)
    addToggle("Auto Boss", "AutoBoss", 2)
    addToggle("Anti-AFK", "AntiAFK", 3)

    local bossNames = {}
    for i, b in ipairs(CONFIG.Bosses) do bossNames[i] = b.name end
    addSelector("Chọn Boss", bossNames,
        function() return State.BossIndex end,
        function(i) State.BossIndex = i end, 4)

    addSelector("Độ khó Boss", CONFIG.Difficulties,
        function() return State.DifficultyIdx end,
        function(i) State.DifficultyIdx = i end, 5)

    addSelector("Farm trang bị", CONFIG.GearTypes,
        function() return State.GearIndex end,
        function(i) State.GearIndex = i end, 6)

    local speedKeys = { "1x", "2x", "3x" }
    local function getSpeedIdx()
        for i, k in ipairs(speedKeys) do if k == State.SpeedKey then return i end end
        return 1
    end
    addSelector("Tốc độ đánh", speedKeys, getSpeedIdx,
        function(i) State.SpeedKey = speedKeys[i] end, 7)
end

makeUI()
print("[AnimePixelHub] loaded")
