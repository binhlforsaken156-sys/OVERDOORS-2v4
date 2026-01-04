--[[
OVERDOORS HARD MODE - ALGORITHMIC SPAWN + BROKEN GUIDING LIGHT (entity room event)
Merged: HardcoreV4 + Custom Entities (algorithmic spawn) + Trust/Betrayal + Broken Guiding Light + Crucifix Kill
Removed: Him spawn, Sprint
Author: chu be te liet (merged by assistant)
]]

if getgenv().OVERDOORS_LOADED then return end
getgenv().OVERDOORS_LOADED = true

-- SERVICES
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local P = Players.LocalPlayer

-- SAFETY UTIL
local function safeDo(fn) pcall(fn) end
local function clamp(v,a,b) if v<a then return a end if v>b then return b end return v end

--------------------------------------------------------------------------------
-- INTRO / NOTIFY
--------------------------------------------------------------------------------
task.spawn(function()
    task.wait(0.5)
    if not P or not P:FindFirstChild("PlayerGui") then return end
    local gui = Instance.new("ScreenGui"); gui.ResetOnSpawn=false; gui.Name="OVERDOORS_INTRO"; gui.Parent=P.PlayerGui
    local txt = Instance.new("TextLabel", gui)
    txt.Size = UDim2.fromScale(1,1); txt.BackgroundTransparency=1
    txt.Text="THE OVERDOORS"; txt.Font=Enum.Font.GothamBlack; txt.TextScaled=true
    txt.TextColor3=Color3.fromRGB(255,0,0); txt.TextTransparency=1
    for i=1,12 do txt.TextTransparency = math.clamp(txt.TextTransparency - 0.08,0,1); task.wait(0.04) end
    task.wait(1.5)
    for i=1,12 do txt.TextTransparency = math.clamp(txt.TextTransparency + 0.08,0,1); task.wait(0.04) end
    gui:Destroy()
end)

task.spawn(function()
    task.wait(3)
    if not P or not P:FindFirstChild("PlayerGui") then return end
    local gui = Instance.new("ScreenGui", P.PlayerGui); gui.ResetOnSpawn=false; gui.Name="OVERDOORS_NOTIFY"
    local msg = Instance.new("TextLabel", gui)
    msg.Size = UDim2.fromScale(1,0.07); msg.Position = UDim2.fromScale(0,0.92)
    msg.BackgroundTransparency=1; msg.TextScaled=true; msg.Font=Enum.Font.GothamBold
    msg.TextColor3 = Color3.fromRGB(170,255,200); msg.TextTransparency=1; msg.Text="script OVERDOORS by chu be te liet"
    pcall(function() TweenService:Create(msg,TweenInfo.new(0.4),{TextTransparency=0}):Play() end)
    task.wait(3)
    pcall(function() TweenService:Create(msg,TweenInfo.new(0.4),{TextTransparency=1}):Play() end)
    task.wait(0.6)
    gui:Destroy()
end)

--------------------------------------------------------------------------------
-- CONFIG: entities + algorithmic spawn per room
-- each entity: {id=url, prob=0-1, minRoomsCooldown}
--------------------------------------------------------------------------------
local ENTITIES = {
    {url = "https://raw.githubusercontent.com/Junbbinopro/Depth-entity/refs/heads/main/Depth", prob = 0.12, cooldownRooms = 3, name = "Depth"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Guardian-entity/refs/heads/main/Guardian", prob = 0.10, cooldownRooms = 4, name = "Guardian"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Wh1t3/refs/heads/main/Entity", prob = 0.10, cooldownRooms = 5, name = "Wh1t3"},
    {url = "https://raw.githubusercontent.com/trungdepth-dot/Entity-greance/refs/heads/main/Greance-20", prob = 0.08, cooldownRooms = 5, name = "Greance"},
    {url = "https://raw.githubusercontent.com/trungdepth-dot/Entity-surge/refs/heads/main/Surge-20", prob = 0.07, cooldownRooms = 5, name = "Surge"},
    -- Him REMOVED by request
    {url = "https://pastefy.app/ofutwkjb/raw", prob = 0.06, cooldownRooms = 6, name = "Cease"},
    {url = "https://raw.githubusercontent.com/vct0721/Doors-Stuff/refs/heads/main/Entities/Shocker", prob = 0.09, cooldownRooms = 4, name = "Shocker"},
    {url = "https://github.com/PABMAXICHAC/doors-monsters-scripts/raw/main/blinkcrux", prob = 0.04, cooldownRooms = 6, name = "Blink"},
    {url = "https://raw.githubusercontent.com/trungdepth-dot/Entity-greed/refs/heads/main/Greed-update", prob = 0.03, cooldownRooms = 8, name = "Greed"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Black-smile/refs/heads/main/Black", prob = 0.06, cooldownRooms = 6, name = "Black"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Blue-face/refs/heads/main/Entity", prob = 0.04, cooldownRooms = 8, name = "BlueFace"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Hungerd/refs/heads/main/Entity", prob = 0.03, cooldownRooms = 9, name = "Hungerd"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/200-entity/refs/heads/main/Entity", prob = 0.04, cooldownRooms = 7, name = "200Entity"},
    {url = "https://raw.githubusercontent.com/trungdepth-dot/Entity-bluyer/refs/heads/main/Entity-20", prob = 0.04, cooldownRooms = 7, name = "Bluyer"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Trauma-entity/refs/heads/main/Trauma", prob = 0.05, cooldownRooms = 6, name = "Trauma"},
    {url = "https://raw.githubusercontent.com/Junbbinopro/Screamer/refs/heads/main/Entity", prob = 0.02, cooldownRooms = 10, name = "Screamer"}
}

-- tracking last room index where entity spawned (to implement cooldown)
local lastSpawnRoomIndex = {}
for i=1,#ENTITIES do lastSpawnRoomIndex[i] = -999 end

-- helper to load entity url (guarded)
local function loadEntityUrl(url)
    pcall(function()
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if ok and body and #body>10 then
            pcall(loadstring(body))
        end
    end)
end

--------------------------------------------------------------------------------
-- ALGORITHM: on LatestRoom change -> evaluate ENTITIES list by probability
-- uses room counter index (increment per change)
--------------------------------------------------------------------------------
local roomCounter = 0
local RANDOM_SEED = tick() % 1e6
math.randomseed(os.time() + math.floor(RANDOM_SEED))

-- get room id/value best-effort
local function readLatestRoomValue()
    if RS and RS:FindFirstChild("GameData") and RS.GameData:FindFirstChild("LatestRoom") then
        local v = RS.GameData.LatestRoom.Value or RS.GameData.LatestRoom
        return v
    end
    return nil
end

-- spawn algorithm executed per room change
local function runSpawnAlgorithm(roomValue)
    roomCounter = roomCounter + 1
    for idx,info in ipairs(ENTITIES) do
        -- skip if recently spawned
        local cooldown = info.cooldownRooms or 3
        if roomCounter - lastSpawnRoomIndex[idx] < cooldown then
            -- skip
        else
            -- decide spawn by probability
            local p = info.prob or 0.05
            if math.random() <= p then
                -- spawn (as pcall)
                spawn(function()
                    loadEntityUrl(info.url)
                end)
                lastSpawnRoomIndex[idx] = roomCounter
            end
        end
    end
end

-- hook LatestRoom change
pcall(function()
    if RS and RS:FindFirstChild("GameData") and RS.GameData:FindFirstChild("LatestRoom") then
        RS.GameData.LatestRoom.Changed:Connect(function()
            -- small delay for room to settle
            task.wait(0.9)
            local val = readLatestRoomValue()
            runSpawnAlgorithm(val)
        end)
    end
end)

--------------------------------------------------------------------------------
-- BROKEN GUIDING LIGHT (ROOM EVENT entity)
-- will spawn a GuidingLight PART in the room center (client-side), show dialogues, can be interacted (E) to gain trust and has break chance
--------------------------------------------------------------------------------
local GUIDING_CONFIG = {
    roomChance = 0.7, -- 70% per room (adjust if too rare)
    attackDamage = 25,
    displayTime = 3.5,
    appearImage = "rbxassetid://113872823623472",
    dialogues = {
        "Guiding light: Why you standing here?",
        "Guiding light: I wanna... um... BETRAYTAL TOU MUHEHEHE",
        "Guiding light: Do you really trust me?",
        "Guiding light: Stay still...",
        "Guiding light: Wrong choice."
    },
    candleBreakBase = 0.15, -- 15%
    candleBreakExtraPerBetray = 0.01,
    candleBrokenDuration = 120,
    interactDistance = 6
}

-- track broken instances
local brokenGuides = setmetatable({}, {__mode="k"})

-- find a position for the "room center" best-effort: try to get CurrentRooms latest child center
local function getRoomCenter()
    local rooms = Workspace:FindFirstChild("CurrentRooms")
    if rooms and #rooms:GetChildren() > 0 then
        local lastRoom = rooms:GetChildren()[#rooms:GetChildren()]
        if lastRoom and lastRoom:IsA("Model") then
            -- try to find a central part
            local sum,posCount = Vector3.new(0,0,0),0
            for _,d in ipairs(lastRoom:GetDescendants()) do
                if d:IsA("BasePart") then
                    sum = sum + d.Position
                    posCount = posCount + 1
                end
            end
            if posCount > 0 then
                return sum / posCount, lastRoom
            end
        end
    end
    -- fallback to player's HRP
    if P and P.Character and (P.Character:FindFirstChild("HumanoidRootPart") or P.Character:FindFirstChild("Torso")) then
        local hrp = P.Character:FindFirstChild("HumanoidRootPart") or P.Character:FindFirstChild("Torso")
        return hrp.Position, nil
    end
    return workspace:GetModelBounds and workspace:GetModelBounds() or Vector3.new(0,5,0), nil
end

-- create guiding light model (client-only)
local function spawnGuidingLightAt(pos)
    local model = Instance.new("Model")
    model.Name = "GuidingLight"
    local base = Instance.new("Part")
    base.Name = "Base"
    base.Size = Vector3.new(1,1,1)
    base.Anchored = true
    base.CanCollide = false
    base.Position = pos + Vector3.new(0,1,0)
    base.Transparency = 0
    base.Parent = model

    -- flame visual (PointLight)
    local pl = Instance.new("PointLight", base)
    pl.Range = 20
    pl.Brightness = 2
    pl.Color = Color3.fromRGB(0,200,255)

    -- small sound
    local s = Instance.new("Sound", base)
    s.SoundId = "rbxassetid://9126213741"
    s.Looped = true
    s.Volume = 0.6
    safeDo(function() s:Play() end)

    model.Parent = workspace
    Debris:AddItem(model, GUIDING_CONFIG.candleBrokenDuration + 6) -- cleanup after max duration
    return model, base
end

-- show dialogue GUI center screen (blue text)
local function showCenteredDialogue(text)
    if not P or not P:FindFirstChild("PlayerGui") then return end
    pcall(function() if P.PlayerGui:FindFirstChild("GUIDING_ROOM_EVENT") then P.PlayerGui.GUIDING_ROOM_EVENT:Destroy() end end)
    local gui = Instance.new("ScreenGui"); gui.Name = "GUIDING_ROOM_EVENT"; gui.ResetOnSpawn=false; gui.Parent = P.PlayerGui
    local frame = Instance.new("Frame", gui)
    frame.Size = UDim2.new(0.6,0,0.25,0); frame.Position = UDim2.new(0.2,0,0.35,0)
    frame.BackgroundTransparency = 1
    local txt = Instance.new("TextLabel", frame)
    txt.Size = UDim2.fromScale(1,1); txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamBold; txt.TextScaled = true
    txt.TextColor3 = Color3.fromRGB(0,210,255); txt.TextStrokeTransparency = 0.6
    txt.Text = text
    txt.TextTransparency = 0
    task.delay(GUIDING_CONFIG.displayTime, function()
        pcall(function() gui:Destroy() end)
    end)
end

-- attack effect on player
local function guidingAttackPlayer(damage)
    pcall(function()
        if not P or not P.Character then return end
        local hum = P.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            pcall(function() hum:TakeDamage(damage) end)
        end
        -- small flash
        local gui = Instance.new("ScreenGui", P.PlayerGui)
        gui.ResetOnSpawn = false
        local f = Instance.new("Frame", gui)
        f.Size = UDim2.fromScale(1,1); f.BackgroundColor3 = Color3.new(1,1,1); f.BackgroundTransparency = 1
        pcall(function() TweenService:Create(f, TweenInfo.new(0.08), {BackgroundTransparency = 0.4}):Play() end)
        task.wait(0.08)
        pcall(function() TweenService:Create(f, TweenInfo.new(0.18), {BackgroundTransparency = 1}):Play() end)
        Debris:AddItem(gui, 0.6)
    end)
end

-- trust/betrayal storage & UI
getgenv().OVERDOORS_TRUST = getgenv().OVERDOORS_TRUST or { trust = 0, betrayal = 0 }
local TR = getgenv().OVERDOORS_TRUST
local TRUST_INC = 5
local BETRAYAL_INC = 10
local TRUST_PENALTY_ON_BETRAY = 15

local function createTrustUI()
    if not P or not P:FindFirstChild("PlayerGui") then return end
    if P.PlayerGui:FindFirstChild("OVERDOORS_TRUST_UI") then return end
    local gui = Instance.new("ScreenGui"); gui.Name = "OVERDOORS_TRUST_UI"; gui.ResetOnSpawn=false; gui.Parent = P.PlayerGui
    local frame = Instance.new("Frame", gui)
    frame.Size = UDim2.new(0,240,0,36); frame.Position = UDim2.new(0.5,0.85,0,0); frame.AnchorPoint = Vector2.new(0.5,0)
    frame.BackgroundTransparency = 0.4; frame.BackgroundColor3 = Color3.fromRGB(20,20,20)
    local barBg = Instance.new("Frame", frame); barBg.Size = UDim2.new(0.9,0,0.45,0); barBg.Position = UDim2.fromScale(0.05,0.12)
    barBg.BackgroundColor3 = Color3.fromRGB(40,40,40)
    local bar = Instance.new("Frame", barBg); bar.Size = UDim2.new(0,0,1,0)
    local txt = Instance.new("TextLabel", frame); txt.Size = UDim2.new(0.9,0,0.45,0); txt.Position = UDim2.new(0.05,0,0.6,0)
    txt.BackgroundTransparency = 1; txt.TextScaled = true; txt.Font = Enum.Font.GothamBold
    txt.TextColor3 = Color3.fromRGB(220,220,220)
    local function update()
        local trust = TR.trust or 0; local bet = TR.betrayal or 0
        local w = clamp(trust/100, 0, 1)
        pcall(function() bar:TweenSize(UDim2.new(w,0,1,0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.2, true) end)
        txt.Text = string.format("Trust: %d%%   Betrayal: %d%%", math.floor(trust), math.floor(bet))
        local g = clamp(trust/100,0,1)
        pcall(function() bar.BackgroundColor3 = Color3.fromHSV(g*0.3, 0.8, 0.9) end)
    end
    update()
    return {gui = gui, update = update}
end

local trustUI = createTrustUI()
local function setTrust(v) TR.trust = clamp(math.floor(v+0.5),0,100); if trustUI and trustUI.update then pcall(trustUI.update) end end
local function setBetrayal(v) TR.betrayal = clamp(math.floor(v+0.5),0,100); if trustUI and trustUI.update then pcall(trustUI.update) end end
local function changeTrust(d) setTrust((TR.trust or 0) + d) end
local function changeBetrayal(d) setBetrayal((TR.betrayal or 0) + d) end
TR.trust = TR.trust or 0; TR.betrayal = TR.betrayal or 0

-- interact (E) near guiding base: increases trust and has break chance
local function isNear(posA, posB, maxDist) if not posA or not posB then return false end return (posA - posB).Magnitude <= maxDist end

local function breakGuiding(inst)
    if not inst then return end
    if brokenGuides[inst] then return end
    brokenGuides[inst] = true
    pcall(function()
        for _,d in ipairs(inst:GetDescendants()) do
            if d:IsA("PointLight") or d:IsA("SurfaceLight") or d:IsA("SpotLight") then pcall(function() d.Enabled = false end) end
            if d:IsA("BasePart") then pcall(function() d.Transparency = 0.6 end) end
            if d:IsA("Sound") then pcall(function() d:Stop() end) end
        end
    end)
    task.spawn(function()
        task.wait(GUIDING_CONFIG.candleBrokenDuration)
        pcall(function()
            for _,d in ipairs(inst:GetDescendants()) do
                if d:IsA("PointLight") or d:IsA("SurfaceLight") or d:IsA("SpotLight") then pcall(function() d.Enabled = true end) end
                if d:IsA("BasePart") then pcall(function() d.Transparency = 0 end) end
            end
        end)
        brokenGuides[inst] = nil
    end)
end

-- when player presses E near a guiding instance
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.E then
        pcall(function()
            if not P or not P.Character then return end
            local hrp = P.Character:FindFirstChild("HumanoidRootPart") or P.Character:FindFirstChild("Torso")
            if not hrp then return end
            -- find nearest GuidingLight in workspace
            local nearest, dist = nil, math.huge
            for _,g in ipairs(workspace:GetDescendants()) do
                if g.Name == "GuidingLight" and g:IsA("Model") then
                    local prim = g:FindFirstChildWhichIsA("BasePart") or g:FindFirstChild("Base")
                    if prim and prim.Position then
                        local d = (prim.Position - hrp.Position).Magnitude
                        if d < dist then dist = d; nearest = g end
                    end
                end
            end
            if nearest and dist <= GUIDING_CONFIG.interactDistance then
                -- interact
                if brokenGuides[nearest] then
                    changeTrust(2)
                    return
                end
                changeTrust(TRUST_INC)
                -- compute break chance
                local extra = (TR.betrayal or 0) * GUIDING_CONFIG.candleBreakExtraPerBetray or 0
                local chance = GUIDING_CONFIG.candleBreakBase + extra
                if math.random() < chance then
                    breakGuiding(nearest)
                    changeTrust(-10)
                end
            end
        end)
    end
end)

-- create a guiding event (spawn part + show dialogues + attack after dialogue)
local function spawnGuidingEventInRoom()
    local will = (math.random() <= GUIDING_CONFIG.roomChance)
    if not will then return end
    local pos, roomModel = getRoomCenter()
    if not pos then return end
    -- spawn guiding
    local model, base = spawnGuidingLightAt(pos)
    -- show dialogues (sequence)
    task.spawn(function()
        for i=1, #GUIDING_CONFIG.dialogues do
            local text = GUIDING_CONFIG.dialogues[i]
            showCenteredDialogue(text)
            task.wait(GUIDING_CONFIG.displayTime)
        end
        -- after dialogues -> attack player
        guidingAttackPlayer(GUIDING_CONFIG.attackDamage)
    end)
end

-- hook to LatestRoom to spawn guiding event
pcall(function()
    if RS and RS:FindFirstChild("GameData") and RS.GameData:FindFirstChild("LatestRoom") then
        RS.GameData.LatestRoom.Changed:Connect(function()
            task.wait(0.8)
            spawnGuidingEventInRoom()
        end)
    end
end)

--------------------------------------------------------------------------------
-- CRUCIFIX KILL ENTITIES (client-side cleanup/kill)
--------------------------------------------------------------------------------
local KILL_RADIUS = 40
local KILL_COOLDOWN = 1.0
local lastCrucUse = 0

-- patterns for entity names to match (lowercase)
local ENTITY_NAME_PATTERNS = {
    "depth","guardian","wh1t3","whit3","white","greance","surge","cease","shocker",
    "blink","greed","black","munci","blue","hungerd","200","bluyer","trauma","screamer","smiley"
}

local function nameMatchesPatterns(name)
    if not name then return false end
    local ln = tostring(name):lower()
    for _,pat in ipairs(ENTITY_NAME_PATTERNS) do
        if ln:find(pat) then return true end
    end
    return false
end

local function tryKillModel(m)
    if not m then return false end
    pcall(function()
        local hum = m:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.Health = 0
        end
        for _,d in ipairs(m:GetDescendants()) do
            if d:IsA("BasePart") then
                pcall(function() d.CanCollide = false; d.Anchored = true; d.Transparency = 0.85 end)
            elseif d:IsA("Sound") then pcall(function() d:Stop() end)
            elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("SurfaceLight") or d:IsA("SpotLight") then pcall(function() d.Enabled = false end) end
        end
        pcall(function() m:Destroy() end)
    end)
    return true
end

local function killEntitiesNearby(pos, radius)
    local checked = {}
    local function scanParent(parent)
        if not parent then return end
        for _,inst in ipairs(parent:GetDescendants()) do
            if inst:IsA("Model") and not checked[inst] then
                checked[inst] = true
                local primary = inst:FindFirstChildWhichIsA("BasePart") or inst:FindFirstChild("HumanoidRootPart")
                if primary and primary.Position and pos and (primary.Position - pos).Magnitude <= radius then
                    local isEntityName = nameMatchesPatterns(inst.Name)
                    local parentName = inst.Parent and tostring(inst.Parent.Name):lower() or ""
                    local locatedInEntitiesFolder = parentName:find("entity") or parentName:find("entities") or parentName:find("currentrooms")
                    if isEntityName or locatedInEntitiesFolder then
                        pcall(tryKillModel, inst)
                    end
                end
            end
        end
    end
    pcall(function() scanParent(workspace) end)
    pcall(function() scanParent(workspace:FindFirstChild("CurrentRooms")) end)
    pcall(function() scanParent(workspace:FindFirstChild("Entities")) end)
    pcall(function() scanParent(game:GetService("ReplicatedStorage")) end)
end

-- extended watchCrucifixTool
local function watchCrucifixTool(tool)
    if not tool or not tool:IsA("Tool") then return end
    local function activated()
        pcall(function()
            local now = tick()
            if now - lastCrucUse < KILL_COOLDOWN then return end
            lastCrucUse = now
            if not P then return end
            local char = P.Character
            local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
            if not hrp then return end
            killEntitiesNearby(hrp.Position, KILL_RADIUS)
            -- effect
            pcall(function()
                local s = Instance.new("Sound", hrp)
                s.SoundId = "rbxassetid://9126213741"
                s.Volume = 1; s:Play()
                Debris:AddItem(s, 4)
            end)
            pcall(function()
                local gui = Instance.new("ScreenGui", P.PlayerGui)
                gui.ResetOnSpawn=false
                local f = Instance.new("Frame", gui)
                f.Size = UDim2.fromScale(1,1); f.BackgroundColor3 = Color3.new(1,1,1); f.BackgroundTransparency = 0.95
                TweenService:Create(f, TweenInfo.new(0.12), {BackgroundTransparency = 0.5}):Play()
                task.delay(0.12, function()
                    TweenService:Create(f, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
                    task.wait(0.25); pcall(function() gui:Destroy() end)
                end)
            end)
        end)
    end
    pcall(function() tool.Activated:Connect(activated) end)
end

-- scan backpack + character to hook crucifix tools
local function scanForCrucifixAndWatch()
    pcall(function()
        if P and P:FindFirstChild("Backpack") then
            for _,t in ipairs(P.Backpack:GetChildren()) do
                if t:IsA("Tool") and tostring(t.Name):lower():find("crucifix") then watchCrucifixTool(t) end
            end
            P.Backpack.ChildAdded:Connect(function(c) if c:IsA("Tool") and tostring(c.Name):lower():find("crucifix") then watchCrucifixTool(c) end end)
        end
        if P and P:FindFirstChild("Character") then
            for _,t in ipairs(P.Character:GetChildren()) do
                if t:IsA("Tool") and tostring(t.Name):lower():find("crucifix") then watchCrucifixTool(t) end
            end
            P.Character.ChildAdded:Connect(function(c) if c:IsA("Tool") and tostring(c.Name):lower():find("crucifix") then watchCrucifixTool(c) end end)
        end
    end)
end

task.spawn(function()
    scanForCrucifixAndWatch()
    if P then P.CharacterAdded:Connect(function() task.wait(1); scanForCrucifixAndWatch() end) end
end)

--------------------------------------------------------------------------------
-- RANDOM SCREAMS (client)
--------------------------------------------------------------------------------
task.spawn(function()
    local screamAssets = {
        "rbxassetid://9043345732",
        "rbxassetid://9043346124",
        "rbxassetid://4714389545",
    }
    local screamChance = 0.85
    while true do
        task.wait(math.random(20,60))
        if math.random() <= screamChance then
            pcall(function()
                if not P then return end
                local char = P.Character
                local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
                if not hrp then return end
                local sound = Instance.new("Sound")
                sound.SoundId = screamAssets[math.random(#screamAssets)]
                sound.Volume = math.random(30,50)/20
                sound.PlaybackSpeed = math.random(95,115)/100
                sound.RollOffMode = Enum.RollOffMode.Inverse
                sound.RollOffMinDistance = 8
                sound.RollOffMaxDistance = 80
                sound.Parent = hrp
                sound:Play()
                Debris:AddItem(sound, 8)
            end)
        end
    end
end)

--------------------------------------------------------------------------------
-- OPTIONAL: load Hardcore V4 (guarded)
--------------------------------------------------------------------------------
pcall(function()
    local ok, body = pcall(function() return game:HttpGet("https://raw.githubusercontent.com/localplayerr/Doors-stuff/refs/heads/main/Hardcore%20v4%20recreate/main%20code") end)
    if ok and body and #body>10 then pcall(loadstring(body)) end
end)

--------------------------------------------------------------------------------
-- FINAL
--------------------------------------------------------------------------------
print("OVERDOORS (algorithmic spawn) + Broken Guiding Light + Trust/Betrayal + CrucifixKill loaded")
