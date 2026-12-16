-- Client-side LocalScript. Set the Roblox image asset ID here.
local ICON_ID = "139314298804692"

local VERSION = "v0.0.8"

local function mount(playerGui, iconId)
	local previous = playerGui:FindFirstChild("OLO")
	if previous then
		previous:Destroy()
	end

	local id = (iconId or ""):match("%d+")
	local accent = Color3.fromHex("00FFCC")
	local background = Color3.fromHex("090E0D")
	local white = Color3.fromHex("F1FAF8")
	local muted = Color3.fromHex("A0B6B1")
	local line = Color3.fromHex("243833")
	local function create(class, parent, props)
		local item = Instance.new(class)
		for key, value in pairs(props) do
			item[key] = value
		end
		item.Parent = parent
		return item
	end

	local function finish(box, radius)
		create("UICorner", box, {CornerRadius = UDim.new(0, radius)})
		return create("UIStroke", box, {Color = line, Thickness = 1})
	end

	local function label(parent, value, y, height, size, color, bold)
		return create("TextLabel", parent, {
			Name = "Label", Text = value, TextSize = size, TextColor3 = color,
			Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
			BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, height),
		})
	end

	local gui = create("ScreenGui", nil, {
		Name = "OLO", ResetOnSpawn = false, AutoLocalize = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local launcher = create("ImageButton", gui, {
		Name = "ToggleOLO", Size = UDim2.fromOffset(56, 56),
		Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(),
		BorderSizePixel = 0, AutoButtonColor = false, ScaleType = Enum.ScaleType.Fit,
		Image = id and ("rbxassetid://" .. id) or "",
	})
	local outline = finish(launcher, 12)
	local fallback = label(launcher, "OLO", 0, 56, 14, accent, true)
	fallback.TextXAlignment = Enum.TextXAlignment.Center
	local function updateImage()
		fallback.Visible = not id or not launcher.IsLoaded
	end
	launcher:GetPropertyChangedSignal("IsLoaded"):Connect(updateImage)
	updateImage()

	local panel = create("Frame", gui, {
		Name = "Window", Visible = false, Active = true,
		BackgroundColor3 = background, BorderSizePixel = 0,
	})
	finish(panel, 16)
	local function layout()
		local viewport = gui.AbsoluteSize
		local beside = viewport.Y < 350 and viewport.X >= 390
		local x, y = beside and 80 or 12, beside and 12 or 80
		panel.Position = UDim2.fromOffset(x, y)
		panel.Size = UDim2.fromOffset(math.clamp(viewport.X - x - 12, 1, 400),
			math.clamp(viewport.Y - y - 12, 1, 258))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local header = create("Frame", panel, {
		Name = "Header", BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 40),
	})
	label(header, "OLO", 0, 40, 24, white, true)
	local version = label(header, VERSION, 0, 40, 13, accent, false)
	version.TextXAlignment = Enum.TextXAlignment.Right
	local nav = create("Frame", panel, {
		Name = "Tabs", Position = UDim2.fromOffset(16, 58),
		Size = UDim2.new(1, -32, 0, 46), BackgroundColor3 = line, BorderSizePixel = 0,
	})
	local body = create("ScrollingFrame", panel, {
		Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(20, 114), Size = UDim2.new(1, -40, 1, -128),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
		ScrollBarImageColor3 = accent,
	})

	local runService = game:GetService("RunService")
	local players = game:GetService("Players")
	local collection = game:GetService("CollectionService")
	local enabled = {box = false, name = false, health = false, distance = false}
	local overlays = {box = {}, name = {}}
	local frameConnection

	-- OLO-owned implementation: no external script is executed or copied.
	-- Hooks are installed once and dispatch through replaceable session state.
	local input = game:GetService("UserInputService")
	local storage = game:GetService("ReplicatedStorage")
	local env = type(getgenv) == "function" and getgenv() or _G
	local aim = {enabled = false, prediction = false, alive = true, position = nil, part = nil}
	env.__OLOAim = aim
	local mouse = players.LocalPlayer:GetMouse()
	local aimConnections = {}
	local aimStatus
	local skillKeys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V}
	local releasedAt = -math.huge
	local bypassUntil = 0
	local heldSkill = false
	local hookCount = 0
	local targetName = "None"

	local function currentAim()
		local state = env.__OLOAim
		if state and state.alive and state.enabled and state.active then
			return state
		end
		return nil
	end

	-- Only intercept game reads of this player's Mouse, never camera movement.
	if env.__OLOMouseHook then
		hookCount = hookCount + 1
	elseif type(hookmetamethod) == "function" and type(newcclosure) == "function"
		and type(checkcaller) == "function" then
		local ok, err = pcall(function()
			local original
			original = hookmetamethod(game, "__index", newcclosure(function(object, key)
				if not checkcaller() and rawequal(object, mouse) then
					local state = currentAim()
					if state and state.position then
						if key == "Hit" then return CFrame.new(state.position) end
						if key == "Target" then return state.part end
					end
				end
				return original(object, key)
			end))
		end)
		if ok then
			env.__OLOMouseHook = true
			hookCount = hookCount + 1
		else
			warn("OLO Mouse hook: " .. tostring(err))
		end
	end

	-- MovesetV2 can obtain its aim independently of Player:GetMouse().
	local function installMovesetHook()
		if env.__OLOMovesetHook then return true end
		if type(hookfunction) ~= "function" then return false end
		local util = storage:FindFirstChild("MovesetUtil")
		local module = util and util:FindFirstChild("Aim")
		if not module or not module:IsA("ModuleScript") then return false end
		local ok, err = pcall(function()
			local api = require(module)
			if type(api) ~= "table" or type(api.fromMouse) ~= "function" then
				error("MovesetUtil.Aim.fromMouse unavailable")
			end
			local original
			local function replacement(context, ...)
				local state = currentAim()
				if state and state.position then
					if type(context) == "table" and not context.mouse and type(context.aim) == "function" then
						return context:aim(state.position)
					end
					return state.position
				end
				return original(context, ...)
			end
			original = hookfunction(api.fromMouse,
				type(newcclosure) == "function" and newcclosure(replacement) or replacement)
		end)
		if ok then env.__OLOMovesetHook = true else warn("OLO Moveset hook: " .. tostring(err)) end
		return ok
	end
	local function installPositionHooks()
		if type(hookfunction) ~= "function" then return 0 end
		env.__OLOPositionHooks = env.__OLOPositionHooks or {}
		local installed = env.__OLOPositionHooks
		local count = 0
		local util = storage:FindFirstChild("Util")
		local modules = storage:FindFirstChild("Modules")
		local candidates = {
			{util and util:FindFirstChild("GetMousePoint"), false},
			{util, "GetMousePoint"},
			{modules and modules:FindFirstChild("CombatUtil"), "GetTargetPosition"},
		}
		for _, candidate in ipairs(candidates) do
			local module, member = candidate[1], candidate[2]
			if module and module:IsA("ModuleScript") then
				local ok, api = pcall(require, module)
				local fn = ok and (member and type(api) == "table" and api[member] or not member and api)
				if type(fn) == "function" then
					if not installed[fn] then
						local original
						local function replacement(...)
							local state = env.__OLOAim
							if state and state.alive and state.enabled and state.active and state.position then
								state.positionReads = (state.positionReads or 0) + 1
								return state.position
							end
							return original(...)
						end
						local hooked = pcall(function()
							original = hookfunction(fn, type(newcclosure) == "function" and newcclosure(replacement) or replacement)
						end)
						if hooked then installed[fn] = true end
					end
					if installed[fn] then count = count + 1 end
				end
			end
		end
		return count
	end
	-- Keep native Mouse values available when correction is disabled.
	local function installModuleMouseHook()
		local module = storage:FindFirstChild("Mouse")
		if not module or not module:IsA("ModuleScript") or type(getrawmetatable) ~= "function" then return false end
		local ok, api = pcall(require, module)
		if not ok or type(api) ~= "table" then return false end
		env.__OLOModuleMouse = env.__OLOModuleMouse or {}
		if env.__OLOModuleMouse[api] then return true end
		local mt = getrawmetatable(api)
		if type(mt) ~= "table" or type(mt.__index) ~= "function" then return false end
		local native, present = {}, {}
		local keys = {Hit = true, Target = true, Origin = true, UnitRay = true}
		local originalIndex, originalWrite = mt.__index, mt.__newindex
		local success, err = pcall(function()
			if type(setreadonly) == "function" then setreadonly(mt, false) end
			mt.__index = function(self, key)
				local state = currentAim()
				local character = players.LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if state and state.position and root then
					local direction = state.position - root.Position
					if key == "Hit" then return CFrame.new(state.position) end
					if key == "Target" then return state.part end
					if direction.Magnitude > 0.001 then
						if key == "Origin" then return CFrame.lookAt(root.Position, state.position) end
						if key == "UnitRay" then return Ray.new(root.Position, direction.Unit) end
					end
				end
				if keys[key] and present[key] then return native[key] end
				return originalIndex(self, key)
			end
			mt.__newindex = function(self, key, value)
				if keys[key] then native[key], present[key] = value, true; return end
				if type(originalWrite) == "function" then return originalWrite(self, key, value) end
				if type(originalWrite) == "table" then originalWrite[key] = value; return end
				rawset(self, key, value)
			end
			for key in pairs(keys) do
				local value = rawget(api, key)
				if value ~= nil then native[key], present[key] = value, true; rawset(api, key, nil) end
			end
		end)
		if not success then
			pcall(function() mt.__index, mt.__newindex = originalIndex, originalWrite end)
			warn("OLO module Mouse: " .. tostring(err))
			return false
		end
		env.__OLOModuleMouse[api] = true
		return true
	end
	local moduleMouseReady = installModuleMouseHook()

	-- Only redirect aim arguments belonging to the equipped tool or gun remotes.
	-- The callback is replaced on reload so installed hooks use current code.
	env.__OLORedirect = function(remote, args)
		local state = currentAim()
		if not state or not state.position then return false end
		local character = players.LocalPlayer.Character
		local tool = character and character.FindFirstChildOfClass(character, "Tool")
		local root = character and character.FindFirstChild(character, "HumanoidRootPart")
		if not tool or not root then return false end
		local name = remote.Name
		if name == "CommE" or name == "CommF_" then return false end
		local gun = name == "RE/ShootGunEvent" or name == "RemoteFunctionShoot" or name == "ShootFunction"
		local isUnder = remote.IsDescendantOf
		local toolRemote = isUnder(remote, tool) and (name == "RemoteEvent" or name == "RemoteFunction" or name == "LeftClickRemote")
		if not gun and not toolRemote then return false end
		if type(args[1]) == "string" then
			local command = string.lower(args[1])
			if command == "f" or command == "soru" or command == "flashstep" or command == "m1" or command == "tap" or command == "leftclick" then return false end
		end
		local raw = state.rawPosition
		if not raw then return false end
		local function isTarget(value)
			return value.X == value.X and value.Y == value.Y and value.Z == value.Z
				and (value - root.Position).Magnitude > 10
				and ((value - raw).Magnitude <= 125 or (value - state.position).Magnitude <= 35)
		end
		local changed = false
		local function rewrite(values, count, depth)
			for key, value in pairs(values) do
				if key ~= "n" and (not count or type(key) == "number" and key >= 1 and key <= count) then
					if typeof(value) == "Vector3" and isTarget(value) then
						values[key], changed = state.position, true
					elseif typeof(value) == "CFrame" and isTarget(value.Position) then
						local direction = state.position - root.Position
						values[key] = direction.Magnitude > 0.001 and CFrame.lookAt(state.position, state.position + direction) or CFrame.new(state.position)
						changed = true
					elseif gun and type(value) == "table" and depth < 3 then
						local copy = table.clone(value)
						rewrite(copy, nil, depth + 1)
						values[key] = copy
					end
				end
			end
		end
		rewrite(args, args.n, 0)
		if changed then state.remoteWrites = (state.remoteWrites or 0) + 1 end
		return changed
	end
	if not env.__OLORemoteHook and type(hookmetamethod) == "function" and type(newcclosure) == "function"
		and type(checkcaller) == "function" and type(getnamecallmethod) == "function" then
		local ok, err = pcall(function()
			local original
			original = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				local method = getnamecallmethod()
				local state = env.__OLOAim
				if not checkcaller() and typeof(self) == "Instance" and state and state.active
					and (method == "FireServer" or method == "InvokeServer") then
					local args = table.pack(...)
					local success, changed = pcall(env.__OLORedirect, self, args)
					if type(setnamecallmethod) == "function" then setnamecallmethod(method) end
					if success and changed then return original(self, table.unpack(args, 1, args.n)) end
				end
				return original(self, ...)
			end))
		end)
		if ok then env.__OLORemoteHook = true else warn("OLO remote hook: " .. tostring(err)) end
	end
	local positionHookCount = installPositionHooks()
	local movesetReady = installMovesetHook()
	local retryAt = os.clock() + 5

	table.insert(aimConnections, input.InputEnded:Connect(function(event)
		for _, key in ipairs(skillKeys) do
			if event.KeyCode == key then releasedAt = os.clock() end
		end
	end))
	table.insert(aimConnections, runService.RenderStepped:Connect(function()
		aim.active = false
		local rawOk, rawHit = pcall(function() return mouse.Hit end)
		aim.rawPosition = rawOk and typeof(rawHit) == "CFrame" and rawHit.Position or nil
		aim.position = nil
		aim.part = nil
		targetName = "None"
		if os.clock() >= retryAt then
			retryAt = os.clock() + 5
			if not moduleMouseReady then moduleMouseReady = installModuleMouseHook() end
			if not movesetReady then movesetReady = installMovesetHook() end
			positionHookCount = installPositionHooks()
		end
		local character = players.LocalPlayer.Character
		local origin = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local tool = character and character:FindFirstChildOfClass("Tool")
		local pressing = false
		for _, key in ipairs(skillKeys) do
			pressing = pressing or input:IsKeyDown(key)
		end
		for _, key in ipairs({Enum.KeyCode.F, Enum.KeyCode.R, Enum.KeyCode.Q,
			Enum.KeyCode.E, Enum.KeyCode.J, Enum.KeyCode.T, Enum.KeyCode.Y}) do
			if input:IsKeyDown(key) then bypassUntil = os.clock() + 0.5 end
		end
		local holding = tool and tool:FindFirstChild("Holding")
		if pressing then heldSkill = true end
		local charging = heldSkill and holding and holding:IsA("BoolValue") and holding.Value
		if not pressing and not charging then heldSkill = false end
		local casting = pressing or charging or os.clock() - releasedAt < 0.45
		local available = hookCount > 0 or movesetReady or positionHookCount > 0 or moduleMouseReady or env.__OLORemoteHook == true
		-- Discover targets while idle; gate attack correction separately.
		if aim.enabled and origin and humanoid and humanoid.Health > 0 then
			local closest = 1500
			for _, player in ipairs(players:GetPlayers()) do
				local model = player.Character
				local root = model and model:FindFirstChild("HumanoidRootPart")
				local hum = model and model:FindFirstChildOfClass("Humanoid")
				local sameMarines = players.LocalPlayer.Team and player.Team
					and players.LocalPlayer.Team.Name == "Marines" and player.Team.Name == "Marines"
				if player ~= players.LocalPlayer and not sameMarines and root and hum and hum.Health > 0
					and model:IsDescendantOf(workspace) and not model:FindFirstChildOfClass("ForceField")
					and player:GetAttribute("InSafeZone") ~= true then
					local distance = (root.Position - origin.Position).Magnitude
					if distance < closest then
						closest = distance
						aim.part = root
						targetName = player.DisplayName
					end
				end
			end
			if aim.part then
				local lead = aim.prediction and math.clamp(closest / 660, 0, 0.35) or 0
				aim.position = aim.part.Position + aim.part.AssemblyLinearVelocity * lead
				aim.active = available and tool ~= nil and casting
					and os.clock() >= bypassUntil and not input:GetFocusedTextBox()
			end
		end
		if aimStatus then
			aimStatus.Text = not available and "Unavailable: executor hooks missing"
				or ("Mouse: " .. (hookCount > 0 and "ready" or "unavailable")
				.. " | Moveset: " .. (movesetReady and "ready" or "unavailable")
				.. "\nTarget: " .. targetName .. " | Active: " .. tostring(aim.active)
				.. "\nPosition hooks: " .. positionHookCount .. " | Applied: " .. (aim.positionReads or 0)
				.. "\nModule Mouse: " .. tostring(moduleMouseReady) .. " | Remote: " .. tostring(env.__OLORemoteHook == true)
				.. " | Rewrites: " .. (aim.remoteWrites or 0))
		end
	end))

	local function clear(kind)
		for model, overlay in pairs(overlays[kind]) do
			overlay:Destroy()
			overlays[kind][model] = nil
		end
	end

	local function updateOverlays()
		local targets = {}
		local function addTarget(model, player)
			if not model or model == players.LocalPlayer.Character then
				return
			end
			local humanoid = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
			local head = humanoid and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
			if head and head:IsA("BasePart") and humanoid.Health > 0 and model:IsDescendantOf(workspace) then
				targets[model] = {head = head, humanoid = humanoid, player = player}
			end
		end
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= players.LocalPlayer then
				addTarget(player.Character, player)
			end
		end
		if runService:IsStudio() then
			for _, model in ipairs(collection:GetTagged("OLOTestCharacter")) do
				if not targets[model] then
					addTarget(model, players:GetPlayerFromCharacter(model))
				end
			end
		end
		for _, instances in pairs(overlays) do
			for model, overlay in pairs(instances) do
				if not targets[model] then
					overlay:Destroy()
					instances[model] = nil
				end
			end
		end
		local character = players.LocalPlayer.Character
		local origin = character and character:FindFirstChild("HumanoidRootPart")
		for model, target in pairs(targets) do
			if enabled.box then
				local proxy = overlays.box[model]
				if not proxy then
					proxy = create("Part", nil, {
						Name = "OLOBoxBounds", Anchored = true, Transparency = 1,
						CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
					})
					create("BoxHandleAdornment", proxy, {
						Name = "Bounds", Adornee = proxy, Color3 = accent,
						AlwaysOnTop = true, ZIndex = 1, Transparency = 0.45,
					})
					overlays.box[model] = proxy
				end
				local bounds, size = model:GetBoundingBox()
				proxy.Size = size
				proxy.Bounds.Size = size
				proxy.CFrame = bounds
				proxy.Parent = workspace
			end
			if enabled.name or enabled.health or enabled.distance then
				local tag = overlays.name[model]
				if not tag then
					tag = create("BillboardGui", gui, {
						Name = "OLONameTag", Size = UDim2.fromOffset(240, 72),
						StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
						AlwaysOnTop = true,
					})
					local text = label(tag, "", 0, 72, 14, white, true)
					text.TextXAlignment = Enum.TextXAlignment.Center
					text.TextStrokeTransparency = 0.35
					overlays.name[model] = tag
				end
				tag.Adornee = target.head
				local camera = workspace.CurrentCamera
				if camera then
					-- Grow labels with camera distance; keep readable minimum and maximum sizes.
					local depth = -camera.CFrame:PointToObjectSpace(target.head.Position).Z
					local cameraDistance = (target.head.Position - camera.CFrame.Position).Magnitude
					local scale = math.clamp(cameraDistance / 50, 0.35, 1.5)
					tag.Enabled = depth > 0
					tag.Size = UDim2.fromOffset(240 * scale, 72 * scale)
					tag.Label.Size = UDim2.fromScale(1, 1)
					tag.Label.TextSize = 14 * scale
				end
				local lines = {}
				if enabled.name then
					local player = target.player
					local name = player and player.Name or model.Name
					if player and player.DisplayName ~= player.Name then
						name = player.DisplayName .. " (@" .. player.Name .. ")"
					end
					table.insert(lines, name)
				end
				if enabled.health then
					local humanoid = target.humanoid
					table.insert(lines, string.format("HP %.0f / %.0f", humanoid.Health, humanoid.MaxHealth))
				end
				if enabled.distance then
					local root = model:FindFirstChild("HumanoidRootPart") or target.head
					local distance = "Distance: --"
					if origin and origin:IsA("BasePart") and root:IsA("BasePart") then
						distance = string.format("%.0f studs", (root.Position - origin.Position).Magnitude)
					end
					table.insert(lines, distance)
				end
				tag.Label.Text = table.concat(lines, "\n")
			end
		end
	end

	local function setVisual(kind, active)
		enabled[kind] = active
		if not enabled.box then
			clear("box")
		end
		if not (enabled.name or enabled.health or enabled.distance) then
			clear("name")
		end
		if enabled.box or enabled.name or enabled.health or enabled.distance then
			updateOverlays()
			if not frameConnection then
				local elapsed = 0
				frameConnection = runService.Heartbeat:Connect(function(delta)
					elapsed = elapsed + delta
					if elapsed >= 0.1 then
						elapsed = 0
						updateOverlays()
					end
				end)
			end
		elseif frameConnection then
			frameConnection:Disconnect()
			frameConnection = nil
		end
	end

	gui.Destroying:Connect(function()
		aim.alive = false
		aim.active = false
		for _, connection in ipairs(aimConnections) do connection:Disconnect() end
		if frameConnection then
			frameConnection:Disconnect()
		end
		clear("box")
		clear("name")
	end)

	local function visualToggle(page, title, kind, y)
		local button = create("TextButton", page, {
			Name = kind, Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y),
			BackgroundColor3 = background, BorderSizePixel = 0, Text = "",
			AutoButtonColor = true, Active = true, Selectable = true,
		})
		finish(button, 6)
		local titleLabel = label(button, title, 0, 38, 15, white, false)
		titleLabel.Position = UDim2.fromOffset(10, 0)
		titleLabel.Size = UDim2.new(1, -72, 0, 38)
		local status = label(button, "OFF", 0, 38, 13, muted, true)
		status.Size = UDim2.new(1, -10, 0, 38)
		status.TextXAlignment = Enum.TextXAlignment.Right
		button.Activated:Connect(function()
			setVisual(kind, not enabled[kind])
			status.Text = enabled[kind] and "ON" or "OFF"
			status.TextColor3 = enabled[kind] and accent or muted
		end)
	end


	-- Add a builder to this list for each new page.
	local pages = {
		{name = "Home", build = function(page)
			label(page, "Welcome to OLO", 10, 30, 20, white, true)
			label(page, "Select a tab to explore. Tap the OLO icon to hide or reopen this window.", 42, 68, 15, muted, false)
		end},
		{name = "Visuals", height = 216, build = function(page)
			label(page, "Player info", 4, 24, 16, white, true)
			visualToggle(page, "3D Box", "box", 32)
			visualToggle(page, "Name Tag", "name", 78)
			visualToggle(page, "Health", "health", 124)
			visualToggle(page, "Distance", "distance", 170)
		end},
		{name = "Combat", height = 278, build = function(page)
			label(page, "Silent Aim (experimental)", 0, 26, 16, white, true)
			local function toggle(title, key, y)
				local button = create("TextButton", page, {
					Name = key, Text = title .. ": OFF", TextSize = 14,
					Font = Enum.Font.GothamMedium, TextColor3 = muted,
					BackgroundColor3 = background, BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y),
				})
				finish(button, 6)
				button.Activated:Connect(function()
					aim[key] = not aim[key]
					aim.active = false
					button.Text = title .. (aim[key] and ": ON" or ": OFF")
					button.TextColor3 = aim[key] and accent or muted
				end)
			end
			toggle("Silent Aim", "enabled", 32)
			toggle("Linear prediction", "prediction", 78)
			aimStatus = label(page, "Checking hooks...", 126, 80, 13, accent, false)
			label(page, "Z / X / C / V only. Nearest player within 1500 studs, including behind you. F and movement inputs bypass aim. Allies are not filtered yet.", 208, 68, 12, muted, false)
		end},
		{name = "Settings", build = function(page)
			label(page, "Interface", 10, 30, 20, white, true)
			label(page, "Language", 48, 26, 15, muted, false)
			local language = label(page, "English", 48, 26, 15, white, true)
			language.TextXAlignment = Enum.TextXAlignment.Right
			label(page, "No adjustable settings yet.", 80, 30, 14, muted, false)
		end},
	}
	local tabs = {}
	local function selectTab(index)
		for i, tab in ipairs(tabs) do
			local active = i == index
			tab.page.Visible = active
			tab.button.TextColor3 = active and accent or muted
			tab.bar.Visible = active
		end
		body.CanvasPosition = Vector2.zero
	end
	for i, spec in ipairs(pages) do
		local button = create("TextButton", nav, {
			Name = spec.name, Text = spec.name, Font = Enum.Font.GothamMedium, TextSize = 15,
			Size = UDim2.new(1 / #pages, 0, 1, -1),
			Position = UDim2.fromScale((i - 1) / #pages, 0),
			BackgroundColor3 = background, BorderSizePixel = 0, AutoButtonColor = false,
		})
		local bar = create("Frame", button, {
			Name = "Underline", BackgroundColor3 = accent, BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 2),
		})
		local page = create("Frame", body, {
			Name = spec.name, BackgroundTransparency = 1, Size = UDim2.new(1, -6, 0, spec.height or 114),
		})
		spec.build(page)
		tabs[i] = {button = button, bar = bar, page = page}
		button.Activated:Connect(function()
			selectTab(i)
		end)
	end
	selectTab(1)
	launcher.Activated:Connect(function()
		panel.Visible = not panel.Visible
		outline.Color = panel.Visible and accent or line
	end)
	gui.Parent = playerGui
	layout()
end

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
mount(playerGui, ICON_ID)
