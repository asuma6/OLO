--!strict
--[[
    Delta Suite — Blox Fruits (PvP Silent Aim + 3D X/Y/Z Predictor + Player ESP)
    Compact Obsidian Tactical UI | Multi-Channel MovesetV2 & Classic Skill Hooks
]]

-- ============================================================================
-- 1. SERVICES, STATE & LIFECYCLE
-- ============================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")

local function getEnv(): { [string]: any }
    local ok, env = pcall(getgenv)
    if ok and type(env) == "table" then
        return env
    end
    return _G :: any
end

local Env = getEnv()

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.05)
    LocalPlayer = Players.LocalPlayer
end

if type(rawget(Env, "__BFSilentStop")) == "function" then
    pcall(Env.__BFSilentStop)
end

local RUN_REF: any = rawget(_G, "RUN")

local Session = {
    Alive = true,
    Connections = {} :: { RBXScriptConnection },
    TrackedInstances = {} :: { Instance },
    StopCallbacks = {} :: { () -> () },
}

function Session.IsAlive(): boolean
    if not Session.Alive then
        return false
    end
    if RUN_REF and RUN_REF.alive == false then
        return false
    end
    return true
end

function Session.Bind(signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
    local wrapped = function(...)
        if not Session.IsAlive() then
            return
        end
        fn(...)
    end
    local conn: RBXScriptConnection
    if RUN_REF and type(RUN_REF.connect) == "function" then
        conn = RUN_REF.connect(signal, wrapped)
    else
        conn = signal:Connect(wrapped)
        table.insert(Session.Connections, conn)
    end
    return conn
end

function Session.Track(inst: Instance): Instance
    if RUN_REF and type(RUN_REF.track) == "function" then
        pcall(RUN_REF.track, inst)
    else
        table.insert(Session.TrackedInstances, inst)
    end
    return inst
end

function Session.OnStop(fn: () -> ())
    if RUN_REF and type(RUN_REF.onStop) == "function" then
        pcall(RUN_REF.onStop, fn)
    end
    table.insert(Session.StopCallbacks, fn)
end

function Session.Stop()
    if not Session.Alive then
        return
    end
    Session.Alive = false
    for i = #Session.StopCallbacks, 1, -1 do
        pcall(Session.StopCallbacks[i])
    end
    table.clear(Session.StopCallbacks)
    for _, conn in ipairs(Session.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Session.Connections)
    for _, inst in ipairs(Session.TrackedInstances) do
        pcall(function() inst:Destroy() end)
    end
    table.clear(Session.TrackedInstances)
    Env.__BFSilentStop = nil
    if RUN_REF and type(RUN_REF.stop) == "function" then
        pcall(RUN_REF.stop)
    end
end

Env.__BFSilentStop = Session.Stop

local function getUiParent(): Instance
    if type(gethui) == "function" then
        local ok, root = pcall(gethui)
        if ok and typeof(root) == "Instance" then
            return root
        end
    end
    local okCore = pcall(function() return CoreGui.Name end)
    if okCore then
        return CoreGui
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- ============================================================================
-- 2. CONFIGURATION
-- ============================================================================
export type BindValue = Enum.KeyCode | Enum.UserInputType

local Config = {
    Silent = {
        Enabled = true,
        Key = Enum.KeyCode.Unknown :: BindValue, -- None needed (Always active by default)
        Mode = "Always", -- Always | Hold | Toggle
        FocusOne = false, -- When ON, locks exclusively onto one chosen/pinned enemy
        FocusKey = Enum.KeyCode.U :: BindValue, -- Unused by Blox Fruits (avoids E/J/R/T/Y/G/Q ability keys)
        SafeInteract = true, -- Yields to NPCs, Fruits, ClickDetectors, Prompts & UI
        AutoBuso = true, -- Automatically activates Buso Haki (Aura) on execute & respawn
        ApplySkills = true, -- Fruit / Sword / Melee MovesetV2 & Classic skills
        ApplyGunsM1 = true, -- Gun shots & M1 projectiles
        AutoFaceCast = false, -- Optional yaw snap on skill keys (keep off for free movement)
        TargetPart = "Chest", -- Chest | RootPart | Closest Body (never Head)
        Priority = "Crosshair", -- Crosshair | Closest | Lowest HP
        MaxDistance = 1500,
        UseFOV = false, -- Locks players in view / close combat immediately without needing a key or tight FOV
        FOV = 340,
        ShowFOV = false,
        ShowLeadLine = true,
        StickyLock = true,
        TeamCheck = true, -- Ignores Allies + same-Marine (Pirates vs Pirates remain valid targets)
        IgnoreSafeZone = true,
        HitChance = 100,

        -- Omnidirectional 3D X / Y / Z Analytical Intercept + Strafe Coherence + Wall-Slide + 5-State Vertical Physics
        Prediction = true,
        AutoPing = true,
        AutoWeaponSpeed = true,
        ProjSpeed = 660, -- calibrated studs/sec fallback for classic non-MovesetV2 skills
        BaseLeadMs = 20, -- exact 1-step server replication/simulation lead (ms)
        PredX = 1.05, -- optimal symmetric lateral/horizontal X scale
        PredY = 1.02, -- optimal vertical Y scale paired with Frame-1 Jump/Geppo fusion & 5-state physics
        PredZ = 1.05, -- optimal symmetric lateral/horizontal Z scale
        GravityCompY = true, -- 5-state vertical solver (Air-Stall, Flight, Apex, Freefall + Floor/Ceiling clamps)
        AccelLead = true, -- Coherence-stabilized EMA acceleration + circular TurnRate integration
    },
    ESP = {
        Enabled = true,
        Box = "Corner", -- Off | 2D | Corner
        Highlights = false,
        Skeleton = false,
        Tracers = false,
        Arrows = true,
        TeamCheck = false,
        ShowSafeZone = true,
        MaxDistance = 12000,
        NameLevel = true,
        HealthBar = true,
        HealthText = true,
        Distance = true,
        BountyStatus = true, -- Shows Bounty/Honor + [SAFE] / [KEN x/y]
        WeaponFruit = true, -- Shows active Tool / DevilFruit
        EnemyColor = Color3.fromRGB(239, 68, 68),
        AllyColor = Color3.fromRGB(34, 197, 94),
        SafeColor = Color3.fromRGB(56, 189, 248),
        LockedColor = Color3.fromRGB(250, 204, 21),
    },
    Settings = {
        MenuKey = Enum.KeyCode.RightControl :: BindValue,
        FontSize = 13,
        MenuTransparency = 0.08,
    },
}

-- OLO integration defaults. Combat algorithms and input gates below are upstream.
-- Source: jakrjone123/DeltaSuite-BloxFruits @ bb29153f141e8bb2134c7b45159bfa4f43d78cf9
Config.Silent.Enabled = false
Config.Silent.AutoBuso = false
Config.Silent.ShowLeadLine = false
Config.ESP.Enabled = false

local ToggleStates: { [string]: boolean } = { Silent = true }
local KeyHoldStates: { [any]: boolean } = {}

local function isBindDown(bind: BindValue): boolean
    if typeof(bind) ~= "EnumItem" or bind == Enum.KeyCode.Unknown then
        return false
    end
    if bind.EnumType == Enum.UserInputType then
        return UserInputService:IsMouseButtonPressed(bind :: Enum.UserInputType) or KeyHoldStates[bind] == true
    end
    return UserInputService:IsKeyDown(bind :: Enum.KeyCode) or KeyHoldStates[bind] == true
end

local function isSilentModeActive(): boolean
    if not Config.Silent.Enabled then
        return false
    end
    local mode = Config.Silent.Mode
    if mode == "Always" then
        return true
    elseif mode == "Toggle" then
        local b = Config.Silent.Key
        if typeof(b) ~= "EnumItem" or b == Enum.KeyCode.Unknown then
            return true
        end
        return ToggleStates.Silent ~= false
    end
    return isBindDown(Config.Silent.Key)
end

-- ============================================================================
-- 3. BLOX FRUITS DATA, TEAM/ALLY CHECK & 3D (X, Y, Z) PREDICTOR
-- ============================================================================
local AllianceUtil: any = nil
local WeaponDataMod: any = nil
pcall(function()
    local au = ReplicatedStorage:FindFirstChild("AllianceUtil")
    if au and au:IsA("ModuleScript") then
        local ok, m = pcall(require, au)
        if ok and type(m) == "table" then AllianceUtil = m end
    end
    local mods = ReplicatedStorage:FindFirstChild("Modules")
    local wd = mods and mods:FindFirstChild("WeaponData")
    if wd and wd:IsA("ModuleScript") then
        local ok, m = pcall(require, wd)
        if ok and type(m) == "table" then WeaponDataMod = m end
    end
end)

local BF = {}

function BF.IsPlayerAlive(player: Player, model: Model?): (boolean, Humanoid?, BasePart?)
    if not player or not player.Parent or not model or not model.Parent or not model:IsDescendantOf(Workspace) then
        return false, nil, nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = (model:FindFirstChild("HumanoidRootPart") :: BasePart?)
        or model.PrimaryPart
        or (model:FindFirstChild("UpperTorso") :: BasePart?)
        or (model:FindFirstChild("Torso") :: BasePart?)
        or (model:FindFirstChild("Head") :: BasePart?)
    if not hum or not root or hum.Health <= 0 then
        return false, nil, nil
    end
    local okSt, hState = pcall(function() return hum:GetState() end)
    if okSt and hState == Enum.HumanoidStateType.Dead then
        return false, nil, nil
    end
    local pos = root.Position
    if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then
        return false, nil, nil
    end
    return true, hum, root
end

function BF.IsPlayerInSafeZone(player: Player, model: Model?): boolean
    if player:GetAttribute("InSafeZone") == true then
        return true
    end
    if model and model:FindFirstChildOfClass("ForceField") ~= nil then
        return true
    end
    return false
end

function BF.IsAlly(player: Player): boolean
    if player == LocalPlayer then
        return true
    end
    -- In Blox Fruits PvP, Marines cannot attack Marines; Pirates CAN fight non-allied Pirates
    if LocalPlayer.Team and player.Team and LocalPlayer.Team.Name == "Marines" and player.Team.Name == "Marines" then
        return true
    end
    if AllianceUtil and type(AllianceUtil.getIfAllied) == "function" then
        local ok, allied = pcall(AllianceUtil.getIfAllied, LocalPlayer, player)
        if ok and allied == true then
            return true
        end
    end
    return false
end

function BF.GetPlayerMeta(player: Player, model: Model?): (number?, string, number?, number?, string?)
    local lv: number? = nil
    local d = player:FindFirstChild("Data")
    local lvObj = d and d:FindFirstChild("Level")
    if lvObj and lvObj:IsA("ValueBase") then
        lv = tonumber((lvObj :: any).Value)
    end
    local bountyStr = ""
    local ls = player:FindFirstChild("leaderstats")
    local bObj = ls and (ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty") or ls:FindFirstChild("Honor"))
    if bObj and bObj:IsA("ValueBase") then
        local bv = tonumber((bObj :: any).Value) or 0
        if bv >= 1e6 then
            bountyStr = string.format("%.1fM", bv / 1e6)
        elseif bv >= 1e3 then
            bountyStr = string.format("%.0fK", bv / 1e3)
        else
            bountyStr = tostring(math.floor(bv))
        end
    end
    local kenDodges: number? = nil
    local kenMax: number? = nil
    if player:GetAttribute("KenActive") == true or player:GetAttribute("KenDodgesLeft") ~= nil then
        kenDodges = tonumber(player:GetAttribute("KenDodgesLeft"))
        kenMax = tonumber(player:GetAttribute("KenMaxDodges"))
    end
    local tool = model and model:FindFirstChildOfClass("Tool")
    local fruitObj = d and d:FindFirstChild("DevilFruit")
    local heldName = tool and tool.Name or (fruitObj and fruitObj:IsA("ValueBase") and tostring((fruitObj :: any).Value) or nil)
    if heldName == "" then heldName = nil end
    return lv, bountyStr, kenDodges, kenMax, heldName
end

local WeaponDataNorm: { [string]: any } = {}
if type(WeaponDataMod) == "table" then
    for k, v in pairs(WeaponDataMod) do
        if type(k) == "string" and type(v) == "table" then
            WeaponDataNorm[k:lower():gsub("[%s%-_']", "")] = v
        end
    end
end

function BF.LookupWeaponData(tool: Tool?): ({ [string]: any }?, string, string)
    if not tool then
        return nil, "", ""
    end
    local wType = tostring(tool:GetAttribute("WeaponType") or tool.ToolTip or "")
    local wName = tostring(tool:GetAttribute("WeaponName") or tool.Name or "")
    if WeaponDataMod then
        local data = WeaponDataMod[wName] or WeaponDataMod[tool.Name]
        if type(data) ~= "table" then
            data = WeaponDataNorm[wName:lower():gsub("[%s%-_']", "")]
                or WeaponDataNorm[tool.Name:lower():gsub("[%s%-_']", "")]
        end
        if type(data) == "table" then
            return data, wName, wType
        end
    end
    return nil, wName, wType
end

-- Only Z / X / C / V skills receive Silent Aim (F mobility/teleport/dash skills like Portal F & Rumble F are excluded!)
local SKILL_KEYS: { [Enum.KeyCode]: string } = {
    [Enum.KeyCode.Z] = "Z",
    [Enum.KeyCode.X] = "X",
    [Enum.KeyCode.C] = "C",
    [Enum.KeyCode.V] = "V",
}
local COMBAT_SKILL_NAMES: { [string]: boolean } = {
    Z = true,
    X = true,
    C = true,
    V = true,
}

local function isSkillInputActive(eqTool: Tool?, lastSkillTick: number, lastReleaseTick: number?): (boolean, string?)
    if UserInputService:IsKeyDown(Enum.KeyCode.R) or UserInputService:IsKeyDown(Enum.KeyCode.F) then
        return false, nil
    end
    local now = os.clock()
    for kc, kName in pairs(SKILL_KEYS) do
        if UserInputService:IsKeyDown(kc) then
            return true, kName
        end
    end
    local activeKey = rawget(Env, "__BFActiveSkillKey")
    if type(activeKey) ~= "string" or not COMBAT_SKILL_NAMES[activeKey] then
        return false, nil
    end
    local hObj = eqTool and eqTool:FindFirstChild("Holding")
    if hObj and hObj:IsA("BoolValue") and hObj.Value == true then
        return true, activeKey
    end
    if lastReleaseTick and (now - lastReleaseTick) <= 0.48 then
        return true, activeKey
    end
    if (now - lastSkillTick) <= 0.68 then
        return true, activeKey
    end
    return false, nil
end

local SkillSharedCache: { [string]: any } = {}
local SkillSharedMissAt: { [string]: number } = {}
local MOVESET_SUBTABLE_KEYS = {
    "Projectile",
    "Dash",
    "Beam",
    "Slash",
    "Blast",
    "Missile",
    "Orb",
    "Wave",
    "Travel",
    "Rush",
    "Strike",
}

local function getMovesetSkillShared(tool: Tool, moveKey: string): ({ [string]: any }?, { [string]: any }?)
    local awkFolder = tool:FindFirstChild("AwakenedMoves")
    local isAwk = (awkFolder ~= nil and awkFolder:FindFirstChild(moveKey) ~= nil)
    local cacheKey = tool.Name .. "|" .. moveKey .. (isAwk and "|1" or "|0")
    local cached = SkillSharedCache[cacheKey]
    if cached ~= nil then
        return cached.MoveShared, cached.SetShared
    end
    local now = os.clock()
    local lastMiss = SkillSharedMissAt[cacheKey]
    if lastMiss and (now - lastMiss) < 2.0 then
        return nil, nil
    end

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local mm = pg and pg:FindFirstChild("MovesetModules")
    local container = mm and mm:FindFirstChild(tool.Name)
    if not container then
        return nil, nil
    end

    local moveSetName: string? = tool.Name
    local targetMove: string = moveKey
    local bindings = container:FindFirstChild("Bindings")
    local bFolder = bindings and bindings:FindFirstChild(moveKey)
    if bFolder then
        local mAttr = bFolder:GetAttribute(isAwk and "AwakenedMoveset" or "Moveset") or bFolder:GetAttribute("Moveset")
        local mvAttr = bFolder:GetAttribute(isAwk and "AwakenedMove" or "Move") or bFolder:GetAttribute("Move")
        if type(mAttr) == "string" and mAttr ~= "" then moveSetName = mAttr end
        if type(mvAttr) == "string" and mvAttr ~= "" then targetMove = mvAttr end
    elseif isAwk then
        local awkSub = container:FindFirstChild(tool.Name .. " (Awakened)")
        if awkSub then moveSetName = awkSub.Name end
    end

    local setFolder = moveSetName and container:FindFirstChild(moveSetName) or container:FindFirstChild(tool.Name)
    local setSharedTbl: { [string]: any }? = nil
    local setShMod = setFolder and setFolder:FindFirstChild("Shared")
    if setShMod and setShMod:IsA("ModuleScript") then
        local okS, sTbl = pcall(require, setShMod)
        if okS and type(sTbl) == "table" then
            setSharedTbl = sTbl
        end
    end

    local mFolder = setFolder and setFolder:FindFirstChild(targetMove)
    local shMod = mFolder and mFolder:FindFirstChild("Shared")
    if shMod and shMod:IsA("ModuleScript") then
        local ok, tbl = pcall(require, shMod)
        if ok and type(tbl) == "table" then
            SkillSharedCache[cacheKey] = {
                MoveShared = tbl,
                SetShared = setSharedTbl,
            }
            SkillSharedMissAt[cacheKey] = nil
            return tbl, setSharedTbl
        end
    end

    -- Short retry cooldown instead of permanent false in case MovesetModules children are still streaming
    SkillSharedMissAt[cacheKey] = now
    return nil, setSharedTbl
end

local function extractTableSpeed(tbl: { [string]: any }): number?
    local step = tonumber(tbl.Step)
    if step and step > 3.5 then
        local fpsScale = tonumber(tbl.FrameRateScale) or 60
        return math.clamp(step * fpsScale, 120, 2600)
    end
    local spd = tonumber(
        tbl.ProjectileSpeed
        or tbl.BulletSpeed
        or tbl.TravelSpeed
        or tbl.DashSpeed
        or tbl.SlashSpeed
        or tbl.MissileSpeed
        or tbl.BeamSpeed
        or tbl.Speed
    )
    if spd and spd > 40 then
        return math.clamp(spd, 120, 2600)
    end
    local dist = tonumber(tbl.Distance or tbl.MaxDistance or tbl.Range)
    local dur = tonumber(tbl.Duration or tbl.TravelTime or tbl.TweenTime)
    if dist and dur and dist > 20 and dur >= 0.05 and dur <= 2.5 then
        return math.clamp(dist / dur, 140, 2400)
    end
    return nil
end

function BF.GetActiveWeaponBallistics(usingSkill: boolean?, skillKey: string?): (number, number)
    if not Config.Silent.AutoWeaponSpeed then
        return math.clamp(Config.Silent.ProjSpeed, 60, 3000), 0
    end
    local ch = LocalPlayer.Character
    local tool = ch and ch:FindFirstChildOfClass("Tool")
    if not tool then
        return math.clamp(Config.Silent.ProjSpeed, 60, 3000), 0
    end

    -- 1. Live MovesetModules Shared physics extraction per skill key (Z / X / C / V / F)
    if usingSkill and skillKey then
        local sh, setSh = getMovesetSkillShared(tool, skillKey)
        if sh then
            local windup = 0
            local tim = type(sh.Timing) == "table" and sh.Timing or (setSh and type(setSh.Timing) == "table" and setSh.Timing or nil)
            if tim then
                windup = tonumber(
                    tim.SnakeGenerationDelay
                    or tim.ClientReleaseEffectDelay
                    or tim.DashTeleportDelay
                    or tim.StartupTime
                    or tim.CastDelay
                    or tim.Windup
                    or tim.ReleaseDelay
                    or tim.FireDelay
                ) or 0
                windup = math.clamp(windup, 0, 0.16)
            end

            local chg = type(sh.Charge) == "table" and sh.Charge or nil
            if chg then
                local holdDur = math.max(0, os.clock() - (tonumber(rawget(Env, "__BFLastSkillTick")) or os.clock()))
                local specSpd = tonumber(chg.SpecialSpeed)
                local specFrm = tonumber(chg.SpecialActivationFrame) or 0.02
                if specSpd and holdDur <= (specFrm + 0.08) then
                    return math.clamp(specSpd, 150, 2600), windup
                end
                local baseSpd = tonumber(chg.BaseSpeed)
                if baseSpd and baseSpd > 40 then
                    local growth = tonumber(chg.SpeedGrowth) or 0
                    local cMin = tonumber(chg.SpeedClampMin) or 80
                    local cMax = tonumber(chg.SpeedClampMax) or 1900
                    return math.clamp(baseSpd + growth * holdDur, math.max(cMin, 80), cMax), windup
                end
            end

            for _, subKey in ipairs(MOVESET_SUBTABLE_KEYS) do
                local sub = sh[subKey]
                if type(sub) == "table" then
                    local subSpd = extractTableSpeed(sub)
                    if subSpd then
                        return subSpd, windup
                    end
                end
            end

            local aim = type(sh.Aiming) == "table" and sh.Aiming or nil
            local cAnim = type(sh.ClientAnimation) == "table" and sh.ClientAnimation or nil
            if aim and tonumber(aim.ServerDashRayDistance) and cAnim and tonumber(cAnim.DashTweenTime) then
                local dSpd = (tonumber(aim.ServerDashRayDistance) :: number) / math.max(tonumber(cAnim.DashTweenTime) :: number, 0.08)
                return math.clamp(dSpd, 180, 1900), windup
            end

            local directSpd = extractTableSpeed(sh) or (setSh and extractTableSpeed(setSh) or nil)
            if directSpd then
                return directSpd, windup
            end
            if tonumber(sh.ChargeRange or sh.GrabDistance or sh.Range) then
                return 800, windup
            end
        end
    end

    -- 2. WeaponData / weapon category fallback
    local data, wName, wType = BF.LookupWeaponData(tool)
    if data and data.WeaponType == "Gun" then
        if data.HitType == "Hitscan" then
            return usingSkill and math.clamp(Config.Silent.ProjSpeed, 460, 960) or 2600, 0
        end
        local spd = tonumber(data.ProjectileSpeed or data.Speed or data.BulletSpeed)
        if spd and spd > 0 then
            return spd, 0
        end
        if wName:find("Skull") or wName:find("Soul") then
            return 340, 0
        end
    end
    if wType == "Gun" or (data and data.WeaponType == "Gun") then
        local wLow = wName:lower()
        if wLow:find("guitar") then return 340, 0 end
        if wLow:find("cannon") or wLow:find("bazooka") then return 440, 0 end
        return usingSkill and math.clamp(Config.Silent.ProjSpeed, 460, 960) or 1900, 0
    elseif wType == "Melee" then
        return 880, 0
    elseif wType == "Sword" then
        return 840, 0
    end
    return math.clamp(Config.Silent.ProjSpeed, 60, 3000), 0
end

function BF.GetActiveWeaponProjSpeed(usingSkill: boolean?): number
    local spd = BF.GetActiveWeaponBallistics(usingSkill, rawget(Env, "__BFActiveSkillKey"))
    return spd
end

-- Per-Player 3D (X, Y, Z) Omnidirectional Tracker: 3-Packet Jitter Filter + Instant Y-Jump Fusion + Curvature + Vertical State
type MotionSample = {
    LastPos: Vector3,
    LastMovedPos: Vector3,
    LastMoveClock: number,
    StaleStep: boolean,
    PacketPos: Vector3,
    PacketTime: number,
    PacketVel: Vector3,
    PrevPacketVel: Vector3,
    SmoothedVel: Vector3,
    TrendVel: Vector3,
    PrevVel: Vector3,
    Accel: Vector3,
    PrevHeading: number?,
    TurnRate: number,
    VerticalStall: boolean,
    LastTime: number,
    LastSoruTick: number,
}
local MotionCache: { [Player]: MotionSample } = {}
local smoothedPingMs: number? = nil
local lastPingClock = 0
local pingRing = { 60, 60, 60 }
local pingRingIdx = 0
local pingRingCount = 0

local function median3(a: number, b: number, c: number): number
    if a > b then a, b = b, a end
    if b > c then b, c = c, b end
    if a > b then a, b = b, a end
    return b
end

local function hasAirStallMover(root: BasePart): boolean
    return root:FindFirstChildOfClass("BodyPosition") ~= nil
        or root:FindFirstChildOfClass("BodyVelocity") ~= nil
        or root:FindFirstChildOfClass("AlignPosition") ~= nil
        or root:FindFirstChildOfClass("LinearVelocity") ~= nil
end

local function samplePlayerMotion(player: Player, model: Model, root: BasePart, now: number): MotionSample
    local curPos = root.Position
    local rawAsmVel = root.AssemblyLinearVelocity
    if rawAsmVel.Magnitude > 260 or rawAsmVel.X ~= rawAsmVel.X then
        rawAsmVel = Vector3.zero
    end
    local soruTick = tonumber(model:GetAttribute("LastSoruTick")) or 0
    local rec = MotionCache[player]
    if not rec then
        rec = {
            LastPos = curPos,
            LastMovedPos = curPos,
            LastMoveClock = now,
            StaleStep = false,
            PacketPos = curPos,
            PacketTime = now,
            PacketVel = rawAsmVel,
            PrevPacketVel = rawAsmVel,
            SmoothedVel = rawAsmVel,
            TrendVel = rawAsmVel,
            PrevVel = rawAsmVel,
            Accel = Vector3.zero,
            PrevHeading = nil,
            TurnRate = 0,
            VerticalStall = false,
            LastTime = now,
            LastSoruTick = soruTick,
        }
        MotionCache[player] = rec
        return rec
    end

    local dt = now - rec.LastTime
    if dt <= 0.001 then
        return rec
    end
    local disp = curPos - rec.LastPos
    -- Reject teleport / Soru / respawn discontinuities
    if disp.Magnitude > 52 or dt > 0.35 or soruTick ~= rec.LastSoruTick then
        rec.LastPos = curPos
        rec.LastMovedPos = curPos
        rec.LastMoveClock = now
        rec.StaleStep = false
        rec.PacketPos = curPos
        rec.PacketTime = now
        rec.PacketVel = rawAsmVel
        rec.PrevPacketVel = rawAsmVel
        rec.SmoothedVel = rawAsmVel
        rec.TrendVel = rawAsmVel
        rec.PrevVel = rawAsmVel
        rec.Accel = Vector3.zero
        rec.PrevHeading = nil
        rec.TurnRate = 0
        rec.VerticalStall = hasAirStallMover(root)
        rec.LastTime = now
        rec.LastSoruTick = soruTick
        return rec
    end

    -- Track exact sub-packet step timing for 144Hz/240Hz inter-packet dead-reckoning
    if (curPos - rec.LastMovedPos).Magnitude >= 0.016 then
        rec.LastMovedPos = curPos
        rec.LastMoveClock = now
        rec.StaleStep = false
    else
        rec.StaleStep = true
    end

    -- Measure displacement + angular turn rate over replication packet intervals with arrival-jitter suppression
    local pDisp = curPos - rec.PacketPos
    local pDt = now - rec.PacketTime
    if pDisp.Magnitude >= 0.050 or pDt >= 0.075 then
        local rawPVel = pDisp / math.max(pDt, 0.016)
        if rawPVel.Magnitude <= 260 and rawPVel.X == rawPVel.X then
            local prevPV = rec.PrevPacketVel
            local rMag, pMag = rawPVel.Magnitude, prevPV.Magnitude
            if rMag > 2.5 and pMag > 2.5 and rawPVel:Dot(prevPV) > (rMag * pMag * 0.62) then
                -- Aligned steady motion: damp ±8ms network arrival-time jitter while keeping true speed
                rec.PacketVel = prevPV * 0.32 + rawPVel * 0.68
            else
                -- Direction change / impulse / stop: zero-lag instant transition
                rec.PacketVel = rawPVel
            end
            rec.PrevPacketVel = rawPVel

            local flatSpd = math.sqrt(rec.PacketVel.X * rec.PacketVel.X + rec.PacketVel.Z * rec.PacketVel.Z)
            if flatSpd >= 6 then
                local hdg = math.atan2(rec.PacketVel.Z, rec.PacketVel.X)
                if rec.PrevHeading ~= nil then
                    local dHdg = math.atan2(math.sin(hdg - rec.PrevHeading), math.cos(hdg - rec.PrevHeading))
                    if math.abs(dHdg) > 1.85 then
                        rec.TurnRate = 0
                    else
                        local rawTurn = math.clamp(dHdg / math.max(pDt, 0.025), -4.5, 4.5)
                        rec.TurnRate = rec.TurnRate + (rawTurn - rec.TurnRate) * 0.46
                    end
                end
                rec.PrevHeading = hdg
            else
                rec.PrevHeading = nil
                rec.TurnRate = rec.TurnRate * 0.5
            end
        end
        rec.PacketPos = curPos
        rec.PacketTime = now
    end

    local pkVel = rec.PacketVel
    -- Snap cleanly to zero when target stops moving so stationary shots hit dead-center Chest
    if rawAsmVel.Magnitude < 1.9 and pkVel.Magnitude < 2.2 then
        local decayVel = rec.SmoothedVel * math.max(0, 1 - dt * 28)
        if decayVel.Magnitude < 1.15 then decayVel = Vector3.zero end
        rec.SmoothedVel = decayVel
        rec.TrendVel = rec.TrendVel * math.max(0, 1 - dt * 18)
        rec.PrevVel = decayVel
        rec.Accel = Vector3.zero
        rec.TurnRate = 0
        rec.PrevHeading = nil
        rec.VerticalStall = true
        rec.LastPos = curPos
        rec.LastTime = now
        return rec
    end

    -- Axis-split X/Z vs Y fusion:
    -- X/Z balances replicated AssemblyLinearVelocity with jitter-filtered PacketVel;
    -- Y weights instantaneous AssemblyLinearVelocity.Y on Jump/Geppo/Dive impulses for Frame-1 vertical accuracy!
    local asmXZ = Vector2.new(rawAsmVel.X, rawAsmVel.Z)
    local pkXZ = Vector2.new(pkVel.X, pkVel.Z)
    local bx, bz: number, number
    if asmXZ.Magnitude > 1.8 and pkXZ.Magnitude > 1.8 then
        if asmXZ:Dot(pkXZ) > 0 then
            bx = rawAsmVel.X * 0.50 + pkVel.X * 0.50
            bz = rawAsmVel.Z * 0.50 + pkVel.Z * 0.50
        else
            bx = rawAsmVel.X * 0.20 + pkVel.X * 0.80
            bz = rawAsmVel.Z * 0.20 + pkVel.Z * 0.80
        end
    elseif pkXZ.Magnitude >= asmXZ.Magnitude then
        bx, bz = pkVel.X, pkVel.Z
    else
        bx, bz = rawAsmVel.X, rawAsmVel.Z
    end

    local by: number
    if math.abs(rawAsmVel.Y) > 7.5 then
        if math.abs(rawAsmVel.Y - pkVel.Y) > 22 and (rawAsmVel.Y * pkVel.Y <= 0 or math.abs(rawAsmVel.Y) > math.abs(pkVel.Y)) then
            -- Instant Frame-1 Jump / Geppo sky-jump / slam takeoff
            by = rawAsmVel.Y * 0.86 + pkVel.Y * 0.14
        else
            by = rawAsmVel.Y * 0.72 + pkVel.Y * 0.28
        end
    else
        by = rawAsmVel.Y * 0.45 + pkVel.Y * 0.55
    end

    local flatMag = math.sqrt(bx * bx + bz * bz)
    if flatMag > 215 then
        local sc = 215 / flatMag
        bx, bz = bx * sc, bz * sc
    end
    local blendedVel = Vector3.new(bx, math.clamp(by, -180, 180), bz)

    local velAlpha = math.clamp(dt * 28, 0.34, 0.95)
    local trendAlpha = math.clamp(dt * 7.0, 0.08, 0.44)
    local nextVel = rec.SmoothedVel:Lerp(blendedVel, velAlpha)
    local nextTrend = rec.TrendVel:Lerp(blendedVel, trendAlpha)
    local rawAccel = (nextVel - rec.PrevVel) / math.max(dt, 0.016)
    if rawAccel.Magnitude > 78 then
        rawAccel = rawAccel.Unit * 78
    end

    -- Reset EMA acceleration on sharp turns (> ~50 deg) or sudden deceleration to prevent overshoot
    local mNext, mPrev = nextVel.Magnitude, rec.PrevVel.Magnitude
    local aligned = (mNext > 1 and mPrev > 1) and (nextVel:Dot(rec.PrevVel) > mNext * mPrev * 0.65) or false
    if not aligned or mNext < mPrev * 0.85 then
        rec.Accel = Vector3.zero
    else
        local accAlpha = math.clamp(dt * 8.8, 0.10, 0.36)
        rec.Accel = rec.Accel:Lerp(rawAccel, accAlpha)
    end

    rec.VerticalStall = hasAirStallMover(root) or (math.abs(nextVel.Y) < 4.2 and math.abs(rawAccel.Y) < 22)
    rec.PrevVel = nextVel
    rec.SmoothedVel = nextVel
    rec.TrendVel = nextTrend
    rec.LastPos = curPos
    rec.LastTime = now
    return rec
end

local GroundRayParams = RaycastParams.new()
GroundRayParams.FilterType = Enum.RaycastFilterType.Exclude
GroundRayParams.IgnoreWater = true

local function solveInterceptTimeQuadratic(relPos: Vector3, targetVel: Vector3, projSpeed: number): number
    local s = math.max(projSpeed, 60)
    local dist = relPos.Magnitude
    if dist < 0.05 then
        return 0
    end
    local v2 = targetVel:Dot(targetVel)
    local a = v2 - s * s
    local b = 2 * relPos:Dot(targetVel)
    local c = dist * dist
    if math.abs(a) < 1 then
        if math.abs(b) > 0.01 then
            local tLin = -c / b
            if tLin > 0 then return tLin end
        end
        return dist / s
    end
    local disc = b * b - 4 * a * c
    if disc < 0 then
        return dist / s
    end
    local sq = math.sqrt(disc)
    local t1 = (-b - sq) / (2 * a)
    local t2 = (-b + sq) / (2 * a)
    if t1 > 0 and t2 > 0 then
        return math.min(t1, t2)
    elseif t1 > 0 then
        return t1
    elseif t2 > 0 then
        return t2
    end
    return dist / s
end

function BF.PredictPosition3D(player: Player, model: Model, aimPart: BasePart, origin: Vector3, sample: MotionSample, forceSpeed: number?): Vector3
    local rawPartPos = aimPart.Position
    local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart?
    local basePos = rawPartPos
    -- Anchor X/Z toward physics root to eliminate flip/spin animation limb wobble while keeping true Chest Y height
    if rootPart and rootPart ~= aimPart then
        local off = rawPartPos - rootPart.Position
        if off.Magnitude <= 5.5 then
            basePos = Vector3.new(
                rootPart.Position.X + off.X * 0.65,
                rootPart.Position.Y + off.Y * 0.88,
                rootPart.Position.Z + off.Z * 0.65
            )
        end
    end

    if not Config.Silent.Prediction then
        return basePos
    end

    local vel = sample.SmoothedVel
    if vel.Magnitude < 1.15 then
        return basePos
    end
    local trend = sample.TrendVel
    local acc = Config.Silent.AccelLead and sample.Accel or Vector3.zero
    local turnRate = sample.TurnRate or 0

    -- Left/Right/Diagonal Strafe Coherence: 1.0 on committed runs/dashes, damps rapid A-D-A-D jiggle onto strafe centroid
    local fastXZMag = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    local trendXZMag = math.sqrt(trend.X * trend.X + trend.Z * trend.Z)
    local coherenceXZ = (fastXZMag > 4.5) and math.clamp(trendXZMag / fastXZMag, 0.38, 1.0) or 1.0
    local effVx = trend.X + (vel.X - trend.X) * coherenceXZ
    local effVz = trend.Z + (vel.Z - trend.Z) * coherenceXZ
    local effVy = vel.Y
    local effVel = Vector3.new(effVx, effVy, effVz)

    -- Sub-packet 144Hz/240Hz dead-reckoning eliminates 20Hz replication freeze between packets
    local livePos = basePos
    if sample.StaleStep then
        local staleDt = math.clamp(os.clock() - (sample.LastMoveClock or os.clock()), 0, 0.048)
        if staleDt > 0.003 then
            livePos = Vector3.new(
                basePos.X + effVx * (staleDt * 0.80),
                basePos.Y + effVy * (staleDt * 0.65),
                basePos.Z + effVz * (staleDt * 0.80)
            )
        end
    end

    local pingSec = 0
    if Config.Silent.AutoPing then
        local nowClk = os.clock()
        local dtPing = math.max(nowClk - lastPingClock, 0.008)
        lastPingClock = nowClk
        local okPing, pingMs = pcall(function()
            return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        if okPing and type(pingMs) == "number" and pingMs == pingMs then
            local clamped = math.clamp(pingMs, 8, 480)
            pingRingIdx = (pingRingIdx % 3) + 1
            pingRing[pingRingIdx] = clamped
            if pingRingCount < 3 then pingRingCount += 1 end
            local medPing = (pingRingCount >= 3) and median3(pingRing[1], pingRing[2], pingRing[3]) or clamped
            if not smoothedPingMs then
                smoothedPingMs = medPing
            else
                local pAlpha = math.clamp(dtPing * 6.5, 0.06, 0.35)
                smoothedPingMs = (smoothedPingMs :: number) + (medPing - (smoothedPingMs :: number)) * pAlpha
            end
            pingSec = math.clamp(((smoothedPingMs :: number) * 0.60) / 1000, 0.008, 0.24)
        elseif smoothedPingMs then
            pingSec = math.clamp(((smoothedPingMs :: number) * 0.60) / 1000, 0.008, 0.24)
        end
    end
    local baseLeadSec = math.clamp(Config.Silent.BaseLeadMs / 1000, 0, 0.3)
    local curTool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
    local usingSkill, skKey = isSkillInputActive(
        curTool,
        tonumber(rawget(Env, "__BFLastSkillTick")) or 0,
        tonumber(rawget(Env, "__BFLastSkillRelTick")) or 0
    )
    local autoSpd, skillWindup = BF.GetActiveWeaponBallistics(usingSkill, skKey)
    local projSpeed = forceSpeed or autoSpd
    local totalFixedLead = pingSec + baseLeadSec + (forceSpeed and 0 or skillWindup)

    local sx = math.clamp(Config.Silent.PredX, 0, 2.5)
    local sy = math.clamp(Config.Silent.PredY, 0, 2.5)
    local sz = math.clamp(Config.Silent.PredZ, 0, 2.5)

    local hum = model:FindFirstChildOfClass("Humanoid")
    local airborne, flying = false, false
    if hum then
        local okSt, hState = pcall(function() return hum:GetState() end)
        if okSt then
            if hState == Enum.HumanoidStateType.Flying or hState == Enum.HumanoidStateType.Swimming then
                flying = true
            elseif hState == Enum.HumanoidStateType.Freefall or hState == Enum.HumanoidStateType.Jumping then
                airborne = true
            end
        end
    end
    if not airborne and not flying and math.abs(effVy) > 5.2 then
        airborne = true
    end

    -- Analytical closed-form 3D quadratic intercept time + 5 exact convergence passes
    local posAtLaunch = livePos + effVel * totalFixedLead
    local tFly = solveInterceptTimeQuadratic(posAtLaunch - origin, effVel, projSpeed)
    local t = totalFixedLead + tFly
    local flatSpeed = math.sqrt(effVx * effVx + effVz * effVz)
    local predPos = livePos

    for _ = 1, 5 do
        local tClamped = math.clamp(t, 0.006, 0.66)
        local tEff = (tClamped <= 0.42) and tClamped or (0.42 + (tClamped - 0.42) * 0.76)
        local t2 = 0.21 * tEff * tEff
        local axOff = math.clamp(acc.X * t2 * coherenceXZ, -9.5, 9.5)
        local azOff = math.clamp(acc.Z * t2 * coherenceXZ, -9.5, 9.5)

        local leadX: number
        local leadZ: number
        if math.abs(turnRate) > 0.13 and flatSpeed > 6 and coherenceXZ > 0.54 then
            local theta = math.clamp(turnRate * tEff * 0.88, -1.18, 1.18)
            local wEff = theta / math.max(tEff, 0.006)
            if math.abs(wEff) > 0.05 then
                local sinT = math.sin(theta)
                local oneMinusCos = 1 - math.cos(theta)
                leadX = (effVx * sinT - effVz * oneMinusCos) / wEff + axOff * 0.5
                leadZ = (effVz * sinT + effVx * oneMinusCos) / wEff + azOff * 0.5
            else
                leadX = effVx * tEff + axOff
                leadZ = effVz * tEff + azOff
            end
        else
            leadX = effVx * tEff + axOff
            leadZ = effVz * tEff + azOff
        end

        -- 5-State Vertical (Up / Down) Physics Solver
        local dy: number
        if flying or sample.VerticalStall then
            -- State 1 & 2: Powered flight or mid-air skill BodyPosition stall -> zero gravity pull!
            dy = effVy * tEff
        elseif Config.Silent.GravityCompY and airborne then
            if effVy > 4.2 then
                -- State 3: Ascending jump / Geppo (stronger gravity decelerating into apex, lighter on active boost)
                local gUp = (acc.Y < -28) and (Workspace.Gravity * 0.68) or (Workspace.Gravity * 0.28)
                dy = effVy * tEff - gUp * (0.5 * tEff * tEff)
            elseif effVy < -4.2 then
                -- State 4: Active freefall / dive (tapered near terminal velocity)
                local termScale = math.clamp(1 - math.abs(effVy) / 155, 0.15, 1.0)
                local gDown = Workspace.Gravity * 0.50 * termScale
                dy = effVy * tEff - gDown * (0.5 * tEff * tEff)
            else
                dy = effVy * tEff
            end
        else
            -- State 5: Grounded / stairs / ramps
            dy = effVy * tEff * 0.82 + math.clamp(acc.Y * t2, -5, 5)
        end

        local dx = leadX * sx
        local dz = leadZ * sz
        dy = dy * sy

        predPos = Vector3.new(livePos.X + dx, livePos.Y + dy, livePos.Z + dz)
        t = totalFixedLead + (predPos - origin).Magnitude / math.max(projSpeed, 60)
    end

    -- Solid Wall-Slide + Floor & Overhead Ceiling Ray Clamps (prevents predicting behind solid walls/cliffs or underground)
    local exclude: { Instance } = { model }
    if LocalPlayer.Character then table.insert(exclude, LocalPlayer.Character) end
    local chars = Workspace:FindFirstChild("Characters")
    if chars then table.insert(exclude, chars) end
    local wo = Workspace:FindFirstChild("_WorldOrigin")
    if wo then table.insert(exclude, wo) end
    local enemies = Workspace:FindFirstChild("Enemies")
    if enemies then table.insert(exclude, enemies) end
    local boats = Workspace:FindFirstChild("Boats")
    if boats then table.insert(exclude, boats) end
    GroundRayParams.FilterDescendantsInstances = exclude

    local moveSpan = predPos - livePos
    if Vector2.new(moveSpan.X, moveSpan.Z).Magnitude > 2.2 then
        local wHit = Workspace:Raycast(livePos, moveSpan, GroundRayParams)
        if wHit and wHit.Instance and not wHit.Instance.CanCollide then
            table.insert(exclude, wHit.Instance)
            GroundRayParams.FilterDescendantsInstances = exclude
            wHit = Workspace:Raycast(livePos, moveSpan, GroundRayParams)
        end
        if wHit and wHit.Instance and wHit.Instance.CanCollide and wHit.Normal.Y < 0.65 then
            local nrm = wHit.Normal
            local contactPos = wHit.Position + nrm * 1.35
            local rem = predPos - wHit.Position
            local intoWall = rem:Dot(nrm)
            local slideVec = (intoWall < 0) and ((rem - nrm * intoWall) * 0.78) or Vector3.zero
            if slideVec.Magnitude > 0.6 then
                local sHit = Workspace:Raycast(contactPos, slideVec, GroundRayParams)
                if sHit and sHit.Instance and sHit.Instance.CanCollide then
                    predPos = sHit.Position + sHit.Normal * 1.35
                else
                    predPos = contactPos + slideVec
                end
            else
                predPos = contactPos
            end
        end
    end

    if Config.Silent.GravityCompY then
        if predPos.Y < livePos.Y - 1.0 then
            local chestGroundH = math.clamp(basePos.Y - (rootPart and rootPart.Position.Y or basePos.Y) + 3.0, 2.3, 4.2)
            local probeStart = Vector3.new(predPos.X, math.max(livePos.Y, predPos.Y) + 8, predPos.Z)
            local gHit = Workspace:Raycast(probeStart, Vector3.new(0, -150, 0), GroundRayParams)
            if gHit then
                local minY = gHit.Position.Y + chestGroundH
                if predPos.Y < minY then
                    predPos = Vector3.new(predPos.X, minY, predPos.Z)
                end
            end
        elseif predPos.Y > livePos.Y + 2.0 then
            local upSpan = (predPos.Y - livePos.Y) + 1.8
            local uHit = Workspace:Raycast(livePos, Vector3.new(0, upSpan, 0), GroundRayParams)
            if uHit then
                local maxY = uHit.Position.Y - 1.2
                if predPos.Y > maxY then
                    predPos = Vector3.new(predPos.X, maxY, predPos.Z)
                end
            end
        end
    end

    if predPos.X ~= predPos.X or predPos.Y ~= predPos.Y or predPos.Z ~= predPos.Z then
        return basePos
    end
    local leadVec = predPos - basePos
    if leadVec.Magnitude > 70 then
        predPos = basePos + leadVec.Unit * 70
    end

    return predPos
end

-- ============================================================================
-- 4. SHARED HOOK STATE & MULTI-CHANNEL SILENT AIM HOOKS
-- ============================================================================
local HookState = rawget(Env, "__BFSilentState")
if type(HookState) ~= "table" then
    HookState = {
        Active = false,
        ApplySkills = true,
        ApplyGuns = true,
        HasCombatTool = false,
        EquippedTool = nil :: Tool?,
        ToolKind = "",
        IsHitscanGunM1 = false,
        LastSkillTick = 0,
        GunRayWindowUntil = 0,
        AllowMouseOverride = false,
        TargetDist = math.huge,
        RSMouseHooked = false,
        RootPos = Vector3.zero,
        PredPos = nil :: Vector3?,
        HitscanPos = nil :: Vector3?,
        TargetPart = nil :: BasePart?,
        ShotOrigin = Vector3.zero,
        ScreenPos = Vector2.zero,
        RawMousePos = nil :: Vector3?,
    }
    Env.__BFSilentState = HookState
end
HookState.Active = false
HookState.PredPos = nil
HookState.HitscanPos = nil
HookState.TargetPart = nil
HookState.HasCombatTool = false
HookState.EquippedTool = nil
HookState.ToolKind = ""
HookState.IsHitscanGunM1 = false
HookState.AllowMouseOverride = false
HookState.TargetDist = math.huge
HookState.RSMouseHooked = false
local ABILITY_BYPASS_KEYS: { [Enum.KeyCode]: boolean } = {
    [Enum.KeyCode.E] = true, -- Ken / Observation Haki
    [Enum.KeyCode.J] = true, -- Buso / Armament Haki
    [Enum.KeyCode.R] = true, -- Soru / Flash Step (uses cursor position!)
    [Enum.KeyCode.T] = true, -- Race V3 Ability
    [Enum.KeyCode.Y] = true, -- Race V4 Awakening
    [Enum.KeyCode.Q] = true, -- Dodge / Dash
}

local MyRunToken = (tonumber(HookState.RunToken) or 0) + 1
HookState.RunToken = MyRunToken
-- Explicitly clear any legacy sub-frame hook callback so zero OP_NAMECALL ever runs inside metamethods
HookState.SyncSkillPredFn = nil
HookState.ToolHolding = false
HookState.WindowFocused = true

-- OLO input lifecycle. A missed key-up must not survive a focus/character/tool change.
local function resetCombatInput()
    table.clear(KeyHoldStates)
    HookState.ActiveSkillKey = nil
    HookState.LastSkillTick = 0
    HookState.LastSkillRelTick = 0
    HookState.GunRayWindowUntil = 0
    HookState.AbilityBypassUntil = 0
    HookState.SkillFBypassUntil = 0
    HookState.FruitM1BypassUntil = 0
    HookState.ToolHolding = false
    HookState.Active = false
    HookState.AllowMouseOverride = false
    HookState.PredPos = nil
    HookState.HitscanPos = nil
    HookState.TargetPlayer = nil
    HookState.TargetModel = nil
    HookState.TargetPart = nil
    HookState.PredComputedSkill = nil
    Env.__BFActiveSkillKey = nil
    Env.__BFLastSkillTick = 0
    Env.__BFLastSkillRelTick = 0
end
resetCombatInput()
Session.Bind(UserInputService.WindowFocusReleased, function()
    HookState.WindowFocused = false
    resetCombatInput()
end)
Session.Bind(UserInputService.WindowFocused, function()
    resetCombatInput()
    HookState.WindowFocused = true
end)
Session.Bind(UserInputService.TextBoxFocused, resetCombatInput)
Session.Bind(LocalPlayer.CharacterRemoving, resetCombatInput)
Session.Bind(LocalPlayer.CharacterAdded, resetCombatInput)

-- Dot-indexed C functions cached at load time so metamethod checks execute as pure OP_CALL (zero OP_NAMECALL ':')
local uisIsKeyDown = UserInputService.IsKeyDown
local uisIsMouseDown = UserInputService.IsMouseButtonPressed
local getCallingScriptFn = (type(getcallingscript) == "function") and getcallingscript or nil

local function isCombatSkillKeyDownFast(): boolean
    return uisIsKeyDown(UserInputService, Enum.KeyCode.Z)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.X)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.C)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.V)
end

local function isBypassedCallerScript(): boolean
    local cs = getCallingScriptFn and getCallingScriptFn() or nil
    if cs == nil then
        return false
    end
    local nm = cs.Name
    local par = cs.Parent
    local pNm = par and par.Name or ""
    -- Block all F skill modules (e.g. Portal-Portal F.Client, Rumble/Lightning F.Client)
    if nm == "F" or pNm == "F" then
        return true
    end
    -- Block all Blox Fruit M1 / Tap click modules (e.g. Portal M1, Kitsune M1, Light/Ice/Sound M1)
    if HookState.ToolKind == "Blox Fruit" then
        if nm == "M1" or nm == "Tap" or nm == "LeftClick" or nm == "BasicAttack"
            or pNm == "M1" or pNm == "Tap" or pNm == "LeftClick" or pNm == "BasicAttack"
        then
            return true
        end
    end
    local low = string.lower(nm)
    if string.find(low, "soru", 1, true) ~= nil
        or string.find(low, "flashstep", 1, true) ~= nil
        or string.find(low, "dodge", 1, true) ~= nil
    then
        return true
    end
    if pNm ~= "" then
        local pLow = string.lower(pNm)
        if string.find(pLow, "soru", 1, true) ~= nil or string.find(pLow, "flashstep", 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function isBypassedActionNow(): boolean
    local now = os.clock()
    HookState.BypassReason = nil
    if HookState.WindowFocused == false then
        HookState.BypassReason = "Window unfocused"
        return true
    end
    if UserInputService.GetFocusedTextBox(UserInputService) ~= nil then
        HookState.BypassReason = "Typing"
        return true
    end
    -- Hardware-level mobility exclusions still take precedence over simultaneous skill keys.
    if uisIsKeyDown(UserInputService, Enum.KeyCode.R)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.E)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.J)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.T)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.Y)
        or uisIsKeyDown(UserInputService, Enum.KeyCode.Q)
    then
        HookState.AbilityBypassUntil = now + (uisIsKeyDown(UserInputService, Enum.KeyCode.R) and 0.42 or 0.32)
        HookState.BypassReason = "Movement/ability key"
        return true
    end
    if uisIsKeyDown(UserInputService, Enum.KeyCode.F) then
        HookState.SkillFBypassUntil = now + 0.55
        HookState.ActiveSkillKey = "F"
        HookState.LastSkillTick = 0
        HookState.LastSkillRelTick = 0
        HookState.BypassReason = "F skill"
        return true
    end
    if isBypassedCallerScript() then
        HookState.BypassReason = "Excluded action"
        return true
    end

    -- Reconcile a missed InputBegan before consulting the previous skill's Holding flag.
    -- A real F key above remains excluded; a stale F state cannot swallow a new Z/X/C/V.
    if isCombatSkillKeyDownFast() then
        HookState.AbilityBypassUntil = 0
        HookState.SkillFBypassUntil = 0
        HookState.FruitM1BypassUntil = 0
        if HookState.ActiveSkillKey == "F" then HookState.ActiveSkillKey = nil end
        return false
    end
    if HookState.ActiveSkillKey == "F" and HookState.ToolHolding == true then
        HookState.BypassReason = "F skill holding"
        return true
    end
    if now < (tonumber(HookState.AbilityBypassUntil) or 0)
        or now < (tonumber(HookState.SkillFBypassUntil) or 0)
    then
        HookState.BypassReason = "Movement/skill release"
        return true
    end

    -- Fruit M1 remains excluded; only combat skills receive aim correction.
    if HookState.ToolKind == "Blox Fruit" then
        local ak = HookState.ActiveSkillKey
        local isZXCV = (ak == "Z" or ak == "X" or ak == "C" or ak == "V")
        local holdingZXCV = (isZXCV and HookState.ToolHolding == true)
        if not holdingZXCV and uisIsMouseDown(UserInputService, Enum.UserInputType.MouseButton1) then
            HookState.FruitM1BypassUntil = now + 0.38
            HookState.LastSkillTick = 0
            HookState.LastSkillRelTick = 0
            HookState.ActiveSkillKey = nil
            HookState.BypassReason = "Fruit M1"
            return true
        end
        if now < (tonumber(HookState.FruitM1BypassUntil) or 0) then
            HookState.BypassReason = "Fruit M1 release"
            return true
        end
        local inZXCVWindow = holdingZXCV or (isZXCV and (
            (now - (tonumber(HookState.LastSkillTick) or 0)) <= 0.70
            or (now - (tonumber(HookState.LastSkillRelTick) or 0)) <= 0.50
        ))
        if not inZXCVWindow then
            HookState.BypassReason = "Waiting for combat skill"
            return true
        end
    end
    return false
end

-- Poll skill transitions outside hooks so a missed input event cannot lose a charged cast.
-- Keep accepted timestamps stable while held, and synthesize each release only once.
local function reconcileCombatSkillInput(now: number)
    if HookState.WindowFocused == false or UserInputService:GetFocusedTextBox() ~= nil then return end
    for key, name in pairs(SKILL_KEYS) do
        local down = UserInputService:IsKeyDown(key)
        if down and KeyHoldStates[key] ~= true then
            KeyHoldStates[key] = true
            HookState.ActiveSkillKey = name
            Env.__BFActiveSkillKey = name
            HookState.LastSkillTick = now
            Env.__BFLastSkillTick = now
            HookState.LastSkillRelTick = 0
            Env.__BFLastSkillRelTick = 0
            HookState.AbilityBypassUntil = 0
            HookState.SkillFBypassUntil = 0
            HookState.FruitM1BypassUntil = 0
            HookState.GunRayWindowUntil = math.max(tonumber(HookState.GunRayWindowUntil) or 0, now + 0.75)
        elseif not down and KeyHoldStates[key] == true then
            KeyHoldStates[key] = nil
            if HookState.ActiveSkillKey == name then
                HookState.LastSkillRelTick = now
                Env.__BFLastSkillRelTick = now
                HookState.GunRayWindowUntil = math.max(tonumber(HookState.GunRayWindowUntil) or 0, now + 0.42)
            end
        end
    end
end

local function isSilentHookReady(isGunRemote: boolean?, forMouse: boolean?): boolean
    if not Session.IsAlive() or not HookState.Active or HookState.PredPos == nil then
        return false
    end
    if HookState.HasCombatTool ~= true then
        return false
    end
    if isBypassedActionNow() then
        return false
    end
    if forMouse and HookState.AllowMouseOverride ~= true then
        return false
    end
    if HookState.ToolKind == "Blox Fruit" then
        return HookState.ApplySkills == true
    end
    if isGunRemote or HookState.ToolKind == "Gun" then
        return HookState.ApplyGuns == true
    end
    return HookState.ApplySkills == true
end

local function getEffectiveAimPos(preferHitscanForGun: boolean?): Vector3?
    if preferHitscanForGun and HookState.IsHitscanGunM1 and HookState.HitscanPos then
        return HookState.HitscanPos
    end
    return HookState.PredPos
end

local function getHookHitCFrame(): CFrame?
    local pos = getEffectiveAimPos(true)
    if not pos then return nil end
    local org = HookState.ShotOrigin
    local dir = pos - org
    if dir.Magnitude > 0.01 then
        return CFrame.lookAt(pos, pos + dir.Unit)
    end
    return CFrame.new(pos)
end

local function isTargetVectorArg(v: Vector3, rawHit: Vector3?, rootPos: Vector3, strictMatch: boolean?): boolean
    if v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z then
        return false
    end
    -- Protect muzzle/caster origin vectors near local character from being overwritten
    if (tonumber(HookState.TargetDist) or math.huge) > 12 and (v - rootPos).Magnitude <= 10 then
        return false
    end
    if rawHit and (v - rawHit).Magnitude <= 125 then
        return true
    end
    local natTbl = HookState.NativeRSMouse
    local natHit = natTbl and natTbl.Hit
    if typeof(natHit) == "CFrame" and (v - natHit.Position).Magnitude <= 125 then
        return true
    end
    local curPred = HookState.PredPos
    if curPred and (v - curPred).Magnitude <= 35 then
        return true
    end
    local curHitscan = HookState.HitscanPos
    if curHitscan and (v - curHitscan).Magnitude <= 28 then
        return true
    end
    if not strictMatch and rawHit then
        local dVec = v - rootPos
        local rVec = rawHit - rootPos
        if dVec.Magnitude >= 8 and rVec.Magnitude >= 8 then
            local du, ru = dVec.Unit, rVec.Unit
            if (du.X * ru.X + du.Y * ru.Y + du.Z * ru.Z) > 0.35 then
                return true
            end
        end
    end
    return false
end

local function isAimCommECommand(cmd: string): boolean
    local low = string.lower(cmd)
    if low == "z" or low == "x" or low == "c" or low == "v" then
        return true
    end
    if string.find(low, "aim", 1, true)
        or string.find(low, "skill", 1, true)
        or string.find(low, "shoot", 1, true)
        or string.find(low, "fire", 1, true)
        or string.find(low, "cast", 1, true)
        or string.find(low, "release", 1, true)
    then
        return true
    end
    return false
end

local function isInstanceUnder(inst: Instance, ancestor: Instance): boolean
    local cur = inst.Parent
    while cur do
        if rawequal(cur, ancestor) then
            return true
        end
        if rawequal(cur, game) then
            return false
        end
        cur = cur.Parent
    end
    return false
end

local function redirectNestedGunTable(tbl: { [any]: any }, depth: number, aimPos: Vector3, rawHit: Vector3?, rootPos: Vector3): boolean
    if depth > 3 then
        return false
    end
    local changed = false
    for k, tv in pairs(tbl) do
        if typeof(tv) == "Vector3" and isTargetVectorArg(tv, rawHit, rootPos, false) then
            tbl[k] = aimPos
            changed = true
        elseif typeof(tv) == "Instance" and HookState.TargetPart and k == "Hit" and isInstanceUnder(tv, Workspace) then
            tbl[k] = HookState.TargetPart
            changed = true
        elseif type(tv) == "table" then
            if redirectNestedGunTable(tv, depth + 1, aimPos, rawHit, rootPos) then
                changed = true
            end
        end
    end
    return changed
end

local function isAllowedGunOrSkillRemoteName(rName: string): boolean
    if rName == "CommE" or rName == "CommF_" then
        return false
    end
    return rName == "RE/ShootGunEvent"
        or rName == "RemoteFunctionShoot"
        or rName == "ShootFunction"
        or rName == "RemoteEvent"
        or rName == "LeftClickRemote"
        or rName == "RemoteFunction"
        or string.sub(rName, 1, 8) == "RE/Shoot"
        or string.sub(rName, 1, 8) == "RF/Shoot"
end

local function redirectRemoteArgs(selfInst: Instance, method: string, args: { any }, n: number): boolean
    local iName = selfInst.Name
    -- Never touch CommE or CommF_ (Ken, Buso, Haki, Soru, Geppo, Dodge, Race V3/V4, Quests/Shop)
    if iName == "CommE" or iName == "CommF_" then
        return false
    end
    local pred = HookState.PredPos
    if not pred or not HookState.Active or HookState.HasCombatTool ~= true then
        return false
    end
    if not HookState.AllowMouseOverride or isBypassedActionNow() then
        return false
    end
    local lpChar = LocalPlayer.Character
    if not lpChar then return false end

    local isNetGun = (iName == "RE/ShootGunEvent"
        or iName == "RemoteFunctionShoot"
        or iName == "ShootFunction"
        or string.sub(iName, 1, 8) == "RE/Shoot"
        or string.sub(iName, 1, 8) == "RF/Shoot")
    local eqTool = HookState.EquippedTool
    local isToolRemote = (eqTool ~= nil and eqTool.Parent == lpChar and isInstanceUnder(selfInst, eqTool))
        and (iName == "RemoteEvent" or iName == "LeftClickRemote" or iName == "RemoteFunctionShoot" or iName == "ShootFunction" or iName == "RemoteFunction")
    if not isNetGun and not isToolRemote then
        return false
    end

    -- Never redirect F moves, Soru, or Blox Fruit M1 clicks via remote arguments
    if n >= 1 and type(args[1]) == "string" then
        local cmdLow = string.lower(args[1])
        if cmdLow == "f" or cmdLow == "soru" or cmdLow == "flashstep" then
            return false
        end
        if HookState.ToolKind == "Blox Fruit"
            and (cmdLow == "m1" or cmdLow == "tap" or cmdLow == "leftclick" or cmdLow == "click" or cmdLow == "basicattack")
        then
            return false
        end
    end

    if iName == "LeftClickRemote" then
        local kind = HookState.ToolKind
        -- Blox Fruit clicks ("clicks en fruta") must NEVER receive Silent Aim
        if kind == "Blox Fruit" then
            return false
        end
        if not isSilentHookReady(true, true) then
            return false
        end
        local maxM1Dist = (kind == "Gun" and 1500) or 110
        if (tonumber(HookState.TargetDist) or math.huge) > maxM1Dist then
            return false
        end
    elseif not isSilentHookReady(isNetGun or HookState.ToolKind == "Gun", true) then
        return false
    end

    local aimPos = getEffectiveAimPos(true) or pred
    local rootPos = HookState.RootPos
    if typeof(rootPos) ~= "Vector3" or rootPos == Vector3.zero then
        rootPos = HookState.ShotOrigin
    end
    local rawHit = HookState.RawMousePos
    local changed = false
    local aimDir = (aimPos - rootPos)
    local aimUnit = aimDir.Magnitude > 0.01 and aimDir.Unit or Vector3.new(0, 0, -1)
    local strictVec = (iName == "RemoteFunction")

    for i = 1, n do
        local a = args[i]
        if typeof(a) == "Vector3" then
            if isTargetVectorArg(a, rawHit, rootPos, strictVec) then
                args[i] = aimPos
                changed = true
            elseif (isNetGun or iName == "LeftClickRemote") and math.abs(a.Magnitude - 1) <= 0.02 and rawHit then
                local rawDir = (rawHit - rootPos)
                if rawDir.Magnitude > 0.1 then
                    local ru = rawDir.Unit
                    if (a.X * ru.X + a.Y * ru.Y + a.Z * ru.Z) > 0.5 then
                        args[i] = aimUnit
                        changed = true
                    end
                end
            end
        elseif typeof(a) == "CFrame" then
            if rawHit and (a.Position - rawHit).Magnitude <= 125 and (a.Position - rootPos).Magnitude > 10 then
                args[i] = CFrame.lookAt(aimPos, aimPos + aimUnit)
                changed = true
            end
        elseif type(a) == "table" and isNetGun then
            if iName == "RE/ShootGunEvent"
                and i == 2
                and HookState.IsHitscanGunM1
                and HookState.HitscanClear == true
                and HookState.HitscanPart
                and (tonumber(HookState.TargetDist) or math.huge) <= (tonumber(HookState.GunRange) or 500)
            then
                local curFirst = a[1]
                local hpParent = HookState.HitscanPart.Parent
                if curFirst == nil or (typeof(curFirst) == "Instance" and hpParent and not isInstanceUnder(curFirst, hpParent)) then
                    a[1] = HookState.HitscanPart
                    changed = true
                end
            elseif redirectNestedGunTable(a, 1, aimPos, rawHit, rootPos) then
                changed = true
            end
        end
    end
    return changed
end
HookState.RedirectFn = redirectRemoteArgs
HookState.RemoteAllowFn = isAllowedGunOrSkillRemoteName

-- OLO hook lifecycle: retry late-loaded modules without stacking our own hooks.
local CombatHooks = rawget(Env, "__OLOCombatHooks")
if type(CombatHooks) ~= "table" then
    CombatHooks = {
        Functions = setmetatable({}, { __mode = "k" }),
        MouseTables = setmetatable({}, { __mode = "k" }),
        Core = {},
        Errors = {},
    }
    Env.__OLOCombatHooks = CombatHooks
end

-- Native values belong to the Mouse table, not a particular OLO session.
-- Preserve them across temporary module absence and A -> B -> A replacements.
local RSMouseTbl: { [string]: any }? = HookState.RSMouseTable
local previousMouseState = RSMouseTbl and CombatHooks.MouseTables[RSMouseTbl]
local NativeRSMouse: { [string]: any } = previousMouseState and previousMouseState.Native or {}
local NativeRSMouseHas: { [string]: boolean } = previousMouseState and previousMouseState.Has or {}
local RSMOUSE_INTERCEPT_KEYS: { [string]: boolean } = {
    Hit = true,
    Target = true,
    Origin = true,
    UnitRay = true,
}

local function clearRSMouseRawKeys()
    if not RSMouseTbl or HookState.RSMouseHooked ~= true then return end
    for k in pairs(RSMOUSE_INTERCEPT_KEYS) do
        local rv = rawget(RSMouseTbl, k)
        if rv ~= nil then
            NativeRSMouse[k] = rv
            NativeRSMouseHas[k] = true
            rawset(RSMouseTbl, k, nil)
        end
    end
end

HookState.ReadyFn = isSilentHookReady
HookState.AimPosFn = getEffectiveAimPos
HookState.HitCFrameFn = getHookHitCFrame
HookState.ClearRSMouseFn = clearRSMouseRawKeys
HookState.NativeRSMouse = NativeRSMouse
HookState.NativeRSMouseHas = NativeRSMouseHas
HookState.FromMouseFn = function(ctx: any): any
    local pos = getEffectiveAimPos(false)
    if type(ctx) == "table" and not ctx.mouse and type(ctx.aim) == "function" then
        return ctx:aim(pos)
    end
    return pos
end

local function isCurrentCombatSession(): boolean
    return Session.IsAlive() and HookState.RunToken == MyRunToken
end
local function requireForCombatSession(module: ModuleScript): any
    if not isCurrentCombatSession() then error("OLO combat session replaced", 0) end
    local result = require(module)
    if not isCurrentCombatSession() then error("OLO combat session replaced", 0) end
    return result
end
local function installFunctionHook(target: any, replacement: any): any
    if not isCurrentCombatSession() then error("OLO combat session replaced", 0) end
    if CombatHooks.Functions[target] then return nil end
    local original = hookfunction(target, replacement)
    CombatHooks.Functions[target] = true
    return original
end
local function installMetamethodHook(key: string, replacement: any): any
    if not isCurrentCombatSession() then error("OLO combat session replaced", 0) end
    if CombatHooks.Core[key] then return nil end
    local original = hookmetamethod(game, key, replacement)
    CombatHooks.Core[key] = true
    return original
end
local function tryInstallHook(name: string, install: () -> ())
    if not isCurrentCombatSession() then return end
    local ok, err = pcall(install)
    if isCurrentCombatSession() then
        CombatHooks.Errors[name] = if ok then nil else tostring(err)
    end
end
local function installCombatHooks()
    local hasNewC = (type(newcclosure) == "function")
    local wrapC: (any) -> any = hasNewC and newcclosure or function(fn) return fn end

    -- Restore Global.updateMouseWrapper, WrapMouse & WrapMouse2 if an older version hooked them
    -- (Hooking those ForeignState functions causes WrapMouse:68 "attempt to index nil with 'UserInputState'" on mouse move)
    if type(restorefunction) == "function" and not CombatHooks.Core.LegacyCleaned then
        CombatHooks.Core.LegacyCleaned = true
        pcall(function()
            local gMod = ReplicatedStorage:FindFirstChild("Global")
            if gMod and gMod:IsA("ModuleScript") then
                local gTbl = requireForCombatSession(gMod)
                if type(gTbl) == "table" and type(gTbl.updateMouseWrapper) == "function" then
                    if not isfunctionhooked or isfunctionhooked(gTbl.updateMouseWrapper) then
                        pcall(restorefunction, gTbl.updateMouseWrapper)
                    end
                end
            end
            for _, wmName in ipairs({ "WrapMouse", "WrapMouse2" }) do
                local wmMod = ReplicatedStorage:FindFirstChild(wmName)
                if wmMod and wmMod:IsA("ModuleScript") then
                    local wmFn = requireForCombatSession(wmMod)
                    if type(wmFn) == "function" and (not isfunctionhooked or isfunctionhooked(wmFn)) then
                        pcall(restorefunction, wmFn)
                    end
                end
            end
        end)
    end

    if not isCurrentCombatSession() then return end
    -- A global version flag is not proof that every module was available/hooked.
    -- Resolve the current Mouse again after respawn; persistent hooks read live state.
    pcall(function()
        local mouse = LocalPlayer:GetMouse()
        if isCurrentCombatSession() then HookState.PlayerMouse = mouse end
    end)
    if not isCurrentCombatSession() then return end

    -- 1. ReplicatedStorage.Mouse metatable hook (__index + __newindex virtualized so tools can't bypass via raw write)
    HookState.RSMouseHooked = false
    tryInstallHook("Mouse", function()
        local rsMouseMod = ReplicatedStorage:FindFirstChild("Mouse")
        if rsMouseMod and rsMouseMod:IsA("ModuleScript") and getrawmetatable then
            local mTbl = requireForCombatSession(rsMouseMod)
            if type(mTbl) ~= "table" then return end
            local mouseState = CombatHooks.MouseTables[mTbl]
            if not mouseState then
                mouseState = { Native = {}, Has = {}, Hooked = false }
                CombatHooks.MouseTables[mTbl] = mouseState
            end
            RSMouseTbl = mTbl
            NativeRSMouse = mouseState.Native
            NativeRSMouseHas = mouseState.Has
            HookState.RSMouseTable = mTbl
            HookState.NativeRSMouse = NativeRSMouse
            HookState.NativeRSMouseHas = NativeRSMouseHas
            local mt = getrawmetatable(mTbl)
            if mouseState.Hooked then
                HookState.RSMouseHooked = true
                clearRSMouseRawKeys()
                return
            end
            if mt and type(mt.__index) == "function" then
                if setreadonly then setreadonly(mt, false) end
                local origIdx = mt.__index
                local origNewIdx = mt.__newindex

                mt.__newindex = wrapC(function(self, key, val)
                    if key == "Hit" or key == "Target" or key == "Origin" or key == "UnitRay" then
                        local nat = mouseState.Native
                        local natHas = mouseState.Has
                        if nat and natHas then
                            nat[key] = val
                            natHas[key] = true
                        end
                        return
                    end
                    if type(origNewIdx) == "function" then
                        return origNewIdx(self, key, val)
                    end
                    rawset(self, key, val)
                end)

                mt.__index = wrapC(function(self, key)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(false, true) then
                        local aimFn = HookState.AimPosFn
                        local aimPos = (aimFn and aimFn(true)) or HookState.PredPos
                        if key == "Hit" then
                            local cfFn = HookState.HitCFrameFn
                            local cf = cfFn and cfFn()
                            if cf then return cf end
                        elseif key == "Target" and HookState.TargetPart and HookState.ToolKind == "Gun" then
                            return HookState.TargetPart
                        elseif key == "Origin" and aimPos then
                            return CFrame.lookAt(HookState.ShotOrigin, aimPos)
                        elseif key == "UnitRay" and aimPos then
                            return Ray.new(HookState.ShotOrigin, (aimPos - HookState.ShotOrigin).Unit)
                        end
                    end
                    if key == "Hit" or key == "Target" or key == "Origin" or key == "UnitRay" then
                        local nat = mouseState.Native
                        local natHas = mouseState.Has
                        if nat and natHas and natHas[key] then
                            return nat[key]
                        end
                    end
                    return origIdx(self, key)
                end)
                mouseState.Hooked = true
                HookState.RSMouseHooked = true
                clearRSMouseRawKeys()
            end
        end
    end)

    -- 2. MovesetUtil.Aim.fromMouse hook (reload-safe; calls ctx:aim when ctx.mouse is nil)
    tryInstallHook("Moveset", function()
        local mu = ReplicatedStorage:FindFirstChild("MovesetUtil")
        local aimMod = mu and mu:FindFirstChild("Aim")
        if aimMod and aimMod:IsA("ModuleScript") and hookfunction then
            local aimTbl = requireForCombatSession(aimMod)
            if type(aimTbl) == "table" and type(aimTbl.fromMouse) == "function" then
                local origFromMouse
                origFromMouse = installFunctionHook(aimTbl.fromMouse, wrapC(function(ctx)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(false, true) and HookState.PredPos then
                        local fmFn = HookState.FromMouseFn
                        if fmFn then
                            return fmFn(ctx)
                        end
                        return HookState.PredPos
                    end
                    return origFromMouse(ctx)
                end))
            end
        end
    end)

    -- 3. Util.GetMousePoint & CombatUtil.GetTargetPosition hooks (dynamically pick HitscanPos vs PredPos)
    tryInstallHook("Position", function()
        local util = ReplicatedStorage:FindFirstChild("Util")
        local gmpHookedFn: any = nil
        local gmp = util and util:FindFirstChild("GetMousePoint")
        if gmp and gmp:IsA("ModuleScript") and hookfunction then
            local gmpFn = requireForCombatSession(gmp)
            if type(gmpFn) == "function" then
                gmpHookedFn = gmpFn
                local origGmp
                origGmp = installFunctionHook(gmpFn, wrapC(function(...)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(true, true) then
                        local aimFn = HookState.AimPosFn
                        local pos = (aimFn and aimFn(true)) or HookState.PredPos
                        if pos then return pos end
                    end
                    return origGmp(...)
                end))
            end
        end
        if util and util:IsA("ModuleScript") and hookfunction then
            local okU, uTbl = pcall(requireForCombatSession, util)
            if okU and type(uTbl) == "table" and type(uTbl.GetMousePoint) == "function" and not rawequal(uTbl.GetMousePoint, gmpHookedFn) then
                local origUGmp
                origUGmp = installFunctionHook(uTbl.GetMousePoint, wrapC(function(...)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(true, true) then
                        local aimFn = HookState.AimPosFn
                        local pos = (aimFn and aimFn(true)) or HookState.PredPos
                        if pos then return pos end
                    end
                    return origUGmp(...)
                end))
            end
        end
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local cuMod = mods and mods:FindFirstChild("CombatUtil")
        if cuMod and cuMod:IsA("ModuleScript") and hookfunction then
            local cu = requireForCombatSession(cuMod)
            if type(cu) == "table" and type(cu.GetTargetPosition) == "function" then
                local origGTP
                origGTP = installFunctionHook(cu.GetTargetPosition, wrapC(function(...)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(true, true) then
                        local aimFn = HookState.AimPosFn
                        local pos = (aimFn and aimFn(true)) or HookState.PredPos
                        if pos then return pos end
                    end
                    return origGTP(...)
                end))
            end
            -- Zero-spread hook on CombatUtil.CreateShootAngles so multi-pellet/spread guns shoot laser-straight
            if type(cu) == "table" and type(cu.CreateShootAngles) == "function" then
                local origCSA
                origCSA = installFunctionHook(cu.CreateShootAngles, wrapC(function(selfOrSpec: any, maybeSpec: any, ...)
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(true, true) then
                        local spec = (type(maybeSpec) == "table") and maybeSpec or (type(selfOrSpec) == "table" and selfOrSpec or nil)
                        if spec and spec.BulletSpreadDegree ~= nil then
                            spec.NoSpread = true
                        end
                    end
                    return origCSA(selfOrSpec, maybeSpec, ...)
                end))
            end
        end
        -- Suppress Blox Fruits' built-in 40px PC AimAssist so it never overrides our 3D predicted point or snaps to NPCs
        local ctrls = ReplicatedStorage:FindFirstChild("Controllers")
        local ccMod = ctrls and ctrls:FindFirstChild("CombatController")
        local aaMod = ccMod and ccMod:FindFirstChild("AimAssist")
        if aaMod and aaMod:IsA("ModuleScript") and hookfunction then
            local okAA, aaTbl = pcall(requireForCombatSession, aaMod)
            if okAA and type(aaTbl) == "table" and type(aaTbl.getTargetInfo) == "function" then
                local origGTI
                origGTI = installFunctionHook(aaTbl.getTargetInfo, wrapC(function(...)
                    local readyFn = HookState.ReadyFn
                    if readyFn and (readyFn(true, true) or readyFn(false, true)) then
                        return nil
                    end
                    return origGTI(...)
                end))
            end
        end
    end)

    -- 4. game __index hook (reload-safe dynamic dispatch; only when newcclosure exists)
    tryInstallHook("Mouse index", function()
        if hookmetamethod and checkcaller and hasNewC then
            local origGameIndex
            origGameIndex = installMetamethodHook("__index", newcclosure(function(self, key)
                if not checkcaller() and HookState.PlayerMouse and typeof(self) == "Instance" and rawequal(self, HookState.PlayerMouse) then
                    local readyFn = HookState.ReadyFn
                    if readyFn and readyFn(false, true) then
                        local aimFn = HookState.AimPosFn
                        local aimPos = (aimFn and aimFn(true)) or HookState.PredPos
                        if key == "Hit" then
                            local cfFn = HookState.HitCFrameFn
                            local cf = cfFn and cfFn()
                            if cf then return cf end
                        elseif key == "Target" and HookState.TargetPart and HookState.ToolKind == "Gun" then
                            return HookState.TargetPart
                        elseif key == "Origin" and aimPos then
                            return CFrame.lookAt(HookState.ShotOrigin, aimPos)
                        elseif key == "UnitRay" and aimPos then
                            return Ray.new(HookState.ShotOrigin, (aimPos - HookState.ShotOrigin).Unit)
                        end
                    end
                end
                return origGameIndex(self, key)
            end))
        end
    end)

    -- 5. game __namecall hook (ZERO OP_NAMECALL inside hook; never touches CommE/CommF_ Haki/Ken/Buso/Soru/Dodge)
    tryInstallHook("Remote", function()
        if hookmetamethod and checkcaller and getnamecallmethod and hasNewC then
            local setNcm = (type(setnamecallmethod) == "function") and setnamecallmethod or nil
            local getCs = (type(getcallingscript) == "function") and getcallingscript or nil
            local origNamecall
            origNamecall = installMetamethodHook("__namecall", newcclosure(function(self, ...)
                if not checkcaller() and typeof(self) == "Instance" and HookState.Active and HookState.PredPos and HookState.HasCombatTool == true and HookState.AllowMouseOverride == true then
                    local method = getnamecallmethod()
                    if method == "FireServer" or method == "InvokeServer" then
                        local rName = self.Name
                        if rName ~= "CommE" and rName ~= "CommF_" then
                            local allowFn = HookState.RemoteAllowFn
                            local allowed = false
                            if allowFn then
                                allowed = allowFn(rName)
                            else
                                allowed = (
                                    rName == "RE/ShootGunEvent"
                                    or rName == "RemoteFunctionShoot"
                                    or rName == "ShootFunction"
                                    or rName == "RemoteEvent"
                                    or rName == "LeftClickRemote"
                                    or rName == "RemoteFunction"
                                )
                            end
                            if allowed then
                                local args = table.pack(...)
                                local redir = HookState.RedirectFn or redirectRemoteArgs
                                local okRedir, changed = pcall(redir, self, method, args, args.n)
                                if setNcm then setNcm(method) end
                                if okRedir and changed then
                                    return origNamecall(self, table.unpack(args, 1, args.n))
                                end
                            end
                        end
                    elseif method == "ViewportPointToRay" or method == "ScreenPointToRay" then
                        if os.clock() <= (HookState.GunRayWindowUntil or 0) then
                            local isGun = (HookState.ToolKind == "Gun")
                            local readyFn = HookState.ReadyFn
                            if readyFn and readyFn(isGun, true) then
                                local curCam = Workspace.CurrentCamera
                                if curCam and rawequal(self, curCam) then
                                    local cs = getCs and getCs() or nil
                                    local csName = cs and cs.Name or ""
                                    if (isGun or csName == "CombatController")
                                        and csName ~= "WrapMouse"
                                        and csName ~= "WrapMouse2"
                                        and csName ~= "Mouse"
                                    then
                                        local aimFn = HookState.AimPosFn
                                        local targetPos = (aimFn and aimFn(true)) or HookState.PredPos
                                        if targetPos then
                                            if setNcm then setNcm(method) end
                                            local origRay = origNamecall(self, ...)
                                            if typeof(origRay) == "Ray" then
                                                local d = targetPos - origRay.Origin
                                                if d.Magnitude > 0.01 then
                                                    return Ray.new(origRay.Origin, d.Unit)
                                                end
                                            end
                                            return origRay
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
                return origNamecall(self, ...)
            end))
        end
    end)
    if isCurrentCombatSession() and CombatHooks.Core.__index and CombatHooks.Core.__namecall then
        Env.__BFSilentCoreHookVer = 9
        Env.__BFSilentHooksInstalled = true
    end
end
local hooksRefreshing = false
local nextHookRefresh = 0
local function refreshCombatHooks(now: number)
    if hooksRefreshing or now < nextHookRefresh or not Session.IsAlive() then return end
    nextHookRefresh = now + 2
    hooksRefreshing = true
    task.spawn(function()
        if Session.IsAlive() and HookState.RunToken == MyRunToken then
            local ok, err = pcall(installCombatHooks)
            if isCurrentCombatSession() then
                CombatHooks.Errors.Refresh = if ok then nil else tostring(err)
            end
        end
        hooksRefreshing = false
    end)
end
refreshCombatHooks(os.clock())

-- ============================================================================
-- 5. PLAYER ESP (LAZY DRAWING POOL + STREAMING SAFE)
-- ============================================================================
local HasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local DrawingOpaqueIsZero = false
if HasDrawing then
    pcall(function()
        local probe = Drawing.new("Line")
        if probe then
            DrawingOpaqueIsZero = (probe.Transparency < 0.5)
            probe:Remove()
        end
    end)
end

local function drawTrans(op: number): number
    local c = math.clamp(op, 0, 1)
    if DrawingOpaqueIsZero then
        return 1 - c
    end
    return c
end

local function newDraw(kind: string, props: { [string]: any }): any
    if not HasDrawing then return nil end
    local ok, obj = pcall(Drawing.new, kind)
    if not ok or not obj then return nil end
    for k, v in pairs(props) do
        pcall(function() obj[k] = v end)
    end
    return obj
end

local OUTLINE_DARK = Color3.fromRGB(6, 8, 12)
local BONE_PAIRS = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local function computeHealthColor(ratio: number): Color3
    local r = math.clamp(ratio, 0, 1)
    if r >= 0.5 then
        return Color3.fromRGB(math.floor(250 - (r - 0.5) * 2 * 216 + 0.5), math.floor(204 - (r - 0.5) * 2 * 7 + 0.5), math.floor(21 + (r - 0.5) * 2 * 73 + 0.5))
    end
    return Color3.fromRGB(math.floor(239 + (r * 2) * 11 + 0.5), math.floor(68 + (r * 2) * 136 + 0.5), math.floor(68 - (r * 2) * 47 + 0.5))
end

local function createLinePool(n: number, thick: number, col: Color3?, trans: number, z: number): { any }
    local pool = {}
    for i = 1, n do
        pool[i] = newDraw("Line", {
            Thickness = thick,
            Color = col or Color3.new(1, 1, 1),
            Transparency = trans,
            ZIndex = z,
            Visible = false,
        })
    end
    return pool
end

type EspEntry = {
    Player: Player,
    Draw: { [string]: any }?,
    Highlight: Highlight?,
}

local StickyTargetPlayer: Player? = nil
local ActiveLockPlayer: Player? = nil
local FocusedPlayer: Player? = nil

local PlayerEsp: { [Player]: EspEntry } = {}

local function createEspDrawings(): { [string]: any }
    return {
        _Cleared = true,
        BoxFill = newDraw("Square", { Thickness = 1, Filled = true, Transparency = drawTrans(0.08), ZIndex = 1, Visible = false }),
        BoxOutline = newDraw("Square", { Thickness = 2.0, Filled = false, Color = OUTLINE_DARK, Transparency = drawTrans(0.65), ZIndex = 2, Visible = false }),
        CornerOutlines = createLinePool(8, 2.0, OUTLINE_DARK, drawTrans(0.65), 2),
        Box = newDraw("Square", { Thickness = 1.0, Filled = false, Transparency = drawTrans(0.98), ZIndex = 3, Visible = false }),
        Corners = createLinePool(8, 1.0, nil, drawTrans(0.98), 3),
        HpBg = newDraw("Square", { Thickness = 1, Filled = true, Color = OUTLINE_DARK, Transparency = drawTrans(0.75), ZIndex = 2, Visible = false }),
        HpFill = newDraw("Square", { Thickness = 1, Filled = true, Transparency = drawTrans(1.0), ZIndex = 3, Visible = false }),
        Tracer = newDraw("Line", { Thickness = 1.0, Transparency = drawTrans(0.65), ZIndex = 1, Visible = false }),
        Name = newDraw("Text", { Center = true, Outline = true, Size = 13, Font = 2, Transparency = drawTrans(1.0), ZIndex = 5, Visible = false }),
        Bottom1 = newDraw("Text", { Center = true, Outline = true, Size = 12, Font = 2, Transparency = drawTrans(1.0), ZIndex = 5, Visible = false }),
        Bottom2 = newDraw("Text", { Center = true, Outline = true, Size = 11, Font = 2, Transparency = drawTrans(1.0), ZIndex = 5, Visible = false }),
        Bottom3 = newDraw("Text", { Center = true, Outline = true, Size = 11, Font = 2, Transparency = drawTrans(1.0), ZIndex = 5, Visible = false }),
        ArrowOutline = newDraw("Triangle", { Filled = true, Color = OUTLINE_DARK, Transparency = drawTrans(0.75), ZIndex = 2, Visible = false }),
        Arrow = newDraw("Triangle", { Filled = true, Transparency = drawTrans(1.0), ZIndex = 3, Visible = false }),
    }
end

local function hideEspDrawings(d: { [string]: any }?, hl: Highlight?, keepArrow: boolean?)
    if not d then
        if hl and not keepArrow then hl.Enabled = false end
        return
    end
    if not keepArrow and d._Cleared then
        if hl then hl.Enabled = false end
        return
    end
    for k, v in pairs(d) do
        if k == "_Cleared" then continue end
        if keepArrow and (k == "Arrow" or k == "ArrowOutline") then continue end
        if k == "Corners" or k == "CornerOutlines" or k == "Bones" or k == "BoneOutlines" then
            for _, ln in ipairs(v) do if ln then ln.Visible = false end end
        elseif type(v) ~= "boolean" and v then
            v.Visible = false
        end
    end
    if not keepArrow then
        d._Cleared = true
        if hl then hl.Enabled = false end
    end
end

local function destroyEspEntry(entry: EspEntry)
    local d = entry.Draw
    if d then
        d._Cleared = false
        hideEspDrawings(d, entry.Highlight, false)
        for k, v in pairs(d) do
            if k == "Corners" or k == "CornerOutlines" or k == "Bones" or k == "BoneOutlines" then
                for _, ln in ipairs(v) do if ln then pcall(function() ln:Remove() end) end end
            elseif k ~= "_Cleared" and type(v) ~= "boolean" and v then
                pcall(function() v:Remove() end)
            end
        end
        entry.Draw = nil
    end
    if entry.Highlight then
        pcall(function() entry.Highlight:Destroy() end)
        entry.Highlight = nil
    end
end

local function ensurePlayerEsp(plr: Player): EspEntry
    local e = PlayerEsp[plr]
    if not e then
        e = { Player = plr, Draw = nil, Highlight = nil }
        PlayerEsp[plr] = e
    end
    return e
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then ensurePlayerEsp(p) end
end
Session.Bind(Players.PlayerAdded, function(p: Player)
    if p ~= LocalPlayer then ensurePlayerEsp(p) end
end)
Session.Bind(Players.PlayerRemoving, function(p: Player)
    MotionCache[p] = nil
    if StickyTargetPlayer == p then StickyTargetPlayer = nil end
    if ActiveLockPlayer == p then ActiveLockPlayer = nil end
    if FocusedPlayer == p then FocusedPlayer = nil end
    local e = PlayerEsp[p]
    if e then
        destroyEspEntry(e)
        PlayerEsp[p] = nil
    end
end)

local function updateCornerBox(d: { [string]: any }, boxMode: string, x: number, y: number, w: number, h: number, col: Color3)
    d._Cleared = false
    local px, py = math.floor(x + 0.5), math.floor(y + 0.5)
    local pw, ph = math.max(math.floor(w + 0.5), 6), math.max(math.floor(h + 0.5), 6)
    if boxMode == "2D" then
        if d.BoxFill then
            d.BoxFill.Size = Vector2.new(math.max(pw - 2, 1), math.max(ph - 2, 1))
            d.BoxFill.Position = Vector2.new(px + 1, py + 1)
            d.BoxFill.Color = col
            d.BoxFill.Visible = pw > 4 and ph > 4
        end
        if d.BoxOutline then
            d.BoxOutline.Size = Vector2.new(pw, ph)
            d.BoxOutline.Position = Vector2.new(px, py)
            d.BoxOutline.Visible = true
        end
        if d.Box then
            d.Box.Size = Vector2.new(pw, ph)
            d.Box.Position = Vector2.new(px, py)
            d.Box.Color = col
            d.Box.Visible = true
        end
        for i = 1, 8 do
            if d.CornerOutlines and d.CornerOutlines[i] then d.CornerOutlines[i].Visible = false end
            if d.Corners and d.Corners[i] then d.Corners[i].Visible = false end
        end
    elseif boxMode == "Corner" then
        if d.BoxFill then
            d.BoxFill.Size = Vector2.new(math.max(pw - 2, 1), math.max(ph - 2, 1))
            d.BoxFill.Position = Vector2.new(px + 1, py + 1)
            d.BoxFill.Color = col
            d.BoxFill.Visible = pw > 4 and ph > 4
        end
        if d.BoxOutline then d.BoxOutline.Visible = false end
        if d.Box then d.Box.Visible = false end
        if d.Corners then
            local R, B = px + pw, py + ph
            local lx = math.clamp(math.floor(pw * 0.24 + 0.5), 4, 18)
            local ly = math.clamp(math.floor(ph * 0.19 + 0.5), 4, 22)
            local fg = {
                { Vector2.new(px - 0.5, py), Vector2.new(px + lx, py) },
                { Vector2.new(px, py - 0.5), Vector2.new(px, py + ly) },
                { Vector2.new(R + 0.5, py), Vector2.new(R - lx, py) },
                { Vector2.new(R, py - 0.5), Vector2.new(R, py + ly) },
                { Vector2.new(px - 0.5, B), Vector2.new(px + lx, B) },
                { Vector2.new(px, B + 0.5), Vector2.new(px, B - ly) },
                { Vector2.new(R + 0.5, B), Vector2.new(R - lx, B) },
                { Vector2.new(R, B + 0.5), Vector2.new(R, B - ly) },
            }
            local bg = {
                { Vector2.new(px - 1, py), Vector2.new(px + lx + 1, py) },
                { Vector2.new(px, py - 1), Vector2.new(px, py + ly + 1) },
                { Vector2.new(R + 1, py), Vector2.new(R - lx - 1, py) },
                { Vector2.new(R, py - 1), Vector2.new(R, py + ly + 1) },
                { Vector2.new(px - 1, B), Vector2.new(px + lx + 1, B) },
                { Vector2.new(px, B + 1), Vector2.new(px, B - ly - 1) },
                { Vector2.new(R + 1, B), Vector2.new(R - lx - 1, B) },
                { Vector2.new(R, B + 1), Vector2.new(R, B - ly - 1) },
            }
            for i = 1, 8 do
                local out = d.CornerOutlines and d.CornerOutlines[i]
                if out then out.From = bg[i][1]; out.To = bg[i][2]; out.Visible = true end
                local ln = d.Corners[i]
                if ln then ln.From = fg[i][1]; ln.To = fg[i][2]; ln.Color = col; ln.Visible = true end
            end
        end
    else
        if d.BoxFill then d.BoxFill.Visible = false end
        if d.BoxOutline then d.BoxOutline.Visible = false end
        if d.Box then d.Box.Visible = false end
        for i = 1, 8 do
            if d.CornerOutlines and d.CornerOutlines[i] then d.CornerOutlines[i].Visible = false end
            if d.Corners and d.Corners[i] then d.Corners[i].Visible = false end
        end
    end
end

local function computeBoxScreen(model: Model, root: BasePart, cam: Camera, vp: Vector2): (boolean, number, number, number, number)
    local rootZ = -cam.CFrame:PointToObjectSpace(root.Position).Z
    if rootZ <= 0.35 then
        return false, 0, 0, 0, 0
    end
    local head = model:FindFirstChild("Head") :: BasePart?
    local topA = (head and head:IsA("BasePart") and head.Position or root.Position) + Vector3.new(0, 0.72, 0)
    local botA = root.Position - Vector3.new(0, 2.85, 0)
    local t2d = cam:WorldToViewportPoint(topA)
    local b2d = cam:WorldToViewportPoint(botA)
    local r2d = cam:WorldToViewportPoint(root.Position)
    if r2d.Z <= 0.35 then
        return false, 0, 0, 0, 0
    end
    local rawH = (t2d.Z > 0.35 and b2d.Z > 0.35) and math.abs(b2d.Y - t2d.Y) or 0
    if rawH < 4 then
        local focal = (vp.Y * 0.5) / math.max(math.tan(math.rad(cam.FieldOfView * 0.5)), 0.1)
        rawH = (5.6 / math.max(rootZ, 0.8)) * focal
    end
    local boxH = math.clamp(rawH, 10, vp.Y * 0.90)
    local boxW = math.clamp(boxH * 0.58, 8, vp.X * 0.55)
    local cx = (t2d.Z > 0.8 and b2d.Z > 0.8) and ((t2d.X + b2d.X) * 0.5) or r2d.X
    local topY = (t2d.Z > 0.8) and t2d.Y or (r2d.Y - boxH * 0.48)
    local bx = math.floor(cx - boxW * 0.5 + 0.5)
    local by = math.floor(topY + 0.5)
    local bw = math.floor(boxW + 0.5)
    local bh = math.floor(boxH + 0.5)
    if (bx + bw < -48) or (bx > vp.X + 48) or (by + bh < -48) or (by > vp.Y + 48) then
        return false, 0, 0, 0, 0
    end
    return true, bx, by, bw, bh
end

local R6_BONE_PAIRS = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
}

local function updateSkeleton(d: { [string]: any }, model: Model, cam: Camera, vp: Vector2, col: Color3, on: boolean)
    if on then
        if not d.Bones then
            d.BoneOutlines = createLinePool(#BONE_PAIRS, 2.8, OUTLINE_DARK, drawTrans(0.7), 3)
            d.Bones = createLinePool(#BONE_PAIRS, 1.6, nil, drawTrans(1.0), 4)
        end
        d._Cleared = false
        local pairsList = model:FindFirstChild("UpperTorso") and BONE_PAIRS or R6_BONE_PAIRS
        local maxSeg = math.max(vp.X, vp.Y) * 0.9
        for i = 1, #BONE_PAIRS do
            local pair = pairsList[i]
            local ln = d.Bones[i]
            local out = d.BoneOutlines and d.BoneOutlines[i]
            local p1 = pair and model:FindFirstChild(pair[1]) or nil
            local p2 = pair and model:FindFirstChild(pair[2]) or nil
            if ln and p1 and p1:IsA("BasePart") and p2 and p2:IsA("BasePart") then
                local v1, ok1 = cam:WorldToViewportPoint(p1.Position)
                local v2, ok2 = cam:WorldToViewportPoint(p2.Position)
                if v1.Z > 0.35 and v2.Z > 0.35 and (ok1 or ok2) then
                    local f, t = Vector2.new(v1.X, v1.Y), Vector2.new(v2.X, v2.Y)
                    if (f - t).Magnitude <= maxSeg then
                        if out then out.From = f; out.To = t; out.Visible = true end
                        ln.From = f; ln.To = t; ln.Color = col; ln.Visible = true
                        continue
                    end
                end
            end
            if out then out.Visible = false end
            if ln then ln.Visible = false end
        end
    elseif d.Bones or d.BoneOutlines then
        for i = 1, #BONE_PAIRS do
            if d.BoneOutlines and d.BoneOutlines[i] then d.BoneOutlines[i].Visible = false end
            if d.Bones and d.Bones[i] then d.Bones[i].Visible = false end
        end
    end
end

-- HUD Drawings (FOV + Lead Line + Predicted 3D Dot)
local FOVOutline = newDraw("Circle", { Thickness = 2.8, NumSides = 72, Filled = false, Color = OUTLINE_DARK, Transparency = drawTrans(0.5), ZIndex = 8, Visible = false })
local FOVCircle = newDraw("Circle", { Thickness = 1.6, NumSides = 72, Filled = false, Color = Color3.fromRGB(56, 189, 248), Transparency = drawTrans(0.92), ZIndex = 9, Visible = false })
local LeadLine = newDraw("Line", { Thickness = 1.4, Color = Color3.fromRGB(250, 204, 21), Transparency = drawTrans(0.85), ZIndex = 9, Visible = false })
local LeadDotOut = newDraw("Circle", { Filled = true, Radius = 5.0, NumSides = 16, Color = OUTLINE_DARK, Transparency = drawTrans(0.85), ZIndex = 9, Visible = false })
local LeadDot = newDraw("Circle", { Filled = true, Radius = 3.2, NumSides = 16, Color = Color3.fromRGB(250, 204, 21), Transparency = drawTrans(1.0), ZIndex = 10, Visible = false })

-- ============================================================================
-- 6. TARGETING ENGINE & RUNTIME LOOP
-- ============================================================================
local function getAimOrigin2D(): Vector2
    local mouseLoc = UserInputService:GetMouseLocation()
    if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
        local cam = Workspace.CurrentCamera
        if cam then
            return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
        end
    end
    return mouseLoc
end

local function pickAimPart(model: Model, origin2D: Vector2, cam: Camera): BasePart?
    local mode = Config.Silent.TargetPart
    if mode == "Closest Body" then
        local bestP: BasePart? = nil
        local bestD = math.huge
        for _, name in ipairs({ "UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso" }) do
            local pt = model:FindFirstChild(name)
            if pt and pt:IsA("BasePart") then
                local sp, onScr = cam:WorldToViewportPoint(pt.Position)
                if sp.Z > 0.35 then
                    local d2 = (Vector2.new(sp.X, sp.Y) - origin2D).Magnitude + (onScr and 0 or 500)
                    if d2 < bestD then
                        bestD = d2
                        bestP = pt
                    end
                end
            end
        end
        if bestP then return bestP end
    elseif mode == "RootPart" then
        local hrp = model:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp end
    else
        -- Default: always target the chest (UpperTorso R15 / Torso R6), never Head
        local chest = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
        if chest and chest:IsA("BasePart") then
            return chest
        end
    end
    return (model:FindFirstChild("UpperTorso") :: BasePart?)
        or (model:FindFirstChild("Torso") :: BasePart?)
        or (model:FindFirstChild("HumanoidRootPart") :: BasePart?)
        or model.PrimaryPart
end

local function evaluateSilentTarget(cam: Camera, origin3D: Vector3, aim2D: Vector2, now: number, onlyPlayer: Player?, fovMult: number?, ignoreFovAndOffscreen: boolean?): (Player?, Model?, BasePart?, Vector3?, number, number)
    local bestP: Player? = nil
    local bestM: Model? = nil
    local bestPart: BasePart? = nil
    local bestPred: Vector3? = nil
    local bestScore = math.huge
    local bestScreenDist = math.huge

    local maxDist = Config.Silent.MaxDistance
    local useFov = Config.Silent.UseFOV
    local fovLim = Config.Silent.FOV * (fovMult or 1)
    local prio = Config.Silent.Priority

    local list = onlyPlayer and { onlyPlayer } or Players:GetPlayers()
    for _, plr in ipairs(list) do
        if plr == LocalPlayer then continue end
        local ch = plr.Character
        local alive, hum, root = BF.IsPlayerAlive(plr, ch)
        if not alive or not ch or not hum or not root then continue end

        local sample = samplePlayerMotion(plr, ch, root, now)
        if Config.Silent.TeamCheck and BF.IsAlly(plr) then continue end
        if Config.Silent.IgnoreSafeZone and BF.IsPlayerInSafeZone(plr, ch) then continue end

        local worldDist = (root.Position - origin3D).Magnitude
        if worldDist > maxDist then continue end

        local part = pickAimPart(ch, aim2D, cam)
        if not part then continue end

        local sp, onScr = cam:WorldToViewportPoint(part.Position)
        local screenDist = (sp.Z > 0.35) and (Vector2.new(sp.X, sp.Y) - aim2D).Magnitude or math.huge
        if not ignoreFovAndOffscreen then
            if useFov then
                if sp.Z <= 0.35 or screenDist > fovLim then
                    continue
                end
            else
                local offscreenCap = onlyPlayer and 550 or 260
                if (sp.Z <= 0.35 or not onScr) and worldDist > offscreenCap then
                    continue
                end
            end
        end

        local score: number
        if prio == "Closest" then
            score = worldDist
        elseif prio == "Lowest HP" then
            score = hum.Health * 100 + worldDist * 0.05
        else
            if onScr and sp.Z > 0.35 then
                score = screenDist
            else
                score = 4000 + worldDist
            end
        end

        if score < bestScore then
            bestScore = score
            bestScreenDist = screenDist
            bestP = plr
            bestM = ch
            bestPart = part
            bestPred = BF.PredictPosition3D(plr, ch, part, origin3D, sample)
        end
    end
    return bestP, bestM, bestPart, bestPred, bestScore, bestScreenDist
end

-- Keep Tool.MousePos & Skill Auto-Face updated seamlessly
local lastFaceSnapAt = 0
local function snapCharacterToward(pos: Vector3)
    if not Config.Silent.AutoFaceCast then return end
    if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then return end
    local ch = LocalPlayer.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not root then return end
    local flat = Vector3.new(pos.X, root.Position.Y, pos.Z)
    if (flat - root.Position).Magnitude > 0.25 then
        root.CFrame = CFrame.lookAt(root.Position, flat)
    end
end

-- ============================================================================
-- 7. COMPACT OBSIDIAN TACTICAL UI (472 x 396 px)
-- ============================================================================
local THEME = {
    BgMain = Color3.fromHex("090E0D"),
    BgHeader = Color3.fromHex("090E0D"),
    BgCard = Color3.fromHex("090E0D"),
    BgControl = Color3.fromHex("14231E"),
    Border = Color3.fromHex("243833"),
    Accent = Color3.fromHex("00FFCC"),
    AccentGlow = Color3.fromHex("00FFCC"),
    TextPrimary = Color3.fromHex("F1FAF8"),
    TextMuted = Color3.fromHex("A0B6B1"),
    Success = Color3.fromRGB(52, 211, 153),
    Danger = Color3.fromRGB(239, 68, 68),
}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "OLOCombatSettings"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.AutoLocalize = false
ScreenGui.DisplayOrder = 120
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = getUiParent()
Session.Track(ScreenGui)

local function addCorner(p: GuiObject, r: number)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = p
end

local function addStroke(p: GuiObject, col: Color3, thick: number, trans: number)
    local s = Instance.new("UIStroke")
    s.Color = col
    s.Thickness = thick
    s.Transparency = trans
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = p
    return s
end

local function formatBind(b: BindValue): string
    if typeof(b) ~= "EnumItem" or b == Enum.KeyCode.Unknown then return "None" end
    if b == Enum.UserInputType.MouseButton1 then return "M1" end
    if b == Enum.UserInputType.MouseButton2 then return "M2" end
    if b == Enum.KeyCode.RightControl then return "RCtrl" end
    if b == Enum.KeyCode.RightAlt then return "RAlt" end
    return b.Name
end

local MainWin = Instance.new("Frame")
MainWin.Name = "MainWindow"
MainWin.Size = UDim2.fromOffset(472, 396)
MainWin.AnchorPoint = Vector2.new(0.5, 0.5)
MainWin.Position = UDim2.fromScale(0.5, 0.5)
MainWin.BackgroundColor3 = THEME.BgMain
MainWin.BackgroundTransparency = Config.Settings.MenuTransparency
MainWin.ClipsDescendants = true
MainWin.Parent = ScreenGui
addCorner(MainWin, 16)
addStroke(MainWin, THEME.Border, 1.1, 0.15)

-- Match OLO's palette and fit the complete settings window on smaller screens.
local MenuScale = Instance.new("UIScale")
MenuScale.Parent = MainWin
local function fitSettingsWindow()
    local viewport = ScreenGui.AbsoluteSize
    MenuScale.Scale = math.clamp(math.min((viewport.X - 24) / 472, (viewport.Y - 24) / 396), 0.1, 1.65)
end
Session.Bind(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), fitSettingsWindow)
fitSettingsWindow()

-- Header Bar (38px)
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = THEME.BgHeader
Header.BackgroundTransparency = 0.08
Header.BorderSizePixel = 0
Header.Parent = MainWin
addCorner(Header, 10)

local HeaderFix = Instance.new("Frame")
HeaderFix.Size = UDim2.new(1, 0, 0, 10)
HeaderFix.Position = UDim2.new(0, 0, 1, -10)
HeaderFix.BackgroundColor3 = THEME.BgHeader
HeaderFix.BackgroundTransparency = 0.08
HeaderFix.BorderSizePixel = 0
HeaderFix.Parent = Header

local TitleDot = Instance.new("Frame")
TitleDot.Size = UDim2.fromOffset(7, 7)
TitleDot.Position = UDim2.fromOffset(12, 16)
TitleDot.BackgroundColor3 = THEME.Accent
TitleDot.BorderSizePixel = 0
TitleDot.Parent = Header
addCorner(TitleDot, 4)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.BackgroundTransparency = 1
TitleLbl.Position = UDim2.fromOffset(25, 0)
TitleLbl.Size = UDim2.fromOffset(165, 38)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 18
TitleLbl.TextColor3 = THEME.TextPrimary
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Text = "OLO / Combat"
TitleLbl.Parent = Header

-- Tab Pill Switcher (Silent | ESP) right in header
local TabHolder = Instance.new("Frame")
TabHolder.Position = UDim2.fromOffset(186, 6)
TabHolder.Size = UDim2.fromOffset(146, 26)
TabHolder.BackgroundColor3 = THEME.BgControl
TabHolder.BorderSizePixel = 0
TabHolder.Parent = Header
addCorner(TabHolder, 6)
addStroke(TabHolder, THEME.Border, 1, 0.45)

-- Live Stats / Status Badge
local StatusLbl = Instance.new("TextLabel")
StatusLbl.BackgroundTransparency = 1
StatusLbl.Position = UDim2.new(1, -134, 0, 0)
StatusLbl.Size = UDim2.fromOffset(96, 38)
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 10
StatusLbl.TextColor3 = THEME.TextMuted
StatusLbl.TextXAlignment = Enum.TextXAlignment.Right
StatusLbl.Text = "--ms"
StatusLbl.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Position = UDim2.new(1, -30, 0, 8)
MinBtn.Size = UDim2.fromOffset(22, 22)
MinBtn.BackgroundColor3 = THEME.BgControl
MinBtn.Text = "—"
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 11
MinBtn.TextColor3 = THEME.TextMuted
MinBtn.AutoButtonColor = false
MinBtn.Parent = Header
addCorner(MinBtn, 5)

-- Smooth Dragging on Header
;(function()
    local dragging, dragStart, winStart = false, Vector2.zero, MainWin.Position
    Session.Bind(Header.InputBegan, function(inp: InputObject)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
            winStart = MainWin.Position
        end
    end)
    Session.Bind(UserInputService.InputChanged, function(inp: InputObject)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
            MainWin.Position = UDim2.new(winStart.X.Scale, winStart.X.Offset + delta.X, winStart.Y.Scale, winStart.Y.Offset + delta.Y)
        end
    end)
    Session.Bind(UserInputService.InputEnded, function(inp: InputObject)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end)()

-- Mini Target Status Strip at bottom (22px)
local FooterBar = Instance.new("Frame")
FooterBar.Position = UDim2.new(0, 0, 1, -24)
FooterBar.Size = UDim2.new(1, 0, 0, 24)
FooterBar.BackgroundColor3 = THEME.BgHeader
FooterBar.BackgroundTransparency = 0.08
FooterBar.BorderSizePixel = 0
FooterBar.Parent = MainWin

local FooterBorder = Instance.new("Frame")
FooterBorder.Size = UDim2.new(1, 0, 0, 1)
FooterBorder.BackgroundColor3 = THEME.Border
FooterBorder.BackgroundTransparency = 0.35
FooterBorder.BorderSizePixel = 0
FooterBorder.Parent = FooterBar

local TargetStatusLbl = Instance.new("TextLabel")
TargetStatusLbl.BackgroundTransparency = 1
TargetStatusLbl.Position = UDim2.fromOffset(10, 0)
TargetStatusLbl.Size = UDim2.new(1, -110, 1, 0)
TargetStatusLbl.Font = Enum.Font.GothamMedium
TargetStatusLbl.TextSize = 10
TargetStatusLbl.TextColor3 = THEME.TextMuted
TargetStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
TargetStatusLbl.Text = "Target: None  |  Standby"
TargetStatusLbl.Parent = FooterBar

local MenuKeyLbl = Instance.new("TextLabel")
MenuKeyLbl.BackgroundTransparency = 1
MenuKeyLbl.Position = UDim2.new(1, -104, 0, 0)
MenuKeyLbl.Size = UDim2.fromOffset(94, 24)
MenuKeyLbl.Font = Enum.Font.Gotham
MenuKeyLbl.TextSize = 10
MenuKeyLbl.TextColor3 = THEME.TextMuted
MenuKeyLbl.TextXAlignment = Enum.TextXAlignment.Right
MenuKeyLbl.Text = "RCtrl: Hide"
MenuKeyLbl.Parent = FooterBar

-- Pages Container
local PagesHost = Instance.new("Frame")
PagesHost.BackgroundTransparency = 1
PagesHost.Position = UDim2.fromOffset(8, 44)
PagesHost.Size = UDim2.new(1, -16, 1, -72)
PagesHost.Parent = MainWin

local RefreshCallbacks: { () -> () } = {}
local ListeningPicker: { Set: (BindValue) -> (), Refresh: () -> () }? = nil

local function makeColumnCard(parent: Instance, xScale: number, title: string): ScrollingFrame
    local card = Instance.new("Frame")
    card.Position = UDim2.new(xScale, xScale > 0 and 4 or 0, 0, 0)
    card.Size = UDim2.new(0.5, -4, 1, 0)
    card.BackgroundColor3 = THEME.BgCard
    card.BackgroundTransparency = 0.25
    card.Parent = parent
    addCorner(card, 8)
    addStroke(card, THEME.Border, 1, 0.35)

    local hdr = Instance.new("TextLabel")
    hdr.BackgroundTransparency = 1
    hdr.Position = UDim2.fromOffset(10, 6)
    hdr.Size = UDim2.new(1, -20, 0, 16)
    hdr.Font = Enum.Font.GothamBold
    hdr.TextSize = 12
    hdr.TextColor3 = THEME.TextPrimary
    hdr.TextXAlignment = Enum.TextXAlignment.Left
    hdr.Text = title
    hdr.Parent = card

    local scroll = Instance.new("ScrollingFrame")
    scroll.BackgroundTransparency = 1
    scroll.Position = UDim2.fromOffset(4, 24)
    scroll.Size = UDim2.new(1, -8, 1, -28)
    scroll.CanvasSize = UDim2.fromOffset(0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 2
    scroll.ScrollBarImageColor3 = THEME.Border
    scroll.BorderSizePixel = 0
    scroll.Parent = card

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 4)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = scroll

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 6)
    pad.Parent = scroll

    return scroll
end

local function addToggle(parent: Instance, label: string, getFn: () -> boolean, setFn: (boolean) -> ())
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 22)
    row.BackgroundTransparency = 1
    row.Text = ""
    row.AutoButtonColor = false
    row.Parent = parent

    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.fromOffset(2, 0)
    txt.Size = UDim2.new(1, -34, 1, 0)
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
    txt.TextColor3 = THEME.TextPrimary
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = label
    txt.Parent = row

    local sw = Instance.new("Frame")
    sw.Position = UDim2.new(1, -30, 0.5, -7)
    sw.Size = UDim2.fromOffset(28, 14)
    sw.BackgroundColor3 = THEME.BgControl
    sw.Parent = row
    addCorner(sw, 7)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(10, 10)
    knob.Position = UDim2.fromOffset(2, 2)
    knob.BackgroundColor3 = THEME.TextPrimary
    knob.BorderSizePixel = 0
    knob.Parent = sw
    addCorner(knob, 5)

    local function sync(anim: boolean?)
        local on = getFn()
        local col = on and THEME.Accent or THEME.BgControl
        local pos = on and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2)
        txt.TextColor3 = on and THEME.TextPrimary or THEME.TextMuted
        if anim then
            TweenService:Create(sw, TweenInfo.new(0.12), { BackgroundColor3 = col }):Play()
            TweenService:Create(knob, TweenInfo.new(0.12), { Position = pos }):Play()
        else
            sw.BackgroundColor3 = col
            knob.Position = pos
        end
    end
    sync(false)
    table.insert(RefreshCallbacks, function() sync(false) end)

    Session.Bind(row.MouseButton1Click, function()
        setFn(not getFn())
        sync(true)
    end)
end

local function addSlider(parent: Instance, label: string, minV: number, maxV: number, stepV: number, fmt: string, getFn: () -> number, setFn: (number) -> ())
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 30)
    wrap.BackgroundTransparency = 1
    wrap.Parent = parent

    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.fromOffset(2, 0)
    txt.Size = UDim2.new(1, -46, 0, 14)
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 10
    txt.TextColor3 = THEME.TextMuted
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = label
    txt.Parent = wrap

    local valLbl = Instance.new("TextLabel")
    valLbl.BackgroundTransparency = 1
    valLbl.Position = UDim2.new(1, -46, 0, 0)
    valLbl.Size = UDim2.fromOffset(44, 14)
    valLbl.Font = Enum.Font.GothamMedium
    valLbl.TextSize = 10
    valLbl.TextColor3 = THEME.Accent
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = wrap

    local hitbox = Instance.new("TextButton")
    hitbox.Position = UDim2.fromOffset(0, 13)
    hitbox.Size = UDim2.new(1, 0, 0, 16)
    hitbox.BackgroundTransparency = 1
    hitbox.Text = ""
    hitbox.AutoButtonColor = false
    hitbox.Parent = wrap

    local track = Instance.new("Frame")
    track.Position = UDim2.fromOffset(2, 18)
    track.Size = UDim2.new(1, -4, 0, 6)
    track.BackgroundColor3 = THEME.BgControl
    track.Parent = wrap
    addCorner(track, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(0, 1)
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    addCorner(fill, 3)

    local function sync()
        local v = math.clamp(getFn(), minV, maxV)
        local alpha = (v - minV) / math.max(maxV - minV, 1e-6)
        fill.Size = UDim2.fromScale(alpha, 1)
        valLbl.Text = string.format(fmt, v)
    end
    sync()
    table.insert(RefreshCallbacks, sync)

    local dragging = false
    local function applyX(px: number)
        local absX = track.AbsolutePosition.X
        local absW = math.max(track.AbsoluteSize.X, 1)
        local a = math.clamp((px - absX) / absW, 0, 1)
        local raw = minV + a * (maxV - minV)
        local snapped = math.floor(raw / stepV + 0.5) * stepV
        snapped = math.clamp(snapped, minV, maxV)
        setFn(snapped)
        sync()
    end

    Session.Bind(hitbox.InputBegan, function(inp: InputObject)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            applyX(inp.Position.X)
        end
    end)
    Session.Bind(UserInputService.InputChanged, function(inp: InputObject)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            applyX(inp.Position.X)
        end
    end)
    Session.Bind(UserInputService.InputEnded, function(inp: InputObject)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

local function addCycle(parent: Instance, label: string, options: { string }, getFn: () -> string, setFn: (string) -> ())
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 22)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.fromOffset(2, 0)
    txt.Size = UDim2.new(0.48, 0, 1, 0)
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
    txt.TextColor3 = THEME.TextMuted
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = label
    txt.Parent = row

    local btn = Instance.new("TextButton")
    btn.Position = UDim2.new(0.48, 2, 0.5, -9)
    btn.Size = UDim2.new(0.52, -4, 0, 18)
    btn.BackgroundColor3 = THEME.BgControl
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 10
    btn.TextColor3 = THEME.TextPrimary
    btn.AutoButtonColor = false
    btn.Parent = row
    addCorner(btn, 4)
    addStroke(btn, THEME.Border, 1, 0.45)

    local function sync()
        btn.Text = getFn()
    end
    sync()
    table.insert(RefreshCallbacks, sync)

    Session.Bind(btn.MouseButton1Click, function()
        local cur = getFn()
        local idx = 1
        for i, v in ipairs(options) do
            if v == cur then
                idx = (i % #options) + 1
                break
            end
        end
        setFn(options[idx])
        sync()
    end)
end

local function addKeybind(parent: Instance, label: string, getFn: () -> BindValue, setFn: (BindValue) -> ())
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 22)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.fromOffset(2, 0)
    txt.Size = UDim2.new(0.56, 0, 1, 0)
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
    txt.TextColor3 = THEME.TextMuted
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = label
    txt.Parent = row

    local btn = Instance.new("TextButton")
    btn.Position = UDim2.new(0.56, 2, 0.5, -9)
    btn.Size = UDim2.new(0.44, -4, 0, 18)
    btn.BackgroundColor3 = THEME.BgControl
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 10
    btn.TextColor3 = THEME.Accent
    btn.AutoButtonColor = false
    btn.Parent = row
    addCorner(btn, 4)
    addStroke(btn, THEME.Border, 1, 0.45)

    local function sync()
        btn.Text = formatBind(getFn())
    end
    sync()
    table.insert(RefreshCallbacks, sync)

    Session.Bind(btn.MouseButton1Click, function()
        btn.Text = "..."
        ListeningPicker = {
            Set = setFn,
            Refresh = sync,
        }
    end)
end

-- Combat settings contain Silent Aim only. Player ESP is controlled in OLO Visuals.
local SilentPage = Instance.new("Frame")
SilentPage.BackgroundTransparency = 1
SilentPage.Size = UDim2.fromScale(1, 1)
SilentPage.Visible = true
SilentPage.Parent = PagesHost
TabHolder.Visible = false

local function refreshMenuUI()
    for _, rf in ipairs(RefreshCallbacks) do
        rf()
    end
end

-- Populate Tab 1: SILENT (Core + Strong 3D X/Y/Z Prediction)
local silentLeft = makeColumnCard(SilentPage, 0, "Silent Aim Core")
addToggle(silentLeft, "Silent Aim", function() return Config.Silent.Enabled end, function(v) Config.Silent.Enabled = v end)
addCycle(silentLeft, "Mode", { "Always", "Hold", "Toggle" }, function() return Config.Silent.Mode end, function(v) Config.Silent.Mode = v end)
addKeybind(silentLeft, "Silent Key", function() return Config.Silent.Key end, function(k) Config.Silent.Key = k end)
addToggle(silentLeft, "Focus 1 Enemy", function() return Config.Silent.FocusOne end, function(v)
    Config.Silent.FocusOne = v
    if not v then
        FocusedPlayer = nil
    end
    refreshMenuUI()
end)
do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 22)
    row.BackgroundTransparency = 1
    row.Parent = silentLeft

    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.fromOffset(2, 0)
    txt.Size = UDim2.new(0.48, 0, 1, 0)
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
    txt.TextColor3 = THEME.TextMuted
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = "Focus Target"
    txt.Parent = row

    local btn = Instance.new("TextButton")
    btn.Position = UDim2.new(0.48, 2, 0.5, -9)
    btn.Size = UDim2.new(0.52, -4, 0, 18)
    btn.BackgroundColor3 = THEME.BgControl
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 10
    btn.TextColor3 = THEME.TextPrimary
    btn.TextTruncate = Enum.TextTruncate.AtEnd
    btn.AutoButtonColor = false
    btn.Parent = row
    addCorner(btn, 4)
    addStroke(btn, THEME.Border, 1, 0.45)

    local function syncFocusBtn()
        if FocusedPlayer and FocusedPlayer.Parent == Players then
            btn.Text = FocusedPlayer.DisplayName
            btn.TextColor3 = THEME.Accent
        else
            btn.Text = Config.Silent.FocusOne and "Auto (Next)" or "Auto"
            btn.TextColor3 = Config.Silent.FocusOne and THEME.AccentGlow or THEME.TextPrimary
        end
    end
    syncFocusBtn()
    table.insert(RefreshCallbacks, syncFocusBtn)

    Session.Bind(btn.MouseButton1Click, function()
        local list: { Player } = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and not (Config.Silent.TeamCheck and BF.IsAlly(plr)) then
                table.insert(list, plr)
            end
        end
        table.sort(list, function(a, b)
            return string.lower(a.DisplayName) < string.lower(b.DisplayName)
        end)

        if #list == 0 then
            FocusedPlayer = nil
            Config.Silent.FocusOne = false
        elseif not FocusedPlayer or FocusedPlayer.Parent ~= Players then
            FocusedPlayer = list[1]
            Config.Silent.FocusOne = true
            StickyTargetPlayer = FocusedPlayer
        else
            local idx: number? = nil
            for i, p in ipairs(list) do
                if p == FocusedPlayer then
                    idx = i
                    break
                end
            end
            if idx and idx < #list then
                FocusedPlayer = list[idx + 1]
                Config.Silent.FocusOne = true
                StickyTargetPlayer = FocusedPlayer
            else
                FocusedPlayer = nil
                Config.Silent.FocusOne = false
            end
        end
        refreshMenuUI()
    end)

    Session.Bind(btn.MouseButton2Click, function()
        FocusedPlayer = nil
        Config.Silent.FocusOne = false
        refreshMenuUI()
    end)

    Session.Bind(Players.PlayerRemoving, function()
        task.defer(syncFocusBtn)
    end)
end
addKeybind(silentLeft, "Focus Key", function() return Config.Silent.FocusKey end, function(k) Config.Silent.FocusKey = k end)
addToggle(silentLeft, "Safe NPC / Fruit", function() return Config.Silent.SafeInteract end, function(v) Config.Silent.SafeInteract = v end)
addToggle(silentLeft, "Auto Buso", function() return Config.Silent.AutoBuso end, function(v)
    Config.Silent.AutoBuso = v
    if v then
        HookState.ForceBusoNow = true
    end
end)
addToggle(silentLeft, "Skills (Z/X/C/V)", function() return Config.Silent.ApplySkills end, function(v) Config.Silent.ApplySkills = v end)
addToggle(silentLeft, "Guns & M1", function() return Config.Silent.ApplyGunsM1 end, function(v) Config.Silent.ApplyGunsM1 = v end)
addToggle(silentLeft, "Auto Face on Skill", function() return Config.Silent.AutoFaceCast end, function(v) Config.Silent.AutoFaceCast = v end)
addCycle(silentLeft, "HitPart", { "Chest", "RootPart", "Closest Body" }, function() return Config.Silent.TargetPart end, function(v) Config.Silent.TargetPart = v end)
addCycle(silentLeft, "Priority", { "Crosshair", "Closest", "Lowest HP" }, function() return Config.Silent.Priority end, function(v) Config.Silent.Priority = v end)
addToggle(silentLeft, "Sticky Lock", function() return Config.Silent.StickyLock end, function(v) Config.Silent.StickyLock = v end)
addToggle(silentLeft, "Team / Ally Check", function() return Config.Silent.TeamCheck end, function(v) Config.Silent.TeamCheck = v end)
addToggle(silentLeft, "Ignore SafeZone", function() return Config.Silent.IgnoreSafeZone end, function(v) Config.Silent.IgnoreSafeZone = v end)
addToggle(silentLeft, "Use FOV Circle", function() return Config.Silent.UseFOV end, function(v) Config.Silent.UseFOV = v end)
addToggle(silentLeft, "Show FOV", function() return Config.Silent.ShowFOV end, function(v) Config.Silent.ShowFOV = v end)
addToggle(silentLeft, "Show Lead Dot", function() return Config.Silent.ShowLeadLine end, function(v) Config.Silent.ShowLeadLine = v end)
addSlider(silentLeft, "FOV Radius", 30, 650, 5, "%.0f", function() return Config.Silent.FOV end, function(v) Config.Silent.FOV = v end)
addSlider(silentLeft, "Max Distance", 150, 3500, 50, "%.0fm", function() return Config.Silent.MaxDistance end, function(v) Config.Silent.MaxDistance = v end)

local silentRight = makeColumnCard(SilentPage, 0.5, "3D Prediction (X/Y/Z)")
addToggle(silentRight, "3D Prediction", function() return Config.Silent.Prediction end, function(v) Config.Silent.Prediction = v end)
addToggle(silentRight, "Auto Ping Lead", function() return Config.Silent.AutoPing end, function(v) Config.Silent.AutoPing = v end)
addToggle(silentRight, "Auto Gun Speed", function() return Config.Silent.AutoWeaponSpeed end, function(v) Config.Silent.AutoWeaponSpeed = v end)
addToggle(silentRight, "Gravity / Air Y", function() return Config.Silent.GravityCompY end, function(v) Config.Silent.GravityCompY = v end)
addToggle(silentRight, "Accel / Dash Lead", function() return Config.Silent.AccelLead end, function(v) Config.Silent.AccelLead = v end)
addSlider(silentRight, "Predict X", 0.0, 2.2, 0.01, "%.2fx", function() return Config.Silent.PredX end, function(v) Config.Silent.PredX = v end)
addSlider(silentRight, "Predict Y", 0.0, 2.2, 0.01, "%.2fx", function() return Config.Silent.PredY end, function(v) Config.Silent.PredY = v end)
addSlider(silentRight, "Predict Z", 0.0, 2.2, 0.01, "%.2fx", function() return Config.Silent.PredZ end, function(v) Config.Silent.PredZ = v end)
addSlider(silentRight, "Skill Speed", 100, 1500, 10, "%.0f", function() return Config.Silent.ProjSpeed end, function(v) Config.Silent.ProjSpeed = v end)
addSlider(silentRight, "Cast Lead (ms)", 0, 260, 1, "%.0fms", function() return Config.Silent.BaseLeadMs end, function(v) Config.Silent.BaseLeadMs = v end)
addSlider(silentRight, "Hit Chance", 10, 100, 5, "%.0f%%", function() return Config.Silent.HitChance end, function(v) Config.Silent.HitChance = v end)

-- Menu controls stay with Combat; ESP controls live exclusively in OLO Visuals.
addKeybind(silentRight, "Menu Key", function() return Config.Settings.MenuKey end, function(k) Config.Settings.MenuKey = k; MenuKeyLbl.Text = formatBind(k) .. ": Hide" end)

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.new(1, 0, 0, 22)
UnloadBtn.BackgroundColor3 = Color3.fromRGB(68, 24, 30)
UnloadBtn.Font = Enum.Font.GothamBold
UnloadBtn.TextSize = 10
UnloadBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
UnloadBtn.Text = "Unload Script"
UnloadBtn.AutoButtonColor = false
UnloadBtn.Parent = silentRight
addCorner(UnloadBtn, 5)
addStroke(UnloadBtn, Color3.fromRGB(153, 27, 27), 1, 0.2)
Session.Bind(UnloadBtn.MouseButton1Click, function() Session.Stop() end)

-- Menu Visibility Toggle
local MenuVisible = true
local function setMenuVisible(vis: boolean)
    MenuVisible = vis
    MainWin.Visible = vis
end
Session.Bind(MinBtn.MouseButton1Click, function() setMenuVisible(false) end)

-- ============================================================================
-- 8. INPUT & MAIN LOOP + POST-CAMERA ESP RENDER STEP
-- ============================================================================
local HitscanRayParams = RaycastParams.new()
HitscanRayParams.FilterType = Enum.RaycastFilterType.Exclude
HitscanRayParams.IgnoreWater = true

local HITSCAN_PEEK_OFFSETS = {
    Vector3.new(0.62, 0.15, 0),
    Vector3.new(-0.62, 0.15, 0),
    Vector3.new(0, 0.55, 0),
    Vector3.new(0, -0.45, 0),
}

local function resolveHitscanAimPos(origin: Vector3, targetModel: Model, primaryPart: BasePart): (Vector3, BasePart, boolean)
    local exclude: { Instance } = {}
    if LocalPlayer.Character then table.insert(exclude, LocalPlayer.Character) end
    local wo = Workspace:FindFirstChild("_WorldOrigin")
    if wo then table.insert(exclude, wo) end
    local boats = Workspace:FindFirstChild("Boats")
    if boats then table.insert(exclude, boats) end
    local enemies = Workspace:FindFirstChild("Enemies")
    if enemies then table.insert(exclude, enemies) end
    HitscanRayParams.FilterDescendantsInstances = exclude

    local function isClearPoint(worldPt: Vector3): boolean
        local dir = worldPt - origin
        if dir.Magnitude <= 0.1 then return true end
        local res = Workspace:Raycast(origin, dir, HitscanRayParams)
        return (res == nil) or res.Instance:IsDescendantOf(targetModel)
    end

    if isClearPoint(primaryPart.Position) then
        return primaryPart.Position, primaryPart, true
    end
    local pCf = primaryPart.CFrame
    for _, localOff in ipairs(HITSCAN_PEEK_OFFSETS) do
        local peekPt = pCf:PointToWorldSpace(localOff)
        if isClearPoint(peekPt) then
            return peekPt, primaryPart, true
        end
    end
    for _, name in ipairs({ "UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso", "RightUpperArm", "LeftUpperArm" }) do
        local alt = targetModel:FindFirstChild(name)
        if alt and alt:IsA("BasePart") and alt ~= primaryPart and isClearPoint(alt.Position) then
            return alt.Position, alt, true
        end
    end
    return primaryPart.Position, primaryPart, false
end

Session.Bind(UserInputService.InputBegan, function(inp: InputObject, gp: boolean)
    local code: BindValue = (inp.KeyCode ~= Enum.KeyCode.Unknown) and inp.KeyCode or inp.UserInputType
    if ListeningPicker then
        if inp.UserInputType == Enum.UserInputType.MouseMovement then return end
        local p = ListeningPicker
        ListeningPicker = nil
        if code == Enum.KeyCode.Escape or code == Enum.KeyCode.Backspace then
            p.Set(Enum.KeyCode.Unknown)
        else
            p.Set(code)
        end
        p.Refresh()
        return
    end
    -- Only block while typing in Chat / TextBox! Never bail on gp == true because Blox Fruits binds Soru (R), F & skills via ContextActionService (which sets gp = true!)
    if HookState.WindowFocused == false or UserInputService:GetFocusedTextBox() ~= nil then return end

    KeyHoldStates[code] = true
    if not gp then
        if code == Config.Settings.MenuKey then
            setMenuVisible(not MenuVisible)
            return
        end
        if code ~= Enum.KeyCode.Unknown and code == Config.Silent.Key then
            if Config.Silent.Enabled and Config.Silent.Mode == "Toggle" then
                ToggleStates.Silent = not (ToggleStates.Silent ~= false)
            end
        end

        if (code ~= Enum.KeyCode.Unknown and code == Config.Silent.FocusKey)
            or (inp.UserInputType ~= Enum.UserInputType.Keyboard and inp.UserInputType ~= Enum.UserInputType.MouseMovement and (Config.Silent.FocusKey :: any) == inp.UserInputType)
        then
            if Config.Silent.FocusOne then
                Config.Silent.FocusOne = false
                FocusedPlayer = nil
                StickyTargetPlayer = nil
            else
                local picked: Player? = (ActiveLockPlayer and ActiveLockPlayer.Parent == Players) and ActiveLockPlayer or nil
                if not picked then
                    local cam = Workspace.CurrentCamera
                    local ch = LocalPlayer.Character
                    local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
                    if cam and root then
                        local aim2D = getAimOrigin2D()
                        local p = evaluateSilentTarget(cam, root.Position, aim2D, os.clock(), nil, 1.5, true)
                        picked = p
                    end
                end
                FocusedPlayer = picked
                if picked then
                    StickyTargetPlayer = picked
                end
                Config.Silent.FocusOne = true
            end
            refreshMenuUI()
        end
    end

    if ABILITY_BYPASS_KEYS[inp.KeyCode] then
        local nowAb = os.clock()
        HookState.AbilityBypassUntil = nowAb + ((inp.KeyCode == Enum.KeyCode.R) and 0.42 or 0.32)
        if inp.KeyCode == Enum.KeyCode.J then
            HookState.LastManualBusoTick = nowAb
        end
        clearRSMouseRawKeys()
        local eqT = HookState.EquippedTool
        local mp = eqT and eqT:FindFirstChild("MousePos")
        if mp and mp:IsA("Vector3Value") and HookState.RawMousePos then
            mp.Value = HookState.RawMousePos
        end
        return
    end

    -- F skills (Portal F, Rumble F, flights/dashes) must NEVER have Silent Aim
    if inp.KeyCode == Enum.KeyCode.F then
        local nowF = os.clock()
        HookState.SkillFBypassUntil = nowF + 0.55
        HookState.ActiveSkillKey = "F"
        Env.__BFActiveSkillKey = nil
        HookState.LastSkillTick = 0
        HookState.LastSkillRelTick = 0
        Env.__BFLastSkillTick = 0
        Env.__BFLastSkillRelTick = 0
        HookState.GunRayWindowUntil = 0
        clearRSMouseRawKeys()
        local eqT = HookState.EquippedTool
        local mp = eqT and eqT:FindFirstChild("MousePos")
        if mp and mp:IsA("Vector3Value") and HookState.RawMousePos then
            mp.Value = HookState.RawMousePos
        end
        return
    end

    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        local nowClick = os.clock()
        -- Clicks on Blox Fruit ("clicks en fruta") must NEVER have Silent Aim
        if HookState.ToolKind == "Blox Fruit" and not isCombatSkillKeyDownFast() then
            local ak = HookState.ActiveSkillKey
            local holdingZXCV = ((ak == "Z" or ak == "X" or ak == "C" or ak == "V") and HookState.ToolHolding == true)
            if not holdingZXCV then
                HookState.FruitM1BypassUntil = nowClick + 0.38
                HookState.GunRayWindowUntil = 0
                HookState.LastSkillTick = 0
                HookState.LastSkillRelTick = 0
                Env.__BFLastSkillTick = 0
                Env.__BFLastSkillRelTick = 0
                HookState.ActiveSkillKey = nil
                Env.__BFActiveSkillKey = nil
                clearRSMouseRawKeys()
                local eqT = HookState.EquippedTool
                local mp = eqT and eqT:FindFirstChild("MousePos")
                if mp and mp:IsA("Vector3Value") and HookState.RawMousePos then
                    mp.Value = HookState.RawMousePos
                end
            end
        elseif not gp then
            HookState.GunRayWindowUntil = nowClick + 0.50
            local tPlr = HookState.TargetPlayer
            local tMdl = HookState.TargetModel
            local tPart = HookState.TargetPart
            if HookState.Active and tPlr and tMdl and tPart and tPart.Parent then
                local tRoot = tMdl:FindFirstChild("HumanoidRootPart") :: BasePart?
                local tSample = tRoot and samplePlayerMotion(tPlr, tMdl, tRoot, nowClick) or MotionCache[tPlr]
                if tSample then
                    HookState.PredPos = BF.PredictPosition3D(tPlr, tMdl, tPart, HookState.ShotOrigin, tSample)
                end
                if HookState.IsHitscanGunM1 then
                    local hp, hPart, hClear = resolveHitscanAimPos(HookState.ShotOrigin, tMdl, tPart)
                    HookState.HitscanPos = hp
                    HookState.HitscanPart = hPart
                    HookState.HitscanClear = hClear
                end
            end
        end
    end

    local skPressed = SKILL_KEYS[inp.KeyCode]
    if skPressed then
        local nowSk = os.clock()
        HookState.AbilityBypassUntil = 0
        HookState.SkillFBypassUntil = 0
        HookState.FruitM1BypassUntil = 0
        HookState.ActiveSkillKey = skPressed
        Env.__BFActiveSkillKey = skPressed
        HookState.LastSkillTick = nowSk
        Env.__BFLastSkillTick = nowSk
        HookState.GunRayWindowUntil = nowSk + 0.75
        HookState.IsHitscanGunM1 = false
        -- Event-driven ballistics refresh (safe outside metamethod hooks!)
        local tPlr = HookState.TargetPlayer
        local tMdl = HookState.TargetModel
        local tPart = HookState.TargetPart
        if HookState.Active and tPlr and tMdl and tPart and tPart.Parent then
            local tRoot = tMdl:FindFirstChild("HumanoidRootPart") :: BasePart?
            local tSample = tRoot and samplePlayerMotion(tPlr, tMdl, tRoot, nowSk) or MotionCache[tPlr]
            if tSample then
                HookState.PredPos = BF.PredictPosition3D(tPlr, tMdl, tPart, HookState.ShotOrigin, tSample)
                HookState.PredComputedSkill = skPressed
            end
        end
        local eqT = HookState.EquippedTool
        local mp = eqT and eqT:FindFirstChild("MousePos")
        if mp and mp:IsA("Vector3Value") and HookState.PredPos then
            mp.Value = HookState.PredPos
        end
        if isSilentHookReady(false, true) and HookState.PredPos then
            if nowSk - lastFaceSnapAt > 0.04 then
                lastFaceSnapAt = nowSk
                pcall(snapCharacterToward, HookState.PredPos :: Vector3)
            end
        end
    end
end)

Session.Bind(UserInputService.InputEnded, function(inp: InputObject)
    local code: BindValue = (inp.KeyCode ~= Enum.KeyCode.Unknown) and inp.KeyCode or inp.UserInputType
    local acceptedPress = KeyHoldStates[code] == true
    KeyHoldStates[code] = nil
    -- Chat/UI key releases must not invent a combat cast or extend a bypass timer.
    -- Focus resets cancel the old cast; unmatched releases only clear cached key state.
    if not acceptedPress then return end
    -- Soru (R) teleports on key RELEASE when held to preview! Keep native cursor protected across release!
    if inp.KeyCode == Enum.KeyCode.R then
        HookState.AbilityBypassUntil = os.clock() + 0.42
        clearRSMouseRawKeys()
        return
    end
    -- F moves (Portal F, Rumble F, held flights/dashes) also fire/finish on release: keep native cursor protected!
    if inp.KeyCode == Enum.KeyCode.F then
        HookState.SkillFBypassUntil = os.clock() + 0.50
        if HookState.ActiveSkillKey == "F" then
            HookState.ActiveSkillKey = nil
        end
        clearRSMouseRawKeys()
        return
    end
    if SKILL_KEYS[inp.KeyCode] then
        local nowR = os.clock()
        HookState.LastSkillRelTick = nowR
        Env.__BFLastSkillRelTick = nowR
        HookState.GunRayWindowUntil = math.max(tonumber(HookState.GunRayWindowUntil) or 0, nowR + 0.42)
        -- Recompute PredPos at exact hold-release instant so charged skills use true holdDur projectile speed
        local tPlr = HookState.TargetPlayer
        local tMdl = HookState.TargetModel
        local tPart = HookState.TargetPart
        if HookState.Active and tPlr and tMdl and tPart and tPart.Parent then
            local tRoot = tMdl:FindFirstChild("HumanoidRootPart") :: BasePart?
            local tSample = tRoot and samplePlayerMotion(tPlr, tMdl, tRoot, nowR) or MotionCache[tPlr]
            if tSample then
                HookState.PredPos = BF.PredictPosition3D(tPlr, tMdl, tPart, HookState.ShotOrigin, tSample)
            end
        end
        if isSilentHookReady(false, true) and HookState.PredPos then
            if nowR - lastFaceSnapAt > 0.03 then
                lastFaceSnapAt = nowR
                pcall(snapCharacterToward, HookState.PredPos :: Vector3)
            end
        end
    end
end)

local COMBAT_KINDS: { [string]: boolean } = {
    Melee = true,
    ["Blox Fruit"] = true,
    ["Demon Fruit"] = true,
    Sword = true,
    Gun = true,
}

local NON_COMBAT_ITEM_PATTERNS = {
    " fruit",
    "compass",
    "chalice",
    "goblet",
    "fishing rod",
    "flower",
    "present",
    "gift",
    "summon sea beast",
    "heavenly blood",
    "water body",
    "last resort",
}

local NON_COMBAT_EXACT_NAMES: { [string]: boolean } = {
    fruit = true,
    torch = true,
    cup = true,
    bait = true,
    tool = true,
    awakening = true,
    agility = true,
    instinct = true,
}

local NON_COMBAT_TOOLTIPS: { [string]: boolean } = {
    wear = true,
    jobtool = true,
    accessory = true,
}

local function classifyEquippedTool(ch: Model?): (boolean, Tool?, string)
    if not ch then
        return false, nil, ""
    end
    local tool = ch:FindFirstChildOfClass("Tool")
    if not tool then
        if ch:GetAttribute("Transformed") == true or ch:GetAttribute("BeastForm") == true then
            return true, nil, "Blox Fruit"
        end
        return false, nil, ""
    end
    -- Physical uneaten Devil Fruits, wearables, Race V3/V4 buffs & utility items must NEVER be treated as combat silent-aim weapons
    if tool:FindFirstChild("Eat") or tool:FindFirstChild("EatRemote") or tool:FindFirstChild("DropRemote") or tool:FindFirstChild("FruitModel") or tool:FindFirstChild("Store") then
        return false, tool, ""
    end
    local tipLow = tostring(tool.ToolTip or ""):lower()
    if NON_COMBAT_TOOLTIPS[tipLow] then
        return false, tool, ""
    end
    local typeVal = tool:FindFirstChild("Type")
    if typeVal and typeVal:IsA("StringValue") and typeVal.Value:lower() == "accessory" then
        return false, tool, ""
    end
    local nameLow = tool.Name:lower()
    if NON_COMBAT_EXACT_NAMES[nameLow] then
        return false, tool, ""
    end
    for _, pat in ipairs(NON_COMBAT_ITEM_PATTERNS) do
        if nameLow:find(pat, 1, true) ~= nil then
            return false, tool, ""
        end
    end

    local eqData, _, wType = BF.LookupWeaponData(tool)
    local tip = tostring(tool.ToolTip or "")
    local wdType = eqData and tostring(eqData.WeaponType or "") or ""
    if wdType == "Demon Fruit" then wdType = "Blox Fruit" end
    if wType == "Demon Fruit" then wType = "Blox Fruit" end
    local kind = COMBAT_KINDS[wdType] and wdType
        or (COMBAT_KINDS[wType] and wType
        or (COMBAT_KINDS[tip] and tip or ""))
    if kind == "" then
        if tool:FindFirstChild("RemoteFunctionShoot") ~= nil
            or tool:FindFirstChild("ShootFunction") ~= nil
            or nameLow:find("gun", 1, true)
            or nameLow:find("rifle", 1, true)
            or nameLow:find("guitar", 1, true)
            or nameLow:find("slingshot", 1, true)
            or nameLow:find("cannon", 1, true)
            or nameLow:find("bazooka", 1, true)
            or nameLow:find("kabucha", 1, true)
            or nameLow:find("bizarre", 1, true)
            or nameLow:find("flintlock", 1, true)
            or nameLow:find("musket", 1, true)
            or nameLow:find("acidum", 1, true)
            or nameLow:find("dragonstorm", 1, true)
            or nameLow:find("venom", 1, true)
            or nameLow:find("serpent", 1, true)
            or nameLow:find("bow", 1, true)
            or nameLow:find("blaster", 1, true)
            or nameLow:find("revolver", 1, true)
        then
            kind = "Gun"
        elseif tool.Name:find("-", 1, true) ~= nil then
            kind = "Blox Fruit"
        elseif tool:GetAttribute("MovesetV2") == true
            or tool:FindFirstChild("MousePos") ~= nil
            or tool:FindFirstChild("LeftClickRemote") ~= nil
            or tool:FindFirstChild("RemoteEvent") ~= nil
        then
            kind = "Melee"
        else
            -- Unidentified utility / Race / Haki / Quest item: leave 100% untouched
            return false, tool, ""
        end
    end
    return true, tool, kind
end

local InteractRayParams = RaycastParams.new()
InteractRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function detectCursorAndNpcConflict(cam: Camera, aim2D: Vector2, origin3D: Vector3, lpChar: Model?): (boolean, number, string)
    if UserInputService:GetFocusedTextBox() ~= nil then
        return true, math.huge, "Chat/Box"
    end

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        local pgMain = pg:FindFirstChild("Main")
        local dlg = pgMain and pgMain:FindFirstChild("Dialogue")
        if dlg and dlg:IsA("GuiObject") and dlg.Visible then
            return true, math.huge, "Dialogue"
        end
    end

    local isShiftLock = (UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)
    if not isShiftLock then
        local rawMouse = UserInputService:GetMouseLocation()
        -- Only yield to our own Menu while actively clicking/dragging inside it (leave open while testing!)
        if MenuVisible and MainWin.Visible and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            local mp, ms = MainWin.AbsolutePosition, MainWin.AbsoluteSize
            if rawMouse.X >= mp.X and rawMouse.X <= mp.X + ms.X and rawMouse.Y >= mp.Y and rawMouse.Y <= mp.Y + ms.Y then
                return true, math.huge, "Menu Click"
            end
        end

        if pg then
            local vpSize = cam.ViewportSize
            local inset = GuiService:GetGuiInset()
            local okG, objs = pcall(function()
                return pg:GetGuiObjectsAtPosition(rawMouse.X - inset.X, rawMouse.Y - inset.Y)
            end)
            if okG and type(objs) == "table" then
                for _, g in ipairs(objs) do
                    if not g:IsA("GuiObject") or not g.Visible then continue end
                    local sz = g.AbsoluteSize
                    if sz.X > vpSize.X * 0.55 and sz.Y > vpSize.Y * 0.55 then continue end
                    local ancVis = true
                    local cur: Instance? = g.Parent
                    while cur and cur ~= pg do
                        if cur:IsA("GuiObject") and not cur.Visible then ancVis = false; break end
                        if cur:IsA("ScreenGui") and not cur.Enabled then ancVis = false; break end
                        if cur:IsA("CanvasGroup") and cur.GroupTransparency >= 0.99 then ancVis = false; break end
                        cur = cur.Parent
                    end
                    if not ancVis then continue end
                    if (g:IsA("GuiButton") or g:IsA("TextBox")) and g.Active then
                        local hasVisual = g.BackgroundTransparency < 0.98
                            or (g:IsA("TextButton") and g.Text ~= "")
                            or (g:IsA("TextBox") and g.Text ~= "")
                            or (g:IsA("ImageButton") and g.Image ~= "")
                        if hasVisual then
                            return true, math.huge, "UI"
                        end
                    elseif g.Active and g.BackgroundTransparency < 0.95 then
                        local nm = g.Name:lower()
                        if nm:find("dialog", 1, true)
                            or nm:find("shop", 1, true)
                            or nm:find("quest", 1, true)
                            or nm:find("fruit", 1, true)
                            or nm:find("menu", 1, true)
                            or nm:find("prompt", 1, true)
                        then
                            return true, math.huge, "Dialogue/UI"
                        end
                    end
                end
            end
        end
    end

    -- Raycast directly under cursor: detect ClickDetectors, ProximityPrompts, Dropped Fruits, or NPCs
    if lpChar then
        InteractRayParams.FilterDescendantsInstances = { lpChar }
    else
        InteractRayParams.FilterDescendantsInstances = {}
    end
    local ray = cam:ViewportPointToRay(aim2D.X, aim2D.Y)
    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 240, InteractRayParams)
    if hit and hit.Instance then
        local inst = hit.Instance
        local mdl = inst:FindFirstAncestorOfClass("Model")
        if inst:FindFirstChildOfClass("ClickDetector")
            or inst:FindFirstChildOfClass("ProximityPrompt")
            or (inst.Parent and (inst.Parent:FindFirstChildOfClass("ClickDetector") or inst.Parent:FindFirstChildOfClass("ProximityPrompt")))
            or (mdl and (mdl:FindFirstChildOfClass("ClickDetector") or mdl:FindFirstChildOfClass("ProximityPrompt")))
        then
            return true, 0, "Interact"
        end
        local droppedTool = inst:FindFirstChildOfClass("Tool") or inst:FindFirstAncestorOfClass("Tool")
        if droppedTool and not Players:GetPlayerFromCharacter(droppedTool.Parent :: any) then
            return true, 0, "Fruit/Drop"
        end
        if inst.Name:lower():find("fruit", 1, true) ~= nil then
            return true, 0, "Fruit/Drop"
        end
        if mdl and Players:GetPlayerFromCharacter(mdl) == nil then
            local npcsFolder = Workspace:FindFirstChild("NPCs")
            local enemiesFolder = Workspace:FindFirstChild("Enemies")
            local focusLocked = (Config.Silent.FocusOne and FocusedPlayer ~= nil)
            if (npcsFolder and mdl:IsDescendantOf(npcsFolder))
                or (not focusLocked and enemiesFolder and mdl:IsDescendantOf(enemiesFolder))
                or (not focusLocked and mdl:FindFirstChildOfClass("Humanoid") ~= nil)
                or mdl.Name:lower():find("fruit", 1, true) ~= nil
            then
                return true, 0, "NPC/Fruit"
            end
        end
    end

    -- Proximity check for friendly NPCs right beside you (safe even if NPC Humanoid parts have CanQuery = false)
    local npcsFolder = Workspace:FindFirstChild("NPCs")
    if npcsFolder then
        for _, npc in ipairs(npcsFolder:GetChildren()) do
            if npc:IsA("Model") then
                local nRoot = (npc:FindFirstChild("UpperTorso") :: BasePart?) or (npc:FindFirstChild("HumanoidRootPart") :: BasePart?) or npc.PrimaryPart
                if nRoot and (nRoot.Position - origin3D).Magnitude <= 40 then
                    local sp, onScr = cam:WorldToViewportPoint(nRoot.Position)
                    if onScr and sp.Z > 0.35 and (Vector2.new(sp.X, sp.Y) - aim2D).Magnitude <= 70 then
                        return true, 0, "NPC"
                    end
                end
            end
        end
    end

    -- Scan loaded Enemy NPCs near cursor so fighting NPCs naturally takes priority over bystanders
    local closestNpcDist = math.huge
    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, npc in ipairs(enemiesFolder:GetChildren()) do
            if npc:IsA("Model") then
                local nHum = npc:FindFirstChildOfClass("Humanoid")
                local nRoot = (npc:FindFirstChild("HumanoidRootPart") :: BasePart?) or (npc:FindFirstChild("UpperTorso") :: BasePart?) or npc.PrimaryPart
                if nHum and nHum.Health > 0 and nRoot and (nRoot.Position - origin3D).Magnitude <= 350 then
                    local sp, onScr = cam:WorldToViewportPoint(nRoot.Position)
                    if onScr and sp.Z > 0.35 then
                        local d2 = (Vector2.new(sp.X, sp.Y) - aim2D).Magnitude
                        if d2 < closestNpcDist then
                            closestNpcDist = d2
                        end
                    end
                end
            end
        end
    end

    return false, closestNpcDist, ""
end

local function getRawMouseHitPos(cam: Camera): Vector3?
    local aim2D = getAimOrigin2D()
    local ray = cam:ViewportPointToRay(aim2D.X, aim2D.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if LocalPlayer.Character then
        params.FilterDescendantsInstances = { LocalPlayer.Character }
    end
    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1200, params)
    if hit then
        return hit.Position
    end
    return ray.Origin + ray.Direction * 500
end

local function getWeaponShotOrigin(lpRoot: BasePart?, cam: Camera, eqTool: Tool?, toolKind: string): Vector3
    if toolKind == "Gun" and eqTool then
        local ptr = eqTool:FindFirstChild("LocalEquippedWeaponPointer")
        local wModel = ptr and ptr:IsA("ObjectValue") and ptr.Value or nil
        if wModel then
            local attName = tostring(wModel:GetAttribute("CurrentShootAttachment") or "ShootAttachment")
            local att = wModel:FindFirstChild(attName, true) or wModel:FindFirstChild("ShootAttachment1", true)
            if att and att:IsA("Attachment") then
                return att.WorldPosition
            end
        end
        local handle = eqTool:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            return handle.Position
        end
    end
    return lpRoot and (lpRoot.Position + Vector3.new(0, 0.85, 0)) or cam.CFrame.Position
end

local lastBusoClock = -10
local busoBusy = false
local busoAttemptsThisLife = 0

local function ensureBusoHaki(now: number, lpAlive: boolean, lpChar: Model?)
    if not Config.Silent.AutoBuso or not lpAlive or not lpChar or busoBusy then
        return
    end
    if lpChar:FindFirstChild("HasBuso") ~= nil then
        HookState.ForceBusoNow = false
        busoAttemptsThisLife = 0
        return
    end
    if not LocalPlayer.Team then
        return
    end
    -- Respect manual J key press so user can toggle Buso without AutoBuso fighting them
    if (now - (tonumber(HookState.LastManualBusoTick) or -99)) < 8.0 then
        return
    end
    if HookState.ForceBusoNow then
        HookState.ForceBusoNow = false
        lastBusoClock = -10
        busoAttemptsThisLife = 0
    end
    if busoAttemptsThisLife >= 3 or (now - lastBusoClock) < 4.5 then
        return
    end
    -- Never invoke Buso mid-skill cast or while character is Busy / Stunned
    local busyVal = lpChar:FindFirstChild("Busy")
    if busyVal and busyVal:IsA("BoolValue") and busyVal.Value == true then
        return
    end
    local stunVal = lpChar:FindFirstChild("Stun")
    if stunVal and stunVal:IsA("NumberValue") and stunVal.Value > 0 then
        return
    end
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then
        return
    end
    lastBusoClock = now
    busoAttemptsThisLife += 1
    busoBusy = true
    task.spawn(function()
        pcall(function()
            if Session.IsAlive() and Config.Silent.AutoBuso and lpChar.Parent and lpChar:FindFirstChild("HasBuso") == nil then
                commF:InvokeServer("Buso")
            end
        end)
        busoBusy = false
    end)
end

Session.Bind(LocalPlayer.CharacterAdded, function()
    busoAttemptsThisLife = 0
    -- Wait 1.8s so Blox Fruits server's native auto-Buso restore finishes first (prevents toggling it OFF!)
    task.delay(1.8, function()
        if Session.IsAlive() and Config.Silent.AutoBuso then
            local ch = LocalPlayer.Character
            if ch and ch:FindFirstChild("HasBuso") == nil then
                HookState.ForceBusoNow = true
            end
        end
    end)
end)

local lastStatsClock = 0
local fpsFrames, fpsAcc = 0, 0
local standbyReason = ""

local function updateCombatFrame(dt: number)
    local cam = Workspace.CurrentCamera
    if not cam then
        HookState.Active = false
        HookState.AllowMouseOverride = false
        standbyReason = "No camera"
        return
    end
    local now = os.clock()
    refreshCombatHooks(now)

    -- Reconcile PlayerEsp registry
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not PlayerEsp[p] then
            ensurePlayerEsp(p)
        end
    end

    local aim2D = getAimOrigin2D()
    local lpChar = LocalPlayer.Character
    local lpAlive, _, lpRoot = BF.IsPlayerAlive(LocalPlayer, lpChar)
    ensureBusoHaki(now, lpAlive, lpChar)

    local hasCombatTool, eqTool, toolKind = classifyEquippedTool(lpAlive and lpChar or nil)
    if eqTool ~= HookState.EquippedTool then
        resetCombatInput()
        -- Preserve a real skill currently held during a fast weapon swap.
        for key, name in pairs(SKILL_KEYS) do
            if UserInputService:IsKeyDown(key) and UserInputService:GetFocusedTextBox() == nil
                and HookState.WindowFocused ~= false then
                KeyHoldStates[key] = true
                HookState.ActiveSkillKey = name
                HookState.LastSkillTick = now
                Env.__BFActiveSkillKey = name
                Env.__BFLastSkillTick = now
                break
            end
        end
    end
    local shotOrigin = getWeaponShotOrigin(lpRoot, cam, eqTool, toolKind)

    HookState.RootPos = lpRoot and lpRoot.Position or cam.CFrame.Position
    HookState.ShotOrigin = shotOrigin
    HookState.RawMousePos = getRawMouseHitPos(cam)
    HookState.ApplySkills = Config.Silent.ApplySkills
    HookState.ApplyGuns = Config.Silent.ApplyGunsM1
    HookState.HasCombatTool = hasCombatTool
    HookState.EquippedTool = eqTool
    HookState.ToolKind = toolKind

    local eqData = (toolKind == "Gun") and BF.LookupWeaponData(eqTool) or nil
    HookState.GunRange = (eqData and tonumber(eqData.Range)) or 500
    local eqNameLow = eqTool and eqTool.Name:lower() or ""
    local isHitscanWeapon = (toolKind == "Gun")
        and ((eqData and eqData.HitType == "Hitscan")
            or (eqData == nil and not eqNameLow:find("guitar", 1, true) and not eqNameLow:find("cannon", 1, true) and not eqNameLow:find("bazooka", 1, true)))
    local hObj = eqTool and eqTool:FindFirstChild("Holding")
    HookState.ToolHolding = (hObj ~= nil and hObj:IsA("BoolValue") and hObj.Value == true)
    reconcileCombatSkillInput(now)
    local usingSkillNow, activeSkKey = isSkillInputActive(
        eqTool,
        tonumber(HookState.LastSkillTick) or 0,
        tonumber(HookState.LastSkillRelTick) or 0
    )
    HookState.PredComputedSkill = usingSkillNow and activeSkKey or nil
    HookState.IsHitscanGunM1 = (isHitscanWeapon and not usingSkillNow) == true
    local m1AllowsRayWindow = (toolKind ~= "Blox Fruit") and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    if hasCombatTool and (m1AllowsRayWindow or usingSkillNow) then
        HookState.GunRayWindowUntil = math.max(tonumber(HookState.GunRayWindowUntil) or 0, now + 0.25)
    end

    local silentOn = isSilentModeActive()
    local blockedInteract, closestNpcDist, blockReason = false, math.huge, ""
    if silentOn and Config.Silent.SafeInteract then
        blockedInteract, closestNpcDist, blockReason = detectCursorAndNpcConflict(cam, aim2D, shotOrigin, lpChar)
    end

    local targetPlr: Player? = nil
    local targetModel: Model? = nil
    local targetPart: BasePart? = nil
    local predPos: Vector3? = nil
    local targetScreenDist = math.huge

    if Config.Silent.FocusOne and FocusedPlayer and FocusedPlayer.Parent ~= Players then
        FocusedPlayer = nil
        refreshMenuUI()
    end

    local canLock = silentOn and lpAlive and hasCombatTool and not blockedInteract
        and HookState.WindowFocused ~= false and UserInputService:GetFocusedTextBox() == nil
    if canLock then
        if Config.Silent.FocusOne and FocusedPlayer then
            local p1, m1, pt1, pr1, _, sd1 = evaluateSilentTarget(cam, shotOrigin, aim2D, now, FocusedPlayer, 1.0, true)
            targetPlr, targetModel, targetPart, predPos, targetScreenDist = p1, m1, pt1, pr1, sd1
        else
            if Config.Silent.StickyLock and StickyTargetPlayer then
                local p1, m1, pt1, pr1, _, sd1 = evaluateSilentTarget(cam, shotOrigin, aim2D, now, StickyTargetPlayer, 1.35)
                targetPlr, targetModel, targetPart, predPos, targetScreenDist = p1, m1, pt1, pr1, sd1
            end
            if not targetPlr then
                local p2, m2, pt2, pr2, _, sd2 = evaluateSilentTarget(cam, shotOrigin, aim2D, now, nil, 1.0)
                targetPlr, targetModel, targetPart, predPos, targetScreenDist = p2, m2, pt2, pr2, sd2
            end
            if Config.Silent.FocusOne and not FocusedPlayer and targetPlr then
                FocusedPlayer = targetPlr
                refreshMenuUI()
            end
        end

        -- Yield to nearby NPC if player is actually aiming at that NPC rather than the enemy Player
        local npcYieldPx = (Config.Silent.FocusOne and FocusedPlayer) and 38 or 75
        if targetPlr and Config.Silent.SafeInteract and closestNpcDist <= npcYieldPx and closestNpcDist < (targetScreenDist * 0.85) then
            targetPlr, targetModel, targetPart, predPos = nil, nil, nil, nil
            blockReason = "NPC Aim"
        end
        StickyTargetPlayer = targetPlr
    else
        StickyTargetPlayer = nil
        if not silentOn then
            blockReason = Config.Silent.Enabled and "Waiting for activation key" or "Disabled"
        elseif not lpAlive then
            blockReason = "Respawning"
        elseif HookState.WindowFocused == false then
            blockReason = "Window unfocused"
        elseif UserInputService:GetFocusedTextBox() ~= nil then
            blockReason = "Typing"
        elseif not hasCombatTool then
            blockReason = "No Weapon"
        end
    end
    if canLock and not targetPlr and blockReason == "" then
        blockReason = (Config.Silent.FocusOne and FocusedPlayer) and "Focus target unavailable" or "No eligible target"
    end

    standbyReason = blockReason
    ActiveLockPlayer = targetPlr

    local chancePass = true
    if predPos and Config.Silent.HitChance < 100 then
        chancePass = math.random(1, 100) <= Config.Silent.HitChance
    end

    local gameplayInput = HookState.WindowFocused ~= false and UserInputService:GetFocusedTextBox() == nil
    if gameplayInput and UserInputService:IsKeyDown(Enum.KeyCode.R) then
        HookState.AbilityBypassUntil = math.max(tonumber(HookState.AbilityBypassUntil) or 0, now + 0.42)
    end
    if gameplayInput and UserInputService:IsKeyDown(Enum.KeyCode.F) then
        HookState.SkillFBypassUntil = math.max(tonumber(HookState.SkillFBypassUntil) or 0, now + 0.55)
    end
    local hardHoldBypass = gameplayInput and (UserInputService:IsKeyDown(Enum.KeyCode.R) or UserInputService:IsKeyDown(Enum.KeyCode.F))

    if canLock and not hardHoldBypass and predPos and targetPart and targetModel and chancePass then
        local liveHitPos = targetPart.Position
        local liveHitPart = targetPart
        local liveClear = false
        if HookState.IsHitscanGunM1 then
            liveHitPos, liveHitPart, liveClear = resolveHitscanAimPos(shotOrigin, targetModel, targetPart)
        end
        HookState.Active = true
        HookState.AllowMouseOverride = true
        HookState.TargetPlayer = targetPlr
        HookState.TargetModel = targetModel
        HookState.PredPos = predPos
        HookState.HitscanPos = liveHitPos
        HookState.HitscanPart = liveHitPart
        HookState.HitscanClear = liveClear
        HookState.TargetPart = targetPart
        HookState.TargetDist = (targetPart.Position - shotOrigin).Magnitude
        local visAim = getEffectiveAimPos(true) or predPos
        local sp = cam:WorldToViewportPoint(visAim)
        HookState.ScreenPos = Vector2.new(sp.X, sp.Y)

        -- Sync Tool.MousePos ONLY for non-bypassed combat actions (never for Blox Fruit M1 clicks, F moves, or Soru!)
        local mp = eqTool and eqTool:FindFirstChild("MousePos")
        if mp and mp:IsA("Vector3Value") then
            if (toolKind == "Blox Fruit" and not usingSkillNow) or isBypassedActionNow() then
                if HookState.RawMousePos then
                    mp.Value = HookState.RawMousePos
                end
            else
                mp.Value = visAim
            end
        end
    else
        HookState.Active = false
        HookState.AllowMouseOverride = false
        HookState.TargetPlayer = nil
        HookState.TargetModel = nil
        HookState.PredComputedSkill = nil
        HookState.PredPos = nil
        HookState.HitscanPos = nil
        HookState.HitscanPart = nil
        HookState.HitscanClear = false
        HookState.TargetPart = nil
        HookState.TargetDist = math.huge
        clearRSMouseRawKeys()
        local mp = eqTool and eqTool:FindFirstChild("MousePos")
        if mp and mp:IsA("Vector3Value") and HookState.RawMousePos then
            mp.Value = HookState.RawMousePos
        end
    end

    -- FOV Circle & Predicted Lead Visuals
    local showFov = silentOn and Config.Silent.UseFOV and Config.Silent.ShowFOV
    if FOVCircle then
        if showFov then
            if FOVOutline then
                FOVOutline.Position = aim2D
                FOVOutline.Radius = Config.Silent.FOV
                FOVOutline.Visible = true
            end
            FOVCircle.Position = aim2D
            FOVCircle.Radius = Config.Silent.FOV
            FOVCircle.Color = targetPlr and THEME.AccentGlow or THEME.Accent
            FOVCircle.Visible = true
        else
            if FOVOutline then FOVOutline.Visible = false end
            FOVCircle.Visible = false
        end
    end

    local dotAimPos = getEffectiveAimPos(true) or predPos
    if LeadDot then
        if silentOn and Config.Silent.ShowLeadLine and dotAimPos and targetPart then
            local p2d, onScr = cam:WorldToViewportPoint(dotAimPos)
            local r2d, rOn = cam:WorldToViewportPoint(targetPart.Position)
            if p2d.Z > 0.35 and onScr then
                local pt = Vector2.new(p2d.X, p2d.Y)
                if LeadDotOut then LeadDotOut.Position = pt; LeadDotOut.Visible = true end
                LeadDot.Position = pt
                LeadDot.Visible = true
                if LeadLine then
                    LeadLine.From = (rOn and r2d.Z > 0.35) and Vector2.new(r2d.X, r2d.Y) or aim2D
                    LeadLine.To = pt
                    LeadLine.Visible = true
                end
            else
                if LeadDotOut then LeadDotOut.Visible = false end
                LeadDot.Visible = false
                if LeadLine then LeadLine.Visible = false end
            end
        else
            if LeadDotOut then LeadDotOut.Visible = false end
            LeadDot.Visible = false
            if LeadLine then LeadLine.Visible = false end
        end
    end

    -- Footer Status & Stats (~4 Hz)
    fpsAcc += dt
    fpsFrames += 1
    if now - lastStatsClock >= 0.25 then
        local fps = math.floor(fpsFrames / math.max(fpsAcc, 0.001) + 0.5)
        fpsFrames, fpsAcc = 0, 0
        lastStatsClock = now
        local okP, pVal = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        StatusLbl.Text = string.format("%d FPS · %dms", fps, okP and pVal or 0)
        if targetPlr and predPos and lpRoot then
            local distM = math.floor((predPos - lpRoot.Position).Magnitude + 0.5)
            local safeTxt = (targetModel and BF.IsPlayerInSafeZone(targetPlr, targetModel)) and " [SAFE]" or ""
            if Config.Silent.FocusOne and FocusedPlayer == targetPlr then
                TargetStatusLbl.Text = string.format("FOCUS: %s (%dm)%s", targetPlr.DisplayName, distM, safeTxt)
                TargetStatusLbl.TextColor3 = THEME.AccentGlow
            else
                TargetStatusLbl.Text = string.format("Lock: %s (%dm)%s", targetPlr.DisplayName, distM, safeTxt)
                TargetStatusLbl.TextColor3 = THEME.Accent
            end
        elseif silentOn then
            if Config.Silent.FocusOne and FocusedPlayer and FocusedPlayer.Parent == Players then
                if standbyReason == "No Weapon" then
                    TargetStatusLbl.Text = string.format("FOCUS: %s (Draw Weapon)", FocusedPlayer.DisplayName)
                    TargetStatusLbl.TextColor3 = THEME.Success
                else
                    TargetStatusLbl.Text = string.format("FOCUS: %s (Wait)", FocusedPlayer.DisplayName)
                    TargetStatusLbl.TextColor3 = THEME.AccentGlow
                end
            elseif standbyReason == "No Weapon" then
                TargetStatusLbl.Text = "Silent: ACTIVE (Draw Weapon)"
                TargetStatusLbl.TextColor3 = THEME.Success
            elseif standbyReason ~= "" then
                TargetStatusLbl.Text = string.format("Silent: Safe (%s)", standbyReason)
                TargetStatusLbl.TextColor3 = THEME.AccentGlow
            else
                TargetStatusLbl.Text = "Silent: ACTIVE (No Key Needed)"
                TargetStatusLbl.TextColor3 = THEME.Success
            end
        else
            TargetStatusLbl.Text = "Silent: Standby"
            TargetStatusLbl.TextColor3 = THEME.TextMuted
        end
    end
end

-- A transient despawn/streaming failure must not leave stale aim active or hide the error.
local combatFrameError: string? = nil
local combatLastError: string? = nil
local combatErrorCount = 0
local combatLastWarn = -math.huge
Session.Bind(RunService.RenderStepped, function(dt: number)
    local ok, err = pcall(updateCombatFrame, dt)
    if ok then
        combatFrameError = nil
    else
        combatFrameError = tostring(err)
        combatLastError = combatFrameError
        combatErrorCount += 1
        HookState.Active = false
        HookState.AllowMouseOverride = false
        HookState.PredPos = nil
        HookState.HitscanPos = nil
        HookState.TargetPlayer = nil
        HookState.TargetModel = nil
        HookState.TargetPart = nil
        if os.clock() - combatLastWarn >= 5 then
            combatLastWarn = os.clock()
            warn("OLO combat update: " .. combatFrameError)
        end
    end
end)

-- Post-Camera Player ESP Loop
local function renderPlayerEsp(plr: Player, entry: EspEntry, cam: Camera, vp: Vector2, camPos: Vector3)
    local ch = plr.Character
    local alive, hum, root = BF.IsPlayerAlive(plr, ch)
    if not Config.ESP.Enabled or not alive or not ch or not hum or not root then
        hideEspDrawings(entry.Draw, entry.Highlight, false)
        return
    end

    local isAlly = BF.IsAlly(plr)
    if Config.ESP.TeamCheck and isAlly then
        hideEspDrawings(entry.Draw, entry.Highlight, false)
        return
    end
    local inSafe = BF.IsPlayerInSafeZone(plr, ch)
    if inSafe and not Config.ESP.ShowSafeZone then
        hideEspDrawings(entry.Draw, entry.Highlight, false)
        return
    end

    local dist = (root.Position - camPos).Magnitude
    if dist > Config.ESP.MaxDistance then
        hideEspDrawings(entry.Draw, entry.Highlight, false)
        return
    end

    local col = Config.ESP.EnemyColor
    if ActiveLockPlayer == plr or (Config.Silent.FocusOne and FocusedPlayer == plr) then
        col = Config.ESP.LockedColor
    elseif isAlly then
        col = Config.ESP.AllyColor
    elseif inSafe then
        col = Config.ESP.SafeColor
    end

    -- Highlight Chams
    if Config.ESP.Highlights then
        if not entry.Highlight or entry.Highlight.Parent ~= ch then
            if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
            local hl = Instance.new("Highlight")
            hl.Name = "__DeltaBFChams"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.65
            hl.OutlineTransparency = 0.05
            hl.Parent = ch
            Session.Track(hl)
            entry.Highlight = hl
        end
        entry.Highlight.FillColor = col
        entry.Highlight.OutlineColor = Color3.new(1, 1, 1)
        entry.Highlight.Enabled = true
    elseif entry.Highlight then
        entry.Highlight.Enabled = false
    end

    if not entry.Draw then
        entry.Draw = createEspDrawings()
    end
    local d = entry.Draw :: { [string]: any }

    -- Offscreen Arrow
    if Config.ESP.Arrows and d.Arrow then
        local spA, onA = cam:WorldToViewportPoint(root.Position)
        local inScreen = onA and spA.Z > 0.35 and spA.X >= 10 and spA.X <= vp.X - 10 and spA.Y >= 10 and spA.Y <= vp.Y - 10
        if inScreen then
            d.Arrow.Visible = false
            if d.ArrowOutline then d.ArrowOutline.Visible = false end
        else
            local lv = cam.CFrame:PointToObjectSpace(root.Position)
            local fl = Vector2.new(lv.X, -lv.Y)
            if fl.Magnitude < 0.001 then fl = Vector2.new(0, -1) end
            local dir = fl.Unit
            local perp = Vector2.new(-dir.Y, dir.X)
            local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
            local tip = center + dir * math.min(vp.X, vp.Y) * 0.36
            local bL = tip - dir * 13 + perp * 6.5
            local bR = tip - dir * 13 - perp * 6.5
            d._Cleared = false
            if d.ArrowOutline then
                d.ArrowOutline.PointA = tip + dir * 1.5
                d.ArrowOutline.PointB = bL - dir * 1 + perp * 1.2
                d.ArrowOutline.PointC = bR - dir * 1 - perp * 1.2
                d.ArrowOutline.Visible = true
            end
            d.Arrow.PointA = tip
            d.Arrow.PointB = bL
            d.Arrow.PointC = bR
            d.Arrow.Color = col
            d.Arrow.Visible = true
        end
    else
        if d.Arrow then d.Arrow.Visible = false end
        if d.ArrowOutline then d.ArrowOutline.Visible = false end
    end

    local okBox, bx, by, bw, bh = computeBoxScreen(ch, root, cam, vp)
    if not okBox then
        hideEspDrawings(d, entry.Highlight, true)
        return
    end

    updateCornerBox(d, Config.ESP.Box, bx, by, bw, bh, col)

    local hpRatio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
    if Config.ESP.HealthBar and d.HpBg and d.HpFill then
        local barX = bx - 5
        local fillH = math.max(math.floor(bh * hpRatio + 0.5), 1)
        d.HpBg.Position = Vector2.new(barX - 1, by - 1)
        d.HpBg.Size = Vector2.new(4, bh + 2)
        d.HpBg.Visible = true
        d.HpFill.Position = Vector2.new(barX, by + (bh - fillH))
        d.HpFill.Size = Vector2.new(2, fillH)
        d.HpFill.Color = computeHealthColor(hpRatio)
        d.HpFill.Visible = true
    else
        if d.HpBg then d.HpBg.Visible = false end
        if d.HpFill then d.HpFill.Visible = false end
    end

    local okMeta, lv, bountyStr, kenDodges, kenMax, heldName = pcall(BF.GetPlayerMeta, plr, ch)
    local cx = math.floor(bx + bw * 0.5 + 0.5)
    local fs = Config.Settings.FontSize

    if Config.ESP.NameLevel and d.Name then
        local prefix = (okMeta and lv) and string.format("[Lv.%d] ", lv) or ""
        local lockTag = ""
        if Config.Silent.FocusOne and FocusedPlayer == plr then
            lockTag = "★ [FOCUS] "
        elseif ActiveLockPlayer == plr then
            lockTag = "★ "
        end
        d.Name.Text = lockTag .. prefix .. plr.DisplayName
        d.Name.Color = col
        d.Name.Size = fs
        d.Name.Position = Vector2.new(cx, by - fs - 3)
        d.Name.Visible = true
    elseif d.Name then
        d.Name.Visible = false
    end

    local botLines: { { Text: string, Color: Color3 } } = {}
    local l1Parts: { string } = {}
    if Config.ESP.HealthText then
        table.insert(l1Parts, string.format("%.0f HP", hum.Health))
    end
    if Config.ESP.Distance then
        table.insert(l1Parts, string.format("%.0fm", dist))
    end
    if #l1Parts > 0 then
        table.insert(botLines, { Text = table.concat(l1Parts, " · "), Color = Color3.fromRGB(226, 232, 240) })
    end

    if Config.ESP.BountyStatus and okMeta then
        local stParts: { string } = {}
        if bountyStr ~= "" then table.insert(stParts, bountyStr) end
        if inSafe then table.insert(stParts, "SAFE") end
        if kenDodges ~= nil then
            table.insert(stParts, string.format("KEN %d/%d", kenDodges, kenMax or 8))
        end
        if #stParts > 0 then
            table.insert(botLines, { Text = table.concat(stParts, " · "), Color = inSafe and THEME.SafeColor or Color3.fromRGB(250, 204, 21) })
        end
    end

    if Config.ESP.WeaponFruit and okMeta and heldName then
        table.insert(botLines, { Text = heldName, Color = Color3.fromRGB(165, 180, 252) })
    end

    local bLabels = { d.Bottom1, d.Bottom2, d.Bottom3 }
    for idx, lbl in ipairs(bLabels) do
        if lbl then
            local info = botLines[idx]
            if info then
                lbl.Text = info.Text
                lbl.Color = info.Color
                lbl.Position = Vector2.new(cx, by + bh + 3 + (idx - 1) * (fs - 1))
                lbl.Visible = true
            else
                lbl.Visible = false
            end
        end
    end

    if d.Tracer then
        if Config.ESP.Tracers then
            d.Tracer.From = Vector2.new(vp.X * 0.5, vp.Y)
            d.Tracer.To = Vector2.new(cx, by + bh)
            d.Tracer.Color = col
            d.Tracer.Visible = true
        else
            d.Tracer.Visible = false
        end
    end

    updateSkeleton(d, ch, cam, vp, col, Config.ESP.Skeleton)
end

pcall(RunService.UnbindFromRenderStep, RunService, "DeltaBFSilentESP")
RunService:BindToRenderStep("DeltaBFSilentESP", Enum.RenderPriority.Last.Value, function()
    if not Session.IsAlive() then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    if vp.X <= 1 or vp.Y <= 1 then return end

    local camPos = cam.CFrame.Position
    for plr, entry in pairs(PlayerEsp) do
        local okEsp = pcall(renderPlayerEsp, plr, entry, cam, vp, camPos)
        if not okEsp then
            hideEspDrawings(entry.Draw, entry.Highlight, false)
        end
    end
end)

Session.OnStop(function()
    if HookState.RunToken == MyRunToken then
        HookState.Active = false
        HookState.AllowMouseOverride = false
        HookState.HasCombatTool = false
        HookState.EquippedTool = nil
        HookState.PredPos = nil
        HookState.TargetPart = nil
        HookState.TargetDist = math.huge
        HookState.ReadyFn = nil
        clearRSMouseRawKeys()
    end
    pcall(RunService.UnbindFromRenderStep, RunService, "DeltaBFSilentESP")
    for _, e in pairs(PlayerEsp) do
        destroyEspEntry(e)
    end
    table.clear(PlayerEsp)
    for _, obj in ipairs({ FOVOutline, FOVCircle, LeadLine, LeadDotOut, LeadDot }) do
        if obj then pcall(function() obj:Remove() end) end
    end
end)

-- Japanese presentation only. Internal enum values and targeting rules stay unchanged.
local JapaneseText = {
    ["OLO / Combat"]="OLO / 戦闘", ["Silent Aim Core"]="照準補正の基本設定",
    ["3D Prediction (X/Y/Z)"]="3D予測（X/Y/Z）", ["Silent Aim"]="照準補正",
    Mode="動作モード", ["Silent Key"]="照準補正キー", ["Focus 1 Enemy"]="対象を1人に固定",
    ["Focus Target"]="固定する対象", ["Focus Key"]="対象固定キー", ["Safe NPC / Fruit"]="NPC・果実を優先",
    ["Auto Buso"]="武装色を自動使用", ["Skills (Z/X/C/V)"]="スキル（Z/X/C/V）",
    ["Guns & M1"]="銃・通常攻撃", ["Auto Face on Skill"]="スキル時に向く", HitPart="狙う部位",
    Priority="対象の優先順位", ["Sticky Lock"]="対象を維持", ["Team / Ally Check"]="味方を除外",
    ["Ignore SafeZone"]="安全地帯を除外", ["Use FOV Circle"]="視野範囲で制限", ["Show FOV"]="視野範囲を表示",
    ["Show Lead Dot"]="予測位置を表示", ["FOV Radius"]="視野範囲の半径", ["Max Distance"]="最大距離",
    ["3D Prediction"]="3D予測", ["Auto Ping Lead"]="通信遅延を補正", ["Auto Gun Speed"]="弾速を自動取得",
    ["Gravity / Air Y"]="重力・空中を補正", ["Accel / Dash Lead"]="移動・加速を予測",
    ["Predict X"]="X方向の予測", ["Predict Y"]="Y方向の予測", ["Predict Z"]="Z方向の予測",
    ["Skill Speed"]="スキル速度", ["Cast Lead (ms)"]="発動の先読み（ms）", ["Hit Chance"]="命中率",
    ["Menu Key"]="メニューキー", ["Unload Script"]="機能を終了", None="なし", Always="常時",
    Hold="押している間", Toggle="切り替え", Chest="胸", RootPart="胴体の中心", ["Closest Body"]="最も近い部位",
    Crosshair="照準に近い順", Closest="距離が近い順", ["Lowest HP"]="体力が少ない順",
    Auto="自動", ["Auto (Next)"]="自動（次の対象）", ["Silent: Standby"]="照準補正: 待機",
    ["Target: None  |  Standby"]="対象: なし | 待機", ["Silent: ACTIVE (Draw Weapon)"]="照準補正: 武器を装備してください",
    ["Silent: ACTIVE (No Key Needed)"]="照準補正: 有効（キー操作不要）",
}
local JapaneseReasons = {
    ["No camera"]="カメラなし", ["NPC Aim"]="NPCを照準中", ["Waiting for activation key"]="操作キー待ち",
    Respawning="リスポーン中", ["Window unfocused"]="ウィンドウ非アクティブ", Typing="文字入力中",
    ["No Weapon"]="武器未装備", ["Focus target unavailable"]="固定対象を取得できません", ["No eligible target"]="対象なし",
    ["Chat/Box"]="チャット入力中", Dialogue="会話中", ["Menu Click"]="メニュー操作中", UI="画面を操作中",
    ["Dialogue/UI"]="会話・画面操作中", Interact="操作対象を優先", ["Fruit/Drop"]="果実・ドロップを優先",
    ["NPC/Fruit"]="NPC・果実を優先", NPC="NPCを優先", ["Movement/ability key"]="移動・能力キー操作中",
    ["Movement/skill release"]="移動・スキル解放直後", ["Fruit M1"]="果実の通常攻撃中",
    ["Fruit M1 release"]="果実の通常攻撃直後", ["Waiting for combat skill"]="戦闘スキル待ち",
    Disabled="無効", Ready="準備完了", Stopped="停止中", ["Update error"]="更新エラー",
    ["F skill"]="Fスキル使用中", ["F skill holding"]="Fスキル保持中", ["Excluded action"]="対象外の操作",
    ["Movement/skill bypass"]="移動・スキルによる一時停止",
}
local function japaneseText(text)
    if JapaneseText[text] then return JapaneseText[text] end
    if JapaneseReasons[text] then return JapaneseReasons[text] end
    local key = text:match("^(.-): Hide$")
    if key then return key .. ": 非表示" end
    local target, distance, suffix = text:match("^FOCUS: (.*) %((%d+)m%)(.*)$")
    if target then return "固定: " .. target .. "（" .. distance .. "m）" .. suffix:gsub("SAFE", "安全地帯") end
    target, distance, suffix = text:match("^Lock: (.*) %((%d+)m%)(.*)$")
    if target then return "対象: " .. target .. "（" .. distance .. "m）" .. suffix:gsub("SAFE", "安全地帯") end
    target = text:match("^FOCUS: (.*) %(Draw Weapon%)$")
    if target then return "固定: " .. target .. "（武器未装備）" end
    target = text:match("^FOCUS: (.*) %(Wait%)$")
    if target then return "固定: " .. target .. "（待機）" end
    local reason = text:match("^Silent: Safe %((.*)%)$")
    if reason then return "照準補正: 一時停止（" .. (JapaneseReasons[reason] or reason) .. "）" end
    return text
end
local function localizeControl(control)
    if not control:IsA("TextLabel") and not control:IsA("TextButton") and not control:IsA("TextBox") then return end
    local updating = false
    local function sync()
        if updating then return end
        local translated = japaneseText(control.Text)
        if translated ~= control.Text then updating = true; control.Text = translated; updating = false end
    end
    sync()
    Session.Bind(control:GetPropertyChangedSignal("Text"), sync)
end
for _, control in ipairs(ScreenGui:GetDescendants()) do localizeControl(control) end
Session.Bind(ScreenGui.DescendantAdded, localizeControl)

-- OLO bridge. Keep upstream algorithms intact and expose their own live state.
ScreenGui.Enabled = false
setMenuVisible(false)
-- JSON-safe settings bridge. Validate every value before applying any of them.
local ConfigRanges = {
    Silent = {MaxDistance={150,3500}, FOV={30,650}, HitChance={10,100},
        ProjSpeed={100,1500}, BaseLeadMs={0,260}, PredX={0,2.2}, PredY={0,2.2}, PredZ={0,2.2}},
    ESP = {MaxDistance={250,20000}},
    Settings = {FontSize={10,24}, MenuTransparency={0,1}},
}
local ConfigChoices = {
    Mode={Always=true,Hold=true,Toggle=true}, TargetPart={Chest=true,RootPart=true,["Closest Body"]=true},
    Priority={Crosshair=true,Closest=true,["Lowest HP"]=true}, Box={Corner=true,["2D"]=true,Off=true},
}
local function exportConfig()
    local result = {}
    for _, group in ipairs({"Silent", "ESP", "Settings"}) do
        result[group] = {}
        for key, value in pairs(Config[group] or {}) do
            if typeof(value) == "EnumItem" then
                result[group][key] = {enum = tostring(value.EnumType), name = value.Name}
            elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
                result[group][key] = value
            end
        end
    end
    return result
end
local function importConfig(data)
    if not Session.IsAlive() or type(data) ~= "table" then return false, "設定形式が不正です。" end
    local pending = {}
    for _, group in ipairs({"Silent", "ESP", "Settings"}) do
        if type(data[group]) ~= "table" then return false, "設定グループがありません: " .. group end
        pending[group] = {}
        for key, value in pairs(data[group]) do
            local current = Config[group] and Config[group][key]
            if current == nil then return false, "不明な設定: " .. tostring(key) end
            if typeof(current) == "EnumItem" then
                local expected = tostring(current.EnumType)
                if type(value) ~= "table" or (value.enum ~= "Enum.KeyCode" and value.enum ~= "Enum.UserInputType")
                    or type(value.name) ~= "string" then return false, "キー設定が不正です。" end
                local ok, item = pcall(function()
                    local enumType = value.enum == "Enum.KeyCode" and Enum.KeyCode or Enum.UserInputType
                    return enumType[value.name]
                end)
                if not ok or not item or (group == "Settings" and (value.enum ~= expected or item == Enum.KeyCode.Unknown)) then
                    return false, "未対応のキーです。"
                end
                value = item
            elseif type(value) ~= type(current) then
                return false, "設定の型が不正です: " .. key
            elseif type(value) == "number" then
                local range = ConfigRanges[group][key]
                if not range or value ~= value or value < range[1] or value > range[2] then
                    return false, "設定値が範囲外です: " .. key
                end
            elseif type(value) == "string" then
                if not ConfigChoices[key] or not ConfigChoices[key][value] then return false, "選択肢が不正です: " .. key end
            elseif type(value) ~= "boolean" then
                return false, "未対応の設定です: " .. key
            end
            pending[group][key] = value
        end
    end
    for group, values in pairs(pending) do
        for key, value in pairs(values) do Config[group][key] = value end
    end
    ToggleStates.Silent = true
    resetCombatInput()
    if not Config.Silent.FocusOne then FocusedPlayer = nil end
    if Config.Silent.AutoBuso then HookState.ForceBusoNow = true end
    if MenuKeyLbl and Config.Settings then MenuKeyLbl.Text = formatBind(Config.Settings.MenuKey) .. ": 非表示" end
    refreshMenuUI()
    return true
end
return {
    ExportConfig = exportConfig,
    ImportConfig = importConfig,
    Version = "OLO-Delta-2",
    GetESPSettings = function()
        return table.clone(Config.ESP)
    end,
    SetESPOption = function(key: string, value: any)
        if not Session.IsAlive() then return false end
        local current = Config.ESP[key]
        if current == nil or type(value) ~= type(current) then return false end
        if key == "Box" then
            if value ~= "Corner" and value ~= "2D" and value ~= "Off" then return false end
        elseif key == "MaxDistance" then
            if value ~= value or value < 250 or value > 20000 then return false end
        elseif type(current) ~= "boolean" then
            return false
        end
        Config.ESP[key] = value
        return true
    end,
    IsAlive = Session.IsAlive,
    Stop = Session.Stop,
    SetEnabled = function(value: boolean)
        Config.Silent.Enabled = value
        Config.Silent.Mode = "Always"
        ToggleStates.Silent = true
        if not value then resetCombatInput() end
        refreshMenuUI()
    end,
    SetPrediction = function(value: boolean)
        Config.Silent.Prediction = value
        refreshMenuUI()
    end,
    ShowSettings = function()
        ScreenGui.Enabled = true
        setMenuVisible(true)
        refreshMenuUI()
    end,
    GetStatus = function()
        local target = HookState.TargetPlayer
        local tracking = Session.IsAlive() and HookState.Active == true
        local bypassed = tracking and isBypassedActionNow()
        local reason = standbyReason
        if not Session.IsAlive() then
            reason = "Stopped"
        elseif not Config.Silent.Enabled then
            reason = "Disabled"
        elseif combatFrameError then
            reason = "Update error"
        elseif tracking then
            reason = bypassed and (HookState.BypassReason or "Excluded action") or "Ready"
        elseif reason == "" then
            reason = "Movement/skill bypass"
        end
        local hookCount = 0
        for _ in pairs(CombatHooks.Functions) do hookCount += 1 end
        local hookError: string? = nil
        for name, err in pairs(CombatHooks.Errors) do
            hookError = name .. ": " .. err
            break
        end
        return {
            Enabled = Config.Silent.Enabled,
            Prediction = Config.Silent.Prediction,
            Active = tracking and not bypassed,
            Tracking = tracking,
            Reason = reason,
            ReasonText = type(japaneseText) == "function" and japaneseText(reason) or reason,
            Target = target and target.DisplayName or "None",
            Tool = HookState.ToolKind ~= "" and HookState.ToolKind or "None",
            ModuleMouse = HookState.RSMouseHooked == true,
            FunctionHooks = hookCount,
            ErrorCount = combatErrorCount,
            LastError = combatFrameError or hookError or combatLastError,
        }
    end,
}

