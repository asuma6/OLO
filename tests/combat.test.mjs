import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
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

test('combat algorithms remain byte-for-byte intact outside the restyled UI', () => {
  assert.equal(vendor.split(bridgeMarker).length, 2);
  assert.equal(vendor.split(defaults).length, 2);
  const baseline = execFileSync('git', ['show', 'f8662eb37241ab164d83c1cc9c4305b8e8dedf79:vendor/DeltaCombat.luau'],
    { cwd: root, encoding: 'utf8', maxBuffer: 2_000_000 }).replaceAll('\r\n', '\n');
  const uiStart = 'local THEME = {';
  const uiEnd = '-- 8. INPUT & MAIN LOOP + POST-CAMERA ESP RENDER STEP';
  const start = vendor.indexOf(uiStart), end = vendor.indexOf(uiEnd);
  assert.ok(start >= 0 && end > start);
  const restored = vendor.slice(0, start)
    + baseline.slice(baseline.indexOf(uiStart), baseline.indexOf(uiEnd)) + vendor.slice(end);
  const upstream = restored.split(bridgeMarker)[0].replace(defaults, '');
  const bytes = Buffer.from(upstream);
  const hash = createHash('sha1').update(`blob ${bytes.length}\0`).update(bytes).digest('hex');
  assert.equal(hash, 'c8e9cc61348c43e12300b601be6b57d39ebb03c2');
});

test('real bridge toggles combat, exposes state, opens settings and stops the runtime', async () => {
  const bridge = vendor.split(bridgeMarker)[1];
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local Config = {Silent={Enabled=false, Prediction=true, Mode="Hold"}}
local HookState = {Active=true, AllowMouseOverride=true, ToolKind="Gun", RSMouseHooked=true, TargetPlayer={DisplayName="Target"}}
local ToggleStates = {Silent=false}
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
 assert(string.find(url, "635c0c2d35f4b2d575a92691f5883279a2201f58", 1, true))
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
