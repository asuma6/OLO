-- Client-side LocalScript. Set the Roblox image asset ID here.
local ICON_ID = "139314298804692"

local VERSION = "v0.0.11"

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

	-- Complete pinned Delta combat runtime, controlled through OLO's bridge.
	-- The former partial hooks are deliberately not installed alongside it.
	local env = type(getgenv) == "function" and getgenv() or _G
	if env.__OLOAim then
		env.__OLOAim.enabled = false
		env.__OLOAim.active = false
		env.__OLOAim.alive = false
	end
	local aim = {enabled = false, prediction = true, alive = true, active = false}
	local aimConnections = {}
	local aimStatus
	local combat
	local loading = false
	local combatError
	local setCombat
	local combatRoot = "https://raw.githubusercontent.com/asuma6/OLO/5dfb064631e747942c96f0661f2e9f44b097f7f5/"
	local function stopCombat()
		if combat then combat.Stop(); combat = nil end
	end
	setCombat = function(key, value)
		if loading then return false end
		if combat and not combat.IsAlive() then combat = nil end
		if not combat and key == "enabled" and value then
			loading = true
			combatError = nil
			local ok, result = pcall(function()
				local source = game:HttpGet(combatRoot .. "vendor/DeltaCombat.luau")
				local chunk, compileError = loadstring(source, "OLO/DeltaCombat")
				if not chunk then error(compileError) end
				local api = chunk()
				if type(api) ~= "table" or api.Version ~= "OLO-Delta-1" then
					error("Unexpected combat module")
				end
				return api
			end)
			loading = false
			if not ok then
				combatError = tostring(result)
				if type(env.__BFSilentStop) == "function" then pcall(env.__BFSilentStop) end
				warn("OLO combat: " .. combatError)
				return false
			end
			combat = result
			if not aim.alive then stopCombat(); return false end
			combat.SetPrediction(aim.prediction)
		end
		if combat then
			if key == "enabled" then combat.SetEnabled(value) end
			if key == "prediction" then combat.SetPrediction(value) end
		end
		aim[key] = value
		return true
	end
	table.insert(aimConnections, runService.RenderStepped:Connect(function()
		if not aimStatus then return end
		if combat and not combat.IsAlive() then
			combat = nil
			aim.enabled = false
		end
		if combat then
			local status = combat.GetStatus()
			aim.enabled = status.Enabled
			aim.prediction = status.Prediction
			aim.active = status.Active
			local detail = status.LastError and ("Last error: " .. tostring(status.LastError):sub(1, 96))
				or ("Hooks: " .. tostring(status.FunctionHooks or 0) .. " | Errors: " .. tostring(status.ErrorCount or 0))
			aimStatus.Text = "Target: " .. status.Target .. " | Active: " .. tostring(status.Active)
				.. "\nState: " .. (status.Reason or "Unknown")
				.. "\nTool: " .. status.Tool .. " | Mouse: " .. tostring(status.ModuleMouse)
				.. "\n" .. detail
		else
			aimStatus.Text = loading and "Loading complete combat runtime..."
				or combatError and ("Load failed: " .. combatError)
				or "Combat not loaded. Enable Silent Aim to start."
		end
	end))

	local function clear(kind)
		for model, overlay in pairs(overlays[kind]) do
			overlay:Destroy()
			overlays[kind][model] = nil
		end
	end

	-- Bound only the avatar's body, never equipped tools, accessories or skill effects.
	local bodyParts = {
		Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
		["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
		LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
		RightUpperArm = true, RightLowerArm = true, RightHand = true,
		LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
		RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
	}
	local function bodyBounds(model, root)
		local low, high
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") and bodyParts[part.Name] then
				local relative = root.CFrame:ToObjectSpace(part.CFrame)
				local half = part.Size * 0.5
				local r, u, l = relative.RightVector, relative.UpVector, relative.LookVector
				local extent = Vector3.new(
					math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
					math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
					math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z)
				local p = relative.Position
				low = low and low:Min(p - extent) or p - extent
				high = high and high:Max(p + extent) or p + extent
			end
		end
		if not low then return root.CFrame, root.Size end
		return root.CFrame * CFrame.new((low + high) * 0.5), high - low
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
				local root = model:FindFirstChild("HumanoidRootPart")
				if not root or not root:IsA("BasePart") then root = target.head end
				local bounds, size = bodyBounds(model, root)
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
				-- Follow the rendered pose and camera instead of lagging behind at 10 Hz.
				frameConnection = runService.RenderStepped:Connect(updateOverlays)
			end
		elseif frameConnection then
			frameConnection:Disconnect()
			frameConnection = nil
		end
	end

	gui.Destroying:Connect(function()
		aim.alive = false
		aim.active = false
		stopCombat()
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
		{name = "Combat", height = 336, build = function(page)
			label(page, "Combat", 0, 26, 16, white, true)
			local function toggle(title, key, y)
				local button = create("TextButton", page, {
					Name = key, Text = "", TextSize = 14,
					Font = Enum.Font.GothamMedium, TextColor3 = muted,
					BackgroundColor3 = background, BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y),
				})
				finish(button, 6)
				table.insert(aimConnections, runService.RenderStepped:Connect(function()
					button.Text = title .. (aim[key] and ": ON" or ": OFF")
					button.TextColor3 = aim[key] and accent or muted
				end))
				button.Activated:Connect(function()
					setCombat(key, not aim[key])
				end)
			end
			toggle("Silent Aim", "enabled", 32)
			toggle("3D prediction", "prediction", 78)
			local settings = create("TextButton", page, {
				Name = "CombatSettings", Text = "Combat settings", TextSize = 14,
				Font = Enum.Font.GothamMedium, TextColor3 = white,
				BackgroundColor3 = background, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 124),
			})
			finish(settings, 6)
			settings.Activated:Connect(function()
				if combat then combat.ShowSettings() end
			end)
			aimStatus = label(page, "Combat not loaded.", 170, 80, 13, accent, false)
			label(page, "Enable Silent Aim to load Combat. Open Combat settings for targeting, prediction and key bindings. Changes apply immediately.", 256, 76, 12, muted, false)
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
