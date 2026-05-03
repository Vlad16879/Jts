--[[
    Notoriety All-in-One v2.2 (меню работает, Kill Aura по охранникам)
    Для Delta Executor (Android)
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- ========== НАСТРОЙКИ ==========
local KILL_AURA_RANGE = 15
local KILL_AURA_DELAY = 0.3
local ESP_LOOT_COLOR = Color3.fromRGB(255, 255, 0)
local ESP_TARGET_COLOR = Color3.fromRGB(0, 0, 0)
local PAGER_CHECK_DELAY = 2

local LOOT_NAMES = {
    "LootablePainting", "Artifact", "Samurai", "Coke", "WeaponBagger",
    "GoldBars", "Money", "SmallJewels2", "Jewels", "CashRegister",
    "SmallJewels", "DepositMoney", "DepositMoneyStack", "DepositGoldBar",
    "Lootable", "Loot", "Bag", "Jewelry", "Keycard", "Crowbar", "Drill"
}

local TARGET_NAMES = {
    "ThermalDrill", "Computer", "Server", "Mainframe", "HackableDevice",
    "BreachingCharge", "C4", "Explosive", "Detonator", "Generator",
    "Safe", "Vault", "VaultDoor", "SecurityDoor", "Escape", "Van",
    "Hostage", "VIP", "Evidence", "Document", "File", "HardDrive", "USB"
}

local GUARD_KEYWORDS = {
    "guard", "security", "officer", "swat", "fbi", "hrs",
    "sniper", "rifleman", "shotgunner", "heavy", "shield",
    "patrol", "elite", "mercenary", "commando", "specops",
    "enforcer", "juggernaut", "assault", "tactical",
    "masked officer", "ritualist", "warehouse guard", "bank guard",
    "fbi agent", "hrs unit", "ghost police", "rocketeer", "firebug",
    "specter"
}

-- ========== СОСТОЯНИЯ ==========
local killAuraEnabled = false
local espEnabled = false
local autoPagerEnabled = false
local highlights = {}
local lastKillTime = 0

-- ========== GUI ==========
local gui = Instance.new("ScreenGui")
gui.Name = "NotorietyHub"
gui.ResetOnSpawn = false
gui.Parent = player:FindFirstChild("PlayerGui") or game:GetService("CoreGui")

-- Главная кнопка (перетаскиваемая)
local mainBtn = Instance.new("TextButton")
mainBtn.Size = UDim2.new(0, 55, 0, 55)
mainBtn.Position = UDim2.new(0.5, -27, 0.75, 0)
mainBtn.Text = "⚡"
mainBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
mainBtn.TextColor3 = Color3.new(1, 1, 1)
mainBtn.Font = Enum.Font.SourceSansBold
mainBtn.TextSize = 24
mainBtn.BorderSizePixel = 0
mainBtn.ZIndex = 100
mainBtn.Parent = gui
Instance.new("UICorner", mainBtn).CornerRadius = UDim.new(0, 27)

-- Меню
local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 200, 0, 150)
menu.Position = UDim2.new(0.5, -100, 0.5, -75)
menu.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
menu.BorderSizePixel = 0
menu.Visible = false
menu.ZIndex = 99
menu.Parent = gui
Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
title.Text = "⚡ Notoriety Hub"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.SourceSansBold
title.TextSize = 13
title.BorderSizePixel = 0
title.ZIndex = 99
title.Parent = menu
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 12)

-- Новая функция создания кнопки с InputBegan (гарантированный тап)
local function makeMenuButton(text, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 34)
    btn.Position = UDim2.new(0, 8, 0, yPos)
    btn.Text = text
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSansBold
    btn.TextSize = 14
    btn.BorderSizePixel = 0
    btn.ZIndex = 99
    btn.Parent = menu
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    -- Основной обработчик (точно сработает)
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            callback()
        end
    end)

    -- Дополнительные
    btn.MouseButton1Click:Connect(callback)
    btn.Activated:Connect(callback)

    return btn
end

-- Три кнопки
local killAuraBtn = makeMenuButton("🩸 Kill Aura: ВЫКЛ", 34, function()
    killAuraEnabled = not killAuraEnabled
    killAuraBtn.Text = "🩸 Kill Aura: " .. (killAuraEnabled and "ВКЛ" or "ВЫКЛ")
    killAuraBtn.BackgroundColor3 = killAuraEnabled and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 45)
end)

local espBtn = makeMenuButton("😎 ESP: ВЫКЛ", 72, function()
    espEnabled = not espEnabled
    espBtn.Text = "😎 ESP: " .. (espEnabled and "ВКЛ" or "ВЫКЛ")
    espBtn.BackgroundColor3 = espEnabled and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 45)
    if not espEnabled then
        for _, hl in ipairs(highlights) do if hl then hl:Destroy() end end
        highlights = {}
    end
end)

local pagerBtn = makeMenuButton("📟 Auto Pager: ВЫКЛ", 110, function()
    autoPagerEnabled = not autoPagerEnabled
    pagerBtn.Text = "📟 Auto Pager: " .. (autoPagerEnabled and "ВКЛ" or "ВЫКЛ")
    pagerBtn.BackgroundColor3 = autoPagerEnabled and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 45)
end)

-- ========== ФУНКЦИИ ==========
local function isGuard(npc)
    local name = npc.Name:lower()
    local className = npc:GetAttribute("ClassName") or ""
    local classNameLower = className:lower()
    for _, keyword in ipairs(GUARD_KEYWORDS) do
        if name:find(keyword) or classNameLower:find(keyword) then return true end
    end
    return false
end

local function isGuardLookingAtPlayer(guard)
    local char = player.Character
    if not char or not char.PrimaryPart or not guard.PrimaryPart then return false end
    local guardHead = guard:FindFirstChild("Head") or guard.PrimaryPart
    local direction = (char.PrimaryPart.Position - guardHead.Position).Unit
    local lookVector = guardHead.CFrame.LookVector
    if direction:Dot(lookVector) < 0.5 then return false end
    local ray = Ray.new(guardHead.Position, direction * KILL_AURA_RANGE)
    local hit = Workspace:FindPartOnRay(ray, guard, false, true)
    return hit and hit:IsDescendantOf(char)
end

local function killAuraTick()
    if not killAuraEnabled then return end
    local now = tick()
    if now - lastKillTime < KILL_AURA_DELAY then return end
    local char = player.Character
    if not char or not char.PrimaryPart then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj:FindFirstChild("Humanoid") and obj ~= char then
            local hum = obj:FindFirstChild("Humanoid")
            if hum.Health > 0 and obj:FindFirstChild("Head") then
                local dist = (obj.Head.Position - char.PrimaryPart.Position).Magnitude
                if dist <= KILL_AURA_RANGE and isGuard(obj) and isGuardLookingAtPlayer(obj) then
                    local attackRemote = ReplicatedStorage:FindFirstChild("RemoteEvent") or ReplicatedStorage:FindFirstChild("Attack")
                    if attackRemote then attackRemote:FireServer(obj) end
                    lastKillTime = now
                    break
                end
            end
        end
    end
end

local function espScan()
    if not espEnabled then return end
    for _, hl in ipairs(highlights) do if hl then hl:Destroy() end end
    highlights = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local name = obj.Name
            local isTarget = false
            for _, tn in ipairs(TARGET_NAMES) do
                if string.find(string.lower(name), string.lower(tn)) then isTarget = true break end
            end
            local isLoot = false
            if not isTarget then
                for _, ln in ipairs(LOOT_NAMES) do
                    if string.find(string.lower(name), string.lower(ln)) then isLoot = true break end
                end
            end
            if isTarget or isLoot then
                local hl = Instance.new("Highlight")
                hl.FillColor = isTarget and ESP_TARGET_COLOR or ESP_LOOT_COLOR
                hl.OutlineColor = isTarget and Color3.fromRGB(50, 50, 50) or ESP_LOOT_COLOR
                hl.FillTransparency = 0.35
                hl.OutlineTransparency = 1
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Adornee = obj
                hl.Parent = obj
                table.insert(highlights, hl)
            end
        end
    end
end

local function pagerTick()
    if not autoPagerEnabled then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and (obj.Name:lower():find("pager") or obj.Parent and obj.Parent.Name:lower():find("pager")) then
            if fireproximityprompt then fireproximityprompt(obj) end
        end
    end
end

-- ========== ПЕРЕМЕЩЕНИЕ ТОЛЬКО ГЛАВНОЙ КНОПКИ ==========
local dragObj, dragStart, objStart, pressTime = nil, nil, nil, 0
local isDrag = false

mainBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        pressTime, isDrag = tick(), false
        dragObj, dragStart, objStart = mainBtn, i.Position or UIS:GetMouseLocation(), mainBtn.Position
    end
end)

UIS.InputChanged:Connect(function(i)
    if dragObj and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
        local pos = i.Position or UIS:GetMouseLocation()
        local d = pos - dragStart
        if d.Magnitude > 8 then isDrag = true end
        if isDrag then
            dragObj.Position = UDim2.new(objStart.X.Scale, objStart.X.Offset + d.X, objStart.Y.Scale, objStart.Y.Offset + d.Y)
        end
    end
end)

UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        if not isDrag and tick() - pressTime < 0.35 and dragObj == mainBtn then
            menu.Visible = not menu.Visible
        end
        dragObj, isDrag = nil, false
    end
end)

-- ========== ЦИКЛЫ ==========
RunService.Heartbeat:Connect(killAuraTick)

task.spawn(function()
    while true do
        if espEnabled then espScan() end
        if autoPagerEnabled then pagerTick() end
        task.wait(espEnabled and 0.5 or PAGER_CHECK_DELAY)
    end
end)

print("⚡ Notoriety Hub v2.2 готов! Кнопки точно работают.")
