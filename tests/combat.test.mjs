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
    ['-- Post-Camera Player ESP Loop', bridgeMarker],
  ]) {
    const behavior = vendor.replace(/\n-- Japanese presentation only\.[\s\S]*?(?=\n-- OLO bridge)/, '');
    assert.equal(between(behavior, start, end), between(baseline, start, end));
  }
});

test('real bridge toggles combat, exposes state, opens settings and stops the runtime', async () => {
  const bridge = vendor.split(bridgeMarker)[1];
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local Config = {Silent={Enabled=false, Prediction=true, Mode="Hold"},
 ESP={Enabled=false, Box="Corner", MaxDistance=12000, NameLevel=true, HealthBar=true}}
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
assert(ScreenGui.Enabled and shown)
assert(api.Version == "OLO-Delta-2")
assert(api.SetESPOption("Enabled", true))
assert(Config.ESP.Enabled and not Config.Silent.Enabled)
assert(api.SetESPOption("Box", "2D") and api.SetESPOption("MaxDistance", 20000))
assert(not api.SetESPOption("Box", "3D"))
assert(not api.SetESPOption("MaxDistance", 0/0))
assert(not api.SetESPOption("MaxDistance", math.huge))
assert(not api.SetESPOption("MaxDistance", 249))
assert(not api.SetESPOption("Enabled", "true"))
assert(not api.SetESPOption("Unknown", true))
local snapshot=api.GetESPSettings()
snapshot.Enabled=false
assert(Config.ESP.Enabled and snapshot.Box=="2D" and snapshot.MaxDistance==20000)
api.SetEnabled(true)
assert(Config.ESP.Enabled)
api.SetEnabled(false)
assert(Config.ESP.Enabled)
assert(api.SetESPOption("Enabled", false) and not Config.ESP.Enabled)
api.Stop()
assert(not api.IsAlive() and not api.GetStatus().Active)
assert(not api.SetESPOption("Enabled", true))
return true
`, 'bridge-lifecycle', true);
    assert.deepEqual(await run(), [true]);
  } finally { vm.destroy(); }
});

test('OLO controller reports a failed download, retries, controls and unloads the engine', async () => {
  const controller = between(main, '\t-- Complete pinned Delta runtime', '\t-- End shared runtime controller.');
  const vm = await LuauState.createAsync();
  try {
    const run = vm.loadstring(`
local old = {enabled=true, active=true, alive=true}
local shared = {__OLOAim=old}
local function getgenv() return shared end
local function warn(...) end
local failDownload, requests, stops, engineAlive, engineEnabled, prediction = true, 0, 0, true, false, false
local esp={Enabled=false,Box="Corner"}
local api = {
 GetESPSettings=function() return table.clone(esp) end,
 SetESPOption=function(key,value) esp[key]=value; return true end,
 Version="OLO-Delta-2", IsAlive=function() return engineAlive end,
 Stop=function() stops+=1; engineAlive=false end,
 SetEnabled=function(value) engineEnabled=value end,
 SetPrediction=function(value) prediction=value end,
}
local game = {HttpGet=function(_, url)
 requests+=1
 assert(string.match(url, "https://raw%.githubusercontent%.com/asuma6/OLO/%x+/vendor/DeltaCombat%.luau"))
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
assert(setVisual("Enabled", true) and esp.Enabled)
assert(not aim.enabled and not engineEnabled and prediction)
assert(requests == 2)
assert(setCombat("enabled", true) and aim.enabled and engineEnabled and prediction)
assert(esp.Enabled and requests == 2)
assert(setCombat("prediction", false) and not prediction)
assert(setCombat("enabled", false) and not engineEnabled and esp.Enabled)
assert(requests == 2)
assert(setVisual("Enabled", false) and not esp.Enabled)
stopCombat()
assert(stops == 1 and not engineAlive)
aim.alive=false
assert(not setVisual("Enabled", true) and requests==2)
return true
`, 'OLO-controller', true);
    assert.deepEqual(await run(), [true]);
  } finally { vm.destroy(); }
});

test('OLO uses the complete runtime and does not install the former competing hooks', () => {
  assert.ok(main.includes('vendor/DeltaCombat.luau'));
  const pin = main.match(/https:\/\/raw\.githubusercontent\.com\/asuma6\/OLO\/([a-f0-9]{40})\//)?.[1];
  assert.ok(pin, 'runtime URL must pin a full commit');
  const pinnedVendor = execFileSync('git', ['show', `${pin}:vendor/DeltaCombat.luau`],
    { cwd: root, encoding: 'utf8', maxBuffer: 2_000_000 }).replaceAll('\r\n', '\n');
  assert.equal(pinnedVendor, vendor, 'loader must retrieve the tested runtime');
  assert.ok(main.includes('combat.SetEnabled(value)'));
  assert.ok(main.includes('stopCombat()'));
  assert.ok(!main.includes('hookmetamethod('));
  assert.ok(!main.includes('hookfunction('));
});

test('Visuals exposes Delta ESP controls and removes the competing OLO renderer and Combat ESP page', () => {
  const visualPage = between(main, '{name = "Visuals"', '{name = "Combat"');
  for (const key of ['Enabled', 'Box', 'Highlights', 'HealthBar', 'Skeleton', 'Tracers', 'Arrows',
    'TeamCheck', 'MaxDistance', 'NameLevel', 'HealthText', 'Distance', 'BountyStatus', 'WeaponFruit', 'ShowSafeZone']) {
    assert.ok(visualPage.includes(`"${key}"`), `missing Visuals control ${key}`);
  }
  assert.ok(!main.includes('OLOBoxBounds') && !main.includes('OLONameTag'));
  assert.ok(!main.includes('updateOverlays') && !main.includes('BoxHandleAdornment'));
  assert.ok(!vendor.includes('EspPage') && !vendor.includes('TabEspBtn'));
  assert.ok(vendor.includes('UnloadBtn.Parent = silentRight'));
  assert.ok(vendor.includes('Config.Settings.MenuKey = k'));
});

test('configuration bridge round-trips real defaults and rejects invalid data atomically', async () => {
  await checkLuau('config-validation', `
local function enumGroup(name)
 local group=setmetatable({},{__tostring=function() return 'Enum.'..name end})
 for _,key in ipairs({'Unknown','U','RightControl','K','MouseButton1'}) do group[key]={Name=key,EnumType=group,__enum=true} end
 return group
end
local Enum={KeyCode=enumGroup('KeyCode'),UserInputType=enumGroup('UserInputType')}
local function typeof(value) return type(value)=='table' and value.__enum and 'EnumItem' or type(value) end
local Color3={fromRGB=function(...) return {color={...}} end}
${between(vendor, 'local Config = {', '-- OLO integration defaults.')}
local HookState,ToggleStates={},{Silent=true}
local ScreenGui={Enabled=true}
local alive,refreshes,resets=true,0,0
local Session={IsAlive=function() return alive end,Stop=function() alive=false end}
local function setMenuVisible() end
local function refreshMenuUI() refreshes+=1 end
local function resetCombatInput() resets+=1 end
local function makeBridge()
${vendor.split(bridgeMarker)[1]}
end
local api=makeBridge()
local original=api.ExportConfig()
assert(original.Silent.Key.enum=='Enum.KeyCode' and original.Settings.MenuKey.name=='RightControl')
assert(original.ESP.EnemyColor==nil)
Config.Silent.Prediction=false; Config.ESP.MaxDistance=250; Config.Settings.MenuKey=Enum.KeyCode.K
assert(api.ImportConfig(original))
assert(Config.Silent.Prediction and Config.ESP.MaxDistance==12000 and Config.Settings.MenuKey==Enum.KeyCode.RightControl)
assert(resets==1 and refreshes==1)
original.Silent.PredX=0/0
assert(not api.ImportConfig(original) and Config.Silent.PredX==1.05 and resets==1)
for _,bad in ipairs({math.huge,-1,3}) do
 original.Silent.PredX=bad; assert(not api.ImportConfig(original) and Config.Silent.PredX==1.05)
end
original=api.ExportConfig(); original.ESP.MaxDistance=20001
assert(not api.ImportConfig(original) and Config.ESP.MaxDistance==12000)
original=api.ExportConfig(); original.Silent.Mode='Bad'
assert(not api.ImportConfig(original) and Config.Silent.Mode=='Always')
original=api.ExportConfig(); original.Silent.Enabled='true'
assert(not api.ImportConfig(original))
original=api.ExportConfig(); original.Silent.Unknown=true
assert(not api.ImportConfig(original))
original=api.ExportConfig(); original.Settings.MenuKey={enum='Enum.KeyCode',name='Unknown'}
assert(not api.ImportConfig(original))
original=api.ExportConfig(); original.Settings.MenuKey={enum='Enum.UserInputType',name='MouseButton1'}
assert(not api.ImportConfig(original))
original=api.ExportConfig(); original.Silent.Key={enum='Enum.UserInputType',name='MouseButton1'}
assert(api.ImportConfig(original) and Config.Silent.Key==Enum.UserInputType.MouseButton1)
alive=false; assert(not api.ImportConfig(original))
return true
`);
});

test('Japanese settings labels and live status translate without changing enum or player values', async () => {
 await checkLuau('japanese-presentation', `
${between(vendor, 'local JapaneseText = {', 'local function localizeControl')}
assert(japaneseText('Silent Aim')=='照準補正')
assert(japaneseText('Hold')=='押している間')
assert(japaneseText('RCtrl: Hide')=='RCtrl: 非表示')
assert(japaneseText('Lock: Test Player (125m) [SAFE]')=='対象: Test Player（125m） [安全地帯]')
assert(japaneseText('FOCUS: User (Wait)')=='固定: User（待機）')
assert(japaneseText('TestUser123')=='TestUser123')
return true
`);
});

for (const first of ['ESP', 'Combat']) {
  test(`mounted OLO UI: ${first} first, one shared runtime, all Visuals controls and cleanup`, async () => {
    await checkLuau(`mounted-${first}`, `
local function signal()
 local handlers={}
 return {Connect=function(_,fn)
  local slot={fn=fn}; table.insert(handlers,slot)
  return {Disconnect=function() slot.fn=nil end}
 end, Fire=function(_,...) for _,slot in ipairs(handlers) do if slot.fn then slot.fn(...) end end end}
end
local nodes={}
local Instance={new=function(class)
 local n={ClassName=class, children={}, Activated=signal(), InputBegan=signal(), MouseButton2Click=signal(), Destroying=signal(), FocusLost=signal(),
  AbsoluteSize={X=1920,Y=1080}, IsLoaded=true, focused=false}
 function n:GetPropertyChangedSignal() return signal() end
 function n:FindFirstChild(name) for _,v in ipairs(self.children) do if v.Name==name and not v.destroyed then return v end end end
 function n:WaitForChild(name) return self:FindFirstChild(name) end
 function n:IsFocused() return self.focused end
 function n:Destroy() self.destroyed=true; self.Destroying:Fire() end
 setmetatable(n,{__newindex=function(t,k,v)
  rawset(t,k,v)
  if k=='Size' then rawset(t,'AbsoluteSize',{X=v[2],Y=v[4]}) end
  if k=='Parent' and v then table.insert(v.children,t) end
 end})
 table.insert(nodes,n)
 return n
end}
local playerGui=Instance.new('PlayerGui')
playerGui.Name='PlayerGui'
local player=Instance.new('Player'); playerGui.Parent=player
player.Name='OLOTester'; player.DisplayName='テスト利用者'; player.UserId=12345; player.AccountAge=365
local pendingTasks={}
local task={spawn=function(fn) table.insert(pendingTasks,fn) end}
local function clone(value)
 if type(value)~='table' then return value end
 local result={}; for key,item in pairs(value) do result[key]=clone(item) end; return result
end
local stored,encodedValues={},{}
local shared={writefile=function(path,text) stored[path]=text end,readfile=function(path) assert(stored[path],'missing'); return stored[path] end}
local function getgenv() return shared end
local httpService={JSONEncode=function(_,data)
 table.insert(encodedValues,clone(data)); return tostring(#encodedValues)
end,JSONDecode=function(_,text) assert(encodedValues[tonumber(text)],'invalid JSON'); return clone(encodedValues[tonumber(text)]) end}
local avatarFail=false
local avatar
local render=signal()
local inputService={InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
local game={GetService=function(_,name)
 if name=='UserInputService' then return inputService end
 if name=='Players' then return {LocalPlayer=player,CreateHumanoidModelFromUserIdAsync=function(_,id)
  assert(id==12345); if avatarFail then error('avatar unavailable') end; return avatar
 end,CreateHumanoidModelFromUserId=function() error('avatar unavailable') end} end
 if name=='HttpService' then return httpService end
 if name=='RunService' then return {RenderStepped=render} end
 error(name)
end}
local Enum=setmetatable({},{__index=function(t,k)
 local group=setmetatable({},{__index=function(_,v) return v end}); t[k]=group; return group
end})
local UDim={new=function(...) return {...} end}
local function udim2(xs,x,ys,y) return {xs,x,ys,y,X={Scale=xs,Offset=x},Y={Scale=ys,Offset=y}} end
local UDim2={new=udim2,fromOffset=function(x,y) return udim2(0,x,0,y) end,fromScale=function(x,y) return udim2(x,0,y,0) end}
local Color3={fromHex=function(s) return s end,new=function(...) return {...} end,fromRGB=function(...) return {...} end}
local Vector2={zero={}}
local Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__add=function(a,b) return {X=a.X+b.X,Y=a.Y+b.Y,Z=a.Z+b.Z} end}) end}
local CFrame={new=function() return {} end,lookAt=function(a,b) return {from=a,to=b} end}
avatar=Instance.new('Model')
function avatar:GetDescendants() return {} end
function avatar:PivotTo() self.pivoted=true end
function avatar:GetBoundingBox() return {Position=Vector3.new(0,3,0)},Vector3.new(4,6,2) end
local Config={Settings={},Silent={Enabled=false,Prediction=true,Mode='Always'},ESP={
 Enabled=false,Box='Corner',Highlights=false,HealthBar=true,Skeleton=false,Tracers=false,
 Arrows=true,TeamCheck=false,MaxDistance=12000,NameLevel=true,HealthText=true,Distance=true,
 BountyStatus=true,WeaponFruit=true,ShowSafeZone=true}}
local HookState={ToolKind=''}
local ToggleStates,CombatHooks={}, {Functions={},Errors={}}
local standbyReason='Disabled'
local combatErrorCount=0
local function isBypassedActionNow() return false end
local function resetCombatInput() end
local ScreenGui={Enabled=true}
local alive,shown=true,false
local Session={IsAlive=function() return alive end, Stop=function() alive=false end}
local function refreshMenuUI() end
local function setMenuVisible(v) shown=v end
local function makeBridge()
${vendor.split(bridgeMarker)[1]}
end
local requests=0
function game:HttpGet() requests+=1; return 'runtime' end
local function loadstring() return makeBridge end
local function warn() end
local function runMain()
${main}
end
runMain()
local gui=playerGui:FindFirstChild('OLO')
local panel=gui:FindFirstChild('Window')
local body=panel:FindFirstChild('Content')
local visual=body:FindFirstChild('Visuals')
local combatPage=body:FindFirstChild('Combat')
local tabs=panel:FindFirstChild('Tabs')
assert(panel.Size[2]==900 and panel.Size[4]==680)
assert(tabs:FindFirstChild('Home').Text=='ホーム' and tabs:FindFirstChild('Settings').Text=='設定')
local home=body:FindFirstChild('Home')
assert(home:FindFirstChild('AvatarPreview').ClassName=='ViewportFrame')
assert(home:FindFirstChild('AvatarStatus').Text=='アバターを読み込み中…')
pendingTasks[1]()
assert(avatar.pivoted and avatar.Parent.Name=='AvatarWorld')
assert(home:FindFirstChild('AvatarStatus').Text=='あなたのRobloxアバター')
assert(requests==0 and not Config.ESP.Enabled and not Config.Silent.Enabled)
local visualOptions=visual:FindFirstChild('FeatureOptions')
local combatOptions=combatPage:FindFirstChild('FeatureOptions')
assert(not visualOptions.Visible and not combatOptions.Visible)
assert(visual:FindFirstChild('Enabled'):FindFirstChild('OptionsArrow').Text=='▶')
assert(combatPage:FindFirstChild('enabled'):FindFirstChild('OptionsArrow').Text=='▶')
assert(visual.Size[4]==190 and combatPage.Size[4]==134)
for _,node in ipairs(nodes) do
 if node.ClassName=='TextLabel' then assert(not string.find(node.Text,'Delta Suite',1,true)) end
end
visual:FindFirstChild('Enabled').MouseButton2Click:Fire()
assert(visualOptions.Visible and visual.Size[4]==890)
assert(visual:FindFirstChild('OptionsHint').Position.Y.Offset==visualOptions.Position.Y.Offset+visualOptions.Size[4])
assert(visual:FindFirstChild('Enabled'):FindFirstChild('OptionsArrow').Text=='▼')
assert(not combatOptions.Visible and requests==0 and not Config.ESP.Enabled)
combatPage:FindFirstChild('enabled').MouseButton2Click:Fire()
assert(combatOptions.Visible and combatPage.Size[4]==414)
assert(combatPage:FindFirstChild('OptionsHint').Position.Y.Offset==combatOptions.Position.Y.Offset+combatOptions.Size[4])
assert(combatPage:FindFirstChild('enabled'):FindFirstChild('OptionsArrow').Text=='▼')
assert(requests==0 and not Config.Silent.Enabled)
gui:FindFirstChild('ToggleOLO').Activated:Fire()
tabs:FindFirstChild('Visuals').Activated:Fire()
assert(panel.Visible and visual.Visible and not combatPage.Visible)
if '${first}'=='Combat' then combatPage:FindFirstChild('enabled').Activated:Fire() end
visual:FindFirstChild('Enabled').Activated:Fire()
render:Fire()
assert(Config.ESP.Enabled and requests==1)
assert(Config.Silent.Enabled==('${first}'=='Combat'))
for _,key in ipairs({'Highlights','HealthBar','Skeleton','Tracers','Arrows','TeamCheck',
 'NameLevel','HealthText','Distance','BountyStatus','WeaponFruit','ShowSafeZone'}) do
 local old=Config.ESP[key]
 visualOptions:FindFirstChild(key).Activated:Fire()
 assert(Config.ESP[key]==not old,key)
end
for _,expected in ipairs({'2D','Off','Corner'}) do
 visualOptions:FindFirstChild('Box').Activated:Fire(); assert(Config.ESP.Box==expected)
end
local distance=visualOptions:FindFirstChild('MaxDistance'):FindFirstChild('Value')
distance.focused=true; distance.Text='1750'; render:Fire(); assert(distance.Text=='1750')
distance.focused=false; distance.FocusLost:Fire(); assert(Config.ESP.MaxDistance==1750)
distance.Text='bad'; distance.FocusLost:Fire(); assert(distance.Text=='1750')
distance.Text='99999'; distance.FocusLost:Fire(); assert(Config.ESP.MaxDistance==20000)
distance.Text='0'; distance.FocusLost:Fire(); assert(Config.ESP.MaxDistance==250)
if not Config.Silent.Enabled then combatPage:FindFirstChild('enabled').Activated:Fire() end
assert(Config.Silent.Enabled and Config.ESP.Enabled and requests==1)
combatPage:FindFirstChild('enabled').Activated:Fire()
assert(not Config.Silent.Enabled and Config.ESP.Enabled)
local distanceBefore=Config.ESP.MaxDistance
visual:FindFirstChild('Enabled').MouseButton2Click:Fire()
combatPage:FindFirstChild('enabled').MouseButton2Click:Fire()
assert(not visualOptions.Visible and not combatOptions.Visible)
assert(visual:FindFirstChild('Enabled'):FindFirstChild('OptionsArrow').Text=='▶')
assert(combatPage:FindFirstChild('enabled'):FindFirstChild('OptionsArrow').Text=='▶')
assert(visual.Size[4]==190 and combatPage.Size[4]==134)
assert(Config.ESP.Enabled and not Config.Silent.Enabled and requests==1)
visual:FindFirstChild('Enabled').MouseButton2Click:Fire()
assert(visualOptions.Visible and Config.ESP.MaxDistance==distanceBefore)
combatPage:FindFirstChild('enabled').MouseButton2Click:Fire()
combatOptions:FindFirstChild('prediction').Activated:Fire()
assert(not Config.Silent.Prediction)
combatOptions:FindFirstChild('CombatSettings').Activated:Fire()
assert(shown and requests==1)
visual:FindFirstChild('Enabled').Activated:Fire()
assert(not Config.ESP.Enabled and not Config.Silent.Enabled)
local configPage=body:FindFirstChild('Settings')
local saveConfig=configPage:FindFirstChild('SaveConfig')
local loadConfig=configPage:FindFirstChild('LoadConfig')
local configStatus=configPage:FindFirstChild('ConfigStatus')
-- Save complete settings and positions, then change and restore them.
Config.Silent.Mode='Hold'; Config.Silent.Enabled=true; Config.Silent.Prediction=false
Config.ESP.Enabled=true; Config.ESP.Box='2D'; Config.ESP.MaxDistance=3250
panel.Position=UDim2.fromOffset(100,120)
local launcher=gui:FindFirstChild('ToggleOLO')
launcher.Position=UDim2.fromOffset(12,12)
saveConfig.Activated:Fire()
assert(stored['OLO-config-12345.json'] and string.find(configStatus.Text,'ファイルに保存',1,true))
Config.Silent.Enabled=false; Config.Silent.Prediction=true; Config.Silent.Mode='Always'
Config.ESP.Enabled=false; Config.ESP.Box='Off'; Config.ESP.MaxDistance=500
panel.Position=UDim2.fromOffset(0,0)
loadConfig.Activated:Fire()
assert(Config.Silent.Enabled and not Config.Silent.Prediction and Config.Silent.Mode=='Hold')
assert(Config.ESP.Enabled and Config.ESP.Box=='2D' and Config.ESP.MaxDistance==3250)
assert(panel.Position.X.Offset==100 and panel.Position.Y.Offset==120)
-- Malformed/account-mismatched files leave the current settings untouched.
local savedText=stored['OLO-config-12345.json']
stored['OLO-config-12345.json']='broken'
loadConfig.Activated:Fire(); assert(not string.find(configStatus.Text,'読み込みました',1,true))
assert(Config.ESP.MaxDistance==3250)
encodedValues[tonumber(savedText)].userId=999
stored['OLO-config-12345.json']=savedText
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
encodedValues[tonumber(savedText)].userId=12345
-- Filesystem failure is reported, and unsupported filesystems use session storage.
shared.writefile=function() error('disk full') end
saveConfig.Activated:Fire(); assert(string.find(configStatus.Text,'disk full',1,true))
shared.writefile=nil; shared.readfile=nil
saveConfig.Activated:Fire(); assert(string.find(configStatus.Text,'セッション内',1,true))
Config.ESP.MaxDistance=500
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
local handle=panel:FindFirstChild('Header'):FindFirstChild('DragHandle')
local function mouse(kind,x,y) return {UserInputType=kind,Position={X=x,Y=y}} end
local function dragFrom(handle,x,y,toX,toY)
 handle.InputBegan:Fire(mouse('MouseButton1',x,y))
 inputService.InputChanged:Fire(mouse('MouseMovement',toX,toY))
 inputService.InputEnded:Fire(mouse('MouseButton1',toX,toY))
end
local visible=panel.Visible
-- Dragging the launcher must not toggle the window on release.
dragFrom(launcher,20,20,120,100)
assert(launcher.Position.X.Offset==112 and launcher.Position.Y.Offset==92)
launcher.Activated:Fire(); assert(panel.Visible==visible)
-- A subsequent small click still toggles normally.
dragFrom(launcher,120,100,122,101)
launcher.Activated:Fire(); assert(panel.Visible~=visible)
local left,top=panel.Position.X.Offset,panel.Position.Y.Offset
dragFrom(handle,40,100,140,180)
assert(panel.Position.X.Offset==left+100 and panel.Position.Y.Offset==top+80)
-- Dragging outside the viewport keeps each target reachable.
dragFrom(handle,0,0,9999,9999)
assert(panel.Position.X.Offset==gui.AbsoluteSize.X-panel.AbsoluteSize.X)
assert(panel.Position.Y.Offset==gui.AbsoluteSize.Y-panel.AbsoluteSize.Y)
dragFrom(launcher,0,0,-9999,-9999)
assert(launcher.Position.X.Offset==0 and launcher.Position.Y.Offset==0)
handle.InputBegan:Fire(mouse('MouseButton1',0,0))
inputService.WindowFocusReleased:Fire()
local saved=panel.Position
inputService.InputChanged:Fire(mouse('MouseMovement',10,10)); assert(panel.Position==saved)
gui:Destroy(); assert(not alive)
inputService.InputChanged:Fire(mouse('MouseMovement',100,100)); assert(panel.Position==saved)
-- Avatar fetch failures remain a visible message, and late completions clean up.
avatarFail=true; runMain(); pendingTasks[2]()
local second=playerGui:FindFirstChild('OLO')
assert(string.find(second:FindFirstChild('Window'):FindFirstChild('Content'):FindFirstChild('Home'):FindFirstChild('AvatarStatus').Text,'取得できません',1,true))
avatarFail=false; runMain()
local third=playerGui:FindFirstChild('OLO'); third:Destroy(); pendingTasks[3]()
assert(avatar.destroyed)
return true
`);
  });
}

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
