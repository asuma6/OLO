import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import test from 'node:test';

const root = new URL('../', import.meta.url);
const main = (await readFile(new URL('OLO.luau', root), 'utf8')).replaceAll('\r\n', '\n');
const vendor = (await readFile(new URL('vendor/DeltaCombat.luau', root), 'utf8')).replaceAll('\r\n', '\n');
const bridgeMarker = '\n-- OLO bridge. Keep upstream algorithms intact and expose their own live state.\n';
const defaults = '-- OLO integration defaults. Combat algorithms and input gates below are upstream.\n'
  + '-- Source: jakrjone123/DeltaSuite-BloxFruits @ bb29153f141e8bb2134c7b45159bfa4f43d78cf9\n'
  + 'Config.Silent.Enabled = false\nConfig.Silent.AutoBuso = false\n'
  + 'Config.Silent.ShowLeadLine = false\nConfig.ESP.Enabled = false\n\n';

const modulePath = process.env.LUAU_WEB_MODULE || resolve(homedir(), 'AppData/Local/Temp/OLO-luau-check/node_modules/luau-web/src/index.js');
const { LuauState } = await import(pathToFileURL(modulePath).href);

for (const [name, source] of [['OLO', main], ['DeltaCombat', vendor]]) {
  test(`${name}: actual Luau compiler accepts the complete file`, async () => {
    const vm = await LuauState.createAsync();
    try { assert.equal(typeof vm.loadstring(source, name, true), 'function'); }
    finally { vm.destroy(); }
  });
}

function between(source, start, end) {
  const first = source.indexOf(start);
  const last = source.indexOf(end, first + start.length);
  assert.ok(first >= 0 && last > first, `missing source boundary: ${start}`);
  return source.slice(first, last);
}

test('prediction, target selection and remote argument rules retain upstream behavior', () => {
  assert.equal(vendor.split(bridgeMarker).length, 2);
  assert.equal(vendor.split(defaults).length, 2);
  const baseline = execFileSync('git', ['show', 'f8662eb37241ab164d83c1cc9c4305b8e8dedf79:vendor/DeltaCombat.luau'],
    { cwd: root, encoding: 'utf8', maxBuffer: 2_000_000 }).replaceAll('\r\n', '\n');
  for (const [start, end] of [
    ['local function solveInterceptTimeQuadratic', 'local HookState = rawget'],
    ['local function redirectRemoteArgs', 'HookState.RedirectFn ='],
    ['local function evaluateSilentTarget', '-- Keep Tool.MousePos'],
  ]) {
    assert.equal(between(vendor, start, end), between(baseline, start, end));
  }
});

test('real bridge toggles combat, exposes state, opens settings and stops the runtime', async () => {
  const bridge = vendor.split(bridgeMarker)[1];
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local Config = {Silent={Enabled=false, Prediction=true, Mode="Hold"}}
local HookState = {Active=true, AllowMouseOverride=true, ToolKind="Gun", RSMouseHooked=true, TargetPlayer={DisplayName="Target"}}
local ToggleStates = {Silent=false}
local CombatHooks = {Functions={}, Errors={}}
local standbyReason = ""
local combatErrorCount = 0
local bypass = false
local function isBypassedActionNow() HookState.BypassReason="F skill"; return bypass end
local function resetCombatInput() HookState.Active=false; HookState.AllowMouseOverride=false end
local ScreenGui = {Enabled=true}
local alive, refreshes, shown, selected = true, 0, false, nil
local Session = {IsAlive=function() return alive end, Stop=function() alive=false end}
local function refreshMenuUI() refreshes += 1 end
local function setMenuVisible(value) shown=value end
local function selectTab(value) selected=value end
local function makeBridge()
${bridge}
end
local api = makeBridge()
assert(not ScreenGui.Enabled and not shown)
api.SetEnabled(true)
assert(Config.Silent.Enabled and Config.Silent.Mode == "Always" and ToggleStates.Silent)
api.SetPrediction(false)
assert(not Config.Silent.Prediction)
local state = api.GetStatus()
assert(state.Target == "Target" and state.Tool == "Gun" and state.Active and state.ModuleMouse)
assert(state.Tracking and state.Reason == "Ready")
bypass=true
state=api.GetStatus()
assert(state.Tracking and not state.Active and state.Reason == "F skill")
bypass=false
api.SetEnabled(false)
assert(not HookState.Active and not HookState.AllowMouseOverride and not api.GetStatus().Enabled)
api.ShowSettings()
assert(ScreenGui.Enabled and shown and selected == "Silent")
api.Stop()
assert(not api.IsAlive() and not api.GetStatus().Active)
return true
`, 'bridge-lifecycle', true);
    assert.deepEqual(await run(), [true]);
  } finally { vm.destroy(); }
});

test('OLO controller reports a failed download, retries, controls and unloads the engine', async () => {
  const controller = main.slice(main.indexOf('\t-- Complete pinned Delta combat runtime'), main.indexOf('\n\tlocal function clear(kind)'));
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local old = {enabled=true, active=true, alive=true}
local shared = {__OLOAim=old}
local function getgenv() return shared end
local function warn(...) end
local failDownload, requests, stops, engineAlive, engineEnabled, prediction = true, 0, 0, true, false, false
local api = {
 Version="OLO-Delta-1", IsAlive=function() return engineAlive end,
 Stop=function() stops+=1; engineAlive=false end,
 SetEnabled=function(value) engineEnabled=value end,
 SetPrediction=function(value) prediction=value end,
}
local game = {HttpGet=function(_, url)
 requests+=1
 assert(string.find(url, "21269310587455b72a8b180a20f49963ddc5cc88", 1, true))
 if failDownload then error("network unavailable") end
 return "mock engine"
end}
local function loadstring(source, name)
 assert(source == "mock engine" and name == "OLO/DeltaCombat")
 return function() return api end
end
local runService = {RenderStepped={Connect=function(_, fn) return {Disconnect=function() end} end}}
${controller}
assert(not old.alive and not old.active and not old.enabled)
assert(not setCombat("enabled", true))
assert(not aim.enabled and string.find(combatError, "network unavailable", 1, true))
failDownload=false
assert(setCombat("enabled", true) and aim.enabled and engineEnabled and prediction)
assert(requests == 2)
assert(setCombat("prediction", false) and not prediction)
assert(setCombat("enabled", false) and not engineEnabled)
assert(requests == 2)
stopCombat()
assert(stops == 1 and not engineAlive)
return true
`, 'OLO-controller', true);
    assert.deepEqual(await run(), [true]);
  } finally { vm.destroy(); }
});

test('OLO uses the complete runtime and does not install the former competing hooks', () => {
  assert.ok(main.includes('vendor/DeltaCombat.luau'));
  assert.ok(main.includes('combat.SetEnabled(value)'));
  assert.ok(main.includes('stopCombat()'));
  assert.ok(!main.includes('hookmetamethod('));
  assert.ok(!main.includes('hookfunction('));
});

test('ESP bounds follow rotated body parts, exclude equipment and fall back during respawn', async () => {
  const boundsCode = main.slice(main.indexOf('\t-- Bound only the avatar'), main.indexOf('\tlocal function updateOverlays()'));
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local V = {}
V.__index = V
function V.new(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return V.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return V.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return V.new(a.X*b,a.Y*b,a.Z*b) end
function V:Min(b) return V.new(math.min(self.X,b.X),math.min(self.Y,b.Y),math.min(self.Z,b.Z)) end
function V:Max(b) return V.new(math.max(self.X,b.X),math.max(self.Y,b.Y),math.max(self.Z,b.Z)) end
local Vector3 = {new=V.new}
local CFrame = {new=function(p) return {Position=p} end}
local rootFrame = setmetatable({ToObjectSpace=function(_, frame) return frame end}, {
 __mul=function(_, frame) return frame end,
})
local function part(name, x,y,z, sx,sy,sz, rotated)
 return {Name=name, Size=V.new(sx,sy,sz), IsA=function(_,kind) return kind=="BasePart" end,
 CFrame={Position=V.new(x,y,z),RightVector=rotated and V.new(0,1,0) or V.new(1,0,0),
 UpVector=rotated and V.new(-1,0,0) or V.new(0,1,0),LookVector=V.new(0,0,-1)}}
end
local parts = {part("Torso",0,0,0,2,2,1), part("Head",0,2,0,2,2,2),
 part("Handle",0,0,0,100,100,100), part("SkillEffect",0,0,0,200,200,200)}
local model = {GetChildren=function() return parts end}
local root = {CFrame=rootFrame,Size=V.new(2,2,1)}
${boundsCode}
local frame,size = bodyBounds(model,root)
assert(size.X==2 and size.Y==4 and size.Z==2)
assert(frame.Position.X==0 and frame.Position.Y==1)
table.insert(parts,part("Left Arm",3,0,0,4,1,1,true))
frame,size=bodyBounds(model,root)
assert(size.X==4.5 and size.Y==5 and size.Z==2)
assert(frame.Position.X==1.25 and frame.Position.Y==0.5)
parts={}
frame,size=bodyBounds(model,root)
assert(frame==rootFrame and size==root.Size)
return true
`, 'ESP-avatar-bounds', true);
    assert.deepEqual(await run(), [true]);
  } finally { vm.destroy(); }
});

async function checkLuau(name, source) {
  const vm = await LuauState.createAsync();
  try { assert.deepEqual(await vm.loadstring(source, name, true)(), [true]); }
  finally { vm.destroy(); }
}

const inputFixture = `
local now, focused, keys, callbacks = 100, nil, {}, {}
local os = {clock=function() return now end}
local Enum = {KeyCode={},UserInputType={MouseButton1="M1",Unknown="Unknown"}}
for _, k in ipairs({"Unknown","R","E","J","T","Y","Q","F","Z","X","C","V"}) do Enum.KeyCode[k]=k end
local UserInputService = {
 WindowFocusReleased="lost", WindowFocused="focused", TextBoxFocused="typing", InputEnded="ended",
 IsKeyDown=function(_,k) return keys[k]==true end,
 IsMouseButtonPressed=function(_,k) return keys[k]==true end,
 GetFocusedTextBox=function() return focused end,
}
local LocalPlayer={CharacterAdded="spawn",CharacterRemoving="despawn"}
local Session={Bind=function(signal,fn) callbacks[signal]=fn end}
local HookState={ToolKind="Sword"}
local Env, KeyHoldStates = {}, {}
local SKILL_KEYS={Z="Z",X="X",C="C",V="V"}
local MotionCache, BF = {}, {}
local lastFaceSnapAt=0
local function clearRSMouseRawKeys() end
local function isSilentHookReady() return false end
local function snapCharacterToward() end
${between(vendor, 'HookState.ToolHolding = false', 'local function isSilentHookReady')}
${between(vendor, 'Session.Bind(UserInputService.InputEnded, function(inp: InputObject)\n    local code: BindValue', 'local COMBAT_KINDS')}
`;

test('missed F release recovers on focus, respawn and new combat input; real F stays excluded', async () => {
  await checkLuau('input-recovery', inputFixture + `
HookState.ActiveSkillKey="F"; HookState.ToolHolding=true
assert(isBypassedActionNow() and HookState.BypassReason=="F skill holding")
keys.Z=true
assert(not isBypassedActionNow())
assert(HookState.ActiveSkillKey==nil)
keys.F=true
assert(isBypassedActionNow() and HookState.BypassReason=="F skill")
keys={}
for _, event in ipairs({"lost","focused","typing","despawn","spawn"}) do
 HookState.ActiveSkillKey="F"; HookState.ToolHolding=true
 HookState.SkillFBypassUntil=999; HookState.AbilityBypassUntil=999
 HookState.PredPos={}; HookState.Active=true; KeyHoldStates.F=true
 callbacks[event]()
 assert(HookState.ActiveSkillKey==nil and not HookState.ToolHolding)
 assert(HookState.SkillFBypassUntil==0 and HookState.AbilityBypassUntil==0)
 assert(not HookState.Active and HookState.PredPos==nil and next(KeyHoldStates)==nil)
 if event=="lost" then
  assert(isBypassedActionNow() and HookState.BypassReason=="Window unfocused")
  callbacks.focused()
 end
 assert(not isBypassedActionNow())
end
focused={}
assert(isBypassedActionNow() and HookState.BypassReason=="Typing")
return true
`);
});

test('chat releases cannot create combat timers; accepted F/skill releases keep their grace windows', async () => {
  await checkLuau('accepted-releases', inputFixture + `
local function pollMobility()
 ${between(vendor, '    local gameplayInput =', '    if canLock and not hardHoldBypass')}
 return hardHoldBypass
end
focused={}; keys.R=true; keys.F=true
assert(not pollMobility())
for _, key in ipairs({"R","F","Z"}) do callbacks.ended({KeyCode=key}) end
assert(HookState.AbilityBypassUntil==0 and HookState.SkillFBypassUntil==0)
keys={}
assert(HookState.LastSkillRelTick==0)
focused=nil
KeyHoldStates.F=true; HookState.ActiveSkillKey="F"
callbacks.ended({KeyCode="F"})
assert(HookState.ActiveSkillKey==nil and HookState.SkillFBypassUntil==now+0.50)
assert(isBypassedActionNow())
now+=0.51
assert(not isBypassedActionNow())
KeyHoldStates.Z=true; HookState.ActiveSkillKey="Z"
callbacks.ended({KeyCode="Z"})
assert(HookState.LastSkillRelTick==now and Env.__BFLastSkillRelTick==now)
assert(KeyHoldStates.Z==nil)
return true
`);
});

test('weapon swap clears the former F hold and preserves a real combat key through release', async () => {
  const swap = between(vendor, '    if eqTool ~= HookState.EquippedTool then', '    local shotOrigin = getWeaponShotOrigin');
  await checkLuau('tool-swap-input', inputFixture + `
local function swapTool(eqTool)
 ${swap}
 HookState.EquippedTool=eqTool
end
HookState.EquippedTool={}; HookState.ActiveSkillKey="F"; HookState.ToolHolding=true
swapTool({})
HookState.ToolHolding=true
assert(not isBypassedActionNow())
keys.Z=true
swapTool({})
assert(HookState.ActiveSkillKey=="Z" and Env.__BFActiveSkillKey=="Z" and KeyHoldStates.Z)
keys.Z=nil
callbacks.ended({KeyCode="Z"})
assert(HookState.LastSkillRelTick==now)
return true
`);
});

test('missed skill events preserve charged fruit casts and release windows without refreshing held timestamps', async () => {
  const frame = between(vendor, 'local function updateCombatFrame', '-- A transient despawn/streaming failure');
  const pollAt = frame.indexOf('reconcileCombatSkillInput(now)');
  assert.ok(pollAt >= 0 && pollAt < frame.indexOf('local usingSkillNow'));
  await checkLuau('polled-skill-lifecycle', inputFixture + `
local COMBAT_SKILL_NAMES={Z=true,X=true,C=true,V=true}
${between(vendor, 'local function isSkillInputActive', 'local SkillSharedCache:')}
local function poll()
 reconcileCombatSkillInput(now)
 return isBypassedActionNow()
end
HookState.ToolKind="Blox Fruit"
HookState.ActiveSkillKey="F"; HookState.ToolHolding=true
keys.Z=true
assert(not poll())
assert(HookState.ActiveSkillKey=="Z" and Env.__BFActiveSkillKey=="Z" and KeyHoldStates.Z)
local pressedAt=HookState.LastSkillTick
now+=0.2; assert(not poll())
assert(HookState.LastSkillTick==pressedAt)
-- InputEnded may arrive before the next render, even when InputBegan was lost.
keys.Z=nil; callbacks.ended({KeyCode="Z"})
assert(HookState.LastSkillRelTick==now and not poll())
local usingSkill, skillName=isSkillInputActive(nil,HookState.LastSkillTick,HookState.LastSkillRelTick)
assert(usingSkill and skillName=="Z")
HookState.ToolHolding=false
now+=0.2; assert(not poll())
now+=0.6; assert(poll())
-- A lost release is detected once; continued polling must not renew the window.
keys.X=true; assert(not poll())
keys.X=nil; now+=0.1; assert(not poll())
local releasedAt=HookState.LastSkillRelTick
now+=0.2; assert(not poll())
assert(HookState.LastSkillRelTick==releasedAt and KeyHoldStates.X==nil)
now+=0.6; assert(poll())
-- Text input and focus loss never synthesize a combat press.
callbacks.typing(); focused={}; keys.C=true; poll()
assert(HookState.ActiveSkillKey==nil and next(KeyHoldStates)==nil)
focused=nil; callbacks.lost(); poll()
assert(HookState.ActiveSkillKey==nil and next(KeyHoldStates)==nil)
return true
`);
});

test('late modules and failed hooks retry without stacking; reload retains native Mouse data', async () => {
  const installer = between(vendor, '-- OLO hook lifecycle:', '-- 5. PLAYER ESP');
  await checkLuau('hook-retry-lifecycle', `
local now, alive, ready = 0, true, false
local os={clock=function() return now end}
local Env, HookState = {}, {RunToken=1,PredPos="aim"}
local modules, hooks, metas, counts = {}, {}, {}, {}
local failedTarget=nil
local function module(value, children)
 return {value=value,IsA=function(_,s) return s=="ModuleScript" end,
 FindFirstChild=function(_,name) return (children or {})[name] end}
end
local function require(m)
 if m.yieldOnce then m.yieldOnce=nil; coroutine.yield("module pending") end
 return m.value
end
local ReplicatedStorage={FindFirstChild=function(_,name) return modules[name] end}
local currentMouse={}
local LocalPlayer={GetMouse=function() return currentMouse end}
local pending={}
local task={spawn=function(fn)
 local co=coroutine.create(fn)
 local ok,err=coroutine.resume(co)
 assert(ok,err)
 if coroutine.status(co)=="suspended" then table.insert(pending,co) end
end}
local game={}
local function getrawmetatable(t) return getmetatable(t) end
local function setreadonly() end
local function newcclosure(fn) return fn end
local function checkcaller() return false end
local function getnamecallmethod() return "FireServer" end
local function hookfunction(target, replacement)
 if target==failedTarget then failedTarget=nil; error("temporary hook failure") end
 counts[target]=(counts[target] or 0)+1; hooks[target]=replacement
 return target
end
local function hookmetamethod(_,name,replacement)
 counts[name]=(counts[name] or 0)+1; metas[name]=replacement
 return function(_,key) return "native-"..tostring(key) end
end
local function isSilentHookReady() return ready end
local function getEffectiveAimPos() return HookState.PredPos end
local function getHookHitCFrame() return "aim-hit" end
local function redirectRemoteArgs() return false end
local function isAllowedGunOrSkillRemoteName() return false end
local function session()
 local state={alive=true}
 state.IsAlive=function() return state.alive end
 return state
end
local function boot(Session, MyRunToken)
 ${installer}
 return refreshCombatHooks, CombatHooks
end
local firstSession=session()
local unsupportedMouse={Hit="do-not-remove"}
modules.Mouse=module(unsupportedMouse)
local refresh, registry=boot(firstSession,1)
assert(counts.__index==1 and counts.__namecall==1)
HookState.ClearRSMouseFn()
assert(unsupportedMouse.Hit=="do-not-remove" and not HookState.RSMouseHooked)
local fromMouse=function(ctx) return "native",ctx end
modules.MovesetUtil={FindFirstChild=function(_,name) return name=="Aim" and module({fromMouse=fromMouse}) or nil end}
local mouse=setmetatable({Hit="original-hit"},{__index=function(_,key) return "native-"..key end})
modules.Mouse=module(mouse)
now=3; refresh(now)
assert(counts[fromMouse]==1 and HookState.RSMouseHooked)
assert(rawget(mouse,"Hit")==nil and mouse.Hit=="original-hit")
assert(hooks[fromMouse]("ctx")=="native")
ready=true
assert(hooks[fromMouse]({})=="aim" and mouse.Hit=="aim-hit")
ready=false
mouse.Hit="latest-native-hit"
assert(mouse.Hit=="latest-native-hit")
now=6; refresh(now)
assert(counts[fromMouse]==1 and counts.__index==1 and counts.__namecall==1)
local getPoint=function() return "original-point" end
modules.Util=module({GetMousePoint=getPoint})
failedTarget=getPoint
now=9; refresh(now)
assert(registry.Errors.Position and not counts[getPoint])
now=12; refresh(now)
assert(counts[getPoint]==1 and registry.Errors.Position==nil)
assert(hooks[getPoint]() == "original-point")
-- A module function replaced later is installed once, independently of older functions.
local replacement=function() return "new-native" end
modules.MovesetUtil={FindFirstChild=function() return module({fromMouse=replacement}) end}
now=15; refresh(now)
assert(counts[replacement]==1)
now=18; refresh(now)
assert(counts[replacement]==1)
local oldMeta=getmetatable(mouse).__index
firstSession.alive=false; HookState.RunToken=2
local secondSession=session()
modules.Mouse=nil -- A reload must not discard native values while the module is absent.
local refresh2=boot(secondSession,2)
assert(getmetatable(mouse).__index==oldMeta and mouse.Hit=="latest-native-hit")
assert(counts.__index==1 and counts.__namecall==1 and counts[fromMouse]==1)
modules.Mouse=module(mouse)
currentMouse={}
now=21; refresh2(now)
assert(HookState.PlayerMouse==currentMouse and mouse.Hit=="latest-native-hit")
local mouseB=setmetatable({Hit="B-native"},{__index=function(_,key) return "B-"..key end})
modules.Mouse=module(mouseB)
now=24; refresh2(now)
mouseB.Hit="B-updated"
modules.Mouse=module(mouse)
now=27; refresh2(now)
assert(mouse.Hit=="latest-native-hit" and mouseB.Hit=="B-updated")
assert(getmetatable(mouse).__index==oldMeta)
-- An old require resumes after a new session has already installed another Mouse.
local obsoleteMouse=setmetatable({Hit="obsolete"},{__index=function() return "obsolete" end})
local delayed=module(obsoleteMouse); delayed.yieldOnce=true
modules.Mouse=delayed
now=30; refresh2(now)
assert(#pending==1)
secondSession.alive=false; HookState.RunToken=3
local thirdSession=session()
modules.Mouse=module(mouseB)
local refresh3=boot(thirdSession,3)
assert(HookState.RSMouseTable==mouseB)
local ok,err=coroutine.resume(pending[1]); assert(ok,err)
assert(HookState.RSMouseTable==mouseB and mouseB.Hit=="B-updated")
assert(registry.MouseTables[obsoleteMouse]==nil and registry.Errors.Mouse==nil)
thirdSession.alive=false
local later=function() end
modules.MovesetUtil={FindFirstChild=function() return module({fromMouse=later}) end}
now=33; refresh3(now)
assert(counts[later]==nil)
return true
`);
});

test('a transient frame failure clears stale aim, records the error and recovers next frame', async () => {
  const wrapper = between(vendor, '-- A transient despawn/streaming failure', '-- Post-Camera Player ESP Loop');
  await checkLuau('frame-recovery', `
local frames, callbacks, warnings=0,{},0
local os={clock=function() return 100 end}
local function warn() warnings+=1 end
local HookState={Active=true,AllowMouseOverride=true,PredPos={},TargetPlayer={}}
local RunService={RenderStepped="render"}
local Session={Bind=function(signal,fn) callbacks[signal]=fn end}
local function updateCombatFrame(dt)
 frames+=1
 if frames==1 then error("target despawned") end
 HookState.Active=true; HookState.AllowMouseOverride=true; HookState.PredPos={}
end
${wrapper}
callbacks.render(1/60)
assert(not HookState.Active and not HookState.AllowMouseOverride and HookState.PredPos==nil)
assert(HookState.TargetPlayer==nil and combatErrorCount==1 and combatFrameError and warnings==1)
callbacks.render(1/60)
assert(HookState.Active and HookState.PredPos and combatFrameError==nil and combatErrorCount==1)
assert(string.find(combatLastError,"target despawned",1,true))
return true
`);
});
