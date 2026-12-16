-- Client-side LocalScript. Set the Roblox image asset ID here.
local ICON_ID = "139314298804692"

local VERSION = "v0.0.13"

local function mount(playerGui, iconId)
	local previous = playerGui:FindFirstChild("OLO")
	if previous then previous:Destroy() end

	local id = (iconId or ""):match("%d+")
	local accent = Color3.fromHex("00FFCC")
	local background = Color3.fromHex("090E0D")
	local white = Color3.fromHex("F1FAF8")
	local muted = Color3.fromHex("A0B6B1")
	local line = Color3.fromHex("243833")
	local function create(class, parent, props)
		local item = Instance.new(class)
		for key, value in pairs(props) do item[key] = value end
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
	local function updateImage() fallback.Visible = not id or not launcher.IsLoaded end
	launcher:GetPropertyChangedSignal("IsLoaded"):Connect(updateImage)
	updateImage()
	local panel = create("Frame", gui, {
		Name = "Window", Visible = false, Active = true,
		BackgroundColor3 = background, BorderSizePixel = 0,
	})
	finish(panel, 16)
	local panelMoved = false
	local function clampPosition(target, x, y)
		local viewport, size = gui.AbsoluteSize, target.AbsoluteSize
		target.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(0, viewport.X - size.X)),
			math.clamp(y, 0, math.max(0, viewport.Y - size.Y)))
	end
	local function layout()
		local viewport = gui.AbsoluteSize
		local beside = viewport.Y < 350 and viewport.X >= 390
		local x, y = beside and 80 or 12, beside and 12 or 80
		panel.Size = UDim2.fromOffset(math.clamp(viewport.X - x - 12, 1, 400),
			math.clamp(viewport.Y - y - 12, 1, 258))
		if not panelMoved then panel.Position = UDim2.fromOffset(x, y) end
		clampPosition(panel, panel.Position.X.Offset, panel.Position.Y.Offset)
		clampPosition(launcher, launcher.Position.X.Offset, launcher.Position.Y.Offset)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local header = create("Frame", panel, {
		Name = "Header", BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 40),
	})
	label(header, "OLO", 0, 40, 24, white, true)
	local version = label(header, VERSION, 0, 40, 13, accent, false)
	version.TextXAlignment = Enum.TextXAlignment.Right
	-- Drag only the launcher or title bar, leaving controls and scrolling independent.
	local inputService = game:GetService("UserInputService")
	local dragConnections = {}
	local drag
	local suppressLauncher = false
	local dragHandle = create("TextButton", header, {
		Name = "DragHandle", Text = "", BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1), Active = true, AutoButtonColor = false,
	})
	local function bindDrag(handle, target)
		table.insert(dragConnections, handle.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			if target == launcher then suppressLauncher = false end
			drag = {target = target, x = input.Position.X, y = input.Position.Y,
				left = target.Position.X.Offset, top = target.Position.Y.Offset, moved = false}
		end))
	end
	local function updateDrag(input)
		if not drag then return end
		local dx, dy = input.Position.X - drag.x, input.Position.Y - drag.y
		if not drag.moved and dx * dx + dy * dy < 25 then return end
		drag.moved = true
		if drag.target == launcher then suppressLauncher = true else panelMoved = true end
		clampPosition(drag.target, drag.left + dx, drag.top + dy)
	end
	bindDrag(launcher, launcher)
	bindDrag(dragHandle, panel)
	table.insert(dragConnections, inputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then updateDrag(input) end
	end))
	table.insert(dragConnections, inputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			updateDrag(input)
			drag = nil
		end
	end))
	table.insert(dragConnections, inputService.WindowFocusReleased:Connect(function() drag = nil end))
	gui.Destroying:Connect(function()
		drag = nil
		for _, connection in ipairs(dragConnections) do connection:Disconnect() end
	end)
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

	-- Complete pinned Delta runtime, shared by Combat and Visuals.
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
	local visualStatus
	local visualControls = {}
	local combatRoot = "https://raw.githubusercontent.com/asuma6/OLO/fb76c97633f36f2750273ffbac0e02fee3a2240d/"
	local function stopCombat()
		if combat then combat.Stop(); combat = nil end
	end
	local function ensureRuntime()
		if not aim.alive or loading then return false end
		if combat and not combat.IsAlive() then combat = nil end
		if combat then return true end
		loading = true
		combatError = nil
		local ok, result = pcall(function()
			local source = game:HttpGet(combatRoot .. "vendor/DeltaCombat.luau")
			local chunk, compileError = loadstring(source, "OLO/DeltaCombat")
			if not chunk then error(compileError) end
			local api = chunk()
			if type(api) ~= "table" or api.Version ~= "OLO-Delta-2" then
				error("Unexpected combat module")
			end
			return api
		end)
		loading = false
		if not ok then
			combatError = tostring(result)
			if type(env.__BFSilentStop) == "function" then pcall(env.__BFSilentStop) end
			warn("OLO runtime: " .. combatError)
			return false
		end
		combat = result
		if not aim.alive then stopCombat(); return false end
		combat.SetPrediction(aim.prediction)
		return true
	end
	local function setCombat(key, value)
		if loading or not aim.alive then return false end
		if combat and not combat.IsAlive() then combat = nil end
		if key == "enabled" and value and not ensureRuntime() then return false end
		if combat then
			if key == "enabled" then combat.SetEnabled(value) end
			if key == "prediction" then combat.SetPrediction(value) end
		end
		aim[key] = value
		return true
	end
	local function setVisual(key, value)
		if not ensureRuntime() then return false end
		return combat.SetESPOption(key, value)
	end
	table.insert(aimConnections, runService.RenderStepped:Connect(function()
		if combat and not combat.IsAlive() then
			combat = nil
			aim.enabled = false
			aim.active = false
		end
		if combat then
			local status = combat.GetStatus()
			aim.enabled = status.Enabled
			aim.prediction = status.Prediction
			aim.active = status.Active
			if aimStatus then
				local detail = status.LastError and ("Last error: " .. tostring(status.LastError):sub(1, 96))
					or ("Hooks: " .. tostring(status.FunctionHooks or 0) .. " | Errors: " .. tostring(status.ErrorCount or 0))
				aimStatus.Text = "Target: " .. status.Target .. " | Active: " .. tostring(status.Active)
					.. "\nState: " .. (status.Reason or "Unknown")
					.. "\nTool: " .. status.Tool .. " | Mouse: " .. tostring(status.ModuleMouse)
					.. "\n" .. detail
			end
		end
		if not combat and aimStatus then
			aimStatus.Text = loading and "Loading runtime..."
				or combatError and ("Load failed: " .. combatError)
				or "Combat not loaded. Enable Silent Aim to start."
		end
		if visualStatus then
			visualStatus.Text = loading and "Loading Player ESP..."
				or combatError and ("Load failed: " .. combatError)
				or combat and (combat.GetESPSettings().Enabled and "Player ESP: ON" or "Player ESP: OFF")
				or "Player ESP: OFF. Enable to start."
		end
		for _, sync in ipairs(visualControls) do sync() end
	end))
	-- End shared runtime controller.

	gui.Destroying:Connect(function()
		aim.alive = false
		aim.active = false
		stopCombat()
		for _, connection in ipairs(aimConnections) do connection:Disconnect() end
	end)

	local function visualOption(page, title, key, y, values, fallbackValue)
		local button = create("TextButton", page, {
			Name = key, Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y),
			BackgroundColor3 = background, BorderSizePixel = 0, Text = "",
			AutoButtonColor = true, Active = true, Selectable = true,
		})
		finish(button, 6)
		local titleLabel = label(button, title, 0, 38, 14, white, false)
		titleLabel.Position = UDim2.fromOffset(10, 0)
		titleLabel.Size = UDim2.new(0.65, -10, 0, 38)
		local status
		if key == "MaxDistance" then
			status = create("TextBox", button, {
				Name = "Value", Text = "", TextSize = 13, TextColor3 = accent,
				Font = Enum.Font.GothamBold, BackgroundTransparency = 1,
				ClearTextOnFocus = false,
			})
		else
			status = label(button, "", 0, 38, 13, muted, true)
		end
		status.Position = UDim2.fromScale(0.65, 0)
		status.Size = UDim2.new(0.35, -10, 0, 38)
		status.TextXAlignment = Enum.TextXAlignment.Right
		local function current()
			if combat and combat.IsAlive() then return combat.GetESPSettings()[key] end
			return fallbackValue
		end
		local function sync()
			if key == "MaxDistance" and status:IsFocused() then return end
			local value = current()
			status.Text = type(value) == "boolean" and (value and "ON" or "OFF") or tostring(value)
			status.TextColor3 = value ~= false and value ~= "Off" and accent or muted
		end
		sync()
		table.insert(visualControls, sync)
		if key == "MaxDistance" then
			status.FocusLost:Connect(function()
				local value = tonumber(status.Text)
				if value and value == value and math.abs(value) < math.huge then
					setVisual(key, math.clamp(math.floor(value / 250 + 0.5) * 250, 250, 20000))
				end
				sync()
			end)
			return
		end
		button.Activated:Connect(function()
			local value = current()
			if values then
				local index = table.find(values, value) or 0
				value = values[index % #values + 1]
			else
				value = not value
			end
			setVisual(key, value)
			sync()
		end)
	end

	-- Keep feature switches visible; right-click reveals their optional controls.
	local function featureOptions(page, button, y, height)
		local options = create("Frame", page, {
			Name = "FeatureOptions", BackgroundTransparency = 1, Visible = false,
			Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height),
		})
		local arrow = create("TextLabel", button, {
			Name = "OptionsArrow", Text = "▶", TextSize = 12, TextColor3 = accent,
			Font = Enum.Font.GothamBold, BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(18, 38),
		})
		local titleLabel = button:FindFirstChild("Label")
		if titleLabel then
			titleLabel.Position = UDim2.fromOffset(30, 0)
			titleLabel.Size = UDim2.new(0.65, -30, 0, 38)
		else
			create("UIPadding", button, {PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24)})
		end
		local function resize()
			arrow.Text = options.Visible and "▼" or "▶"
			page.Size = UDim2.new(1, -6, 0, y + (options.Visible and height or 0))
		end
		button.MouseButton2Click:Connect(function()
			options.Visible = not options.Visible
			body.CanvasPosition = Vector2.zero
			resize()
		end)
		resize()
		return options
	end

	local pages = {
		{name = "Home", build = function(page)
			label(page, "Welcome to OLO", 10, 30, 20, white, true)
			label(page, "Select a tab to explore. Tap the OLO icon to hide or reopen this window.", 42, 68, 15, muted, false)
		end},
		{name = "Visuals", build = function(page)
			label(page, "Player ESP", 4, 24, 16, white, true)
			visualStatus = label(page, "Player ESP: OFF. Enable to start.", 32, 56, 12, muted, false)
			visualOption(page, "Player ESP", "Enabled", 96, nil, false)
			label(page, "Right-click Player ESP to show or hide options.", 142, 40, 12, muted, false)
			local details = featureOptions(page, page:FindFirstChild("Enabled"), 188, 690)
			local options = {
				{"Box Style", "Box", "Corner", {"Corner", "2D", "Off"}},
				{"Chams Highlights", "Highlights", false},
				{"Health Bar", "HealthBar", true},
				{"Skeleton", "Skeleton", false},
				{"Tracers", "Tracers", false},
				{"Offscreen Arrows", "Arrows", true},
				{"Hide Allies / Team", "TeamCheck", false},
				{"Max Distance", "MaxDistance", 12000},
				{"Name & Level", "NameLevel", true},
				{"Health Text", "HealthText", true},
				{"Distance (m)", "Distance", true},
				{"Bounty / Safe / Ken", "BountyStatus", true},
				{"Fruit / Tool", "WeaponFruit", true},
				{"Show SafeZone", "ShowSafeZone", true},
			}
			for i, option in ipairs(options) do
				visualOption(details, option[1], option[2], (i - 1) * 46, option[4], option[3])
			end
			label(details, "Tap to change. Enter max distance (250–20000, step 250).", 644, 44, 12, muted, false)
		end},
		{name = "Combat", build = function(page)
			label(page, "Combat", 0, 26, 16, white, true)
			local function toggle(parent, title, key, y)
				local button = create("TextButton", parent, {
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
				button.Activated:Connect(function() setCombat(key, not aim[key]) end)
				return button
			end
			local enabled = toggle(page, "Silent Aim", "enabled", 32)
			label(page, "Right-click Silent Aim to show or hide options.", 78, 40, 12, muted, false)
			local details = featureOptions(page, enabled, 124, 258)
			toggle(details, "3D prediction", "prediction", 0)
			local settings = create("TextButton", details, {
				Name = "CombatSettings", Text = "Combat settings", TextSize = 14,
				Font = Enum.Font.GothamMedium, TextColor3 = white,
				BackgroundColor3 = background, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 46),
			})
			finish(settings, 6)
			settings.Activated:Connect(function()
				if ensureRuntime() then combat.ShowSettings() end
			end)
			aimStatus = label(details, "Combat not loaded.", 92, 80, 13, accent, false)
			label(details, "Open Combat settings for targeting, prediction and key bindings. Player ESP is in Visuals. Changes apply immediately.", 178, 76, 12, muted, false)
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
		button.Activated:Connect(function() selectTab(i) end)
	end
	selectTab(1)
	launcher.Activated:Connect(function()
		if suppressLauncher then return end
		panel.Visible = not panel.Visible
		outline.Color = panel.Visible and accent or line
	end)
	gui.Parent = playerGui
	layout()
end

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
mount(playerGui, ICON_ID)
