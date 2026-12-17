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


const macroFixture = `
local function signal()
 local callbacks={}
 return {Connect=function(_,fn) local slot={fn=fn}; table.insert(callbacks,slot); return {Disconnect=function() slot.fn=nil end} end,
 Fire=function(_,...) for _,slot in ipairs(callbacks) do if slot.fn then slot.fn(...) end end end}
end
local Enum={KeyCode=setmetatable({},{__index=function(_,key) if key=='InvalidKey' then error('invalid enum') end; return key end}),UserInputType={Keyboard='Keyboard'}}
local focused,typing=true,false
local inputService={InputBegan=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function() return typing end}
local gui={Destroying=signal()}
local aim={alive=true}
local aimConnections={}
local runService={RenderStepped=signal()}
local busyValue,stunValue=false,0
local tracks={}
local humanoid={Health=100,FindFirstChildOfClass=function() return {GetPlayingAnimationTracks=function() return tracks end} end}
Enum.AnimationPriority={Action={Value=2}}
local castNodes={Busy={IsA=function(_,class) return class=='BoolValue' end},Stun={IsA=function(_,class) return class=='NumberValue' end}}
local players={LocalPlayer={CharacterRemoving=signal(),Character={FindFirstChildOfClass=function() return humanoid end}}}
local backpackTools, equippedTools={},{}
local backpack={GetChildren=function() return backpackTools end}
local character=players.LocalPlayer.Character
character.FindFirstChild=function(_,name)
 if name=='Busy' then castNodes.Busy.Value=busyValue; return castNodes.Busy end
 if name=='Stun' then castNodes.Stun.Value=stunValue; return castNodes.Stun end
end
character.GetChildren=function() return equippedTools end
players.LocalPlayer.FindFirstChildOfClass=function(_,class) if class=='Backpack' then return backpack end end
local equipDenied=false
humanoid.EquipTool=function(_,tool)
 if equipDenied then error('equip denied') end
 for _,old in ipairs(equippedTools) do old.Parent=backpack; table.insert(backpackTools,old) end
 equippedTools={tool}; tool.Parent=character
 for i=#backpackTools,1,-1 do if backpackTools[i]==tool then table.remove(backpackTools,i) end end
end
local function weapon(kind,attribute)
 local tool={ToolTip=kind,Parent=backpack}
 tool.IsA=function(_,class) return class=='Tool' end
 tool.GetAttribute=function() return attribute end
 table.insert(backpackTools,tool); return tool
end
local localSettings={}
local events={}
local failInput=false
local game={GetService=function() return {SendKeyEvent=function(_,down,key)
 if failInput then error('denied') end
 table.insert(events,{Key=key,Down=down})
end} end}
local function warn() end
`;
const utilityController = between(main, '-- Utility controller:', '-- End Utility controller.').replace('-- Utility controller: independent of combat and macro activation.', '');
const utilityFixture = macroFixture + `
local macro={}
localSettings.Fly={Enabled=false}; localSettings.AutoFollow={Enabled=false}
local vectorMeta={__add=function(a,b) return {X=a.X+b.X,Y=a.Y+b.Y,Z=a.Z+b.Z} end}
local Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},vectorMeta) end}
local root={Position=Vector3.new(4,3,8),Size=Vector3.new(2,2,1),CFrame=Vector3.new(4,-8,8)}
humanoid.HipHeight=2
local attrs={RaceEnergy=0,RaceTransformed=false}
character.GetAttribute=function(_,name) return attrs[name] end
local findChild=character.FindFirstChild
local hasBuso=false
character.FindFirstChild=function(self,name)
 if name=='HumanoidRootPart' then return root end
 if name=='HasBuso' and hasBuso then return {} end
 return findChild(self,name)
end
humanoid.Parent=character; humanoid.WalkSpeed=24
local speedChanged=signal()
humanoid.GetPropertyChangedSignal=function(_,name) assert(name=='WalkSpeed'); return speedChanged end
Enum.HumanoidStateType={Swimming="Swimming",GettingUp="GettingUp"}
local swimmingEnabled,humanoidState=true,"Running"
humanoid.GetStateEnabled=function() return swimmingEnabled end
humanoid.SetStateEnabled=function(_,state,value) assert(state=="Swimming"); swimmingEnabled=value end
humanoid.GetState=function() return humanoidState end
humanoid.ChangeState=function(_,state) humanoidState=state end
local waterHit=nil
local waterBase,waterPlane=nil,nil
local map={FindFirstChild=function(_,name) assert(name=="WaterBase-Plane"); return waterPlane end}
local workspace={FindFirstChild=function(_,name) if name=="Map" then return map end; assert(name=="WaterBase"); return waterBase end, Raycast=function(_,origin,direction,params)
 assert(not params.IgnoreWater and params.FilterDescendantsInstances[1]==character)
 return waterHit
end}
local function ocean()
 return {Parent=map,Size=Vector3.new(1000,80,1000),CanCollide=false,
 IsA=function(_,class) return class=='BasePart' end,
 CFrame={PointToObjectSpace=function(_,p) return Vector3.new(p.X,p.Y+40,p.Z) end,
 PointToWorldSpace=function(_,p) return Vector3.new(p.X,p.Y-40,p.Z) end}}
end
local RaycastParams={new=function() return {} end}
Enum.Material={Water='Water',Air='Air'}; Enum.RaycastFilterType={Exclude='Exclude'}
local Instance={new=function()
 return {Destroy=function(self) self.destroyed=true end}
end}
local calls,queue={},{}
local task={spawn=function(fn) table.insert(queue,fn) end}
local function flush() local work=queue; queue={}; for _,fn in ipairs(work) do fn() end end
local remotes={CommF_={InvokeServer=function(_,command) table.insert(calls,command); hasBuso=true end},
 CommE={FireServer=function(_,command) table.insert(calls,command) end}}
local remoteFolder={FindFirstChild=function(_,name) return remotes[name] end}
local originalService=game.GetService
local inputFails=false
local yRelease=0
local gameInput={SendKeyEvent=function(_,down,key)
 assert(key=='Y' and macro.SuppressBind)
 if not down then yRelease+=1 end
 if inputFails and down then error('input blocked') end
 table.insert(events,{Key=key,Down=down})
end}
game.GetService=function(self,name)
 if name=='ReplicatedStorage' then return {FindFirstChild=function() return remoteFolder end} end
 if name=='VirtualInputManager' then return gameInput end
 return originalService(self,name)
end
`;


const visualUtilityFixture = utilityFixture + `
local function visualNode(class,name,properties)
 local values=properties or {}; values.Name=name
 local signals={}
 local node={DescendantAdded=signal(),Children={}}
 function node:IsA(wanted) return wanted==class or wanted=='BasePart' and class=='Part' or wanted=='PostEffect' and class=='BloomEffect' end
 function node:GetDescendants() return table.clone(self.Children) end
 function node:GetPropertyChangedSignal(key) signals[key]=signals[key] or signal(); return signals[key] end
 function node:Add(child) table.insert(self.Children,child); self.DescendantAdded:Fire(child) end
 return setmetatable(node,{__index=values,__newindex=function(_,key,value)
  local old=values[key]; values[key]=value; if old~=value and signals[key] then signals[key]:Fire() end
 end})
end
local lighting=visualNode('Lighting','Lighting',{GlobalShadows=true})
local world=visualNode('Workspace','Workspace')
workspace.DescendantAdded=world.DescendantAdded
workspace.GetDescendants=function() return world:GetDescendants() end
local localTree=visualNode('Player','LocalPlayer')
players.LocalPlayer.DescendantAdded=localTree.DescendantAdded
players.LocalPlayer.GetDescendants=function() return localTree:GetDescendants() end
local shakeScript=visualNode('LocalScript','CameraShake',{Disabled=false})
local disabledShake=visualNode('LocalScript','ScreenShake',{Disabled=true})
local cameraScript=visualNode('LocalScript','Camera',{Disabled=false})
localTree:Add(shakeScript); localTree:Add(disabledShake); localTree:Add(cameraScript)
local particle=visualNode('ParticleEmitter','Dust',{Enabled=true})
local trail=visualNode('Trail','Trail',{Enabled=false})
local part=visualNode('Part','Island',{CastShadow=true,CanCollide=true,Transparency=0})
world:Add(particle); world:Add(trail); world:Add(part)
local bloom=visualNode('BloomEffect','Bloom',{Enabled=true}); lighting:Add(bloom)
local shaker={_running=true,Stops=0,Starts=0}
function shaker:Stop() self.Stops+=1; self._running=false end
function shaker:Start() self.Starts+=1; self._running=true end
local cameraModule=visualNode('ModuleScript','CameraShaker')
local moduleAvailable=true
local utilFolder={FindFirstChild=function(_,name) return moduleAvailable and name=='CameraShaker' and cameraModule or nil end}
local service=game.GetService
local moduleFail=false
local function require(module) assert(module==cameraModule); if moduleFail then error('module unavailable') end; return shaker end
game.GetService=function(self,name)
 if name=='Lighting' then return lighting end
 if name=='ReplicatedStorage' then return {FindFirstChild=function(_,key) if key=='Util' then return utilFolder end; return remoteFolder end} end
 return service(self,name)
end
`;

const extrasController = between(main, '-- Extras controller:', '-- End Extras controller.').replace('-- Extras controller: custom crosshair and attributed player kills.', '');
const extrasFixture = macroFixture + `
localSettings.AutoEZ={Enabled=false}
local roster={players.LocalPlayer}
players.GetPlayers=function() return roster end
local playerGui={}
local UDim2={new=function(...) return {...} end,fromOffset=function(...) return {...} end}
local Color3={fromRGB=function(...) return {...} end}
Enum.ZIndexBehavior={Sibling='Sibling'}; Enum.ChatVersion={TextChatService='TextChatService'}
local created={}
local function create(class,parent,props)
 props.ClassName=class; props.Parent=parent
 props.Destroy=function(self) self.destroyed=true end
 table.insert(created,props); return props
end
local queue,messages={},{}
local task={spawn=function(fn) table.insert(queue,fn) end}
local function flush() local work=queue; queue={}; for _,fn in ipairs(work) do fn() end end
local failChat=false
local channel={SendAsync=function(_,message) if failChat then error('chat denied') end; table.insert(messages,message) end}
local channels={FindFirstChild=function(_,name) assert(name=='RBXGeneral'); return channel end}
local chat={ChatVersion='TextChatService',FindFirstChild=function() return channels end}
local legacy={FireServer=function(_,text,destination) assert(destination=='All'); table.insert(messages,text) end}
local legacyFolder={FindFirstChild=function() return legacy end}
game.GetService=function(_,name)
 if name=='TextChatService' then return chat end
 if name=='ReplicatedStorage' then return {FindFirstChild=function() return legacyFolder end} end
 error(name)
end
local function victim(health,killer)
 local tag={Value=killer,IsA=function(_,class) return class=='ObjectValue' end}
 local hum={Health=health,FindFirstChild=function(_,name) if name=='creator' and tag.Value then return tag end end}
 local char={FindFirstChildOfClass=function() return hum end,FindFirstChild=function() end}
 local p={Character=char}; table.insert(roster,p); return p,hum,tag
end
`;

test('Utility: Auto PvP detects disabled indicator, throttles, and stops when enabled', async () => {
 await checkLuau('auto-pvp', utilityFixture + `
local disabled={Visible=true,Parent={}}
local mainGui={FindFirstChild=function(_,name) assert(name=='PvpDisabled'); return disabled end}
local playerGui={FindFirstChild=function(_,name) assert(name=='Main'); return mainGui end}
remotes.CommF_.InvokeServer=function(_,command) table.insert(calls,command) end
` + utilityController + `
assert(localSettings.Utility.AutoPvP==false)
localSettings.Utility.AutoPvP=true
utility.Update(0.1); flush(); assert(#calls==1 and calls[1]=='EnablePvp')
utility.Update(4.8); flush(); assert(#calls==1)
utility.Update(0.3); flush(); assert(#calls==2)
disabled.Visible=false; utility.Update(10); flush(); assert(#calls==2)
disabled.Visible=true; utility.Update(0.1); localSettings.Utility.AutoPvP=false; flush(); assert(#calls==2)
localSettings.Utility.AutoPvP=true; utility.Update(5); typing=true; flush(); assert(#calls==2)
typing=false; macro.Running={}; utility.Update(5); flush(); assert(#calls==2)
macro.Running=nil; focused=false; utility.Update(5); flush(); assert(#calls==2)
focused=true; utility.Update(5); gui.Destroying:Fire(); flush(); assert(#calls==2)
return true
`);
});

test('Utility: Auto PvP accepts old settings and rejects malformed new state', async () => {
 await checkLuau('auto-pvp-validation', utilityFixture + utilityController + `
local old=utility.Defaults(); old.AutoPvP=nil; assert(utility.Valid(old))
old.AutoPvP='yes'; assert(not utility.Valid(old)); old.AutoPvP=true; assert(utility.Valid(old))
return true
`);
});

test('Crosshair: defaults, integer limits and finite color validation', async () => {
 await checkLuau('crosshair-validation', extrasFixture + extrasController + `
assert(extras.Valid(localSettings.Crosshair) and not localSettings.Crosshair.Enabled)
for key,range in pairs(extras.Fields) do
 local state=extras.Defaults(); state[key]=range[1]; assert(extras.Valid(state))
 state[key]=range[2]; assert(extras.Valid(state))
 for _,bad in ipairs({range[1]-1,range[2]+1,0/0,math.huge,'5',1.5}) do state[key]=bad; assert(not extras.Valid(state)) end
end
local state=extras.Defaults(); state.Dot='yes'; assert(not extras.Valid(state))
return true
`);
});

test('Crosshair: live geometry, RGB, opacity, dot, disable and unload cleanup', async () => {
 await checkLuau('crosshair-render', extrasFixture + extrasController + `
extras.Draw(); assert(not extras.Overlay)
local state=localSettings.Crosshair; state.Enabled=true; extras.Draw()
assert(#created==6 and extras.Overlay.IgnoreGuiInset)
assert(extras.Parts.Left.Position[2]==-12 and extras.Parts.Top.Size[2]==8)
state.Length=20; state.Gap=0; state.Thickness=4; state.Red=123; state.Opacity=50; state.Dot=false
extras.Draw(); assert(#created==6 and extras.Parts.Right.Position[2]==0)
assert(extras.Parts.Left.Size[1]==20 and extras.Parts.Left.Size[2]==4)
assert(extras.Parts.Left.BackgroundColor3[1]==123 and extras.Parts.Left.BackgroundTransparency==0.5)
assert(not extras.Parts.Dot.Visible)
state.Enabled=false; extras.Draw(); assert(not extras.Overlay.Enabled)
state.Enabled=true; extras.Draw(); local overlay=extras.Overlay
assert(overlay.Enabled); gui.Destroying:Fire(); assert(overlay.destroyed and not extras.Alive)
return true
`);
});

test('Auto EZ: only attributed player kills send once; self, NPC and other kills ignored', async () => {
 await checkLuau('auto-ez-attribution', extrasFixture + extrasController + `
local _,hum,tag=victim(100,players.LocalPlayer)
local _,other=victim(100,{})
local _,unattributed=victim(100,nil)
local _,alreadyDead=victim(0,players.LocalPlayer)
localSettings.AutoEZ.Enabled=true; extras.Kills()
hum.Health=0; other.Health=0; unattributed.Health=0
extras.Kills(); extras.Kills(); flush(); assert(#messages==1 and messages[1]=='EZ')
extras.Clock=4; extras.Kills(); flush(); assert(#messages==1)
-- Empty ObjectValue tags during a local respawn are never attribution.
local emptyTag={Value=nil,IsA=function() return true end}
local emptyHum={FindFirstChild=function() return emptyTag end}
local emptyChar={FindFirstChild=function() end}
players.LocalPlayer.Character=nil
assert(not extras.IsLocalKiller(emptyHum,emptyChar))
extras.Kills(); flush(); assert(#messages==1)
return true
`);
});

test('Auto EZ: respawns and joins rearm detection without replaying old deaths', async () => {
 await checkLuau('auto-ez-respawn', extrasFixture + extrasController + `
localSettings.AutoEZ.Enabled=true
local p,hum=victim(100,players.LocalPlayer); extras.Kills(); hum.Health=0; extras.Kills(); flush()
assert(#messages==1)
extras.Clock=4
local newPlayer,newHum=victim(100,players.LocalPlayer); p.Character=newPlayer.Character; roster={players.LocalPlayer,p}
extras.Kills(); newHum.Health=0; extras.Kills(); flush(); assert(#messages==2)
roster={players.LocalPlayer}; extras.Kills(); assert(not next(extras.Seen))
return true
`);
});

test('Auto EZ: modern and legacy chat, rate limit, failures and queued cancellation', async () => {
 await checkLuau('auto-ez-chat', extrasFixture + extrasController + `
localSettings.AutoEZ.Enabled=true; extras.SendEZ(); extras.SendEZ(); flush(); assert(#messages==1)
extras.Clock=4; chat.ChatVersion='LegacyChatService'; extras.SendEZ(); flush(); assert(#messages==2)
chat.ChatVersion='TextChatService'; failChat=true; extras.Clock=8; extras.SendEZ(); flush()
assert(#messages==2 and extras.Status~='Ready')
failChat=false; extras.Clock=12; extras.SendEZ(); localSettings.AutoEZ.Enabled=false; flush(); assert(#messages==2)
localSettings.AutoEZ.Enabled=true; extras.Clock=16; extras.SendEZ(); gui.Destroying:Fire(); flush(); assert(#messages==2)
return true
`);
});

test('Utility: visual settings default off, validate booleans and accept legacy files', async () => {
 await checkLuau('visual-settings', utilityFixture + utilityController + `
for _,key in ipairs({'NoCameraShake'}) do
 assert(localSettings.Utility[key]==false)
 localSettings.Utility[key]=nil; assert(utility.Valid(localSettings.Utility))
 for _,bad in ipairs({'true',0,{}}) do localSettings.Utility[key]=bad; assert(not utility.Valid(localSettings.Utility)) end
 localSettings.Utility[key]=true; assert(utility.Valid(localSettings.Utility))
end
return true
`);
});

test('Utility: camera shake scripts and module stop, reapply, and restore without disabling camera control', async () => {
 await checkLuau('camera-shake', visualUtilityFixture + utilityController + `
localSettings.Utility.NoCameraShake=true; utility.Update(0); flush()
assert(shakeScript.Disabled and disabledShake.Disabled and not cameraScript.Disabled)
assert(shaker.Stops==1 and not shaker._running and particle.Enabled)
shakeScript.Disabled=false; assert(shakeScript.Disabled)
local late=visualNode('LocalScript','Camera_Shake',{Disabled=false}); world:Add(late); assert(late.Disabled)
shaker._running=true; utility.Update(0.01); assert(not shaker._running and shaker.Stops==2)
localSettings.Utility.NoCameraShake=false; utility.Update(0)
assert(not shakeScript.Disabled and disabledShake.Disabled and not late.Disabled)
assert(shaker.Starts==1 and shaker._running)
shakeScript.Disabled=false; assert(not shakeScript.Disabled)
return true
`);
});

test('Utility: camera module late availability, failed require and cancellation after disabling', async () => {
 await checkLuau('camera-retry', visualUtilityFixture + utilityController + `
moduleAvailable=false; localSettings.Utility.NoCameraShake=true; utility.Update(0); flush(); assert(shaker.Stops==0)
moduleAvailable=true; moduleFail=true; utility.Update(1); flush(); assert(shaker.Stops==0)
moduleFail=false; utility.Update(1); localSettings.Utility.NoCameraShake=false; utility.Update(0); flush()
assert(shaker.Stops==0 and not shakeScript.Disabled)
shaker._running=false; localSettings.Utility.NoCameraShake=true; utility.Update(1); flush()
assert(shaker.Stops==1); localSettings.Utility.NoCameraShake=false; utility.Update(0); assert(shaker.Starts==0)
return true
`);
});

test('Utility: removed fast mode settings cannot change rendering', async () => {
 await checkLuau('removed-fast-mode', visualUtilityFixture + utilityController + `
assert(localSettings.Utility.FastMode==nil)
localSettings.Utility.FastMode=true; utility.Update(0)
assert(lighting.GlobalShadows and particle.Enabled and bloom.Enabled and part.CastShadow)
local late=visualNode('ParticleEmitter','Late',{Enabled=true}); world:Add(late); assert(late.Enabled)
assert(not utility.FastModeState)
return true
`);
});

test('Visual: camera shake survives missing characters and unloads cleanly', async () => {
 await checkLuau('visual-lifecycle', visualUtilityFixture + utilityController + `
localSettings.Utility.NoCameraShake=true; utility.Update(0); flush()
assert(shakeScript.Disabled and particle.Enabled)
players.LocalPlayer.Character=nil; local mode=utility.ShakeMode; utility.Update(0)
assert(utility.ShakeMode==mode and shakeScript.Disabled and particle.Enabled)
localSettings.Utility.NoCameraShake=false; utility.Update(0)
assert(not shakeScript.Disabled and particle.Enabled)
localSettings.Utility.NoCameraShake=true; utility.Update(0); flush()
gui.Destroying:Fire()
assert(not shakeScript.Disabled and particle.Enabled and lighting.GlobalShadows)
utility.Update(1); flush(); assert(not utility.ShakeMode and not utility.FastModeState)
local late=visualNode('LocalScript','CameraShake',{Disabled=false}); world:Add(late); assert(not late.Disabled)
return true
`);
});

test('Utility: defaults, finite speed limits and strict option validation', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
assert(utility.Valid(localSettings.Utility) and localSettings.Utility.Speed==16)
for _,key in ipairs({'WalkOnWater','AutoHaki','AutoV3','AutoV4','WalkSpeed'}) do
 assert(localSettings.Utility[key]==false)
 localSettings.Utility[key]='yes'; assert(not utility.Valid(localSettings.Utility)); localSettings.Utility[key]=false
end
for _,bad in ipairs({0,401,0/0,math.huge,'16'}) do localSettings.Utility.Speed=bad; assert(not utility.Valid(localSettings.Utility)) end
localSettings.Utility.Speed=400; assert(utility.Valid(localSettings.Utility))
return true
`);
});

test('Utility: walk speed updates, restores baseline and follows respawns', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
local state=localSettings.Utility
state.WalkSpeed=true; state.Speed=100; utility.Update(0.1); assert(humanoid.WalkSpeed==100)
state.Speed=400; utility.Update(0.1); assert(humanoid.WalkSpeed==400)
humanoid.WalkSpeed=32; utility.Update(0.1); assert(humanoid.WalkSpeed==400)
state.WalkSpeed=false; utility.Update(0.1); assert(humanoid.WalkSpeed==32)
state.WalkSpeed=true; utility.Update(0.1); humanoid.Health=0; utility.Update(0.1); assert(humanoid.WalkSpeed==32)
humanoid.Health=100; utility.Update(0.1); assert(humanoid.WalkSpeed==400)
players.LocalPlayer.CharacterRemoving:Fire(); assert(humanoid.WalkSpeed==32)
utility.Update(0.1); gui.Destroying:Fire(); assert(humanoid.WalkSpeed==32 and not utility.Alive)
return true
`);
});

test('Utility: immediate speed resets and listener cleanup', async () => {
 await checkLuau('utility-speed-reset', utilityFixture + utilityController + `
local speed=humanoid.WalkSpeed; humanoid.WalkSpeed=nil
setmetatable(humanoid,{__index=function(_,key) if key=='WalkSpeed' then return speed end end,
 __newindex=function(self,key,value) if key=='WalkSpeed' then speed=value; speedChanged:Fire() else rawset(self,key,value) end end})
local state=localSettings.Utility; state.WalkSpeed=true; state.Speed=100; utility.Update(0.1)
humanoid.WalkSpeed=16; assert(humanoid.WalkSpeed==100 and utility.OriginalSpeed==16)
state.Speed=400; utility.Update(0.1); assert(humanoid.WalkSpeed==400)
state.WalkSpeed=false; utility.Update(0.1); assert(humanoid.WalkSpeed==16 and not utility.SpeedConnection)
humanoid.WalkSpeed=20; assert(humanoid.WalkSpeed==20)
state.WalkSpeed=true; utility.Update(0.1); players.LocalPlayer.CharacterRemoving:Fire()
assert(humanoid.WalkSpeed==20 and not utility.SpeedConnection)
humanoid.WalkSpeed=24; assert(humanoid.WalkSpeed==24)
return true
`);
});

test('Utility: grounded speed preserves vertical motion and respects movement conflicts', async () => {
 await checkLuau('utility-speed-motion', utilityFixture + utilityController + `
local state=localSettings.Utility; state.WalkSpeed=true; state.Speed=100
humanoid.MoveDirection={X=0.6,Z=0.8,Magnitude=1}; humanoid.FloorMaterial='Ground'
root.AssemblyLinearVelocity=Vector3.new(1,7,2); utility.Update(0.1)
assert(root.AssemblyLinearVelocity.X==60 and root.AssemblyLinearVelocity.Z==80 and root.AssemblyLinearVelocity.Y==7)
local function unchanged() local before=root.AssemblyLinearVelocity; utility.Update(0.1); assert(root.AssemblyLinearVelocity==before) end
busyValue=true; unchanged(); busyValue=false
stunValue=1; unchanged(); stunValue=0
humanoid.FloorMaterial='Air'; unchanged(); humanoid.FloorMaterial='Ground'
humanoid.Sit=true; unchanged(); humanoid.Sit=false
humanoid.PlatformStand=true; unchanged(); humanoid.PlatformStand=false
localSettings.Fly.Enabled=true; unchanged(); localSettings.Fly.Enabled=false
localSettings.AutoFollow.Enabled=true; unchanged(); localSettings.AutoFollow.Enabled=false
typing=true; unchanged(); typing=false
focused=false; unchanged(); focused=true
humanoid.MoveDirection={Magnitude=0}; unchanged()
state.WalkSpeed=false; unchanged()
return true
`);
});

test('Utility: water platform follows water only and cleans up for movement conflicts', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.WalkOnWater=true
utility.Update(0.1); assert(not utility.Platform)
waterHit={Material='Water',Position={Y=0}}; utility.Update(0.1)
local platform=utility.Platform
assert(platform and platform.Anchored and platform.CanCollide and not platform.CanQuery)
assert(platform.Position.Y==-0.5 and platform.Position.X==4)
root.Position=Vector3.new(10,3,8); utility.Update(0.1); assert(utility.Platform==platform and platform.Position.X==10)
waterHit.Material='Ground'; utility.Update(0.1); assert(platform.destroyed and not utility.Platform)
waterHit.Material='Water'; utility.Update(0.1); localSettings.Fly.Enabled=true; utility.Update(0.1); assert(not utility.Platform)
localSettings.Fly.Enabled=false; localSettings.AutoFollow.Enabled=true; utility.Update(0.1); assert(not utility.Platform)
localSettings.AutoFollow.Enabled=false; utility.Update(0.1); assert(utility.Platform)
localSettings.Utility.WalkOnWater=false; utility.Update(0.1); assert(not utility.Platform)
return true
`);
});

test('Utility: WaterBase ocean works without a terrain ray hit and respects its bounds', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.WalkOnWater=true
waterBase={Parent=workspace,Size=Vector3.new(100,2,100),IsA=function(_,class) return class=='BasePart' end,
 CFrame={PointToObjectSpace=function(_,point) return point end,PointToWorldSpace=function(_,point) return point end}}
utility.Update(0.1); assert(utility.Platform and utility.Platform.Position.Y==0.5)
assert(not swimmingEnabled)
root.Position=Vector3.new(60,3,8); utility.Update(0.1); assert(not utility.Platform and swimmingEnabled)
root.Position=Vector3.new(4,3,8); waterHit={Material='Ground',Position={Y=2}}
utility.Update(0.1); assert(not utility.Platform)
waterHit=nil; utility.Update(0.1); assert(utility.Platform)
waterBase.Parent=nil; waterBase=nil; utility.Update(0.1); assert(not utility.Platform and swimmingEnabled)
return true
`);
});

test('Utility: water walking exits swimming and restores original state on disable and respawn', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.WalkOnWater=true
root.Position=Vector3.new(4,-8,8); humanoidState='Swimming'
waterHit={Material='Water',Position={Y=0}}
utility.Update(0.1); assert(utility.Platform and not swimmingEnabled and humanoidState=='GettingUp')
assert(root.CFrame.Y==3)
localSettings.Utility.WalkOnWater=false; utility.Update(0.1); assert(swimmingEnabled and not utility.Platform)
swimmingEnabled=false; localSettings.Utility.WalkOnWater=true; utility.Update(0.1)
players.LocalPlayer.CharacterRemoving:Fire(); assert(not swimmingEnabled and not utility.Platform)
swimmingEnabled=true; utility.Update(0.1); gui.Destroying:Fire(); assert(swimmingEnabled and not utility.Platform)
return true
`);
});

test('Utility: water platforms stay near the surface rather than catching high falls', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.WalkOnWater=true; waterHit={Material='Water',Position={Y=0}}
root.Position=Vector3.new(4,100,8); utility.Update(0.1); assert(not utility.Platform)
root.Position=Vector3.new(4,3,8); utility.Update(0.1); assert(utility.Platform)
root.Position=Vector3.new(4,-80,8); utility.Update(0.1); assert(not utility.Platform and swimmingEnabled)
return true
`);
});

test('Utility: Map WaterBase-Plane uses expanded ocean height and preserves horizontal size', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
waterPlane=ocean()

localSettings.Utility.WalkOnWater=true
utility.Update(0.1)
assert(utility.Platform and utility.Platform.Position.Y==15.5)
assert(waterPlane.Size.Y==112 and waterPlane.Size.X==1000 and waterPlane.Size.Z==1000 and waterPlane.CanCollide)
assert(utility.OceanSize.Y==80)
utility.Update(0.1); assert(utility.OceanSize.Y==80)
localSettings.Utility.WalkOnWater=false; utility.Update(0.1)
assert(waterPlane.Size.Y==80 and not waterPlane.CanCollide and not utility.Platform and swimmingEnabled)
return true
`);
});

test('Utility: custom ocean swimming lifts submerged root even without Swimming state', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
waterPlane=ocean()

localSettings.Utility.WalkOnWater=true
root.Position=Vector3.new(4,-8,8); root.CFrame=Vector3.new(4,-8,8)
utility.Update(0.1)
assert(root.CFrame.Y==19 and humanoidState=='GettingUp' and not swimmingEnabled)
return true
`);
});

test('Utility: ocean geometry restores for Fly, Auto Follow, death and lifecycle cleanup', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
waterPlane=ocean()

localSettings.Utility.WalkOnWater=true
utility.Update(0.1); localSettings.Fly.Enabled=true; utility.Update(0.1); assert(waterPlane.Size.Y==80 and not waterPlane.CanCollide)
localSettings.Fly.Enabled=false; utility.Update(0.1); localSettings.AutoFollow.Enabled=true; utility.Update(0.1); assert(waterPlane.Size.Y==80)
localSettings.AutoFollow.Enabled=false; utility.Update(0.1); humanoid.Health=0; utility.Update(0.1); assert(waterPlane.Size.Y==80)
humanoid.Health=100; utility.Update(0.1); players.LocalPlayer.CharacterRemoving:Fire(); assert(waterPlane.Size.Y==80)
utility.Update(0.1); gui.Destroying:Fire(); assert(waterPlane.Size.Y==80 and not waterPlane.CanCollide)
return true
`);
});

test('Utility: ocean detection does not expand through ground or outside ocean bounds', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
waterPlane=ocean()

localSettings.Utility.WalkOnWater=true
waterHit={Material='Ground',Position={Y=20}}; utility.Update(0.1); assert(not utility.Platform and waterPlane.Size.Y==80)
waterHit=nil; root.Position=Vector3.new(600,3,8); utility.Update(0.1); assert(not utility.Platform and waterPlane.Size.Y==80)
return true
`);
});

test('Utility: replacing ocean plane restores the original and snapshots the new plane', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
waterPlane=ocean()

localSettings.Utility.WalkOnWater=true; utility.Update(0.1)
local previous=waterPlane; waterPlane=ocean(); waterPlane.Size=Vector3.new(800,90,900); waterPlane.CanCollide=true
utility.Update(0.1)
assert(previous.Size.Y==80 and not previous.CanCollide)
assert(waterPlane.Size.Y==112 and waterPlane.Size.X==800 and waterPlane.Size.Z==900)
localSettings.Utility.WalkOnWater=false; utility.Update(0.1)
assert(waterPlane.Size.Y==90 and waterPlane.CanCollide)
return true
`);
});

test('Utility: Haki and V3 use independent throttled requests without toggling active Haki', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
local state=localSettings.Utility; state.AutoHaki=true; state.AutoV3=true
utility.Update(0.1); utility.Update(10); assert(#queue==2); flush()
assert(#calls==2 and calls[1]=='Buso' and calls[2]=='ActivateAbility')
utility.Update(0.1); flush(); assert(#calls==3 and calls[3]=='ActivateAbility')
utility.Update(0.1); flush(); assert(#calls==3)
hasBuso=false; utility.Update(5); flush(); assert(#calls==5)
return true
`);
});

test('Utility: V4 requires full meter, skips transformed state and releases Y on failure', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.AutoV4=true
utility.Update(0.1); flush(); assert(#events==0)
attrs.RaceEnergy=1; attrs.RaceTransformed=true; utility.Update(0.1); flush(); assert(#events==0)
attrs.RaceTransformed=false; utility.Update(0.1); flush()
assert(#events==2 and events[1].Down and not events[2].Down and not macro.SuppressBind)
utility.Update(0.1); flush(); assert(#events==2)
inputFails=true; utility.Update(2); flush(); assert(yRelease==2 and not macro.SuppressBind and not utility.Pending.AutoV4)
return true
`);
});

test('Utility: automatic skills pause for typing, focus loss, macro, busy and stun', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.AutoV3=true
for _,set in ipairs({function() typing=true end,function() typing=false; focused=false end,
 function() focused=true; macro.Running={} end,function() macro.Running=nil; macro.Binding=1 end,
 function() macro.Binding=nil; busyValue=true end,function() busyValue=false; stunValue=1 end}) do
 set(); utility.Update(6); flush(); assert(#calls==0)
end
stunValue=0; utility.Update(6); flush(); assert(#calls==1)
return true
`);
});

test('Utility: queued requests cancel on disable, respawn or unload', async () => {
 await checkLuau('utility', utilityFixture + utilityController + `
localSettings.Utility.AutoV3=true; utility.Update(0.1); localSettings.Utility.AutoV3=false; flush(); assert(#calls==0)
localSettings.Utility.AutoV3=true; utility.Update(5); players.LocalPlayer.Character={}; flush(); assert(#calls==0)
players.LocalPlayer.Character=character; utility.Update(5); gui.Destroying:Fire(); flush(); assert(#calls==0)
return true
`);
});

const macroController = between(main, '-- Macro controller:', '-- End Macro controller.').replace('-- Macro controller: Roblox-only input; never sends desktop keys or moves the cursor.', '');

test("Macro: defaults provide exactly three independent slots with ten configurable steps", async () => {
  await checkLuau('macro', macroFixture + macroController + `
assert(#localSettings.Macro==3 and macro.Valid(localSettings.Macro))
localSettings.Macro[1].Steps[1].At=7
assert(localSettings.Macro[2].Steps[1].At==0)
assert(localSettings.Macro[3].Steps[5].Key=='F')
for _,slot in ipairs(localSettings.Macro) do
 assert(#slot.Steps==10 and not slot.Steps[10].Enabled)
end
return true
`);
});

test("Macro: all ten steps execute repeated keys and independent weapon categories", async () => {
  await checkLuau('macro', macroFixture + macroController + `
weapon('Melee'); weapon('Sword')
for index=1,3 do
 localSettings.Macro=macro.Defaults()
 for order,step in ipairs(localSettings.Macro[index].Steps) do
  step.Enabled=true; step.Key='Z'; step.At=(order-1)*0.2
  step.Category=order%2==0 and 'Sword' or 'Melee'
 end
 local before=#events
 macro.Start(index)
 for order=1,10 do macro.Update(order==1 and 0 or 0.2); macro.Update(0.04) end
 macro.Update(0.2)
 assert(#events==before+20 and not macro.Running and not next(macro.Held))
end
return true
`);
});

test("Macro: legacy five-step settings expand without enabling extra actions", async () => {
  await checkLuau('macro', macroFixture + macroController + `
local slots=macro.Defaults()
for _,slot in ipairs(slots) do for order=10,6,-1 do table.remove(slot.Steps,order) end end
slots[1].Bind='K'; slots[1].Steps[2].Key='F'; slots[1].Steps[2].Category='Fruit'
assert(macro.Valid(slots))
macro.Normalize(slots)
assert(macro.Valid(slots) and #slots[1].Steps==10 and slots[1].Bind=='K')
assert(slots[1].Steps[2].Key=='F' and slots[1].Steps[2].Category=='Fruit')
for _,slot in ipairs(slots) do for order=6,10 do assert(not slot.Steps[order].Enabled) end end
slots[1].Steps[11]=slots[1].Steps[10]; assert(not macro.Valid(slots))
return true
`);
});

test("Macro: repeated keys wait for the original Hold to finish", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,step in ipairs(localSettings.Macro[1].Steps) do step.Enabled=false end
local first=localSettings.Macro[1].Steps[1]; first.Enabled=true; first.Mode='Hold'; first.Duration=1
local second=localSettings.Macro[1].Steps[10]; second.Enabled=true; second.Key='Z'; second.At=0.2
macro.Start(1); macro.Update(0); macro.Update(0.2)
assert(macro.Running and macro.Held.Z and #events==1)
macro.Update(0.8); assert(#events==2 and not events[2].Down)
macro.Update(0.2); assert(#events==3 and events[3].Down)
macro.Update(0.04); macro.Update(0.2); assert(not macro.Running and not next(macro.Held))
return true
`);
});

test("Macro: weapon categories equip before timed Tap and Hold across all slots", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,kind in ipairs({'Melee','Fruit','Sword','Gun'}) do
 local tool=weapon(kind=='Fruit' and 'Blox Fruit' or kind)
 for slot=1,3 do
  for _,step in ipairs(localSettings.Macro[slot].Steps) do step.Enabled=false end
  local step=localSettings.Macro[slot].Steps[1]
  step.Enabled=true; step.Category=kind; step.At=0.2; step.Mode=slot==2 and 'Hold' or 'Tap'; step.Duration=0.5
  macro.Start(slot); macro.Update(0.19); local count=#events
  macro.Update(0.01); assert(tool.Parent==character and #events==count+1 and events[#events].Down)
  macro.Update(slot==2 and 0.51 or 0.04); macro.Update(0.2); assert(not macro.Running and not next(macro.Held))
 end
end
return true
`);
});

test("Macro: missing or failed equipment stops without sending skill input", async () => {
  await checkLuau('macro', macroFixture + macroController + `
local step=localSettings.Macro[1].Steps[1]; step.Category='Sword'
macro.Start(1); macro.Update(0); assert(not macro.Running and #events==0 and macro.Status=='Selected weapon unavailable')
weapon('Sword'); equipDenied=true
macro.Start(1); macro.Update(0); assert(not macro.Running and #events==0 and macro.Status=='Cannot equip weapon')
return true
`);
});

test("Macro: cross-weapon overlaps wait before switching and casting", async () => {
  await checkLuau('macro', macroFixture + macroController + `
weapon('Melee'); weapon('Sword')
for _,step in ipairs(localSettings.Macro[1].Steps) do step.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true; z.Category='Melee'; z.Mode='Hold'; z.Duration=1
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.Category='Sword'; x.At=0.2
macro.Start(1); macro.Update(0); macro.Update(0.2)
assert(macro.Running and macro.Held.Z and #events==1 and equippedTools[1].ToolTip=='Melee')
macro.Update(0.8); assert(#events==2 and not events[2].Down)
macro.Update(0.2)
assert(events[#events-1].Key=='Z' and not events[#events-1].Down)
assert(events[#events].Key=='X' and events[#events].Down)
macro.Update(0.04); macro.Update(0.2); assert(not macro.Running)
return true
`);
});

test("Macro: category validation accepts legacy settings and Fruit metadata aliases", async () => {
  await checkLuau('macro', macroFixture + macroController + `
local slots=macro.Defaults(); slots[1].Steps[1].Category=nil; assert(macro.Valid(slots))
slots[1].Steps[1].Category='Invalid'; assert(not macro.Valid(slots))
slots[1].Steps[1].Category={}; assert(not macro.Valid(slots))
local tool=weapon('Other','Demon Fruit'); assert(macro.Equip('Fruit') and tool.Parent==character)
return true
`);
});

test("Macro: Tap sends down then up at the configured start time", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for index,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=index==1; s.At=0.2 end
macro.Start(1); macro.Update(0.19); assert(#events==0)
macro.Update(0.01); assert(#events==1 and events[1].Down)
macro.Update(0.031); assert(#events==2 and not events[2].Down and macro.Running)
macro.Update(0.2); assert(not macro.Running)
return true
`);
});

test("Macro: Hold duration delays an independently timed Tap", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true; z.Mode='Hold'; z.At=0; z.Duration=1
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=0.2
macro.Start(1); macro.Update(0); macro.Update(0.2); macro.Update(0.04)
assert(#events==1 and macro.Held.Z)
macro.Update(0.77); assert(#events==2 and events[2].Key=='Z' and not next(macro.Held))
macro.Update(0.2); assert(events[3].Key=='X' and events[3].Down)
macro.Update(0.04); macro.Update(0.2); assert(not macro.Running)
return true
`);
});

test("Macro: Busy, stun and action animations block the next skill and weapon switch", async () => {
  await checkLuau('macro', macroFixture + macroController + `
weapon('Melee'); weapon('Sword')
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true; z.Category='Melee'
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.Category='Sword'; x.At=0
macro.Start(1); macro.Update(0); busyValue=true; macro.Update(0.04)
macro.Update(2); assert(#events==2 and macro.Running and equippedTools[1].ToolTip=='Melee')
busyValue=false; stunValue=1; macro.Update(1); assert(#events==2)
stunValue=0; tracks={{IsPlaying=true,Priority={Value=2}}}; macro.Update(1); assert(#events==2)
tracks={}; macro.Update(0.11); assert(#events==3 and equippedTools[1].ToolTip=='Sword')
macro.Update(0.04); macro.Update(0.2); assert(not macro.Running)
return true
`);
});

test("Macro: observed casts advance on the first idle frame without a quiet delay", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,kind in ipairs({'busy','stun','animation'}) do
 localSettings.Macro=macro.Defaults()
 for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
 local z=localSettings.Macro[1].Steps[1]; z.Enabled=true
 local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=0
 macro.Start(1); macro.Update(0); local count=#events
 busyValue=kind=='busy'; stunValue=kind=='stun' and 1 or 0
 tracks=kind=='animation' and {{IsPlaying=true,Priority={Value=2},Looped=false}} or {}
 macro.Update(0.04); assert(#events==count+1 and not next(macro.Held))
 macro.Update(0.01); assert(#events==count+1)
 busyValue=false; stunValue=0; tracks={}
 macro.Update(0.01); assert(#events==count+2 and macro.Held.X)
 macro.Stop()
end
return true
`);
});

test("Macro: unobserved casts retain replication grace and respect scheduled start times", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=1
macro.Start(1); macro.Update(0); macro.Update(0.04); macro.Update(0.08)
assert(#events==2 and macro.Running.Active)
busyValue=true; macro.Update(0.01); assert(#events==2)
busyValue=false; macro.Update(0.01); assert(#events==2 and not macro.Running.Active)
macro.Update(0.85); assert(#events==2)
macro.Update(0.02); assert(#events==3 and macro.Held.X)
return true
`);
});

test("Macro: delayed Busy blocks completion, stalled casts stop, idle animation does not block", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true
tracks={{IsPlaying=true,Priority={Value=1}}}
macro.Start(1); macro.Update(0); macro.Update(0.04); macro.Update(0.08)
assert(macro.Running); busyValue=true; macro.Update(0.1); assert(macro.Running)
macro.Update(30); assert(not macro.Running and macro.Status=='Skill completion timeout' and not next(macro.Held))
busyValue=false; macro.Start(1); macro.Update(0); macro.Update(0.04); macro.Update(0.2); assert(not macro.Running)
return true
`);
});

test("Macro: pre-existing action tracks and new looping equipment tracks do not block casts", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=0
local idle={IsPlaying=true,Priority={Value=2},Looped=false}
tracks={idle}
macro.Start(1); macro.Update(0); assert(#events==1 and macro.Held.Z)
tracks={idle,{IsPlaying=true,Priority={Value=4},Looped=true}}
macro.Update(0.04); macro.Update(0.2)
assert(#events==3 and macro.Held.X)
macro.Update(0.04); macro.Update(0.2)
assert(not macro.Running and #events==4 and not next(macro.Held))
return true
`);
});

test("Macro: unavailable animation inspection cannot strand a held key", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true; z.Mode='Hold'; z.Duration=0.5
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=0
macro.Start(1); macro.Update(0); assert(macro.Held.Z)
humanoid.FindFirstChildOfClass=function() error('animator unavailable') end
macro.Update(0.5); assert(not next(macro.Held) and #events==2)
macro.Update(0.2); assert(macro.Held.X and #events==3)
macro.Update(0.04); macro.Update(0.2); assert(not macro.Running and not next(macro.Held))
return true
`);
});

test("Macro: frame stalls cannot collapse Hold or send several key-downs together", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,s in ipairs(localSettings.Macro[1].Steps) do s.Enabled=false end
local z=localSettings.Macro[1].Steps[1]; z.Enabled=true; z.Mode='Hold'; z.Duration=1
local x=localSettings.Macro[1].Steps[2]; x.Enabled=true; x.At=0
macro.Start(1); macro.Update(10); assert(#events==1 and macro.Held.Z)
macro.Update(0.5); assert(#events==1)
macro.Update(0.5); assert(#events==2 and not next(macro.Held))
macro.Update(10); assert(#events==3 and macro.Held.X)
return true
`);
});

test("Macro: typing, death, focus loss and unload release held keys", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,stop in ipairs({'typing','death','focus','unload','respawn'}) do
 typing=false; humanoid.Health=100; aim.alive=true
local s=localSettings.Macro[1].Steps[1]; s.Mode='Hold'; s.Duration=5
macro.Start(1); macro.Update(0); assert(macro.Held.Z)
if stop=='typing' then typing=true; macro.Update(0)
elseif stop=='death' then humanoid.Health=0; macro.Update(0)
elseif stop=='focus' then inputService.WindowFocusReleased:Fire()
elseif stop=='respawn' then players.LocalPlayer.CharacterRemoving:Fire()
else gui.Destroying:Fire() end
assert(not macro.Running and not next(macro.Held) and not events[#events].Down)
end
return true
`);
});

test("Macro: switching slots releases the old slot and snapshots its timeline", async () => {
  await checkLuau('macro', macroFixture + macroController + `
macro.Start(1); macro.Update(0); assert(macro.Held.Z)
macro.Start(2); assert(not macro.Held.Z and not events[#events].Down)
localSettings.Macro[2].Steps[1].At=30
macro.Update(0); assert(macro.Held.Z)
return true
`);
});

test("Macro: invalid macro settings reject NaN, bad modes, duplicate binds and bad keys", async () => {
  await checkLuau('macro', macroFixture + macroController + `
for _,bad in ipairs({-1,61,math.huge,0/0,'1'}) do
local slots=macro.Defaults(); slots[1].Steps[1].At=bad; assert(not macro.Valid(slots)) end
local slots=macro.Defaults(); slots[1].Steps[1].Mode='Invalid'; assert(not macro.Valid(slots))
slots=macro.Defaults(); slots[1].Bind='K'; slots[2].Bind='K'; assert(not macro.Valid(slots))
slots=macro.Defaults(); slots[1].Bind='Z'; assert(not macro.Valid(slots))
slots=macro.Defaults(); slots[1].Bind='InvalidKey'; assert(not macro.Valid(slots))
slots=macro.Defaults(); slots[1].Steps[1].Key='Q'; assert(not macro.Valid(slots))
return true
`);
});

test("Macro: input failure stops the macro and retries key release", async () => {
  await checkLuau('macro', macroFixture + macroController + `
failInput=true; macro.Start(1); macro.Update(0)
assert(not macro.Running and macro.Status=='Input unavailable' and macro.Held.Z)
failInput=false; macro.Update(0); assert(not next(macro.Held) and not events[#events].Down)
return true
`);
});

test("Macro: bind capture, clear and processed input do not start recursive skill macros", async () => {
  await checkLuau('macro', macroFixture + macroController + `
macro.Binding=1
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode={Name='Z'}},false); assert(macro.Binding==1)
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode={Name='K'}},false); assert(not macro.Binding and localSettings.Macro[1].Bind=='K')
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},true); assert(not macro.Running)
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false); assert(macro.Running)
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false); assert(not macro.Running)
return true
`);
});

for (const [name, source] of [['OLO', main], ['DeltaCombat', vendor]]) {
  test(`${name}: actual Luau compiler accepts the complete file`, async () => {
    const vm = await LuauState.createAsync();
    try { assert.equal(typeof vm.loadstring(source, name, true), 'function'); }
    finally { vm.destroy(); }
  });
}


const bountyController = between(main, '-- Auto Bounty controller:', '-- End Auto Bounty controller.').replace('-- Auto Bounty controller: shared targeting, movement and configured macro skills.', '');
const bountyFixture = utilityFixture + macroController + `
game.GetService=originalService
localSettings.Fly={Enabled=false}; localSettings.AutoFollow={Enabled=false}
players.PlayerRemoving=signal()
players.LocalPlayer.DisplayName='Self'
vectorMeta.__sub=function(a,b) local x,y,z=a.X-b.X,a.Y-b.Y,a.Z-b.Z; return {Magnitude=math.sqrt(x*x+y*y+z*z)} end
root.Position=Vector3.new(0,0,0)
local roster={players.LocalPlayer}
players.GetPlayers=function() return roster end
local begins,ends,loads=0,0,0
local safeZones={}
local worldFind=workspace.FindFirstChild
workspace.FindFirstChild=function(self,name)
 if name=='_WorldOrigin' then return {FindFirstChild=function(_,key)
  assert(key=='SafeZones'); return {GetChildren=function() return safeZones end}
 end} end
 return worldFind(self,name)
end
local combat={IsAlive=function() return true end,
 CanHunt=function(p) return p~=players.LocalPlayer and not p.Safe and not p.Ally and p.Hum.Health>0 and table.find(roster,p)~=nil end,
 BeginHunt=function() begins+=1; return true end,EndHunt=function() ends+=1 end}
local function ensureRuntime() loads+=1 end
local function enemy(name,distance)
 local hum={Health=100}
 local part={Position=Vector3.new(distance,0,0)}
 local model={FindFirstChild=function(_,key) if key=='HumanoidRootPart' then return part end end,
 FindFirstChildOfClass=function() return hum end}
 local p={DisplayName=name,Character=model,Hum=hum,Root=part}
 table.insert(roster,p); return p
end
`;

test('Auto Bounty: validates defaults, speed limits and three slots', async () => {
 await checkLuau('bounty-validation', bountyFixture + bountyController + `
assert(not localSettings.AutoBounty.Enabled and bounty.Valid(localSettings.AutoBounty))
for _,field in ipairs({'Speed','Slot'}) do
 for _,bad in ipairs({0,-1,401,math.huge,0/0,'1'}) do
  local value=table.clone(localSettings.AutoBounty); value[field]=bad; assert(not bounty.Valid(value))
 end
end
local value=table.clone(localSettings.AutoBounty); value.Slot=1.5; assert(not bounty.Valid(value))
value.Slot=3; value.Speed=400; assert(bounty.Valid(value))
return true
`);
});

test('Auto Bounty: closest eligible target, sticky pursuit, death and safe-zone retargeting', async () => {
 await checkLuau('bounty-targets', bountyFixture + bountyController + `
local safe=enemy('Safe',1); safe.Safe=true
local ally=enemy('Ally',2); ally.Ally=true
local a=enemy('A',50); local b=enemy('B',100)
localSettings.AutoBounty.Enabled=true; bounty.Update(0.1)
assert(bounty.Target==a and begins==1 and not macro.Running)
b.Root.Position=Vector3.new(10,0,0); bounty.Update(0.1); assert(bounty.Target==a)
a.Hum.Health=0; bounty.Update(0.1); assert(bounty.Target==b and begins==2 and ends==1 and bounty.Run==macro.Running)
b.Safe=true; bounty.Update(0.1); assert(not bounty.Target and not macro.Running and ends==2)
return true
`);
});

test('Auto Bounty: repeats selected slot, preserves manual macros and releases on pause', async () => {
 await checkLuau('bounty-macros', bountyFixture + bountyController + `
local p=enemy('Target',5)
localSettings.AutoBounty.Enabled=true; localSettings.AutoBounty.Slot=3
bounty.Update(0.1); assert(macro.Running.Slot==3)
local old=macro.Running; macro.Running=nil; macro.Status='Ready'; bounty.Update(0.1)
assert(macro.Running and macro.Running~=old and macro.Running.Slot==3)
macro.Update(0.01); assert(next(macro.Held))
typing=true; bounty.Update(0.1); assert(not macro.Running and not next(macro.Held) and not bounty.Root)
typing=false; macro.Start(1); local manual=macro.Running
bounty.Update(0.1); assert(macro.Running==manual and not bounty.Target)
macro.Stop(); bounty.Update(0.1); assert(bounty.Target==p)
localSettings.Fly.Enabled=true; bounty.Update(0.1); assert(not bounty.Root and not macro.Running)
localSettings.Fly.Enabled=false; bounty.Update(0.1)
localSettings.AutoFollow.Enabled=true; bounty.Update(0.1); assert(not bounty.Root)
return true
`);
});

test('Auto Bounty: errors and empty slots stop, stalled targets skip, lifecycle cleanup', async () => {
 await checkLuau('bounty-cleanup', bountyFixture + bountyController + `
local p=enemy('Target',5); localSettings.AutoBounty.Enabled=true
bounty.Update(0.1); macro.Stop(); macro.Status='Input unavailable'; bounty.Update(0.1)
assert(not localSettings.AutoBounty.Enabled and bounty.Status=='Input unavailable')
for _,step in ipairs(localSettings.Macro[1].Steps) do step.Enabled=false end
localSettings.AutoBounty.Enabled=true; bounty.Update(0.1)
assert(not localSettings.AutoBounty.Enabled and bounty.Status=='No enabled macro steps')
localSettings.Macro[1].Steps[1].Enabled=true; localSettings.AutoBounty.Enabled=true
bounty.Update(0.1); bounty.Update(91); assert(bounty.Skipped[p.Character] and not bounty.Root)
bounty.Stop(); bounty.Update(0.1); assert(bounty.Root)
players.PlayerRemoving:Fire(p); assert(not bounty.Root and not macro.Running)
bounty.Update(0.1); players.LocalPlayer.CharacterRemoving:Fire(); assert(not bounty.Root)
bounty.Update(0.1); gui.Destroying:Fire(); assert(not bounty.Alive and not macro.Running and not bounty.Root)
return true
`);
});

test('Auto Bounty: reference safe-zone markers filter and release a running target', async () => {
 await checkLuau('bounty-world-safe-zones', bountyFixture + bountyController + `
local p=enemy('Target',5); localSettings.AutoBounty.Enabled=true
safeZones={{IsA=function() return true end,Position=Vector3.new(405,0,0)}}
bounty.Update(0.1); assert(not bounty.Target)
safeZones[1].Position=Vector3.new(406,0,0)
bounty.Update(0.1); assert(bounty.Target==p and macro.Running)
macro.Update(0.01); assert(next(macro.Held))
safeZones[1].Position=Vector3.new(5,0,0)
bounty.Update(0.1); assert(not bounty.Target and not macro.Running and not next(macro.Held))
safeZones={}; workspace.FindFirstChild=function() return nil end
bounty.Update(0.1); assert(bounty.Target==p)
return true
`);
});

test('Auto Bounty: completed players stay skipped after respawn until reset', async () => {
 await checkLuau('bounty-completed', bountyFixture + bountyController + `
local p=enemy('Target',5); localSettings.AutoBounty.Enabled=true
bounty.Update(0.1); p.Hum.Health=0; bounty.Update(0.1)
assert(bounty.Completed[p] and not bounty.Root)
local replacement=enemy('Replacement',5)
p.Character=replacement.Character; p.Hum=replacement.Hum; p.Root=replacement.Root
table.remove(roster,#roster)
bounty.Update(0.1); assert(not bounty.Target)
bounty.Stop(); bounty.Update(0.1); assert(bounty.Target==p)
return true
`);
});

test('Auto Bounty: travel progress avoids premature skip but stalled pursuit still times out', async () => {
 await checkLuau('bounty-travel', bountyFixture + bountyController + `
local p=enemy('Target',3000); localSettings.AutoBounty.Enabled=true
bounty.Update(0.1)
for i=1,40 do p.Root.Position=Vector3.new(3000-i*0.5,0,0); bounty.Update(1) end
assert(bounty.Target==p and not bounty.Skipped[p.Character])
bounty.Update(91); assert(not bounty.Target and bounty.Skipped[p.Character])
return true
`);
});

test('Auto Bounty: healing cannot extend a stalled target timer', async () => {
 await checkLuau('bounty-healing', bountyFixture + bountyController + `
local p=enemy('Target',50); p.Hum.Health=50; localSettings.AutoBounty.Enabled=true
bounty.Update(0.1)
for i=1,4 do p.Hum.Health+=5; bounty.Update(24) end
assert(not bounty.Target and bounty.Skipped[p.Character])
return true
`);
});

test('Auto Bounty: small knockbacks preserve held skills, large separation releases them', async () => {
 await checkLuau('bounty-cast-range', bountyFixture + bountyController + `
local p=enemy('Target',5); localSettings.AutoBounty.Enabled=true
localSettings.Macro[1].Steps[1].Mode='Hold'; localSettings.Macro[1].Steps[1].Hold=2
bounty.Update(0.1); macro.Update(0.01); local run=macro.Running; assert(next(macro.Held))
p.Root.Position=Vector3.new(20,0,0); bounty.Update(0.1)
assert(macro.Running==run and next(macro.Held))
p.Root.Position=Vector3.new(41,0,0); bounty.Update(0.1)
assert(not macro.Running and not next(macro.Held) and bounty.Target==p)
bounty.Update(0.1); assert(not macro.Running)
p.Root.Position=Vector3.new(5,0,0); bounty.Update(0.1); assert(macro.Running)
return true
`);
});

test('Auto Bounty: new ranges, legacy normalization, strict population and region validation', async () => {
 await checkLuau('bounty-new-options', bountyFixture + bountyController + `
assert(bounty.Valid({Enabled=false, Speed=200, Slot=1}))
local legacy=bounty.Normalize({Enabled=true,Speed=200,Slot=2})
assert(legacy.ChaseSeconds==90 and legacy.StayMinutes==10 and not legacy.Hop and legacy.M1Category=='Melee')
for key,limits in pairs({ChaseSeconds={10,120},StayMinutes={3,15},MinPlayers={1,12},MaxPlayers={1,12}}) do
 for _,bad in ipairs({limits[1]-1,limits[2]+1,0/0,math.huge,1.5,'12'}) do
  local state=bounty.Defaults(); state[key]=bad; assert(not bounty.Valid(state),key)
 end
end
local state=bounty.Defaults(); state.MinPlayers=8; state.MaxPlayers=7; assert(not bounty.Valid(state))
state=bounty.Defaults(); state.Region='unknown'; assert(not bounty.Valid(state))
state=bounty.Defaults(); state.M1Category='invalid'; assert(not bounty.Valid(state))
state=bounty.Defaults(); state.Hop='true'; assert(not bounty.Valid(state))
state=bounty.Defaults(); state.ChaseSeconds=120; state.StayMinutes=15; assert(bounty.Valid(state))
return true
`);
});

test('Auto Bounty: chase expires exactly at configured boundaries even with progress', async () => {
 await checkLuau('bounty-chase-limit', bountyFixture + bountyController + `
local p=enemy('Target',50); localSettings.AutoBounty.Enabled=true
for _,limit in ipairs({10,120}) do
 bounty.Stop(); localSettings.AutoBounty.ChaseSeconds=limit
 bounty.Update(0.1); bounty.Update(limit-0.01); assert(bounty.Target==p)
 p.Root.Position=Vector3.new(45,0,0); bounty.Clock=bounty.Started+limit; bounty.Update(0)
 assert(not bounty.Target and bounty.Skipped[p.Character])
end
return true
`);
});

const hopFixture = bountyFixture + `
game.PlaceId=2753915549; game.JobId='current'
local teleports,requests={},{}
local pages={}; local browserPages=nil; local teleportFail=false
local teleportSignal=signal()
local browser={IsA=function(_,kind) return kind=='RemoteFunction' end,InvokeServer=function(_,page) return browserPages[page] or {} end}
local storage={FindFirstChild=function(_,key) if key=='__ServerBrowser' and browserPages then return browser end end}
local http={UrlEncode=function(_,value) return value end,JSONDecode=function(_,body) return body end}
local teleport={TeleportInitFailed=teleportSignal,TeleportToPlaceInstance=function(_,place,id,player)
 if teleportFail then error('teleport denied') end
 table.insert(teleports,{place=place,id=id,player=player})
end}
local oldService=game.GetService
game.GetService=function(self,name)
 if name=='ReplicatedStorage' then return storage end
 if name=='HttpService' then return http end
 if name=='TeleportService' then return teleport end
 return oldService(self,name)
end
game.HttpGet=function(_,url) table.insert(requests,url); return table.remove(pages,1) or {data={}} end
`;

test('Auto Bounty: server filters exclude current, full, visited and unverified regions', async () => {
 await checkLuau('bounty-server-filters', hopFixture + bountyController + `
local state=bounty.Defaults(); state.MinPlayers=2; state.MaxPlayers=10
assert(bounty.ServerMatches({id='ok',playing=2,maxPlayers=12},state))
for _,row in ipairs({{id='current',playing=4},{id='empty',playing=1},{id='large',playing=11},{id='full',playing=10,maxPlayers=10},{id='bad',playing='NaN'},{playing=4}}) do
 assert(not bounty.ServerMatches(row,state))
end
state.Region='Japan'; assert(not bounty.ServerMatches({id='unknown',playing=4},state))
assert(bounty.ServerMatches({id='jp',Count=4,Region='Japan, Tokyo'},state))
assert(not bounty.ServerMatches({id='sg',Count=4,Region='Singapore'},state))
bounty.Visited={jp=true}; assert(not bounty.ServerMatches({id='jp',Count=4,Region='Japan'},state))
return true
`);
});

test('Auto Bounty: optional idle hop paginates and retries failures without flooding', async () => {
 await checkLuau('bounty-hop-pages', hopFixture + bountyController + `
local state=localSettings.AutoBounty; state.Enabled=true
bounty.Update(3); flush(); assert(#requests==0 and #teleports==0)
state.Hop=true
pages={{data={{id='current',playing=1,maxPlayers=12}},nextPageCursor='next'}, {data={{id='chosen',playing=4,maxPlayers=12}}}}
bounty.Update(3); assert(bounty.HopPending); flush()
assert(#requests==2 and requests[2]:find('cursor=next',1,true) and #teleports==1 and teleports[1].id=='chosen')
bounty.Update(1); assert(#teleports==1)
bounty.Update(20); flush(); assert(#teleports==1)
bounty.Stop(); bounty.Clock+=16; pages={{data={{id='fails',playing=5,maxPlayers=12}}}}; teleportFail=true
bounty.Hop(); flush(); assert(not bounty.HopPending and bounty.Status:find('teleport denied',1,true))
local count=#requests; bounty.Hop(); flush(); assert(#requests==count)
return true
`);
});

test('Auto Bounty: asynchronous teleport failures unlock bounded retry and lifecycle cleanup', async () => {
 await checkLuau('bounty-hop-init-failure', hopFixture + bountyController + `
local state=localSettings.AutoBounty; state.Enabled=true; state.Hop=true
pages={{data={{id='fail',playing=4,maxPlayers=12}}}}
bounty.Hop(); flush(); assert(bounty.HopPending)
teleportSignal:Fire({},nil,'other'); assert(bounty.HopPending)
teleportSignal:Fire(players.LocalPlayer,nil,'full'); assert(not bounty.HopPending and bounty.Status=='Server hop: full')
bounty.Hop(); flush(); assert(#teleports==1)
bounty.Clock+=16; pages={{data={{id='next',playing=4,maxPlayers=12}}}}
bounty.Hop(); gui.Destroying:Fire(); flush(); assert(#teleports==1 and not bounty.HopPending)
return true
`);
});

test('Auto Bounty: region browser matches strictly and does not fallback to unknown public region', async () => {
 await checkLuau('bounty-hop-regions', hopFixture + bountyController + `
local state=localSettings.AutoBounty; state.Enabled=true; state.Hop=true; state.Region='Japan'
browserPages={{{Id='sg',Count=3,Region='Singapore'}}, {jp={Count=5,Region='Japan'}}}
bounty.Hop(); flush(); assert(#requests==0 and #teleports==1 and teleports[1].id=='jp')
bounty.Stop(); bounty.Clock+=16; browserPages=nil
bounty.Hop(); flush(); assert(#requests==0 and #teleports==1 and bounty.Status=='No matching server with verified region')
return true
`);
});

test('Auto Bounty: queued hops cancel for disable, focus, changed filters and manual macros', async () => {
 await checkLuau('bounty-hop-cancel', hopFixture + bountyController + `
local state=localSettings.AutoBounty; state.Enabled=true; state.Hop=true
for _,cancel in ipairs({function() state.Enabled=false end,function() focused=false end,function() state.MinPlayers=2 end,function() macro.Running={} end,function() bounty.Stop() end}) do
 bounty.Clock+=16; state.Enabled=true; focused=true; state.MinPlayers=1; macro.Running=nil
 pages={{data={{id='next',playing=4,maxPlayers=12}}}}
 bounty.Hop(); cancel(); flush(); assert(#requests==0 and #teleports==0 and not bounty.HopPending)
end
return true
`);
});

test('Auto Bounty: server stay limit overrides an existing target only with hop enabled', async () => {
 await checkLuau('bounty-hop-stay', hopFixture + bountyController + `
local p=enemy('Target',5); local state=localSettings.AutoBounty
state.Enabled=true; state.ChaseSeconds=120; state.StayMinutes=3; bounty.Clock=179
bounty.Update(0.1); assert(bounty.Target==p)
state.Hop=true; pages={{data={{id='next',playing=4,maxPlayers=12}}}}
bounty.Update(0.9); assert(not macro.Running and not bounty.Root); flush(); assert(#teleports==1)
return true
`);
});

test('Auto Bounty: cooldown UI uses actual weapon and all-enabled skills without guessing', async () => {
 await checkLuau('bounty-cooldown-ui', bountyFixture + `
local bars={Z={Visible=true,Size={X={Scale=1,Offset=0}},IsA=function(_,c) return c=='GuiObject' end}}
local panel={FindFirstChild=function(_,key) return bars[key] and {FindFirstChild=function(_,name) return name=='Cooldown' and bars[key] end} end}
local skills={FindFirstChild=function(_,name) return name=='Combat' and panel end}
local mainUI={FindFirstChild=function(_,name) return name=='Skills' and skills end}
local playerGui={FindFirstChild=function(_,name) return name=='Main' and mainUI end}
` + bountyController + `
local tool=weapon('Melee'); tool.Name='Combat'
assert(bounty.Cooling({Category='Melee',Key='Z'})==true)
bars.Z.Size.X.Scale=0; assert(bounty.Cooling({Category='Melee',Key='Z'})==false)
bars.Z.Size.X.Offset=10; assert(bounty.Cooling({Category='Melee',Key='Z'})==true)
bars.Z.Visible=false; assert(bounty.Cooling({Category='Melee',Key='Z'})==false)
assert(bounty.Cooling({Category='Melee',Key='X'})==nil)
bounty.Cooling=function(step) if step.Key=='Z' then return true end; if step.Key=='X' then return false end end
assert(bounty.AllCooling({{Key='Z',Enabled=true},{Key='V',Enabled=false}}))
assert(not bounty.AllCooling({{Key='Z'},{Key='X'}}))
assert(not bounty.AllCooling({{Key='Z'},{Key='C'}}))
assert(not bounty.AllCooling({}))
return true
`);
});

test('Auto Bounty: cooldown fallback equips selected M1 tool, throttles and yields to casts', async () => {
 await checkLuau('bounty-m1', bountyFixture + bountyController + `
local p=enemy('Target',5); local state=localSettings.AutoBounty; state.Enabled=true; state.M1Category='Sword'
local sword=weapon('Sword'); local hits,releases=0,0
local prior=game.GetService; local failDown=false
local input={SendMouseButtonEvent=function(_,x,y,button,down)
 assert(x==0 and y==0 and button==0)
 if down then if failDown then error('denied') end; hits+=1 else releases+=1 end
end}
game.GetService=function(self,name) if name=='VirtualInputManager' then return input end; return prior(self,name) end
local findClass=character.FindFirstChildOfClass
character.FindFirstChildOfClass=function(self,kind) if kind=='Tool' then return equippedTools[1] end; return findClass(self,kind) end
bounty.Cooling=function() return true end
bounty.Update(0.1); assert(hits==1 and not macro.Running and sword.Parent==character)
bounty.Update(0.1); assert(hits==1)
bounty.Update(0.2); assert(hits==2 and releases==2)
busyValue=true; bounty.Update(0.3); assert(hits==2); busyValue=false
state.M1=false; bounty.Update(0.3); assert(hits==2); state.M1=true
bounty.Cooling=function() return false end; bounty.Update(0.3); assert(macro.Running and hits==2)
bounty.Cooling=function() return true end; macro.Update(0.1); assert(not next(macro.Held))
macro.Update(0.1); assert(not next(macro.Held))
typing=true; bounty.Update(0.3); assert(hits==2 and not bounty.Root)
typing=false; macro.Stop(); bounty.Run=nil; failDown=true; local before=releases
bounty.Clock+=1; bounty.Punch(character,humanoid); assert(releases==before+1 and bounty.Status:find('denied',1,true))
return true
`);
});

test('Auto Bounty: real bridge filters targets and restores temporary Silent Aim settings', async () => {
 const bridge=vendor.split(bridgeMarker)[1];
 await checkLuau('bounty-bridge', `
local Config={Silent={Enabled=false,Mode='Hold',FocusOne=false,UseFOV=true,TeamCheck=false,IgnoreSafeZone=false,MaxDistance=500,ApplySkills=false},ESP={},Settings={}}
local original=table.clone(Config.Silent)
local Players={}; local LocalPlayer={Parent=Players}; local target={Parent=Players,Character={}}
local previous={}; local FocusedPlayer=previous; local StickyTargetPlayer=previous
local BF={IsPlayerAlive=function(p,m) assert(m==p.Character); return not p.Dead end,
 IsAlly=function(p) return p.Ally end,IsPlayerInSafeZone=function(p,m) assert(m==p.Character); return p.Safe end}
local alive=true; local Session={IsAlive=function() return alive end}
local ToggleStates={Silent=false}; local ScreenGui={}; local function setMenuVisible() end
local function refreshMenuUI() end; local function resetCombatInput() end
local function makeBridge()
` + bridge + `
end
local api=makeBridge()
assert(not api.CanHunt(LocalPlayer) and api.CanHunt(target))
target.Ally=true; assert(not api.CanHunt(target) and not api.BeginHunt(target)); target.Ally=false
target.Safe=true; assert(not api.CanHunt(target)); target.Safe=false
target.Dead=true; assert(not api.CanHunt(target)); target.Dead=false
assert(api.BeginHunt(target) and Config.Silent.Enabled and Config.Silent.Mode=='Always')
assert(FocusedPlayer==target and Config.Silent.FocusOne and not Config.Silent.UseFOV)
local exported=api.ExportConfig(); assert(exported.Silent.Enabled==false and exported.Silent.Mode=='Hold')
assert(api.BeginHunt(target)); api.EndHunt()
for key,value in pairs(original) do assert(Config.Silent[key]==value,key) end
assert(FocusedPlayer==previous and StickyTargetPlayer==previous and ToggleStates.Silent==false)
api.BeginHunt(target); assert(api.ImportConfig({Silent={Enabled=true,Mode='Toggle'},ESP={},Settings={}}))
api.EndHunt(); assert(Config.Silent.Enabled and Config.Silent.Mode=='Toggle')
alive=false; assert(not api.CanHunt(target) and not api.BeginHunt(target))
return true
`);
});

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
assert(state.Tracking and state.Reason == "Ready" and state.ReasonText == "Ready")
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

test('b9e14ac wallpaper and supporting files remain unchanged', async () => {
 const base = 'b9e14ac51664dadb11b1369b2afe856abfd53d90';
 const baseline = execFileSync('git', ['show', base + ':OLO.luau'], {cwd: root, encoding: 'utf8'}).replaceAll('\r\n', '\n');
 for (const [start, end] of [
  ['	local wallpaper = create(', '	local panelMoved = false'],
  ['		{name = "Settings"', '\n\tlocal tabs = {}'],
 ]) assert.equal(between(main, start, end), between(baseline, start, end));
 const validation = baseline.split('\n').find(line => line.includes('if type(value.Wallpaper)'));
 assert.ok(validation && main.includes(validation));
 assert.equal(vendor.split(bridgeMarker)[0], execFileSync('git', ['show', base + ':vendor/DeltaCombat.luau'], {cwd: root, encoding: 'utf8'}).replaceAll('\r\n', '\n').split(bridgeMarker)[0], 'only the OLO bridge may extend the vendor runtime');
 for (const path of ['OLO.client.luau', 'OLOGui.luau', 'OLO.rbxmx']) {
  const previous = execFileSync('git', ['show', base + ':' + path], {cwd: root, encoding: 'utf8'}).replaceAll('\r\n', '\n');
  const current = (await readFile(new URL(path, root), 'utf8')).replaceAll('\r\n', '\n');
  assert.equal(current, previous, path);
 }
});

test('manifest declares server-list host without changing other deployment metadata', async () => {
 const current=JSON.parse(await readFile(new URL('superbot.app.json',root),'utf8'));
 const baseline=JSON.parse(execFileSync('git',['show','b9e14ac:superbot.app.json'],{cwd:root,encoding:'utf8'}));
 assert.deepEqual(current.outboundHosts,['raw.githubusercontent.com','games.roblox.com']);
 current.outboundHosts=baseline.outboundHosts; assert.deepEqual(current,baseline);
});

test('Auto Follow extends b9e14ac without restoring Mega Aura', () => {
 assert.doesNotMatch(main, /MegaAura|Mega Aura|stopAura|updateAura|auraState|auraError/);
 assert.ok(main.includes('AutoFollowSection'));
 assert.ok(main.includes('WallpaperInput'));
 assert.ok(main.includes('if distance > 2000 then show = false end'));
});

test('bilingual presentation keeps internal runtime values and exposes its UI for localization', () => {
 assert.ok(vendor.includes('GetUI = function()'));
 assert.ok(main.includes('local language = "en"'));
 assert.ok(main.includes('language == "en" and "ja" or "en"'));
 assert.ok(vendor.includes('.. ": Hide"'));
 assert.ok(!main.includes('Your Roblox headshot'));
});

test('language switches preserve source strings through synchronous Text change events', async () => {
 await checkLuau('language-events', `
${between(main, 'local language = "en"', '\tlocal function create(class, parent, props)')}
local handlers={}
local node=setmetatable({ClassName='TextLabel',sourceText='Language: English'}, {
 __index=function(t,k) if k=='Text' then return t.sourceText end end,
 __newindex=function(t,k,v)
  if k=='Text' then rawset(t,'sourceText',v); for _,fn in ipairs(handlers) do fn() end
  else rawset(t,k,v) end
 end,
})
function node:GetPropertyChangedSignal()
 return {Connect=function(_,fn) table.insert(handlers,fn); return {Disconnect=function() end} end}
end
registerText(node)
language='ja'; refreshLanguage(); assert(node.Text=='言語: 日本語')
node.Text='Headshot unavailable. Reopen OLO to retry.'
assert(node.Text=='顔画像を取得できません。OLOを開き直してください。')
language='en'; refreshLanguage(); assert(node.Text=='Headshot unavailable. Reopen OLO to retry.')
language='ja'; refreshLanguage()
assert(translate('Welcome, Alice')=='ようこそ、Alice')
assert(translate('Target: English')=='対象: English')
assert(translate('Fly error: bad input')=='飛行エラー: bad input')
assert(translate('Players (2)\\nAlice (@Alice)\\nEnglish (@English)')=='プレイヤー（2）\\nAlice (@Alice)\\nEnglish (@English)')
assert(translate('Silent: Safe (Typing)')=='照準補正: 一時停止（文字入力中）')
assert(translate('Silent Aim: ON')=='照準補正: ON')
assert(translate('3D Prediction: OFF')=='3D予測: OFF')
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
 local n={ClassName=class, Name=class, DescendantAdded=signal(), children={}, Activated=signal(), InputBegan=signal(), MouseButton2Click=signal(), Destroying=signal(), FocusLost=signal(), Focused=signal(),
  AbsoluteSize={X=1920,Y=1080}, IsLoaded=true, focused=false}
 function n:GetPropertyChangedSignal() return signal() end
 function n:FindFirstChild(name) for _,v in ipairs(self.children) do if v.Name==name and not v.destroyed then return v end end end
 function n:WaitForChild(name) return self:FindFirstChild(name) end
 function n:FindFirstChildOfClass(class) for _,v in ipairs(self.children) do if v.ClassName==class and not v.destroyed then return v end end end
 function n:IsA(class) return self.ClassName==class or (class=='BasePart' and (self.ClassName=='Part' or self.ClassName=='MeshPart')) end
 function n:GetDescendants()
  local result={}
  for _,child in ipairs(self.children) do
   if not child.destroyed then table.insert(result,child); for _,descendant in ipairs(child:GetDescendants()) do table.insert(result,descendant) end end
  end
  return result
 end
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
local sessionTime=0
local function time() return sessionTime end
local playerGui=Instance.new('PlayerGui')
playerGui.Name='PlayerGui'
local player=Instance.new('Player'); playerGui.Parent=player
player.Name='OLOTester'; player.DisplayName='テスト利用者'; player.UserId=12345; player.AccountAge=365
local pendingTasks={}
local task={spawn=function(fn) table.insert(pendingTasks,fn) end, defer=function(fn) fn() end, wait=function() end}
player.CharacterRemoving=signal()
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
local keys, typing = {}, nil
local inputService={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal(),WindowFocused=signal(),
 GetFocusedTextBox=function() return typing end,IsKeyDown=function(_,key) return keys[key] or false end}
local roster={player}
local playerService={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return table.clone(roster) end,
 GetUserThumbnailAsync=function(_,id,kind,size)
  assert(id==12345 and kind=='HeadShot' and size=='Size420x420')
  if avatarFail then error('thumbnail unavailable') end
  return 'rbxthumb://test-headshot',true
 end}
local workspace={CurrentCamera=nil,DescendantAdded=signal(),GetDescendants=function() return {} end}
local lighting=Instance.new('Lighting'); lighting.GlobalShadows=true
local pingFail=false
local macroEvents={}
local game={GetService=function(_,name)
 if name=='VirtualInputManager' then return {SendKeyEvent=function(_,down,key) table.insert(macroEvents,{down=down,key=key}) end} end
 if name=='Stats' then if pingFail then error('stats unavailable') end; return {Network={ServerStatsItem={['Data Ping']={GetValue=function() return 42.4 end}}}} end
 if name=='UserInputService' then return inputService end
 if name=='Players' then return playerService end
 if name=='HttpService' then return httpService end
 if name=='RunService' then return {RenderStepped=render} end
 if name=='Lighting' then return lighting end
 if name=='ReplicatedStorage' then return {FindFirstChild=function() return nil end} end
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
local vectorMeta={}
local function vector(x,y,z) return setmetatable({X=x,Y=y,Z=z},vectorMeta) end
vectorMeta.__add=function(a,b) return vector(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vectorMeta.__sub=function(a,b) return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vectorMeta.__mul=function(a,b) return vector(a.X*b,a.Y*b,a.Z*b) end
vectorMeta.__index=function(v,k)
 local magnitude=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
 if k=='Magnitude' then return magnitude end
 if k=='Unit' then return vector(v.X/magnitude,v.Y/magnitude,v.Z/magnitude) end
end
local Vector3={new=vector,zero=vector(0,0,0),yAxis=vector(0,1,0)}
local function character()
 local model=Instance.new('Model')
 local root=Instance.new('Part'); root.Name='HumanoidRootPart'; root.Parent=model; root.Position=vector(0,0,0); root.CanCollide=true
 local humanoid=Instance.new('Humanoid'); humanoid.Name='Humanoid'; humanoid.Parent=model
 humanoid.Health=100; humanoid.AutoRotate=true; humanoid.PlatformStand=false; humanoid.WalkSpeed=16
 function humanoid:ChangeState(state) self.state=state end
 return model,root,humanoid
end
workspace.CurrentCamera={CFrame={LookVector=vector(0,0,-1),RightVector=vector(1,0,0),Rotation='camera rotation'}}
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
local runtimeCaption=Instance.new('TextLabel'); runtimeCaption.Text='Focus Target'
local runtimeValue=Instance.new('TextButton'); runtimeValue.Text='Always'
local runtimeControls={runtimeCaption,runtimeValue}
local ScreenGui={Enabled=true,DescendantAdded=signal(),GetDescendants=function() return runtimeControls end}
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
local visual=body:FindFirstChild('Visuals'):FindFirstChild('ESPSection')
local combatPage=body:FindFirstChild('Combat'):FindFirstChild('AimSection')
local tabs=panel:FindFirstChild('Tabs')
assert(panel.Size[2]==900 and panel.Size[4]==680)
assert(tabs:FindFirstChild('Home').Text=='Home' and tabs:FindFirstChild('Settings').Text=='Settings')
local home=body:FindFirstChild('Home')
assert(home:FindFirstChild('AvatarPreview').ClassName=='ImageLabel')
local stats=home:FindFirstChild('SessionStats')
assert(stats.Position.X.Scale==0.5 and stats.Size.X.Scale==0.5)
assert(stats:FindFirstChild('Session').Text=='Session time: 00:00:00')
assert(stats:FindFirstChild('Level').Text=='Level: unavailable')
for _,node in ipairs(home:GetDescendants()) do
 if node.ClassName=='TextLabel' then assert(not string.find(node.Text,'User ID:',1,true) and not string.find(node.Text,'Membership:',1,true)) end
end
local data=Instance.new('Folder'); data.Name='Data'; data.Parent=player
for key,value in pairs({Level=2700,Race='Human',Beli=123456,Fragments=789}) do
 local node=Instance.new(type(value)=='string' and 'StringValue' or 'IntValue'); node.Name=key; node.Value=value; node.Parent=data
end
sessionTime=3661; render:Fire(1/60)
assert(stats:FindFirstChild('Session').Text=='Session time: 01:01:01')
assert(stats:FindFirstChild('Level').Text=='Level: 2700' and stats:FindFirstChild('Race').Text=='Race: Human')
assert(stats:FindFirstChild('Beli').Text=='Money: 123456' and stats:FindFirstChild('Fragments').Text=='Fragments: 789')
data:FindFirstChild('Race').Value='Shark'; data:FindFirstChild('Beli').Value=42
sessionTime=3662; render:Fire(1/60)
assert(stats:FindFirstChild('Race').Text=='Race: Shark' and stats:FindFirstChild('Beli').Text=='Money: 42')
assert(home:FindFirstChild('AvatarStatus').Text=='Loading headshot...')
pendingTasks[1]()
assert(home:FindFirstChild('AvatarPreview').Image=='rbxthumb://test-headshot')
assert(home:FindFirstChild('AvatarStatus').Text=='' and not home:FindFirstChild('AvatarStatus').Visible)
assert(requests==0 and not Config.ESP.Enabled and not Config.Silent.Enabled)
assert(not body:FindFirstChild('Combat'):FindFirstChild('FlySection'))
local flySection=body:FindFirstChild('Utility'):FindFirstChild('FlySection')
local flyButton=flySection:FindFirstChild('Enabled')
local flyOptions=flySection:FindFirstChild('FeatureOptions')
assert(not flyOptions.Visible and flyButton:FindFirstChild('OptionsArrow').Text=='▶')
flyButton.MouseButton2Click:Fire()
assert(flyOptions.Visible and flyButton:FindFirstChild('OptionsArrow').Text=='▼')
assert(flySection:FindFirstChild('OptionsHint').Position.Y.Offset==194)
local speed=flyOptions:FindFirstChild('Speed'):FindFirstChild('Value')
assert(flyOptions:FindFirstChild('Speed').ClassName=='Frame')
assert(speed.TextEditable and speed.Active and speed.ZIndex==2)
speed.Focused:Fire(); speed.focused=false; speed.Text='120'
render:Fire(1/60); assert(speed.Text=='120')
speed.focused=true; speed.FocusLost:Fire(); speed.focused=false
assert(speed.Text=='120')
local speedRow=flyOptions:FindFirstChild('Speed')
speedRow:FindFirstChild('Increase').Activated:Fire(); assert(speed.Text=='130')
speedRow:FindFirstChild('Decrease').Activated:Fire(); assert(speed.Text=='120')
flyButton.Activated:Fire(); render:Fire(1/60)
-- Enabled before spawn remains enabled and waits for a character.
local firstChar,firstRoot,firstHum=character(); player.Character=firstChar
local utilityPage=body:FindFirstChild('Utility')
assert(utilityPage and tabs:FindFirstChild('Utility'))
local pvpButton=utilityPage:FindFirstChild('AutoPvPSection'):FindFirstChild('AutoPvP')
assert(pvpButton and pvpButton:FindFirstChild('Label').Text=='Auto turn on PvP')
local visualPage=body:FindFirstChild('Visuals')
assert(not utilityPage:FindFirstChild('NoCameraShakeSection'))
assert(not utilityPage:FindFirstChild('FastModeSection') and not visualPage:FindFirstChild('FastModeSection'))
local shakeSection=visualPage:FindFirstChild('NoCameraShakeSection')
local shakeButton=shakeSection:FindFirstChild('NoCameraShake')
assert(shakeButton:FindFirstChild('Label').Text=='Auto turn Off Camera shake')
local shakeOptions=shakeSection:FindFirstChild('FeatureOptions')
assert(not shakeOptions.Visible); shakeButton.MouseButton2Click:Fire(); assert(shakeOptions.Visible)
local crossSection=utilityPage:FindFirstChild('CrosshairSection')
local crossButton=crossSection:FindFirstChild('Enabled')
local crossOptions=crossSection:FindFirstChild('FeatureOptions')
assert(not crossOptions.Visible); crossButton.MouseButton2Click:Fire(); assert(crossOptions.Visible)
for _,key in ipairs({'Length','Gap','Thickness','Red','Green','Blue','Opacity'}) do
 local row=crossOptions:FindFirstChild(key); assert(row.ClassName=='Frame' and row:FindFirstChild('Value').TextEditable)
end
local gapRow=crossOptions:FindFirstChild('Gap'); local gapValue=gapRow:FindFirstChild('Value')
gapValue.Text='-2'; gapValue.FocusLost:Fire(); assert(gapValue.Text=='0')
gapRow:FindFirstChild('Increase').Activated:Fire(); assert(gapValue.Text=='1')
local redValue=crossOptions:FindFirstChild('Red'):FindFirstChild('Value')
redValue.Text='999'; redValue.FocusLost:Fire(); assert(redValue.Text=='255')
local lengthValue=crossOptions:FindFirstChild('Length'):FindFirstChild('Value')
lengthValue.Text='17'; lengthValue.FocusLost:Fire()
crossButton.Activated:Fire(); render:Fire(0)
local crossOverlay=playerGui:FindFirstChild('OLOCrosshair')
assert(crossOverlay and crossOverlay.Enabled and crossOverlay:FindFirstChild('Left').Size.X.Offset==17)
crossOptions:FindFirstChild('Dot').Activated:Fire(); assert(not crossOverlay:FindFirstChild('Dot').Visible)
crossButton.Activated:Fire(); assert(not crossOverlay.Enabled)
local ezButton=body:FindFirstChild('Combat'):FindFirstChild('AutoEZSection'):FindFirstChild('Enabled')
assert(ezButton and ezButton:FindFirstChild('Label').Text=='Auto EZ' and requests==0)
local huntSection=body:FindFirstChild('Combat'):FindFirstChild('AutoBountySection')
local huntButton=huntSection:FindFirstChild('Enabled')
local huntOptions=huntSection:FindFirstChild('FeatureOptions')
assert(not huntOptions.Visible); huntButton.MouseButton2Click:Fire(); assert(huntOptions.Visible)
local huntSlot=huntOptions:FindFirstChild('Slot'):FindFirstChild('Value')
huntSlot.Text='99'; huntSlot.FocusLost:Fire(); assert(huntSlot.Text=='3')
local huntSpeed=huntOptions:FindFirstChild('Speed'):FindFirstChild('Value')
huntSpeed.Text='999'; huntSpeed.FocusLost:Fire(); assert(huntSpeed.Text=='400' and requests==0)
for key,expected in pairs({ChaseSeconds='120',StayMinutes='15',MinPlayers='12',MaxPlayers='12'}) do
 local field=huntOptions:FindFirstChild(key):FindFirstChild('Value')
 field.Text='999'; field.FocusLost:Fire(); assert(field.Text==expected,key)
end
local chaseField=huntOptions:FindFirstChild('ChaseSeconds'):FindFirstChild('Value')
chaseField.Text='1'; chaseField.FocusLost:Fire(); assert(chaseField.Text=='10')
local stayField=huntOptions:FindFirstChild('StayMinutes'):FindFirstChild('Value')
stayField.Text='1'; stayField.FocusLost:Fire(); assert(stayField.Text=='3')
local regionRow=huntOptions:FindFirstChild('Region'); regionRow.Activated:Fire()
local weaponRow=huntOptions:FindFirstChild('M1Category'); weaponRow.Activated:Fire()
assert(huntOptions:FindFirstChild('Hop') and huntOptions:FindFirstChild('M1') and requests==0)
for _,name in ipairs({'WalkOnWater','AutoHaki','AutoV3','AutoV4'}) do
 local section=utilityPage:FindFirstChild(name..'Section'); assert(section and section:FindFirstChild(name))
end
local walkSection=utilityPage:FindFirstChild('WalkSpeedSection')
local walkToggle=walkSection:FindFirstChild('WalkSpeed')
local walkOptions=walkSection:FindFirstChild('FeatureOptions')
assert(not walkOptions.Visible); walkToggle.MouseButton2Click:Fire(); assert(walkOptions.Visible)
local walkRow=walkOptions:FindFirstChild('Speed')
local walkSpeed=walkRow:FindFirstChild('Value'); assert(walkSpeed.Text=='16')
walkSpeed.Text='9999'; walkSpeed.FocusLost:Fire(); assert(walkSpeed.Text=='400')
walkToggle.Activated:Fire(); render:Fire(1/60); assert(firstHum.WalkSpeed==400)
walkRow:FindFirstChild('Decrease').Activated:Fire(); render:Fire(1/60); assert(firstHum.WalkSpeed==390)
walkToggle.Activated:Fire(); render:Fire(1/60); assert(firstHum.WalkSpeed==16)
walkSpeed.Text='100'; walkSpeed.FocusLost:Fire()
assert(requests==0)
keys.W=true; keys.D=true; render:Fire(1/60)
local velocity=firstRoot:FindFirstChild('OLOFlyVelocity')
assert(velocity and math.abs(velocity.VectorVelocity.Magnitude-120)<0.001)
assert(firstHum.PlatformStand and not firstHum.AutoRotate)
render:Fire(1/60); assert(firstRoot:FindFirstChild('OLOFlyVelocity')==velocity)
typing={}; render:Fire(1/60); assert(velocity.VectorVelocity.Magnitude==0)
typing=nil; inputService.WindowFocusReleased:Fire(); render:Fire(1/60)
assert(velocity.VectorVelocity.Magnitude==0)
inputService.WindowFocused:Fire(); keys={Space=true}; render:Fire(1/60)
assert(velocity.VectorVelocity.Y==120)
keys={LeftControl=true}; render:Fire(1/60); assert(velocity.VectorVelocity.Y==-120)
speed.Text='nan'; speed.FocusLost:Fire(); assert(speed.Text=='120')
speed.Text='9999'; speed.FocusLost:Fire(); render:Fire(1/60)
assert(speed.Text=='300' and velocity.VectorVelocity.Y==-300)
speed.Text='0'; speed.FocusLost:Fire(); assert(speed.Text=='1')
speed.Text='120'; speed.FocusLost:Fire()
firstHum.Health=0; render:Fire(1/60)
assert(velocity.destroyed and firstHum.AutoRotate and not firstHum.PlatformStand)
local nextChar,nextRoot,nextHum=character(); player.Character=nextChar
keys={W=true}; render:Fire(1/60)
assert(nextRoot:FindFirstChild('OLOFlyVelocity'))
local savedCamera=workspace.CurrentCamera; workspace.CurrentCamera=nil; render:Fire(1/60)
assert(nextHum.AutoRotate and not nextRoot:FindFirstChild('OLOFlyVelocity'))
workspace.CurrentCamera=savedCamera; render:Fire(1/60)
assert(nextRoot:FindFirstChild('OLOFlyVelocity'))
player.CharacterRemoving:Fire(); player.Character=nil
assert(nextHum.AutoRotate and not nextHum.PlatformStand)
player.Character,firstRoot,firstHum=character(); render:Fire(1/60)
flyButton.Activated:Fire()
assert(firstHum.AutoRotate and not firstHum.PlatformStand and not firstRoot:FindFirstChild('OLOFlyVelocity'))
assert(requests==0 and not Config.Silent.Enabled)
-- Auto Follow has its own numeric options and never enables the combat runtime.
local followSection=body:FindFirstChild('Combat'):FindFirstChild('AutoFollowSection')
local followButton=followSection:FindFirstChild('Enabled')
local followOptions=followSection:FindFirstChild('FeatureOptions')
assert(not followOptions.Visible)
followButton.MouseButton2Click:Fire(); assert(followOptions.Visible)
local followRow=followOptions:FindFirstChild('Speed')
local followSpeed=followRow:FindFirstChild('Value')
assert(followSpeed.Text=='60')
local targetList=followOptions:FindFirstChild('FollowTargetList')
assert(targetList and targetList.ClassName=='ScrollingFrame' and targetList.ScrollBarThickness==4)
assert(targetList:FindFirstChild('Target_0').Text=='Auto (Nearest)')
assert(not targetList:FindFirstChild('Target_12345'))
local description=followOptions:FindFirstChild('FollowDescription')
assert(string.find(description.Text,'1 to 400',1,true) and string.find(description.Text,'obstacles',1,true))
followSpeed.Text='90'; followSpeed.FocusLost:Fire()
followRow:FindFirstChild('Increase').Activated:Fire(); assert(followSpeed.Text=='100' and speed.Text=='120')
followRow:FindFirstChild('Decrease').Activated:Fire(); assert(followSpeed.Text=='90')
for _,input in ipairs({'bad','nan','inf'}) do
 followSpeed.Text=input; followSpeed.FocusLost:Fire(); assert(followSpeed.Text=='90')
end
followSpeed.Text='9999'; followSpeed.FocusLost:Fire(); assert(followSpeed.Text=='400')
followRow:FindFirstChild('Increase').Activated:Fire(); assert(followSpeed.Text=='400')
followSpeed.Text='390'; followSpeed.FocusLost:Fire()
followRow:FindFirstChild('Increase').Activated:Fire(); assert(followSpeed.Text=='400')
followSpeed.Text='0'; followSpeed.FocusLost:Fire(); assert(followSpeed.Text=='1')
followSpeed.Text='90'; followSpeed.FocusLost:Fire()
local farChar,farRoot=character(); farRoot.Position=vector(100,0,0)
local nearChar,nearRoot,nearHum=character(); nearRoot.Position=vector(0,30,0)
local farPlayer={Character=farChar,UserId=200,Name='Far',DisplayName='遠い人'}; local nearPlayer={Character=nearChar,UserId=300,Name='Near',DisplayName='近い人'}
roster={player,farPlayer,nearPlayer,{UserId=400,Name='Unspawned',DisplayName='未出現'}}
followButton.Activated:Fire(); render:Fire(1/60)
local function followVelocity() return firstRoot:FindFirstChild('OLOFlyVelocity') end
assert(followVelocity().VectorVelocity.Y==90 and followVelocity().VectorVelocity.X==0)
assert(firstHum.PlatformStand and requests==0)
-- The visible list selects by UserId, immediately changing pursuit and restoring collisions.
local farRow=targetList:FindFirstChild('Target_200')
assert(farRow.Text=='遠い人 (@Far)' and targetList:FindFirstChild('Target_400'))
farRow.Activated:Fire(); assert(firstRoot.CanCollide)
render:Fire(1/60); assert(followVelocity().VectorVelocity.X==90 and followVelocity().VectorVelocity.Y==0)
assert(farRow.TextColor3=='00FFCC')
-- Missing/dead selected players stop instead of silently chasing someone else.
farChar:FindFirstChildOfClass('Humanoid').Health=0
render:Fire(1/60); assert(not followVelocity() and firstRoot.CanCollide)
farChar:FindFirstChildOfClass('Humanoid').Health=100
render:Fire(1/60); assert(followVelocity().VectorVelocity.X==90)
playerService.PlayerRemoving:Fire(farPlayer)
assert(not targetList:FindFirstChild('Target_200') and not followVelocity() and firstRoot.CanCollide)
roster={player,nearPlayer}; render:Fire(1/60)
assert(not followVelocity() and followOptions:FindFirstChild('FollowTargetUnavailable').Visible)
roster={player,farPlayer,nearPlayer}; playerService.PlayerAdded:Fire(farPlayer)
render:Fire(1/60); assert(followVelocity().VectorVelocity.X==90)
assert(not followOptions:FindFirstChild('FollowTargetUnavailable').Visible)
targetList:FindFirstChild('Target_0').Activated:Fire(); render:Fire(1/60)
assert(followVelocity().VectorVelocity.Y==90)
assert(requests==0)
assert(firstRoot.CanCollide==false)
local accessory=Instance.new('Accessory'); accessory.Parent=player.Character
local handle=Instance.new('MeshPart'); handle.Parent=accessory; handle.CanCollide=true
local ghost=Instance.new('Part'); ghost.Parent=player.Character; ghost.CanCollide=false
render:Fire(1/60); assert(not handle.CanCollide and not ghost.CanCollide)
followSpeed.Text='400'; followSpeed.FocusLost:Fire(); nearRoot.Position=vector(0,1000,0); farRoot.Position=vector(2000,0,0)
render:Fire(1/60); assert(followVelocity().VectorVelocity.Y==400)
followSpeed.Text='90'; followSpeed.FocusLost:Fire(); nearRoot.Position=vector(0,30,0); farRoot.Position=vector(100,0,0)
nearHum.Health=0; render:Fire(1/60)
assert(followVelocity().VectorVelocity.X==90)
nearHum.Health=100; nearRoot.Position=vector(0,0,5.5); render:Fire(1/60)
assert(math.abs(followVelocity().VectorVelocity.Z-30)<0.001)
nearRoot.Position=vector(0,0,5); render:Fire(1/60)
assert(followVelocity().VectorVelocity.Magnitude==0)
assert(firstRoot.CanCollide and handle.CanCollide and not ghost.CanCollide)
nearRoot.Position=vector(0,0,0); render:Fire(1/60)
assert(followVelocity().VectorVelocity.Magnitude==0)
nearRoot.Position=vector(0,30,0); typing={}; render:Fire(1/60)
assert(followVelocity().VectorVelocity.Magnitude==0 and firstRoot.CanCollide)
typing=nil; render:Fire(1/60); inputService.WindowFocusReleased:Fire()
assert(followVelocity().VectorVelocity.Magnitude==0 and firstRoot.CanCollide)
render:Fire(1/60); assert(followVelocity().VectorVelocity.Magnitude==0)
inputService.WindowFocused:Fire(); render:Fire(1/60); assert(followVelocity().VectorVelocity.Y==90)
-- Manual Fly wins when both are enabled and Auto Follow resumes when it ends.
keys={W=true}; flyButton.Activated:Fire(); render:Fire(1/60)
assert(followVelocity().VectorVelocity.Z==-120 and followVelocity().VectorVelocity.Y==0)
assert(firstRoot.CanCollide and handle.CanCollide and not ghost.CanCollide)
flyButton.Activated:Fire(); render:Fire(1/60); assert(followVelocity().VectorVelocity.Y==90)
roster={player}; render:Fire(1/60)
assert(not followVelocity() and firstHum.AutoRotate and not firstHum.PlatformStand and firstRoot.CanCollide)
roster={player,nearPlayer}; render:Fire(1/60); assert(followVelocity())
firstHum.Health=0; render:Fire(1/60); assert(not followVelocity() and firstRoot.CanCollide)
firstHum.Health=100; render:Fire(1/60); assert(followVelocity())
player.CharacterRemoving:Fire(); assert(not followVelocity() and firstHum.AutoRotate and firstRoot.CanCollide)
player.Character,firstRoot,firstHum=character(); render:Fire(1/60); assert(followVelocity())
followButton.Activated:Fire()
assert(not followVelocity() and firstHum.AutoRotate and not firstHum.PlatformStand and firstRoot.CanCollide)
roster={player}; keys={}
assert(requests==0 and not Config.Silent.Enabled)
local hudSection=body:FindFirstChild('Visuals'):FindFirstChild('HUDSection')
local hudButton=hudSection:FindFirstChild('Enabled')
local hudOptions=hudSection:FindFirstChild('FeatureOptions')
local hud=gui:FindFirstChild('HUD')
assert(not hud.Visible and not hudOptions.Visible)
hudButton.MouseButton2Click:Fire(); assert(hudOptions.Visible and not hud.Visible)
hudButton.Activated:Fire(); render:Fire(0.5)
assert(hud.Visible and hud:FindFirstChild('FPS').Text=='FPS: 2')
assert(hud:FindFirstChild('Ping').Text=='Ping: 42 ms')
assert(hud.Position.X.Offset==1608 and hud.Position.Y.Offset==12)
for _,key in ipairs({'FPS','Ping','PlayerList'}) do
 hudOptions:FindFirstChild(key).Activated:Fire(); assert(not hud:FindFirstChild(key).Visible)
 hudOptions:FindFirstChild(key).Activated:Fire(); assert(hud:FindFirstChild(key).Visible)
end
local visitor={UserId=500,Name='Visitor',DisplayName='Guest'}
table.insert(roster,visitor); playerService.PlayerAdded:Fire(visitor)
assert(string.find(hud:FindFirstChild('PlayerList'):FindFirstChild('Label').Text,'Guest (@Visitor)',1,true))
roster={player}; playerService.PlayerRemoving:Fire(visitor)
assert(not string.find(hud:FindFirstChild('PlayerList'):FindFirstChild('Label').Text,'Visitor',1,true))
pingFail=true; render:Fire(0.5); assert(hud:FindFirstChild('Ping').Text=='Ping: unavailable'); pingFail=false
hudOptions:FindFirstChild('FPS').Activated:Fire()
assert(hud:FindFirstChild('Ping').Position.Y.Offset==0)
assert(hud.BackgroundTransparency==1 and not hud:FindFirstChild('UIStroke'))
assert(hud:FindFirstChild('DragHandle').Text=='')
for _,child in ipairs(hud.children) do
 assert(child.ClassName~='UICorner' and child.ClassName~='UIStroke')
 if child.ClassName=='TextLabel' or child.ClassName=='TextButton' or child.ClassName=='ScrollingFrame' then
  assert(child.BackgroundTransparency==1)
 end
end
assert(requests==0 and not Config.Silent.Enabled and not Config.ESP.Enabled)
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
assert(panel.Visible and body:FindFirstChild('Visuals').Visible and not body:FindFirstChild('Combat').Visible)
if '${first}'=='Combat' then combatPage:FindFirstChild('enabled').Activated:Fire() end
visual:FindFirstChild('Enabled').Activated:Fire()
render:Fire(1/60)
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
distance.focused=true; distance.Text='1750'; render:Fire(1/60); assert(distance.Text=='1750')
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
local languageButton=configPage:FindFirstChild('Language')
languageButton.Activated:Fire(); render:Fire(1/60)
assert(languageButton.Text=='言語: 日本語' and tabs:FindFirstChild('Home').Text=='ホーム')
assert(stats:FindFirstChild('Race').Text=='種族: Shark' and stats:FindFirstChild('Beli').Text=='所持金: 42')
assert(runtimeCaption.Text=='固定する対象' and runtimeValue.Text=='常時' and Config.Silent.Mode=='Always')
assert(flyOptions:FindFirstChild('Speed'):FindFirstChild('Label').Text=='速度（studs/秒）')
assert(followOptions:FindFirstChild('Speed'):FindFirstChild('Label').Text=='速度（studs/秒）')
assert(string.find(description.Text,'1〜400',1,true) and string.find(description.Text,'すり抜け',1,true))
assert(targetList:FindFirstChild('Target_0').Text=='自動（最も近い人）')
assert(followSection:FindFirstChild('OptionsHint').Text=='自動追尾を右クリックしてオプションを開閉します。')
assert(visual:FindFirstChild('OptionsHint').Text=='プレイヤーESPを右クリックしてオプションを開閉します。')
local lateCaption=Instance.new('TextLabel'); lateCaption.Text='Predict X'
ScreenGui.DescendantAdded:Fire(lateCaption); assert(lateCaption.Text=='X方向の予測')
runtimeValue.Text='Hold'; render:Fire(1/60); assert(runtimeValue.Text=='押している間')
assert(string.find(hud:FindFirstChild('PlayerList'):FindFirstChild('Label').Text,'プレイヤー（1）',1,true))
assert(string.find(hud:FindFirstChild('PlayerList'):FindFirstChild('Label').Text,'テスト利用者 (@OLOTester)',1,true))
languageButton.Activated:Fire(); render:Fire(1/60)
assert(languageButton.Text=='Language: English' and tabs:FindFirstChild('Home').Text=='Home')
assert(runtimeCaption.Text=='Focus Target' and runtimeValue.Text=='Hold' and lateCaption.Text=='Predict X')
assert(flyOptions:FindFirstChild('Speed'):FindFirstChild('Label').Text=='Speed (studs/s)')
-- Macro slots expose independent timing, modes and key bindings.
local macroPage=body:FindFirstChild('Macro')
assert(macroPage and tabs:FindFirstChild('Macro'))
local slotPages=macroPage:FindFirstChild('SlotPages')
local slotTabs=macroPage:FindFirstChild('SlotTabs')
local ms1=slotPages:FindFirstChild('MacroSlot1')
local ms2=slotPages:FindFirstChild('MacroSlot2')
local ms3=slotPages:FindFirstChild('MacroSlot3')
assert(ms1 and ms2 and ms3 and not slotPages:FindFirstChild('MacroSlot4'))
assert(ms1.Visible and not ms2.Visible and not ms3.Visible)
for i=1,3 do
 slotTabs:FindFirstChild('Slot'..i).Activated:Fire()
 assert(ms1.Visible==(i==1) and ms2.Visible==(i==2) and ms3.Visible==(i==3))
 local slot=slotPages:FindFirstChild('MacroSlot'..i)
 for step=1,10 do assert(slot:FindFirstChild('Step'..step)) end
 assert(not slot:FindFirstChild('Step11'))
end
slotTabs:FindFirstChild('Slot1').Activated:Fire()
local beforeMacroCharacter=player.Character
player.Character=character()
for step=2,5 do ms1:FindFirstChild('Step'..step):FindFirstChild('Enabled').Activated:Fire() end
local mz=ms1:FindFirstChild('Step1')
local tenth=ms1:FindFirstChild('Step10')
render:Fire(0)
assert(tenth:FindFirstChild('Key').Text=='F')
tenth:FindFirstChild('Key').Activated:Fire(); render:Fire(0)
assert(tenth:FindFirstChild('Key').Text=='Z')
render:Fire(0)
assert(mz:FindFirstChild('Category').Text=='Weapon: Current')
for _,kind in ipairs({'Melee','Fruit','Sword','Gun','Current'}) do
 mz:FindFirstChild('Category').Activated:Fire(); render:Fire(0)
 assert(mz:FindFirstChild('Category').Text=='Weapon: '..kind)
end
assert(ms2:FindFirstChild('Step1'):FindFirstChild('Category').Text=='Weapon: Current')
mz:FindFirstChild('Mode').Activated:Fire()
mz:FindFirstChild('Duration').Text='0.4'; mz:FindFirstChild('Duration').FocusLost:Fire()
mz:FindFirstChild('At').Text='0.2'; mz:FindFirstChild('At').FocusLost:Fire()
ms1:FindFirstChild('Bind').Activated:Fire()
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode={Name='K'}},false)
render:Fire(0)
assert(ms1:FindFirstChild('Bind').Text=='Bind: K')
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false)
render:Fire(0.1); assert(#macroEvents==0)
render:Fire(0.1); assert(#macroEvents==1 and macroEvents[1].down and macroEvents[1].key=='Z')
render:Fire(0.2); assert(#macroEvents==1)
render:Fire(0.21); assert(#macroEvents==2 and not macroEvents[2].down)
render:Fire(0.2) -- The final skill remains running until its completion window ends.
-- Stop the held key immediately on focus loss, or by repeating the bind.
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false)
render:Fire(0.2); assert(macroEvents[#macroEvents].down)
inputService.WindowFocusReleased:Fire(); assert(not macroEvents[#macroEvents].down)
inputService.WindowFocused:Fire()
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false)
render:Fire(0.2)
inputService.InputBegan:Fire({UserInputType='Keyboard',KeyCode='K'},false)
assert(not macroEvents[#macroEvents].down)
-- Tap and Hold configuration is separate for every key and slot.
render:Fire(0)
assert(mz:FindFirstChild('Mode').Text=='Hold')
assert(ms2:FindFirstChild('Step1'):FindFirstChild('Mode').Text=='Tap')
assert(ms3:FindFirstChild('Step5'):FindFirstChild('Mode').Text=='Tap')
player.Character=beforeMacroCharacter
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
assert(stored['OLO-config-12345.json'] and string.find(configStatus.Text,'saved to file',1,true))
Config.Silent.Enabled=false; Config.Silent.Prediction=true; Config.Silent.Mode='Always'
Config.ESP.Enabled=false; Config.ESP.Box='Off'; Config.ESP.MaxDistance=500
panel.Position=UDim2.fromOffset(0,0)
loadConfig.Activated:Fire()
assert(Config.Silent.Enabled and not Config.Silent.Prediction and Config.Silent.Mode=='Hold')
assert(Config.ESP.Enabled and Config.ESP.Box=='2D' and Config.ESP.MaxDistance==3250)
assert(panel.Position.X.Offset==100 and panel.Position.Y.Offset==120, configStatus.Text)
-- Macro timing and binding settings round-trip, with invalid loads rejected atomically.
local macroSaved=encodedValues[tonumber(stored['OLO-config-12345.json'])]
assert(macroSaved.features.Macro[1].Bind=='K' and macroSaved.features.Macro[1].Steps[1].Mode=='Hold')
assert(macroSaved.features.Macro[1].Steps[1].At==0.2 and macroSaved.features.Macro[1].Steps[1].Duration==0.4)
assert(macroSaved.features.Macro[1].Steps[1].Category=='Current')
assert(#macroSaved.features.Macro[1].Steps==10 and macroSaved.features.Macro[1].Steps[10].Key=='Z')
assert(not macroSaved.features.Macro[1].Steps[10].Enabled)
macroSaved.features.Macro[1].Steps[1].Category='Fruit'
loadConfig.Activated:Fire(); render:Fire(0)
assert(mz:FindFirstChild('Category').Text=='Weapon: Fruit')
macroSaved.features.Macro[1].Steps[1].Category=nil
loadConfig.Activated:Fire(); render:Fire(0)
assert(mz:FindFirstChild('Category').Text=='Weapon: Current')
macroSaved.features.Macro[1].Steps[1].At=-1
Config.ESP.MaxDistance=777; loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==777)
macroSaved.features.Macro[1].Steps[1].At=0.2
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
local oldMacro=macroSaved.features.Macro; macroSaved.features.Macro=nil
loadConfig.Activated:Fire(); render:Fire(0)
assert(ms1:FindFirstChild('Bind').Text=='Bind: None' and mz:FindFirstChild('Mode').Text=='Tap')
macroSaved.features.Macro=oldMacro
loadConfig.Activated:Fire(); render:Fire(0)
assert(ms1:FindFirstChild('Bind').Text=='Bind: K' and mz:FindFirstChild('Mode').Text=='Hold')
-- Malformed/account-mismatched files leave the current settings untouched.
local savedText=stored['OLO-config-12345.json']
stored['OLO-config-12345.json']='broken'
loadConfig.Activated:Fire(); assert(not string.find(configStatus.Text,'Configuration loaded.',1,true))
assert(Config.ESP.MaxDistance==3250)
encodedValues[tonumber(savedText)].userId=999
stored['OLO-config-12345.json']=savedText
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
encodedValues[tonumber(savedText)].userId=12345
-- Filesystem failure is reported, and unsupported filesystems use session storage.
shared.writefile=function() error('disk full') end
saveConfig.Activated:Fire(); assert(string.find(configStatus.Text,'disk full',1,true))
shared.writefile=nil; shared.readfile=nil
saveConfig.Activated:Fire(); assert(string.find(configStatus.Text,'this session',1,true))
Config.ESP.MaxDistance=500
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
local handle=panel:FindFirstChild('Header'):FindFirstChild('DragHandle')
local function mouse(kind,x,y) return {UserInputType=kind,Position={X=x,Y=y}} end
local function dragFrom(handle,x,y,toX,toY)
 handle.InputBegan:Fire(mouse('MouseButton1',x,y))
 inputService.InputChanged:Fire(mouse('MouseMovement',toX,toY))
 inputService.InputEnded:Fire(mouse('MouseButton1',toX,toY))
end
-- HUD remains draggable while the main window is closed and its position is restored.
local oldHUDX=hud.Position.X.Offset
panel.Visible=false
dragFrom(hud:FindFirstChild('Ping'),0,0,-200,50)
assert(hud.Position.X.Offset==oldHUDX-200 and hud.Position.Y.Offset==62)
saveConfig.Activated:Fire()
hudButton.Activated:Fire(); hudOptions:FindFirstChild('FPS').Activated:Fire()
speed.Text='200'; speed.FocusLost:Fire()
hud.Position=UDim2.fromOffset(0,0)
loadConfig.Activated:Fire(); render:Fire(1/60)
assert(hud.Visible and not hud:FindFirstChild('FPS').Visible and speed.Text=='120')
assert(hud.Position.X.Offset==oldHUDX-200 and hud.Position.Y.Offset==62)
-- Language round-trips with the config, including labels created by the runtime.
languageButton.Activated:Fire(); saveConfig.Activated:Fire()
languageButton.Activated:Fire(); loadConfig.Activated:Fire(); render:Fire(1/60)
assert(languageButton.Text=='言語: 日本語' and runtimeCaption.Text=='固定する対象')
languageButton.Activated:Fire(); saveConfig.Activated:Fire()
-- Invalid language rejects the entire load before runtime settings change.
local languageText=shared.__OLOConfigs['OLO-config-12345.json']
encodedValues[tonumber(languageText)].language='invalid'; Config.ESP.MaxDistance=500
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
encodedValues[tonumber(languageText)].language='en'; loadConfig.Activated:Fire()
assert(Config.ESP.MaxDistance==3250)
-- New feature settings round-trip and malformed loads are atomic.
pvpButton.Activated:Fire(); ezButton.Activated:Fire(); crossButton.Activated:Fire()
shakeButton.Activated:Fire(); render:Fire(0)
assert(lighting.GlobalShadows)
saveConfig.Activated:Fire()
local extraText=shared.__OLOConfigs['OLO-config-12345.json']
local extraSaved=encodedValues[tonumber(extraText)]
assert(extraSaved.features.Utility.AutoPvP and extraSaved.features.AutoEZ.Enabled)
assert(extraSaved.features.Utility.NoCameraShake and extraSaved.features.Utility.FastMode==nil)
extraSaved.features.Utility.FastMode=true -- Legacy fast mode must be ignored and dropped on save.
shakeButton.Activated:Fire(); assert(lighting.GlobalShadows)
assert(extraSaved.features.Crosshair.Enabled and extraSaved.features.Crosshair.Length==17 and not extraSaved.features.Crosshair.Dot)
pvpButton.Activated:Fire(); ezButton.Activated:Fire(); crossButton.Activated:Fire()
loadConfig.Activated:Fire(); render:Fire(0); assert(crossOverlay.Enabled and lengthValue.Text=='17')
assert(lighting.GlobalShadows)
saveConfig.Activated:Fire()
local migrated=encodedValues[tonumber(shared.__OLOConfigs['OLO-config-12345.json'])]
assert(migrated.features.Utility.FastMode==nil and migrated.features.Utility.NoCameraShake)
extraSaved=migrated
for _,key in ipairs({'NoCameraShake'}) do
 extraSaved.features.Utility[key]='yes'; Config.ESP.MaxDistance=500
 loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
 extraSaved.features.Utility[key]=true
end
for _,bad in ipairs({-1,0/0,math.huge,'10'}) do
 extraSaved.features.Crosshair.Length=bad; Config.ESP.MaxDistance=500
 loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
end
extraSaved.features.Crosshair.Length=17; extraSaved.features.AutoEZ.Enabled='yes'
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
extraSaved.features.AutoEZ=nil; extraSaved.features.Crosshair=nil; extraSaved.features.Utility.AutoPvP=nil
extraSaved.features.Utility.NoCameraShake=nil; extraSaved.features.Utility.FastMode=nil
loadConfig.Activated:Fire(); render:Fire(0)
assert(not crossOverlay.Enabled and lengthValue.Text=='8')
saveConfig.Activated:Fire()
local legacyNew=encodedValues[tonumber(shared.__OLOConfigs['OLO-config-12345.json'])]
assert(not legacyNew.features.Utility.AutoPvP and not legacyNew.features.AutoEZ.Enabled and not legacyNew.features.Crosshair.Enabled)
assert(not legacyNew.features.Utility.NoCameraShake and not legacyNew.features.Utility.FastMode and lighting.GlobalShadows)
-- Utility settings round-trip and legacy files acquire disabled defaults.
walkToggle.Activated:Fire(); saveConfig.Activated:Fire()
local utilityText=shared.__OLOConfigs['OLO-config-12345.json']
local utilitySaved=encodedValues[tonumber(utilityText)]
assert(utilitySaved.features.Utility.WalkSpeed and utilitySaved.features.Utility.Speed==100)
walkSpeed.Text='200'; walkSpeed.FocusLost:Fire(); walkToggle.Activated:Fire()
loadConfig.Activated:Fire(); render:Fire(1/60); assert(walkSpeed.Text=='100')
for _,bad in ipairs({0,401,0/0,math.huge,'100'}) do
 utilitySaved.features.Utility.Speed=bad; Config.ESP.MaxDistance=500
 loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
end
utilitySaved.features.Utility.Speed=100; utilitySaved.features.Utility.AutoHaki='true'
Config.ESP.MaxDistance=500; loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
utilitySaved.features.Utility=nil; loadConfig.Activated:Fire(); render:Fire(1/60)
assert(walkSpeed.Text=='16' and walkToggle:FindFirstChild('Label').Text=='Walk Speed')
saveConfig.Activated:Fire()
-- Invalid added options must reject the entire load before runtime settings change.
local currentText=shared.__OLOConfigs['OLO-config-12345.json']
encodedValues[tonumber(currentText)].features.Fly.Speed=0/0
Config.ESP.MaxDistance=500
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
encodedValues[tonumber(currentText)].features.Fly.Speed=120
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
-- Auto Follow round-trips without changing Fly speed and validates atomically.
Config.ESP.MaxDistance=3250
roster={player,nearPlayer}; playerService.PlayerAdded:Fire(nearPlayer)
targetList:FindFirstChild('Target_300').Activated:Fire()
followButton.Activated:Fire(); saveConfig.Activated:Fire()
local followText=shared.__OLOConfigs['OLO-config-12345.json']
local followSaved=encodedValues[tonumber(followText)]
assert(followSaved.features.AutoFollow.Enabled and followSaved.features.AutoFollow.Speed==90)
assert(followSaved.features.AutoFollow.TargetUserId==300)
targetList:FindFirstChild('Target_0').Activated:Fire()
followButton.Activated:Fire(); followSpeed.Text='30'; followSpeed.FocusLost:Fire()
loadConfig.Activated:Fire(); render:Fire(1/60)
assert(followSpeed.Text=='90' and speed.Text=='120')
assert(targetList:FindFirstChild('Target_300').TextColor3=='00FFCC')
followSaved.features.AutoFollow.Speed=400; loadConfig.Activated:Fire(); render:Fire(1/60)
assert(followSpeed.Text=='400' and speed.Text=='120')
saveConfig.Activated:Fire()
assert(encodedValues[tonumber(shared.__OLOConfigs['OLO-config-12345.json'])].features.AutoFollow.Speed==400)
shared.__OLOConfigs['OLO-config-12345.json']=followText
for _,bad in ipairs({0,401,0/0,math.huge,'60'}) do
 followSaved.features.AutoFollow.Speed=bad; Config.ESP.MaxDistance=500
 loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
end
followSaved.features.AutoFollow.Speed=90
for _,bad in ipairs({-1,1.5,0/0,math.huge,'300',true}) do
 followSaved.features.AutoFollow.TargetUserId=bad; Config.ESP.MaxDistance=500
 loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
end
-- Older AutoFollow configurations without a target retain nearest-player behavior.
followSaved.features.AutoFollow.TargetUserId=nil
loadConfig.Activated:Fire(); render:Fire(1/60)
assert(targetList:FindFirstChild('Target_0').TextColor3=='00FFCC')
Config.ESP.MaxDistance=500
followSaved.features.AutoFollow.Enabled='true'
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==500)
followSaved.features.AutoFollow=nil
loadConfig.Activated:Fire(); render:Fire(1/60)
assert(Config.ESP.MaxDistance==3250 and followSpeed.Text=='60')
assert(not firstRoot:FindFirstChild('OLOFlyVelocity'))
saveConfig.Activated:Fire()
currentText=shared.__OLOConfigs['OLO-config-12345.json']
-- Old schema-1 files without Fly/HUD fields remain loadable.
encodedValues[tonumber(currentText)].features=nil; encodedValues[tonumber(currentText)].hud=nil; encodedValues[tonumber(currentText)].language=nil
loadConfig.Activated:Fire(); assert(Config.ESP.MaxDistance==3250)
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
flyButton.Activated:Fire(); render:Fire(1/60)
saveConfig.Activated:Fire(); flyButton.Activated:Fire(); render:Fire(1/60)
assert(firstHum.AutoRotate)
loadConfig.Activated:Fire(); render:Fire(1/60)
assert(not firstHum.AutoRotate and firstRoot:FindFirstChild('OLOFlyVelocity'))
saved=panel.Position
-- Unloading during pursuit restores the humanoid and removes the shared actuator.
flyButton.Activated:Fire(); followButton.Activated:Fire(); roster={player,nearPlayer}
inputService.WindowFocused:Fire(); render:Fire(1/60)
assert(firstRoot:FindFirstChild('OLOFlyVelocity') and not firstHum.AutoRotate)
gui:Destroy(); assert(not alive and firstHum.AutoRotate and not firstRoot:FindFirstChild('OLOFlyVelocity'))
inputService.InputChanged:Fire(mouse('MouseMovement',100,100)); assert(panel.Position==saved)
-- Thumbnail failures stay visible; a late completion never updates a destroyed GUI.
avatarFail=true; runMain(); pendingTasks[2]()
local second=playerGui:FindFirstChild('OLO')
assert(string.find(second:FindFirstChild('Window'):FindFirstChild('Content'):FindFirstChild('Home'):FindFirstChild('AvatarStatus').Text,'unavailable',1,true))
avatarFail=false; runMain()
local third=playerGui:FindFirstChild('OLO')
local thirdPortrait=third:FindFirstChild('Window'):FindFirstChild('Content'):FindFirstChild('Home'):FindFirstChild('AvatarPreview')
third:Destroy(); pendingTasks[3]()
assert(thirdPortrait.Image=='')
return true
`);
  });
}

async function checkLuau(name, source) {
  const vm = await LuauState.createAsync();
  try { assert.deepEqual(await vm.loadstring(source, name, true)(), [true]); }
  catch (error) {
    const line = Number(error.message.match(/\]:(\d+):/)?.[1]);
    if (line) console.error(`${name}:${line}: ${source.split('\n')[line - 1]}`);
    throw error;
  }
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
