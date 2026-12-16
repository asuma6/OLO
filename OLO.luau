-- Client-side LocalScript. Set the Roblox image asset ID here.
local ICON_ID = "139314298804692"

local VERSION = "v0.0.14"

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
		panel.Size = UDim2.fromOffset(math.clamp(viewport.X - x - 12, 1, 900),
			math.clamp(viewport.Y - y - 12, 1, 680))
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
	local combatRoot = "https://raw.githubusercontent.com/asuma6/OLO/842dc5ace9c0a034a6720c84aa2d793bed44a88c/"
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
				local reasons = {
					Ready = "準備完了", Disabled = "無効", Stopped = "停止中", Typing = "文字入力中",
					["Window unfocused"] = "ウィンドウ非アクティブ", ["Update error"] = "更新エラー",
					["No Weapon"] = "武器未装備", ["No eligible target"] = "対象なし",
					["F skill"] = "Fスキル使用中", ["F skill holding"] = "Fスキル保持中",
					["Movement/skill bypass"] = "移動・スキルによる一時停止", ["Excluded action"] = "対象外の操作",
				}
				local tools = {None = "なし", Gun = "銃", Sword = "剣", Melee = "格闘", Fruit = "フルーツ"}
				local detail = status.LastError and ("最終エラー: " .. tostring(status.LastError):sub(1, 96))
					or ("フック: " .. tostring(status.FunctionHooks or 0) .. " | エラー: " .. tostring(status.ErrorCount or 0))
				aimStatus.Text = "対象: " .. (status.Target == "None" and "なし" or status.Target)
					.. " | 動作: " .. (status.Active and "有効" or "待機")
					.. "\n状態: " .. (reasons[status.Reason] or status.ReasonText or status.Reason or "不明")
					.. "\n武器: " .. (tools[status.Tool] or status.Tool) .. " | マウス: " .. (status.ModuleMouse and "接続済み" or "未接続")
					.. "\n" .. detail
			end
		end
		if not combat and aimStatus then
			aimStatus.Text = loading and "機能を読み込み中…"
				or combatError and ("読み込み失敗: " .. combatError)
				or "照準補正を有効にすると開始します。"
		end
		if visualStatus then
			visualStatus.Text = loading and "プレイヤーESPを読み込み中…"
				or combatError and ("読み込み失敗: " .. combatError)
				or combat and (combat.GetESPSettings().Enabled and "プレイヤーESP: 有効" or "プレイヤーESP: 無効")
				or "プレイヤーESP: 無効。有効にすると開始します。"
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
			local names = {Corner = "コーナー", ["2D"] = "2D", Off = "非表示"}
			status.Text = type(value) == "boolean" and (value and "有効" or "無効") or names[value] or tostring(value)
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
	local function featureOptions(page, button, y, height, title)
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
		local hint = label(page, title .. "を右クリックすると、オプションを開閉できます。", y, 48, 14, muted, false)
		hint.Name = "OptionsHint"
		local function resize()
			arrow.Text = options.Visible and "▼" or "▶"
			local bottom = y + (options.Visible and height or 0)
			hint.Position = UDim2.fromOffset(0, bottom)
			page.Size = UDim2.new(1, -6, 0, bottom + 48)
		end
		button.MouseButton2Click:Connect(function()
			options.Visible = not options.Visible
			body.CanvasPosition = Vector2.zero
			resize()
		end)
		resize()
		return options
	end

	-- Account-scoped configuration. A session copy remains available without filesystem APIs.
	local localPlayer = game:GetService("Players").LocalPlayer
	local httpService = game:GetService("HttpService")
	local configPath = "OLO-config-" .. tostring(localPlayer.UserId) .. ".json"
	local configBusy = false
	local function positionOf(target)
		return {x = target.Position.X.Offset, y = target.Position.Y.Offset}
	end
	local function validPosition(value)
		return type(value) == "table" and type(value.x) == "number" and type(value.y) == "number"
			and value.x == value.x and value.y == value.y and math.abs(value.x) < 100000 and math.abs(value.y) < 100000
	end
	local function configAction(save)
		if configBusy then return false, "処理中です。しばらくお待ちください。" end
		configBusy = true
		local ok, message = pcall(function()
			local writer = env.writefile or writefile
			local reader = env.readfile or readfile
			env.__OLOConfigs = env.__OLOConfigs or {}
			if save then
				if not ensureRuntime() then error("機能を読み込めません。通信状態を確認してください。") end
				local data = {schema = 1, userId = localPlayer.UserId, runtime = combat.ExportConfig(),
					window = positionOf(panel), icon = positionOf(launcher)}
				local encoded = httpService:JSONEncode(data)
				if type(writer) == "function" then writer(configPath, encoded) end
				env.__OLOConfigs[configPath] = encoded
				return type(writer) == "function" and "設定をファイルに保存しました。" or "このセッション内に保存しました（ファイル保存は未対応）。"
			end
			local encoded
			if type(reader) == "function" then
				local readOK, result = pcall(reader, configPath)
				if readOK then encoded = result end
			end
			encoded = encoded or env.__OLOConfigs[configPath]
			if not encoded then error("保存済みの設定がありません。先に保存してください。") end
			local data = httpService:JSONDecode(encoded)
			if type(data) ~= "table" or data.schema ~= 1 or data.userId ~= localPlayer.UserId
				or not validPosition(data.window) or not validPosition(data.icon) then
				error("設定ファイルの形式またはアカウントが一致しません。")
			end
			if not ensureRuntime() then error("機能を読み込めません。通信状態を確認してください。") end
			local applied, reason = combat.ImportConfig(data.runtime)
			if not applied then error("設定を読み込めません: " .. tostring(reason)) end
			local state = combat.GetStatus()
			aim.enabled, aim.prediction = state.Enabled, state.Prediction
			panelMoved = true
			clampPosition(panel, data.window.x, data.window.y)
			clampPosition(launcher, data.icon.x, data.icon.y)
			for _, sync in ipairs(visualControls) do sync() end
			return "設定を読み込みました。"
		end)
		configBusy = false
		return ok, tostring(message)
	end

	local function buildHome(page)
		label(page, "ようこそ、" .. localPlayer.DisplayName, 4, 36, 24, white, true)
		label(page, "@" .. localPlayer.Name, 44, 28, 17, accent, false)
		label(page, "ユーザーID: " .. tostring(localPlayer.UserId), 80, 28, 16, muted, false)
		label(page, "アカウント作成から: " .. tostring(localPlayer.AccountAge) .. "日", 112, 28, 16, muted, false)
		label(page, "メンバーシップ: " .. (localPlayer.MembershipType == Enum.MembershipType.Premium and "プレミアム" or "通常"), 144, 28, 16, muted, false)
		local viewport = create("ViewportFrame", page, {
			Name = "AvatarPreview", Position = UDim2.fromOffset(0, 188), Size = UDim2.new(1, 0, 0, 300),
			BackgroundColor3 = Color3.fromHex("101C19"), BorderSizePixel = 0,
			Ambient = Color3.fromRGB(190, 210, 204), LightColor = Color3.fromRGB(240, 255, 250),
			LightDirection = Vector3.new(-1, -1, -1),
		})
		finish(viewport, 12)
		local avatarStatus = label(page, "アバターを読み込み中…", 496, 32, 14, muted, false)
		avatarStatus.Name = "AvatarStatus"
		local avatarAlive = true
		local avatarModel
		local world = create("WorldModel", viewport, {Name = "AvatarWorld"})
		local camera = create("Camera", viewport, {Name = "AvatarCamera", FieldOfView = 35})
		viewport.CurrentCamera = camera
		local function fitAvatar()
			if not avatarModel or not avatarAlive then return end
			local bounds, size = avatarModel:GetBoundingBox()
			local aspect = math.max(0.1, viewport.AbsoluteSize.X / math.max(1, viewport.AbsoluteSize.Y))
			local distance = math.max(size.Y, size.X / aspect) * 0.6 / math.tan(math.rad(camera.FieldOfView / 2)) + size.Z / 2
			camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(0, size.Y * 0.05, -distance), bounds.Position)
		end
		local resizeAvatar = viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitAvatar)
		gui.Destroying:Connect(function() avatarAlive = false; resizeAvatar:Disconnect() end)
		task.spawn(function()
			local players = game:GetService("Players")
			local ok, model = pcall(function() return players:CreateHumanoidModelFromUserIdAsync(localPlayer.UserId) end)
			if not ok then
				ok, model = pcall(function() return players:CreateHumanoidModelFromUserId(localPlayer.UserId) end)
			end
			if not avatarAlive then if ok and model then model:Destroy() end; return end
			if not ok or not model then avatarStatus.Text = "アバターを取得できませんでした。再起動時に再試行します。"; return end
			local mounted = pcall(function()
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("Script") or part:IsA("LocalScript") then part:Destroy()
					elseif part:IsA("BasePart") then part.Anchored = true; part.CanCollide = false end
				end
				model:PivotTo(CFrame.new())
				model.Parent = world
				avatarModel = model
				fitAvatar()
			end)
			if not mounted then
				avatarModel = nil; model:Destroy()
				avatarStatus.Text = "アバターを表示できませんでした。"
				return
			end
			avatarStatus.Text = "あなたのRobloxアバター"
		end)
	end

	local pages = {
		{name = "Home", title = "ホーム", height = 540, build = buildHome},
		{name = "Visuals", title = "表示", build = function(page)
			label(page, "プレイヤーESP", 4, 28, 20, white, true)
			visualStatus = label(page, "プレイヤーESP: 無効。有効にすると開始します。", 36, 48, 14, muted, false)
			visualOption(page, "プレイヤーESP", "Enabled", 96, nil, false)
			local details = featureOptions(page, page:FindFirstChild("Enabled"), 142, 700, "プレイヤーESP")
			local options = {
				{"ボックスの形", "Box", "Corner", {"Corner", "2D", "Off"}},
				{"ハイライト", "Highlights", false},
				{"体力バー", "HealthBar", true},
				{"スケルトン", "Skeleton", false},
				{"トレーサー", "Tracers", false},
				{"画面外の矢印", "Arrows", true},
				{"味方・同チームを非表示", "TeamCheck", false},
				{"最大距離", "MaxDistance", 12000},
				{"名前・レベル", "NameLevel", true},
				{"体力の数値", "HealthText", true},
				{"距離（m）", "Distance", true},
				{"懸賞金・安全地帯・見聞色", "BountyStatus", true},
				{"フルーツ・武器", "WeaponFruit", true},
				{"安全地帯を表示", "ShowSafeZone", true},
			}
			for i, option in ipairs(options) do
				visualOption(details, option[1], option[2], (i - 1) * 46, option[4], option[3])
			end
			label(details, "クリックで変更。最大距離は250〜20000を250刻みで入力できます。", 644, 48, 14, muted, false)
		end},
		{name = "Combat", title = "戦闘", build = function(page)
			label(page, "戦闘", 0, 28, 20, white, true)
			local function toggle(parent, title, key, y)
				local button = create("TextButton", parent, {
					Name = key, Text = "", TextSize = 14,
					Font = Enum.Font.GothamMedium, TextColor3 = muted,
					BackgroundColor3 = background, BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y),
				})
				finish(button, 6)
				table.insert(aimConnections, runService.RenderStepped:Connect(function()
					button.Text = title .. (aim[key] and ": 有効" or ": 無効")
					button.TextColor3 = aim[key] and accent or muted
				end))
				button.Activated:Connect(function() setCombat(key, not aim[key]) end)
				return button
			end
			local enabled = toggle(page, "照準補正", "enabled", 40)
			local details = featureOptions(page, enabled, 86, 280, "照準補正")
			toggle(details, "3D予測", "prediction", 0)
			local settings = create("TextButton", details, {
				Name = "CombatSettings", Text = "戦闘の詳細設定", TextSize = 16,
				Font = Enum.Font.GothamMedium, TextColor3 = white,
				BackgroundColor3 = background, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 46),
			})
			finish(settings, 6)
			settings.Activated:Connect(function()
				if ensureRuntime() then combat.ShowSettings() end
			end)
			aimStatus = label(details, "戦闘機能は未読み込みです。", 92, 96, 14, accent, false)
			label(details, "詳細設定では対象・予測・キー割り当てを変更できます。プレイヤーESPは「表示」にあります。変更はすぐに反映されます。", 196, 76, 14, muted, false)
		end},
		{name = "Settings", title = "設定", height = 340, build = function(page)
			label(page, "設定の保存・読み込み", 4, 36, 24, white, true)
			label(page, "言語: 日本語", 48, 28, 16, muted, false)
			label(page, "表示・戦闘の全オプションと、ウィンドウ・アイコンの位置を保存します。読み込むと保存時の有効・無効も復元されます。", 88, 64, 16, muted, false)
			local status = label(page, "保存先: " .. configPath, 224, 80, 14, muted, false)
			status.Name = "ConfigStatus"
			for index, spec in ipairs({{"SaveConfig", "設定を保存", true}, {"LoadConfig", "設定を読み込む", false}}) do
				local button = create("TextButton", page, {
					Name = spec[1], Text = spec[2], TextSize = 17, Font = Enum.Font.GothamMedium,
					TextColor3 = spec[3] and accent or white, BackgroundColor3 = background,
					BorderSizePixel = 0, Size = UDim2.new(0.5, -6, 0, 48),
					Position = UDim2.new((index - 1) * 0.5, (index - 1) * 6, 0, 164),
				})
				finish(button, 8)
				button.Activated:Connect(function()
					local ok, message = configAction(spec[3])
					status.Text = message .. "\n保存先: " .. configPath
					status.TextColor3 = ok and accent or Color3.fromHex("FF9D9D")
				end)
			end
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
			Name = spec.name, Text = spec.title, Font = Enum.Font.GothamMedium, TextSize = 18,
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
