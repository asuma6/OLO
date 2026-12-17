-- Client-side LocalScript. Set the Roblox image asset ID here.
local ICON_ID = "139314298804692"

local VERSION = "v0.0.30"

local function mount(playerGui, iconId)
	local previous = playerGui:FindFirstChild("OLO")
	if previous then previous:Destroy() end

	local id = (iconId or ""):match("%d+")
	local accent = Color3.fromHex("00FFCC")
	local background = Color3.fromHex("090E0D")
	local white = Color3.fromHex("F1FAF8")
	local muted = Color3.fromHex("A0B6B1")
	local line = Color3.fromHex("243833")
	-- Keep source strings so switching languages never translates user names or setting values.
	local language = "en"
	local translations = {
		Home="ホーム", Visual="表示", Combat="戦闘", Settings="設定", Macro="マクロ", Utility="ユーティリティ",
		["Auto turn Off Camera shake"]="カメラの揺れを自動無効化",
		["Disable camera shake scripts and the game CameraShaker while enabled. Turning off restores changed settings."]="ONの間、カメラ揺れスクリプトとゲームのCameraShakerを停止します。OFFで変更した設定を復元します。",
		["Auto turn on PvP"]="PvPを自動有効化", ["Crosshair Editor"]="クロスヘア編集", ["Auto EZ"]="Auto EZ",
		Length="長さ", Gap="間隔", Thickness="太さ", Red="赤", Green="緑", Blue="青", ["Opacity (%)"]="不透明度（%）", ["Center Dot"]="中央の点",
		["Enable PvP when the disabled indicator is visible. Server cooldowns still apply."]="PvP無効の表示がある時に有効化します。サーバーのクールダウンは必要です。",
		["Draw a custom crosshair at screen center. Right-click to edit its shape and color. This does not change Silent Aim."]="画面中央にクロスヘアを表示します。右クリックで形と色を調整できます。照準補正の動作は変更しません。",
		["Send EZ once after a player death attributed to you. Unattributed deaths and NPCs are ignored. Chat restrictions still apply."]="自分のキルと確認できたプレイヤーの死亡時にEZを1回送信します。キル帰属不明・NPCは対象外です。チャット制限は適用されます。",
		["Walk on Water"]="水上歩行", ["Auto Haki"]="覇気を自動使用", ["Auto Use V3"]="V3を自動使用", ["Auto Use V4"]="V4を自動使用", ["Walk Speed"]="歩行速度",
		["Auto Haki maintains Armament Haki. V3 retries when available; V4 activates with a full race meter. Unlocks and server cooldowns still apply. Automatic abilities pause while typing or running a macro."]="武装色の覇気を維持。V3は使用可能になると再発動し、V4はゲージ満タン時に発動します。解放条件・クールダウンは必要です。文字入力中・マクロ実行中は自動発動を停止します。",
		["Walk Speed: 1 to 400 studs/s. Default: 16. Turning it off restores your previous speed. Water walking supports Terrain water, WaterBase and Map/WaterBase-Plane oceans, and pauses during Fly or Auto Follow."]="歩行速度: 1〜400 studs/秒。初期値: 16。OFFで元の速度に戻します。Terrainの水・WaterBase・Map/WaterBase-Planeの海面に対応。飛行・自動追尾中は水上歩行を停止します。",
		["Slot 1"]="スロット1", ["Slot 2"]="スロット2", ["Slot 3"]="スロット3",
		["Each slot has 10 steps. Click a key to choose Z/X/C/V/F. Steps 6-10 start disabled."]="各スロットは10枠です。キーをクリックしてZ/X/C/V/Fを選べます。6〜10枠は初期状態ではOFFです。",
		["Key already held"]="同じキーの保持時間が重複しています",
		["Skill completion timeout"]="技の終了を30秒間確認できなかったため停止しました",
		["Clear bind"]="割り当て解除", ["Run / Stop"]="開始 / 停止", ["Start (s)"]="開始（秒）", ["Hold (s)"]="保持（秒）",
		Tap="短押し", Running="実行中", ["Input unavailable"]="入力APIが利用できません",
		Current="現在の装備", Melee="格闘", Fruit="果実", Sword="剣", Gun="銃",
		["Selected weapon unavailable"]="指定した武器を所持していません",
		["Cannot equip weapon"]="武器を装備できません",
		["Weapon switch blocked while holding"]="キー保持中は武器を切り替えられません",
		["Choose a weapon category for each key. Current keeps your equipped weapon. Missing weapons stop the macro. Each skill waits for the previous cast and action animation to finish."]="キーごとに武器種を選べます。現在の装備は切替なし。未所持なら停止します。前の技の発動・アクションアニメーションが終わってから次へ進みます。",
		["Press a key (Esc cancels)"]="キーを押す（Escで取消）",
		["Roblox-only input, without moving the cursor. Enable Silent Aim separately for aiming. F keeps its existing aim behavior. Start times are earliest times from macro start; busy skills delay the next step. Hold duration is seconds. Tap releases after 0.03 seconds. Press the bound key again to stop."]="カーソルを動かさずRoblox内に入力します。照準補正は別途ONにしてください。Fは既存の照準動作のままです。開始はマクロ開始からの最短開始秒数です。技の実行中は次の枠を待機させます。保持は秒数です。Tapは0.03秒で解放。同じ開始キーで停止します。",
		["Player ESP"]="プレイヤーESP", ["Silent Aim"]="照準補正", Fly="飛行",
		["Active"]="動作中",
		["Box Style"]="枠の種類", Corner="四隅", Off="非表示",
		["Chams Highlights"]="ハイライト", ["Health Bar"]="体力バー", Skeleton="骨格",
		Tracers="トレーサー", ["Offscreen Arrows"]="画面外の矢印", ["Hide Allies / Team"]="味方を非表示",
		["Max Distance"]="最大距離", ["Name & Level"]="名前・レベル", ["Health Text"]="体力の数値",
		["Distance (m)"]="距離（m）", ["Bounty / Safe / Ken"]="懸賞金・安全地帯・見聞色",
		["Fruit / Tool"]="果実・装備", ["Show SafeZone"]="安全地帯を表示",
		["Click to change. Max Distance: 250 to 20000, in steps of 250."]="クリックで変更。最大距離は250〜20000（250刻み）。",
		["FPS Counter"]="FPSカウンター", Ping="通信遅延", ["Player List"]="プレイヤー一覧",
		["3D Prediction"]="3D予測", ["Combat Settings"]="戦闘の詳細設定",
		["Combat runtime not loaded."]="戦闘機能は未読込です。",
		["Configure targets, prediction and keybinds in Combat Settings. Player ESP is in Visual. Changes apply immediately."]="戦闘の詳細設定で対象・予測・キーを設定できます。プレイヤーESPは表示タブにあります。変更は即座に反映されます。",
		["Auto Bounty/Honor"]="懸賞金・名誉を自動獲得", ["Macro Slot"]="使用するマクロスロット",
		["No enabled macro steps"]="有効なマクロ枠がありません",
		["Chase time (s)"]="追尾時間（秒）", ["Server Hop"]="サーバーホップ", ["Minimum players"]="人数の下限", ["Maximum players"]="人数の上限",
		Region="リージョン", Any="指定なし", Japan="日本", Singapore="シンガポール", ["United States"]="米国", Germany="ドイツ", Netherlands="オランダ", ["United Kingdom"]="英国", Australia="オーストラリア",
		["Server stay (min)"]="サーバー滞在時間（分）", ["M1 during cooldown"]="クールタイム中に通常攻撃", ["M1 weapon"]="通常攻撃の武器",
		["Searching servers..."]="移動先サーバーを検索中…", ["Teleporting..."]="サーバー移動中…", ["No matching server"]="条件に合うサーバーがありません",
		["No matching server with verified region"]="指定リージョンを確認できるサーバーがありません", ["Server hop timed out"]="サーバー移動がタイムアウトしました",
		["Chase: 10-120s. Hop when no target or server stay expires (3-15 min from script start). Population is before joining, 1-12, excluding full/current servers. Region requires verified metadata; unknown regions never match. M1 only when all enabled skills show cooldown; unknown cooldowns never trigger M1."]="追尾10〜120秒。対象不在か滞在期限でホップ（起動から3〜15分）。人数は参加前の1〜12人、満員・現在のサーバーは除外。リージョン不明のサーバーは指定時に除外。全有効技のクールタイムを確認できる時だけ通常攻撃します。",
		["Follow an eligible enemy and repeat the selected Macro slot at close range. Skips allies and safe zones. Fly and Auto Follow take priority. Enable PvP separately. Server rewards and cooldowns still apply."]="対象の敵を追尾し、近距離で指定マクロを繰り返します。味方・安全地帯を除外。飛行・自動追尾を優先します。PvPは別途有効化してください。報酬・クールダウンはゲーム側の条件に従います。",
		["Auto Follow"]="自動追尾",
		["Choose a player below, or Auto (Nearest). Stop 5 studs away. Pass through obstacles only while moving to the target. Fly takes priority. Speed: 1 to 400 studs/s."]="下の一覧から対象を選択、または自動（最も近い人）。5 studs手前で停止。対象へ移動中のみ障害物をすり抜けます。飛行を優先。速度: 1〜400 studs/秒。",
		["Follow Target"]="追尾対象", ["Auto (Nearest)"]="自動（最も近い人）",
		["Selected player unavailable. Waiting."]="選択したプレイヤーは不在です。待機中。",
		["Speed (studs/s)"]="速度（studs/秒）",
		["WASD: move with the camera. Space: up. Left Ctrl: down. Speed: 1 to 300 studs/s."]="WASD: カメラ方向へ移動。Space: 上昇。左Ctrl: 下降。速度: 1〜300 studs/秒。",
		["Save / Load Configuration"]="設定の保存・読み込み", ["Save Config"]="設定を保存", ["Load Config"]="設定を読み込む",
		["Language: English"]="言語: 日本語",
		["Save all feature options and positions, including Fly and HUD. Loading restores the saved ON/OFF states."]="飛行・HUDを含む設定と位置を保存します。読み込み時は保存したON/OFF状態に戻ります。",
		["Busy. Please wait."]="処理中です。お待ちください。",
		["Cannot load runtime. Check your connection."]="機能を読み込めません。接続を確認してください。",
		["Configuration saved to file."]="設定をファイルに保存しました。",
		["Saved for this session (filesystem unavailable)."]="このセッション内に保存しました（ファイル保存非対応）。",
		["No saved configuration. Save one first."]="保存された設定がありません。先に保存してください。",
		["Invalid configuration format or account mismatch."]="設定の形式またはアカウントが一致しません。",
		["Configuration loaded."]="設定を読み込みました。",
		["Loading headshot..."]="顔画像を読み込み中…", ["Headshot unavailable. Reopen OLO to retry."]="顔画像を取得できません。OLOを開き直してください。",
		["Loading runtime..."]="機能を読み込み中…", ["Loading Player ESP..."]="プレイヤーESPを読み込み中…",
		["Enable Silent Aim to start."]="照準補正をONにすると開始します。",
		["Player ESP: OFF. Enable to start."]="プレイヤーESP: OFF。ONにすると開始します。",
		Standby="待機", Unknown="不明", Connected="接続済み", Disconnected="未接続", None="なし",
		Ready="準備完了", Disabled="無効", Stopped="停止中", Typing="文字入力中", Respawning="リスポーン中",
		["No camera"]="カメラなし", ["Window unfocused"]="ウィンドウ非アクティブ", ["No Weapon"]="武器未装備",
		["No eligible target"]="対象なし", ["Waiting for activation key"]="操作キー待ち", ["Focus target unavailable"]="固定対象を取得できません",
		["F skill"]="Fスキル使用中", ["F skill holding"]="Fスキル保持中", ["Excluded action"]="対象外の操作",
		["Movement/ability key"]="移動・能力キー操作中", ["Movement/skill release"]="移動・スキル解放直後",
		["Fruit M1"]="果実の通常攻撃中", ["Fruit M1 release"]="果実の通常攻撃直後", ["Waiting for combat skill"]="戦闘スキル待ち",
		["Update error"]="更新エラー", ["NPC Aim"]="NPCを照準中", ["Chat/Box"]="チャット入力中",
		Dialogue="会話中", ["Menu Click"]="メニュー操作中", UI="画面を操作中", ["Dialogue/UI"]="会話・画面操作中",
		Interact="操作対象を優先", ["Fruit/Drop"]="果実・ドロップを優先", ["NPC/Fruit"]="NPC・果実を優先", NPC="NPCを優先",
		["Movement/skill bypass"]="移動・スキルによる一時停止",
		["OLO / Combat"]="OLO / 戦闘", ["Silent Aim Core"]="照準補正の基本設定",
		["3D Prediction (X/Y/Z)"]="3D予測（X/Y/Z）", Mode="動作モード", ["Silent Key"]="照準補正キー",
		["Focus 1 Enemy"]="対象を1人に固定", ["Focus Target"]="固定する対象", ["Focus Key"]="対象固定キー",
		["Safe NPC / Fruit"]="NPC・果実を優先", ["Auto Buso"]="武装色を自動使用", ["Skills (Z/X/C/V)"]="スキル（Z/X/C/V）",
		["Guns & M1"]="銃・通常攻撃", ["Auto Face on Skill"]="スキル時に向く", HitPart="狙う部位", Priority="対象の優先順位",
		["Sticky Lock"]="対象を維持", ["Team / Ally Check"]="味方を除外", ["Ignore SafeZone"]="安全地帯を除外",
		["Use FOV Circle"]="視野範囲で制限", ["Show FOV"]="視野範囲を表示", ["Show Lead Dot"]="予測位置を表示",
		["FOV Radius"]="視野範囲の半径", ["Auto Ping Lead"]="通信遅延を補正", ["Auto Gun Speed"]="弾速を自動取得",
		["Gravity / Air Y"]="重力・空中を補正", ["Accel / Dash Lead"]="移動・加速を予測",
		["Predict X"]="X方向の予測", ["Predict Y"]="Y方向の予測", ["Predict Z"]="Z方向の予測",
		["Skill Speed"]="スキル速度", ["Cast Lead (ms)"]="発動の先読み（ms）", ["Hit Chance"]="命中率",
		["Menu Key"]="メニューキー", ["Unload Script"]="機能を終了", Always="常時", Hold="押している間", Toggle="切り替え",
		Chest="胸", RootPart="胴体の中心", ["Closest Body"]="最も近い部位", Crosshair="照準に近い順", Closest="距離が近い順",
		["Lowest HP"]="体力が少ない順", Auto="自動", ["Auto (Next)"]="自動（次の対象）",
		["Silent: Standby"]="照準補正: 待機", ["Target: None  |  Standby"]="対象: なし | 待機",
		["Silent: ACTIVE (Draw Weapon)"]="照準補正: 武器を装備してください", ["Silent: ACTIVE (No Key Needed)"]="照準補正: 有効（キー操作不要）",
		["Wallpaper"]="壁紙", ["Wallpaper Image"]="壁紙画像", Opacity="透過率",
		["Enter image URL or asset ID"]="画像URLまたはアセットIDを入力", ["Apply"]="適用", ["Clear"]="クリア",
	}
	local translate
	translate = function(text)
		if language == "en" then return text end
		if translations[text] then return translations[text] end
		local feature = text:match("^Right%-click (.-) to show or hide options%.$")
		if feature then return translate(feature) .. "を右クリックしてオプションを開閉します。" end
		local name = text:match("^Welcome, (.*)$")
		if name then return "ようこそ、" .. name end
		local days = text:match("^Account age: (%d+) days$")
		if days then return "アカウント経過日数: " .. days .. "日" end
		local count = text:match("^Players %((%d+)%)")
		if count then return "プレイヤー（" .. count .. "）" .. text:sub(#("Players (" .. count .. ")") + 1) end
		local target, distance, suffix = text:match("^FOCUS: (.*) %((%d+)m%)(.*)$")
		if target then return "固定: " .. target .. "（" .. distance .. "m）" .. suffix:gsub("SAFE", "安全地帯") end
		target, distance, suffix = text:match("^Lock: (.*) %((%d+)m%)(.*)$")
		if target then return "対象: " .. target .. "（" .. distance .. "m）" .. suffix:gsub("SAFE", "安全地帯") end
		local hidden = text:match("^(.-): Hide$")
		if hidden then return hidden .. ": 非表示" end
		target = text:match("^FOCUS: (.*) %(Draw Weapon%)$")
		if target then return "固定: " .. target .. "（武器未装備）" end
		target = text:match("^FOCUS: (.*) %(Wait%)$")
		if target then return "固定: " .. target .. "（待機）" end
		local reason = text:match("^Silent: Safe %((.*)%)$")
		if reason then return "照準補正: 一時停止（" .. translate(reason) .. "）" end
		-- Translate only structured UI fields, preserving names, raw errors and file paths.
		if text:find("\n", 1, true) then
			local parts = {}; for part in (text .. "\n"):gmatch("(.-)\n") do table.insert(parts, translate(part)) end
			return table.concat(parts, "\n")
		end
		if text:find(" | ", 1, true) then
			local parts = {}; for part in (text .. " | "):gmatch("(.-) | ") do table.insert(parts, translate(part)) end
			return table.concat(parts, " | ")
		end
		local key, value = text:match("^(.-): (.*)$")
		local fields = {Target="対象", Active="動作", State="状態", Tool="装備", Mouse="マウス", Hooks="フック数", Errors="エラー数",
			["Last error"]="最後のエラー", ["Load failed"]="読込失敗", ["Fly error"]="飛行エラー", Fly="飛行", ["Player ESP"]="プレイヤーESP",
			["Silent Aim"]="照準補正", ["3D Prediction"]="3D予測", ["Auto Follow"]="自動追尾",
			Weapon="武器", Bind="開始キー", File="ファイル", ["Session time"]="セッション時間", Level="レベル", Race="種族", Money="所持金", Fragments="フラグメント", Ping="通信遅延", ["Cannot load configuration"]="設定を読み込めません"}
		if key and fields[key] then
			local raw = key == "Target" or key == "Tool" or key == "File" or key == "Last error" or key == "Load failed" or key == "Fly error"
			return fields[key] .. ": " .. (raw and value or translate(value))
		end
		if text == "unavailable" then return "取得不可" end
		return text
	end
	local textRecords = {}
	local textConnections = {}
	local function refreshText(record)
		local control = record.control
		if record.updating or (control.Text == record.output and record.language == language) then return end
		if control.Text ~= record.output then record.source = control.Text end
		local output = translate(record.source)
		record.output = output; record.language = language
		if control.Text ~= output then record.updating = true; control.Text = output; record.updating = false end
	end
	local function registerText(control)
		if control.ClassName ~= "TextLabel" and control.ClassName ~= "TextButton" then return end
		local record = {control = control, source = control.Text, output = control.Text}
		table.insert(textRecords, record)
		table.insert(textConnections, control:GetPropertyChangedSignal("Text"):Connect(function() refreshText(record) end))
		refreshText(record)
	end
	local function refreshLanguage()
		for _, record in ipairs(textRecords) do refreshText(record) end
	end
	local function create(class, parent, props)
		local item = Instance.new(class)
		for key, value in pairs(props) do item[key] = value end
		item.Parent = parent
		if props.Text ~= nil then registerText(item) end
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
	local visualControls = {}
	local panel = create("Frame", gui, {
		Name = "Window", Visible = false, Active = true,
		BackgroundColor3 = background, BorderSizePixel = 0,
	})
	finish(panel, 16)
	local wallpaper = create("ImageLabel", panel, {Name = "Wallpaper", Image = "", BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Stretch, Visible = false, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0), ZIndex = 0})
	table.insert(visualControls, function()
		if localSettings and localSettings.Wallpaper then
			wallpaper.Visible = localSettings.Wallpaper.Enabled and localSettings.Wallpaper.Image ~= ""
			wallpaper.ImageTransparency = 1 - localSettings.Wallpaper.Opacity
		end
	end)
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
		if drag.target == launcher then suppressLauncher = true elseif drag.target == panel then panelMoved = true end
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
	-- visualControls is declared above, before panel creation
	local combatRoot = "https://raw.githubusercontent.com/asuma6/OLO/37b212f156b16675e044af199b3bfdfd5ad7d764/"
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
		local runtimeGui = combat.GetUI and combat.GetUI()
		if runtimeGui and runtimeGui.GetDescendants then
			for _, control in ipairs(runtimeGui:GetDescendants()) do registerText(control) end
			table.insert(textConnections, runtimeGui.DescendantAdded:Connect(registerText))
		end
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
				aimStatus.Text = "Target: " .. tostring(status.Target)
					.. " | Active: " .. (status.Active and "ON" or "Standby")
					.. "\nState: " .. (status.ReasonText or status.Reason or "Unknown")
					.. "\nTool: " .. tostring(status.Tool) .. " | Mouse: " .. (status.ModuleMouse and "Connected" or "Disconnected")
					.. "\n" .. detail
			end
		end
		if not combat and aimStatus then
			aimStatus.Text = loading and "Loading runtime..."
				or combatError and ("Load failed: " .. combatError)
				or "Enable Silent Aim to start."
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

	local function visualOption(page, title, key, y, values, fallbackValue, setter)
		setter = setter or setVisual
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
			if combat and combat.IsAlive() then
				if key == "enabled" or key == "prediction" then return aim[key] end
				return combat.GetESPSettings()[key]
			end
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
					setter(key, math.clamp(math.floor(value / 250 + 0.5) * 250, 250, 20000))
				end
				sync()
			end)
		else
			button.Activated:Connect(function()
				local value = current()
				if values then
					local index = table.find(values, value) or 0
					value = values[index % #values + 1]
				else
					value = not value
				end
				setter(key, value)
				sync()
			end)
		end
		return button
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
		local hint = label(page, "Right-click " .. title .. " to show or hide options.", y, 48, 14, muted, false)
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

	-- Local movement and HUD do not load or enable the combat runtime.
	local players = game:GetService("Players")
	local localSettings = {Fly = {Enabled = false, Speed = 60},
		AutoFollow = {Enabled = false, Speed = 60, TargetUserId = 0},
		HUD = {Enabled = false, FPS = true, Ping = true, PlayerList = true},
		AutoEZ = {Enabled = false},
		Wallpaper = {Enabled = false, Image = "", Opacity = 0.5}}
	local focused = true
	-- Macro controller: Roblox-only input; never sends desktop keys or moves the cursor.
	local macro = {Categories = {"Current", "Melee", "Fruit", "Sword", "Gun"}, Keys = {"Z", "X", "C", "V", "F"}, Running = nil, Held = {}, Binding = nil, Status = "Ready"}
	function macro.Defaults()
		local slots = {}
		for index = 1, 3 do
			local slot = {Bind = "", Steps = {}}
			for order = 1, 10 do
				local key = macro.Keys[(order - 1) % #macro.Keys + 1]
				slot.Steps[order] = {Key = key, Category = "Current", Enabled = order <= 5, At = (order - 1) * 0.5, Mode = "Tap", Duration = 0.5}
			end
			slots[index] = slot
		end
		return slots
	end
	function macro.Valid(slots)
		if type(slots) ~= "table" or #slots ~= 3 then return false end
		local binds = {}
		for _, slot in ipairs(slots) do
			if type(slot) ~= "table" or type(slot.Bind) ~= "string" or type(slot.Steps) ~= "table" or (#slot.Steps ~= 5 and #slot.Steps ~= 10) then return false end
			if slot.Bind ~= "" then
				local ok, key = pcall(function() return Enum.KeyCode[slot.Bind] end)
				if not ok or not key or slot.Bind == "Unknown" or slot.Bind == "Escape" or table.find(macro.Keys, slot.Bind) or binds[slot.Bind] then return false end
				binds[slot.Bind] = true
			end
			for index, step in ipairs(slot.Steps) do
				if type(step) ~= "table" or not table.find(macro.Keys, step.Key) or type(step.Enabled) ~= "boolean"
					or (step.Mode ~= "Tap" and step.Mode ~= "Hold")
					or (step.Category ~= nil and not table.find(macro.Categories, step.Category)) then return false end
				for _, field in ipairs({"At", "Duration"}) do
					local value = step[field]
					if type(value) ~= "number" or value ~= value or value < (field == "At" and 0 or 0.01) or value > 60 then return false end
				end
			end
		end
		return true
	end
	function macro.Normalize(slots)
		local defaults = macro.Defaults()
		for index, slot in ipairs(slots) do
			for order = #slot.Steps + 1, 10 do
				slot.Steps[order] = defaults[index].Steps[order]
				slot.Steps[order].Enabled = false
			end
		end
		return slots
	end
	localSettings.Macro = macro.Defaults()
	function macro.Send(key, down)
		local ok, reason = pcall(function()
			game:GetService("VirtualInputManager"):SendKeyEvent(down, Enum.KeyCode[key], false, game)
		end)
		if not ok then macro.Status = "Input unavailable"; warn("OLO Macro: " .. tostring(reason)) end
		return ok
	end
	function macro.Stop()
		if macro.Running and macro.Status == "Running" then macro.Status = "Stopped" end
		macro.Running = nil
		for key in pairs(macro.Held) do
			if macro.Send(key, false) then macro.Held[key] = nil end
		end
	end
	function macro.Equip(category)
		if category == "Current" then return true end
		local character = players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then return false end
		local function matches(tool)
			if not tool:IsA("Tool") then return false end
			local kind = tostring(tool:GetAttribute("WeaponType") or tool.ToolTip or "")
			if kind == "Blox Fruit" or kind == "Demon Fruit" then kind = "Fruit" end
			return kind == category
		end
		for _, tool in ipairs(character:GetChildren()) do
			if matches(tool) then return true end
		end
		-- Switching weapons during a held skill would cast or release on the wrong tool.
		if next(macro.Held) then macro.Status = "Weapon switch blocked while holding"; return false end
		local backpack = players.LocalPlayer:FindFirstChildOfClass("Backpack")
		for _, tool in ipairs(backpack and backpack:GetChildren() or {}) do
			if matches(tool) then
				local ok = pcall(function() humanoid:EquipTool(tool) end)
				if ok and tool.Parent == character then return true end
				macro.Status = "Cannot equip weapon"; return false
			end
		end
		macro.Status = "Selected weapon unavailable"
		return false
	end
	function macro.Start(index)
		macro.Stop()
		if next(macro.Held) or not focused or inputService:GetFocusedTextBox() or not aim.alive then return end
		local character = players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then macro.Status = "Respawning"; return end
		local steps = {}
		for order, step in ipairs(localSettings.Macro[index].Steps) do
			if step.Enabled then
				table.insert(steps, {At = step.At, Order = order, Key = step.Key, Category = step.Category or "Current", Duration = step.Mode == "Hold" and step.Duration or 0.03})
			end
		end
		table.sort(steps, function(a, b)
			if a.At == b.At then return a.Order < b.Order end
			return a.At < b.At
		end)
		macro.Status = "Running"
		macro.Running = {Slot = index, Time = 0, Next = 1, Steps = steps}
	end
	function macro.Tracks(humanoid)
		local ok, tracks = pcall(function()
			local animator = humanoid:FindFirstChildOfClass("Animator")
			return animator and animator:GetPlayingAnimationTracks() or {}
		end)
		return ok and tracks or {}
	end
	function macro.SkillBusy(character, humanoid, active)
		local busy = character:FindFirstChild("Busy")
		local stun = character:FindFirstChild("Stun")
		if busy and busy:IsA("BoolValue") and busy.Value then return true end
		if stun and stun:IsA("NumberValue") and stun.Value > 0 then return true end
		-- Only new, finite action tracks belong to this cast. Equipment/idle loops
		-- and tracks already playing before key-down must not prevent a macro.
		if active then
			for _, track in ipairs(macro.Tracks(humanoid)) do
				if not active.PreviousTracks[track] and not track.Looped and track.IsPlaying
					and track.Priority.Value >= Enum.AnimationPriority.Action.Value then return true end
			end
		end
		return false
	end
	function macro.Update(dt)
		if not macro.Running then
			if next(macro.Held) then macro.Stop() end
			return
		end
		local character = players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not focused or inputService:GetFocusedTextBox() or not aim.alive or not humanoid or humanoid.Health <= 0 then
			macro.Stop(); return
		end
		local running = macro.Running
		running.Time += dt
		local active = running.Active
		local busy = macro.SkillBusy(character, humanoid, active)
		if active then
			if busy then active.ObservedBusy = true end
			if not active.Released then
				-- Measure Hold from the actual key-down, not the scheduled timestamp.
				if running.Time - active.Started < active.Step.Duration then return end
				if not macro.Send(active.Step.Key, false) then macro.Stop(); return end
				macro.Held[active.Step.Key] = nil
				active.Released = running.Time
				return
			end
			-- Once a cast was observed, advance on its first idle frame.
			-- Keep the replication grace only when no cast signal was observed.
			if busy or (not active.ObservedBusy and running.Time - active.Released < 0.15) then
				if running.Time - active.Released >= 30 then macro.Status = "Skill completion timeout"; macro.Stop() end
				return
			end
			running.Active = nil
		end
		if running.Next > #running.Steps then macro.Running = nil; macro.Status = "Ready"; return end
		local step = running.Steps[running.Next]
		if busy or step.At > running.Time then return end
		if running.CanCast and not running.CanCast(step) then running.Next += 1; return end
		if not macro.Equip(step.Category) then macro.Stop(); return end
		local previousTracks = {}
		for _, track in ipairs(macro.Tracks(humanoid)) do previousTracks[track] = true end
		macro.Held[step.Key] = true
		if not macro.Send(step.Key, true) then macro.Stop(); return end
		running.Active = {Step = step, Started = running.Time, PreviousTracks = previousTracks}
		running.Next += 1
	end
	table.insert(aimConnections, runService.RenderStepped:Connect(macro.Update))
	table.insert(aimConnections, inputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard or macro.SuppressBind then return end
		if macro.Binding then
			if input.KeyCode == Enum.KeyCode.Escape then macro.Binding = nil; return end
			local key = input.KeyCode.Name
			if key == "Unknown" or table.find(macro.Keys, key) then return end
			for _, slot in ipairs(localSettings.Macro) do if slot.Bind == key then slot.Bind = "" end end
			localSettings.Macro[macro.Binding].Bind = key; macro.Binding = nil
			return
		end
		if processed or macro.SuppressBind or inputService:GetFocusedTextBox() or not focused then return end
		for index, slot in ipairs(localSettings.Macro) do
			if slot.Bind ~= "" and input.KeyCode == Enum.KeyCode[slot.Bind] then
				if macro.Running and macro.Running.Slot == index then macro.Stop(); macro.Status = "Stopped"
				else macro.Start(index) end
				break
			end
		end
	end))
	table.insert(aimConnections, inputService.WindowFocusReleased:Connect(function() macro.Binding = nil; macro.Stop() end))
	table.insert(aimConnections, players.LocalPlayer.CharacterRemoving:Connect(function() macro.Stop() end))
	gui.Destroying:Connect(function() macro.Stop() end)
	-- End Macro controller.

			-- Utility controller: independent of combat and macro activation.
		local utility = {Clock = 0, Last = {}, Pending = {}, Alive = true}
		function utility.Defaults()
			return {WalkOnWater = false, AutoHaki = false, AutoV3 = false, AutoV4 = false, WalkSpeed = false, Speed = 16, AutoPvP = false, NoCameraShake = false}
		end
		function utility.Valid(value)
			if type(value) ~= "table" then return false end
			for _, key in ipairs({"AutoPvP", "NoCameraShake"}) do
				if value[key] ~= nil and type(value[key]) ~= "boolean" then return false end
			end
			for _, key in ipairs({"WalkOnWater", "AutoHaki", "AutoV3", "AutoV4", "WalkSpeed"}) do
				if type(value[key]) ~= "boolean" then return false end
			end
			return type(value.Speed) == "number" and value.Speed == value.Speed and value.Speed >= 1 and value.Speed <= 400
		end
		localSettings.Utility = utility.Defaults()
		function utility.RestoreSpeed()
			if utility.SpeedConnection then utility.SpeedConnection:Disconnect(); utility.SpeedConnection = nil end
			if utility.Humanoid and utility.Humanoid.Parent and utility.Humanoid.WalkSpeed == utility.AppliedSpeed then
				utility.Humanoid.WalkSpeed = utility.OriginalSpeed
			end
			utility.Humanoid, utility.OriginalSpeed, utility.AppliedSpeed = nil, nil, nil
		end
		function utility.Speed(character, humanoid, root)
			local state = localSettings.Utility
			if utility.Humanoid ~= humanoid or not state.WalkSpeed then utility.RestoreSpeed() end
			if not state.WalkSpeed then return end
			if not utility.Humanoid then
				utility.Humanoid, utility.OriginalSpeed = humanoid, humanoid.WalkSpeed
				utility.SpeedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
					if utility.ApplyingSpeed or not utility.Alive or not localSettings.Utility.WalkSpeed then return end
					if humanoid.WalkSpeed ~= utility.AppliedSpeed then utility.OriginalSpeed = humanoid.WalkSpeed end
					utility.ApplyingSpeed = true
					utility.AppliedSpeed = localSettings.Utility.Speed
					humanoid.WalkSpeed = utility.AppliedSpeed
					utility.ApplyingSpeed = false
				end)
			end
			if humanoid.WalkSpeed ~= utility.AppliedSpeed then utility.OriginalSpeed = humanoid.WalkSpeed end
			utility.ApplyingSpeed = true
			utility.AppliedSpeed = state.Speed; humanoid.WalkSpeed = state.Speed
			utility.ApplyingSpeed = false
			-- Blox Fruits can control locomotion separately from Humanoid.WalkSpeed.
			-- Restrict velocity correction to grounded walking; never replace vertical velocity.
			if not focused or inputService:GetFocusedTextBox() or localSettings.Fly.Enabled or localSettings.AutoFollow.Enabled or (localSettings.AutoBounty and localSettings.AutoBounty.Enabled)
				or humanoid.Sit or humanoid.PlatformStand or humanoid.FloorMaterial == Enum.Material.Air
				or utility.Value(character, "Busy") == true or (tonumber(utility.Value(character, "Stun")) or 0) > 0 then return end
			local direction = humanoid.MoveDirection
			if direction and direction.Magnitude > 0 then
				local velocity = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(direction.X * state.Speed, velocity.Y, direction.Z * state.Speed)
			end
		end
		function utility.ClearWater()
			if utility.Platform then utility.Platform:Destroy(); utility.Platform = nil end
			if utility.Ocean and utility.Ocean.Parent then
				utility.Ocean.Size = utility.OceanSize
				utility.Ocean.CanCollide = utility.OceanCollide
			end
			utility.Ocean, utility.OceanSize, utility.OceanCollide = nil, nil, nil
			if utility.Swimmer and utility.Swimmer.Parent then
				utility.Swimmer:SetStateEnabled(Enum.HumanoidStateType.Swimming, utility.SwimmingEnabled)
			end
			utility.Swimmer, utility.SwimmingEnabled = nil, nil
		end
		function utility.Reset()
			utility.RestoreSpeed(); utility.ClearWater(); utility.RestoreVisuals()
		end
		function utility.Value(character, name)
			local node = character:FindFirstChild(name)
			if node and (node:IsA("BoolValue") or node:IsA("NumberValue") or node:IsA("IntValue")) then return node.Value end
			return character:GetAttribute(name)
		end
		function utility.Water(character, root)
			if not localSettings.Utility.WalkOnWater or localSettings.Fly.Enabled or localSettings.AutoFollow.Enabled or (localSettings.AutoBounty and localSettings.AutoBounty.Enabled) then
				utility.ClearWater(); return
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {character, utility.Platform}
			params.IgnoreWater = false
			-- Cast from above the surface, including when the character is already swimming.
			local hit = workspace:Raycast(root.Position + Vector3.new(0, 64, 0), Vector3.new(0, -256, 0), params)
			local surface = hit and hit.Material == Enum.Material.Water and hit.Position.Y
			-- Reference: AGlizipy/VoidPVP Voidm1.lua @ a8f0b98 uses Map/WaterBase-Plane, height 112.
			local map = workspace:FindFirstChild("Map")
			local plane = map and map:FindFirstChild("WaterBase-Plane")
			local water = plane or utility.WaterBase
			if not water or not water.Parent then
				water = workspace:FindFirstChild("WaterBase", true)
			end
			utility.WaterBase = water
			if not surface and water and water:IsA("BasePart") then
				local point = water.CFrame:PointToObjectSpace(root.Position)
				if math.abs(point.X) <= water.Size.X / 2 and math.abs(point.Z) <= water.Size.Z / 2 then
					local height = water == plane and math.max(water.Size.Y, 112) or water.Size.Y
					local top = water.CFrame:PointToWorldSpace(Vector3.new(point.X, height / 2, point.Z)).Y
					-- Never place the ocean platform through an island or other solid ground.
					if not hit or hit.Position.Y <= top then surface = top end
				end
			end
			if not surface or root.Position.Y - surface > 32 or surface - root.Position.Y > 60 then utility.ClearWater(); return end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if utility.Swimmer ~= humanoid then
				utility.ClearWater()
				utility.Swimmer = humanoid
				utility.SwimmingEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Swimming)
			end
			if utility.Ocean and utility.Ocean ~= plane then
				if utility.Ocean.Parent then
					utility.Ocean.Size = utility.OceanSize; utility.Ocean.CanCollide = utility.OceanCollide
				end
				utility.Ocean, utility.OceanSize, utility.OceanCollide = nil, nil, nil
			end
			if water == plane and plane and plane:IsA("BasePart") then
				if not utility.Ocean then
					utility.Ocean, utility.OceanSize, utility.OceanCollide = plane, plane.Size, plane.CanCollide
				end
				plane.Size = Vector3.new(utility.OceanSize.X, math.max(utility.OceanSize.Y, 112), utility.OceanSize.Z)
				plane.CanCollide = true
			end
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
			if humanoid:GetState() == Enum.HumanoidStateType.Swimming or root.Position.Y < surface then
				local lift = math.max(0, surface + humanoid.HipHeight + root.Size.Y / 2 - root.Position.Y)
				root.CFrame += Vector3.new(0, lift, 0)
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
			if not utility.Platform then
				local part = Instance.new("Part")
				part.Name = "OLOWaterPlatform"; part.Anchored = true; part.Transparency = 1
				part.CanCollide = true; part.CanTouch = false; part.CanQuery = false
				part.Size = Vector3.new(16, 1, 16); utility.Platform = part
			end
			utility.Platform.Position = Vector3.new(root.Position.X, surface - 0.5, root.Position.Z)
			utility.Platform.Parent = workspace
		end
		-- Visual utility state owns every connection and reversible property change.
		function utility.RestoreVisualMode(key)
			local mode = utility[key]
			if not mode then return end
			utility[key] = nil; mode.Alive = false
			for _, connection in ipairs(mode.Connections) do connection:Disconnect() end
			for object, fields in pairs(mode.Saved) do
				for property, record in pairs(fields) do
					pcall(function()
						if object[property] == record.Applied then object[property] = record.Original end
					end)
				end
			end
			if mode.Shaker and mode.WasRunning and type(mode.Shaker.Start) == "function" then
				pcall(mode.Shaker.Start, mode.Shaker)
			end
		end
		function utility.RestoreVisuals()
			utility.RestoreVisualMode("ShakeMode")
		end
		function utility.VisualProperty(mode, object, property, value)
			local fields = mode.Saved[object]
			if fields and fields[property] then return end
			local ok, original = pcall(function() return object[property] end)
			if not ok then return end
			fields = fields or {}; mode.Saved[object] = fields
			local record = {Original = original, Applied = value}
			fields[property] = record
			local function apply()
				if not mode.Alive or record.Writing then return end
				pcall(function()
					if object[property] ~= value then
						record.Original = object[property]
						record.Writing = true; object[property] = value; record.Writing = false
					end
				end)
				record.Writing = false
			end
			local connected, connection = pcall(function() return object:GetPropertyChangedSignal(property):Connect(apply) end)
			if connected then table.insert(mode.Connections, connection) end
			apply()
		end
		function utility.VisualObject(mode, object, shake)
			if not mode.Alive then return end
			if shake then
				local name = object.Name:lower():gsub("[%s_%-]", "")
				if object:IsA("LocalScript") and (name == "camerashake" or name == "camerashaker" or name == "screenshake") then
					utility.VisualProperty(mode, object, "Disabled", true)
				end
			end
		end
		function utility.VisualMode(key, enabled, shake)
			if not enabled then utility.RestoreVisualMode(key); return end
			if utility[key] then return end
			local mode = {Alive = true, Saved = {}, Connections = {}}
			utility[key] = mode
			local roots = {players.LocalPlayer, workspace}
			for _, root in ipairs(roots) do
				table.insert(mode.Connections, root.DescendantAdded:Connect(function(object) utility.VisualObject(mode, object, shake) end))
				for _, object in ipairs(root:GetDescendants()) do utility.VisualObject(mode, object, shake) end
			end
		end
		function utility.Visuals()
			local state = localSettings.Utility
			local alive = utility.Alive and aim.alive
			utility.VisualMode("ShakeMode", alive and state.NoCameraShake, true)
			local mode = utility.ShakeMode
			if not mode then return end
			if mode.Shaker then
				pcall(mode.Shaker.Stop, mode.Shaker)
			elseif not mode.Loading and utility.Clock - (mode.LastAttempt or -100) >= 1 then
				mode.LastAttempt = utility.Clock
				local util = game:GetService("ReplicatedStorage"):FindFirstChild("Util")
				local module = util and util:FindFirstChild("CameraShaker")
				if not module or not module:IsA("ModuleScript") then return end
				mode.Loading = true
				task.spawn(function()
					local ok, shaker = pcall(require, module)
					mode.Loading = false
					if not mode.Alive or not ok or type(shaker) ~= "table" or type(shaker.Stop) ~= "function" then return end
					mode.Shaker = shaker; mode.WasRunning = shaker._running == true
					pcall(shaker.Stop, shaker)
				end)
			end
		end
		function utility.Request(key, interval, character, action)
			if utility.Pending[key] or utility.Clock - (utility.Last[key] or -100) < interval then return end
			utility.Last[key] = utility.Clock; utility.Pending[key] = true
			task.spawn(function()
				local ok, reason = pcall(function()
					if utility.Alive and aim.alive and localSettings.Utility[key] and players.LocalPlayer.Character == character then action() end
				end)
				utility.Pending[key] = nil
				if not ok then warn("OLO Utility: " .. tostring(reason)) end
			end)
		end
		function utility.Update(dt)
			utility.Clock += dt
			utility.Visuals()
			local character = players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not utility.Alive or not aim.alive or not humanoid or humanoid.Health <= 0 or not root then
				utility.RestoreSpeed(); utility.ClearWater(); return
			end
			local state = localSettings.Utility
			utility.Speed(character, humanoid, root)
			utility.Water(character, root)
			if not focused or inputService:GetFocusedTextBox() or macro.Running or macro.Binding then return end
			if state.AutoPvP then
				local main = playerGui:FindFirstChild("Main")
				local disabled = main and main:FindFirstChild("PvpDisabled")
				if disabled and disabled.Visible then
					local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
					local remote = remotes and remotes:FindFirstChild("CommF_")
					if remote then utility.Request("AutoPvP", 5, character, function()
						if focused and not inputService:GetFocusedTextBox() and not macro.Running and not macro.Binding
							and disabled.Parent and disabled.Visible then remote:InvokeServer("EnablePvp") end
					end) end
				end
			end
			if not state.AutoHaki and not state.AutoV3 and not state.AutoV4 then return end
			if utility.Value(character, "Busy") == true or (tonumber(utility.Value(character, "Stun")) or 0) > 0 then return end
			local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
			if not remotes then return end
			if state.AutoHaki and not character:FindFirstChild("HasBuso") then
				local remote = remotes:FindFirstChild("CommF_")
				if remote then utility.Request("AutoHaki", 4.5, character, function()
					if not character:FindFirstChild("HasBuso") then remote:InvokeServer("Buso") end
				end) end
			end
			if state.AutoV3 then
				local remote = remotes:FindFirstChild("CommE")
				if remote then utility.Request("AutoV3", 5, character, function() remote:FireServer("ActivateAbility") end) end
			end
			if state.AutoV4 and (tonumber(utility.Value(character, "RaceEnergy")) or 0) >= 1 and utility.Value(character, "RaceTransformed") ~= true then
				utility.Request("AutoV4", 2, character, function()
					local input = game:GetService("VirtualInputManager")
					-- Always attempt release, even when key-down raises an executor error.
					macro.SuppressBind = true
					local ok, reason = pcall(function() input:SendKeyEvent(true, Enum.KeyCode.Y, false, game) end)
					pcall(function() input:SendKeyEvent(false, Enum.KeyCode.Y, false, game) end)
					macro.SuppressBind = nil
					if not ok then error(reason) end
				end)
			end
		end
		table.insert(aimConnections, (runService.PreSimulation or runService.RenderStepped):Connect(function(dt)
			local ok, reason = pcall(utility.Update, dt)
			if not ok then utility.Reset(); if utility.Error ~= tostring(reason) then warn("OLO Utility: " .. tostring(reason)); utility.Error = tostring(reason) end end
		end))
		table.insert(aimConnections, players.LocalPlayer.CharacterRemoving:Connect(utility.Reset))
		gui.Destroying:Connect(function() utility.Alive = false; utility.Reset() end)
		-- End Utility controller.

	-- Extras controller: custom crosshair and attributed player kills.
	local extras = {Alive = true, Seen = {}, Clock = 0, LastChat = -10, Status = "Ready"}
	extras.Fields = {Length = {1, 40, 1}, Gap = {0, 30, 1}, Thickness = {1, 10, 1},
		Red = {0, 255, 5}, Green = {0, 255, 5}, Blue = {0, 255, 5}, Opacity = {0, 100, 5}}
	function extras.Defaults()
		return {Enabled = false, Length = 8, Gap = 4, Thickness = 2, Red = 0, Green = 255, Blue = 204, Opacity = 100, Dot = true}
	end
	function extras.Valid(value)
		if type(value) ~= "table" or type(value.Enabled) ~= "boolean" or type(value.Dot) ~= "boolean" then return false end
		for key, range in pairs(extras.Fields) do
			local n = value[key]
			if type(n) ~= "number" or n ~= n or n < range[1] or n > range[2] or n % 1 ~= 0 then return false end
		end
		return true
	end
	localSettings.Crosshair = extras.Defaults()
	function extras.Draw()
		local state = localSettings.Crosshair
		if not state.Enabled then if extras.Overlay then extras.Overlay.Enabled = false end; return end
		if not extras.Overlay then
			extras.Overlay = create("ScreenGui", playerGui, {Name = "OLOCrosshair", ResetOnSpawn = false,
				IgnoreGuiInset = true, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
			extras.Parts = {}
			for _, name in ipairs({"Left", "Right", "Top", "Bottom", "Dot"}) do
				extras.Parts[name] = create("Frame", extras.Overlay, {Name = name, BorderSizePixel = 0, Active = false})
			end
		end
		extras.Overlay.Enabled = true
		local l, g, t = state.Length, state.Gap, state.Thickness
		local geometry = {Left = {-g-l, -t/2, l, t}, Right = {g, -t/2, l, t},
			Top = {-t/2, -g-l, t, l}, Bottom = {-t/2, g, t, l}, Dot = {-t/2, -t/2, t, t}}
		for name, part in pairs(extras.Parts) do
			local r = geometry[name]
			part.Position = UDim2.new(0.5, r[1], 0.5, r[2]); part.Size = UDim2.fromOffset(r[3], r[4])
			part.BackgroundColor3 = Color3.fromRGB(state.Red, state.Green, state.Blue)
			part.BackgroundTransparency = 1 - state.Opacity / 100
			part.Visible = name ~= "Dot" or state.Dot
		end
	end
	function extras.IsLocalKiller(humanoid, character)
		for _, parent in ipairs({humanoid, character}) do
			for _, name in ipairs({"creator", "Creator", "killer", "Killer"}) do
				local tag = parent:FindFirstChild(name)
				if tag and tag:IsA("ObjectValue") then
					return tag.Value ~= nil and (tag.Value == players.LocalPlayer or tag.Value == players.LocalPlayer.Character)
				end
			end
		end
		return false
	end
	function extras.SendEZ()
		if extras.Clock - extras.LastChat < 3 then return end
		extras.LastChat = extras.Clock
		task.spawn(function()
			if not extras.Alive or not aim.alive or not localSettings.AutoEZ.Enabled then return end
			local ok, reason = pcall(function()
				local chat = game:GetService("TextChatService")
				if chat.ChatVersion == Enum.ChatVersion.TextChatService then
					local channels = chat:FindFirstChild("TextChannels")
					local channel = channels and channels:FindFirstChild("RBXGeneral")
					if not channel then error("Public chat channel unavailable") end
					channel:SendAsync("EZ")
				else
					local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
					local remote = events and events:FindFirstChild("SayMessageRequest")
					if not remote then error("Legacy chat unavailable") end
					remote:FireServer("EZ", "All")
				end
			end)
			extras.Status = ok and "Ready" or tostring(reason)
			if not ok then warn("OLO Auto EZ: " .. tostring(reason)) end
		end)
	end
	function extras.Kills()
		if not localSettings.AutoEZ.Enabled then extras.Seen = {}; return end
		local current = {}
		for _, player in ipairs(players:GetPlayers()) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if player ~= players.LocalPlayer and humanoid then
				local old = extras.Seen[humanoid]
				local health = humanoid.Health
				if old and old > 0 and health <= 0 and extras.IsLocalKiller(humanoid, character) then extras.SendEZ() end
				current[humanoid] = health
			end
		end
		extras.Seen = current
	end
	table.insert(aimConnections, runService.RenderStepped:Connect(function(dt)
		if not extras.Alive or not aim.alive then
			if extras.Overlay then extras.Overlay.Enabled = false end
			extras.Seen = {}; return
		end
		extras.Clock += dt
		local ok, reason = pcall(function() extras.Draw(); extras.Kills() end)
		if not ok and extras.Error ~= tostring(reason) then extras.Error = tostring(reason); warn("OLO Extras: " .. tostring(reason)) end
	end))
	gui.Destroying:Connect(function()
		extras.Alive = false; extras.Seen = {}
		if extras.Overlay then extras.Overlay:Destroy(); extras.Overlay = nil end
	end)
	-- End Extras controller.

	-- Auto Bounty controller: shared targeting, movement and configured macro skills.
	local bounty = {Alive = true, Clock = 0, LastLoad = -10, Status = "Ready", Skipped = {}, Completed = {}}
	bounty.Fields = {Speed = {1, 400, 10}, Slot = {1, 3, 1}, ChaseSeconds = {10, 120, 5},
		MinPlayers = {1, 12, 1}, MaxPlayers = {1, 12, 1}, StayMinutes = {3, 15, 1}}
	bounty.Regions = {"Any", "Japan", "Singapore", "United States", "Germany", "Netherlands", "United Kingdom", "Australia"}
	function bounty.Defaults()
		return {Enabled = false, Speed = 200, Slot = 1, ChaseSeconds = 90, Hop = false,
			MinPlayers = 1, MaxPlayers = 12, Region = "Any", StayMinutes = 10, M1 = true, M1Category = "Melee"}
	end
	function bounty.Normalize(state)
		state = state or {}
		for key, value in pairs(bounty.Defaults()) do if state[key] == nil then state[key] = value end end
		return state
	end
	localSettings.AutoBounty = bounty.Defaults()
	function bounty.Valid(state)
		if type(state) ~= "table" or type(state.Enabled) ~= "boolean" then return false end
		for key, range in pairs(bounty.Fields) do
			local value = state[key]
			if value ~= nil or key == "Speed" or key == "Slot" then
				if type(value) ~= "number" or value ~= value or value < range[1] or value > range[2]
					or (key ~= "Speed" and value % 1 ~= 0) then return false end
			end
		end
		for _, key in ipairs({"Hop", "M1"}) do if state[key] ~= nil and type(state[key]) ~= "boolean" then return false end end
		return (state.MinPlayers or 1) <= (state.MaxPlayers or 12)
			and (state.Region == nil or table.find(bounty.Regions, state.Region) ~= nil)
			and (state.M1Category == nil or table.find(macro.Categories, state.M1Category) ~= nil)
	end
	function bounty.Release()
		if bounty.Run and macro.Running == bounty.Run then macro.Stop() end
		bounty.Run = nil; bounty.Target = nil; bounty.Root = nil; bounty.Character = nil
		if bounty.Runtime then pcall(bounty.Runtime.EndHunt); bounty.Runtime = nil end
	end
	function bounty.Stop()
		bounty.Release(); bounty.Epoch = (bounty.Epoch or 0) + 1; bounty.HopPending = nil; bounty.IdleSince = nil
		bounty.Skipped = {}; bounty.Completed = {}; bounty.Status = "Stopped"
	end
	-- Reference: giaphuocklg/auto-bounty, Bounty-Auto.lua (CheckSafeZone / checked / close-range pursuit).
	-- Read its approach only; never load or execute third-party scripts.
	function bounty.InSafeZone(part)
		local origin = workspace:FindFirstChild("_WorldOrigin")
		local zones = origin and origin:FindFirstChild("SafeZones")
		if not zones then return false end
		for _, zone in ipairs(zones:GetChildren()) do
			if zone:IsA("BasePart") and (zone.Position - part.Position).Magnitude <= 400 then return true end
		end
		return false
	end
	-- Cooldowns are read from the game's skill UI, never guessed from a fixed timer.
	function bounty.Cooling(step)
		local category = step.Category or "Current"
		local model = players.LocalPlayer.Character
		local backpack = players.LocalPlayer:FindFirstChildOfClass("Backpack")
		local tool
		for _, container in ipairs({model, backpack}) do
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") then
					local kind = tostring(item:GetAttribute("WeaponType") or item.ToolTip or "")
					if kind == "Blox Fruit" or kind == "Demon Fruit" then kind = "Fruit" end
					if kind == category or category == "Current" and container == model then tool = item; break end
				end
			end
			if tool then break end
		end
		if not tool then return nil end
		local main = playerGui and playerGui:FindFirstChild("Main")
		local skills = main and main:FindFirstChild("Skills")
		local panel = skills and skills:FindFirstChild(tool.Name)
		local key = panel and panel:FindFirstChild(step.Key)
		local bar = key and key:FindFirstChild("Cooldown")
		if not bar or not bar:IsA("GuiObject") then return nil end
		return bar.Visible and (bar.Size.X.Scale > 0 or bar.Size.X.Offset > 0)
	end
	function bounty.AllCooling(steps)
		local found = false
		for _, step in ipairs(steps) do
			if step.Enabled ~= false then
				found = true
				if bounty.Cooling(step) ~= true then return false end
			end
		end
		return found
	end
	function bounty.Punch(character, humanoid)
		local state = localSettings.AutoBounty
		if not state.M1 or next(macro.Held) or macro.SkillBusy(character, humanoid)
			or bounty.Clock - (bounty.LastPunch or -1) < 0.25 then return end
		if bounty.Run and bounty.Run.Active then return end
		bounty.LastPunch = bounty.Clock
		if not macro.Equip(state.M1Category or "Melee") then bounty.Status = macro.Status; return end
		local tool = character:FindFirstChildOfClass("Tool")
		if tool then
			-- Match ordinary game M1 input, without moving the system cursor.
			local input = game:GetService("VirtualInputManager")
			local ok, reason = pcall(function() input:SendMouseButtonEvent(0, 0, 0, true, game, 1) end)
			local released = pcall(function() input:SendMouseButtonEvent(0, 0, 0, false, game, 1) end)
			if not ok or not released then bounty.Status = "M1: " .. tostring(reason or "Input unavailable") end
		end
	end
	function bounty.ServerMatches(server, state)
		local count, capacity = tonumber(server.playing or server.Count), tonumber(server.maxPlayers or server.MaxPlayers) or 12
		local id = server.id or server.Id
		if type(id) ~= "string" or id == game.JobId or bounty.Visited and bounty.Visited[id]
			or id == "" or not count or count ~= count or capacity ~= capacity or count % 1 ~= 0 or count < state.MinPlayers or count > state.MaxPlayers or count >= capacity then return false end
		if state.Region ~= "Any" then
			local region = server.Region or server.region
			if type(region) ~= "string" or not region:lower():find(state.Region:lower(), 1, true) then return false end
		end
		return true
	end
	function bounty.Hop()
		local state = localSettings.AutoBounty
		if not state.Hop or bounty.HopPending or bounty.Clock - (bounty.LastHop or -30) < 15 then return end
		bounty.Release(); bounty.LastHop = bounty.Clock
		local token = {}; bounty.HopPending = token; bounty.HopStarted = bounty.Clock
		local epoch, character = bounty.Epoch, players.LocalPlayer.Character
		local settings = table.clone(state)
		local function valid()
			local current = localSettings.AutoBounty
			if bounty.HopPending ~= token or bounty.Epoch ~= epoch or not bounty.Alive or not aim.alive
				or not current.Enabled or not current.Hop or not focused or inputService:GetFocusedTextBox()
				or macro.Binding or macro.Running or localSettings.Fly.Enabled or localSettings.AutoFollow.Enabled
				or players.LocalPlayer.Character ~= character then return false end
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then return false end
			for _, key in ipairs({"MinPlayers", "MaxPlayers", "Region", "StayMinutes"}) do
				if current[key] ~= settings[key] then return false end
			end
			return true
		end
		bounty.Status = "Searching servers..."
		task.spawn(function()
			local ok, reason = pcall(function()
				if not valid() then return end
				local selected
				local storage = game:GetService("ReplicatedStorage")
				local browser = storage:FindFirstChild("__ServerBrowser")
				-- Game browser can expose Region; public Roblox listings do not.
				if browser and browser:IsA("RemoteFunction") then
					for page = 1, 10 do
						if not valid() then return end
						local success, list = pcall(function() return browser:InvokeServer(page) end)
						if not success or type(list) ~= "table" or not next(list) then break end
						for id, entry in pairs(list) do
							if type(entry) == "table" then
								local row = table.clone(entry); row.id = row.id or row.Id or (type(id) == "string" and id)
								if bounty.ServerMatches(row, settings) then selected = row.id; break end
							end
						end
						if selected then break end
					end
				end
				if not selected and settings.Region == "Any" then
					local http = game:GetService("HttpService")
					local cursor
					for page = 1, 10 do
						if not valid() then return end
						local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
						if cursor then url ..= "&cursor=" .. http:UrlEncode(cursor) end
						local data = http:JSONDecode(game:HttpGet(url))
						for _, row in ipairs(data.data or {}) do
							if bounty.ServerMatches(row, settings) then selected = row.id; break end
						end
						if selected or not data.nextPageCursor or data.nextPageCursor == cursor then break end
						cursor = data.nextPageCursor
					end
				end
				if not valid() then return end
				if not selected then
					bounty.Status = settings.Region == "Any" and "No matching server" or "No matching server with verified region"
					return
				end
				bounty.Visited = bounty.Visited or {}; bounty.Visited[selected] = true
				game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, selected, players.LocalPlayer)
				bounty.Status = "Teleporting..."
			end)
			if bounty.HopPending ~= token then return end
			if not ok then bounty.Status = "Server hop: " .. tostring(reason) end
			if not ok or bounty.Status ~= "Teleporting..." then bounty.HopPending = nil end
		end)
	end
	function bounty.Update(dt)
		bounty.Clock += dt
		local state = bounty.Normalize(localSettings.AutoBounty)
		if not bounty.Alive or not aim.alive or not state.Enabled then
			if bounty.Runtime or bounty.Run or bounty.HopPending then bounty.Stop() end
			return
		end
		local character = players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not focused or inputService:GetFocusedTextBox() or macro.Binding or not root or not humanoid or humanoid.Health <= 0
			or localSettings.Fly.Enabled or localSettings.AutoFollow.Enabled then
			bounty.Release(); bounty.Status = "Standby"; return
		end
		if not combat or not combat.IsAlive() then
			bounty.Release(); bounty.Status = "Loading runtime..."
			if not bounty.Loading and bounty.Clock - bounty.LastLoad >= 5 then
				bounty.Loading = true; bounty.LastLoad = bounty.Clock
				task.spawn(function()
					local ok = pcall(ensureRuntime)
					bounty.Loading = nil
					if not ok or not combat then bounty.Status = "Cannot load runtime. Check your connection." end
				end)
			end
			return
		end
		if not combat.CanHunt or not combat.BeginHunt or not combat.EndHunt then
			state.Enabled = false; bounty.Stop(); bounty.Status = "Cannot load runtime. Check your connection."; return
		end
		-- A manually started macro owns its inputs. Never cancel it or restart over it.
		if macro.Running and macro.Running ~= bounty.Run then
			bounty.Release(); bounty.Status = "Standby"; return
		end
		if bounty.Run and not macro.Running then
			bounty.Run = nil
			if macro.Status ~= "Ready" then
				state.Enabled = false; bounty.Release(); bounty.Status = macro.Status; return
			end
		end
		if bounty.HopPending then
			if not state.Hop or bounty.Clock - bounty.HopStarted >= 20 then
				bounty.HopPending = nil; bounty.Status = "Server hop timed out"
			else return end
		end
		if state.Hop and bounty.Clock >= state.StayMinutes * 60 then bounty.Hop(); return end
		local target, targetRoot = bounty.Target, bounty.Root
		local previousHumanoid = bounty.Character and bounty.Character:FindFirstChildOfClass("Humanoid")
		if target and previousHumanoid and previousHumanoid.Health <= 0 then bounty.Completed[target] = true end
		local function eligible(player)
			local model = player.Character
			local part = model and model:FindFirstChild("HumanoidRootPart")
			return part and combat.CanHunt(player) and not bounty.Skipped[model] and not bounty.Completed[player]
				and not bounty.InSafeZone(part) and (part.Position - root.Position).Magnitude <= 3500
		end
		if not target or target.Character ~= bounty.Character or not eligible(target) then
			bounty.Release(); target = nil
			local distance
			for _, player in ipairs(players:GetPlayers()) do
				if eligible(player) then
					local part = player.Character:FindFirstChild("HumanoidRootPart")
					local length = (part.Position - root.Position).Magnitude
					if not distance or length < distance then target, targetRoot, distance = player, part, length end
				end
			end
			if not target then
				bounty.IdleSince = bounty.IdleSince or bounty.Clock
				if not state.Hop then bounty.Status = "No eligible target"
				elseif bounty.Clock - bounty.IdleSince >= 2 then bounty.Hop() end
				return
			end
			bounty.IdleSince = nil
			bounty.Target = target; bounty.Root = targetRoot; bounty.Character = target.Character
			bounty.Runtime = combat
			if not combat.BeginHunt(target) then bounty.Release(); return end
			bounty.Started = bounty.Clock; bounty.LastHealth = nil; bounty.LastProgress = bounty.Clock
			bounty.BestDistance = (targetRoot.Position - root.Position).Magnitude
		end
		local health = target.Character:FindFirstChildOfClass("Humanoid").Health
		local distance = (targetRoot.Position - root.Position).Magnitude
		-- Closing the distance counts as progress; healing does not count as damage.
		if bounty.LastHealth == nil or health < bounty.LastHealth or distance < bounty.BestDistance - 1 then
			bounty.LastProgress = bounty.Clock
		end
		bounty.LastHealth = health
		if distance < bounty.BestDistance - 1 then bounty.BestDistance = distance end
		-- Skip an unreachable or invulnerable character instead of looping forever.
		if bounty.Clock >= bounty.Started + state.ChaseSeconds then
			bounty.Skipped[target.Character] = true; bounty.Release(); bounty.Status = "No eligible target"; return
		end
		bounty.Status = "Target: " .. target.DisplayName
		-- Keep a cast running through small knockbacks; resume pursuit without starting another cast.
		if distance > 12 then
			if bounty.Run and distance > 40 then macro.Stop(); bounty.Run = nil end
			return
		end
		if bounty.AllCooling(localSettings.Macro[state.Slot].Steps) then
			bounty.Punch(character, humanoid); return
		end
		if not macro.Running then
			local enabled = false
			for _, step in ipairs(localSettings.Macro[state.Slot].Steps) do if step.Enabled then enabled = true; break end end
			if not enabled then state.Enabled = false; bounty.Release(); bounty.Status = "No enabled macro steps"; return end
			macro.Start(state.Slot); bounty.Run = macro.Running
			if bounty.Run then bounty.Run.CanCast = function(step) return bounty.Cooling(step) ~= true end end
			if not bounty.Run then state.Enabled = false; bounty.Release(); bounty.Status = macro.Status end
		end
	end
	table.insert(aimConnections, runService.RenderStepped:Connect(function(dt)
		local ok, reason = pcall(bounty.Update, dt)
		if not ok then localSettings.AutoBounty.Enabled = false; bounty.Stop(); bounty.Status = tostring(reason); warn("OLO Auto Bounty: " .. tostring(reason)) end
	end))
	table.insert(aimConnections, players.LocalPlayer.CharacterRemoving:Connect(bounty.Release))
	table.insert(aimConnections, players.PlayerRemoving:Connect(function(player)
		if bounty.Target == player then bounty.Release() end
	end))
	table.insert(aimConnections, inputService.WindowFocusReleased:Connect(bounty.Release))
	gui.Destroying:Connect(function() bounty.Alive = false; bounty.Stop() end)
	pcall(function()
		local teleport = game:GetService("TeleportService")
		if teleport.TeleportInitFailed then
			table.insert(aimConnections, teleport.TeleportInitFailed:Connect(function(player, _, message)
				if player == players.LocalPlayer and bounty.HopPending then
					bounty.HopPending = nil; bounty.Status = "Server hop: " .. tostring(message)
				end
			end))
		end
	end)
	-- End Auto Bounty controller.

	local flight, flightError
	local followCollisions = {}
	local function restoreFollowCollisions()
		for part, canCollide in pairs(followCollisions) do
			if part.Parent then part.CanCollide = canCollide end
		end
		table.clear(followCollisions)
	end
	local function updateFollowCollisions(character, active)
		if not active then restoreFollowCollisions(); return end
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				if followCollisions[part] == nil then followCollisions[part] = part.CanCollide end
				part.CanCollide = false
			end
		end
	end
	local function stopFlight()
		restoreFollowCollisions()
		if not flight then return end
		local old = flight
		flight = nil
		old.velocity:Destroy(); old.orientation:Destroy(); old.attachment:Destroy()
		if old.root.Parent then old.root.AssemblyLinearVelocity = Vector3.zero end
		if old.humanoid.Parent then
			old.humanoid.AutoRotate = old.autoRotate
			old.humanoid.PlatformStand = old.platformStand
			if not old.platformStand and old.humanoid.Health > 0 then
				old.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
	end
	-- Auto Follow shares the flight actuator; manual Fly has priority.
	local function followOffset(root)
		local nearest, distance
		for _, player in ipairs(players:GetPlayers()) do
			if player ~= players.LocalPlayer and ((localSettings.AutoFollow.TargetUserId or 0) == 0
				or player.UserId == localSettings.AutoFollow.TargetUserId) then
				local character = player.Character
				local target = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if target and humanoid and humanoid.Health > 0 then
					local offset = target.Position - root.Position
					local length = offset.Magnitude
					if not distance or length < distance then nearest, distance = offset, length end
				end
			end
		end
		return nearest
	end
	local function updateFlight(dt)
		local character = players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local camera = workspace.CurrentCamera
		local following = localSettings.AutoFollow and localSettings.AutoFollow.Enabled and not localSettings.Fly.Enabled
		local hunting = localSettings.AutoBounty.Enabled and bounty.Root ~= nil and not localSettings.Fly.Enabled and not localSettings.AutoFollow.Enabled
		local offset = hunting and root and (bounty.Root.Position - root.Position) or (following and root and followOffset(root))
		following = following or hunting
		local moving = localSettings.Fly.Enabled or (following and offset ~= nil and offset ~= false)
		if flight and (flight.root ~= root or flight.humanoid ~= humanoid or not moving
			or not humanoid or humanoid.Health <= 0 or not camera) then stopFlight() end
		if not moving or not root or not humanoid or humanoid.Health <= 0 or not camera then return end
		if not flight then
			-- Track every object before setting properties so a failed setup is also cleaned up.
			flight = {root = root, humanoid = humanoid, autoRotate = humanoid.AutoRotate,
				platformStand = humanoid.PlatformStand, attachment = Instance.new("Attachment"),
				velocity = Instance.new("LinearVelocity"), orientation = Instance.new("AlignOrientation")}
			flight.attachment.Name = "OLOFlyAttachment"; flight.attachment.Parent = root
			local velocity, orientation = flight.velocity, flight.orientation
			velocity.Name = "OLOFlyVelocity"; velocity.Attachment0 = flight.attachment
			velocity.RelativeTo = Enum.ActuatorRelativeTo.World
			velocity.MaxForce = math.huge; velocity.VectorVelocity = Vector3.zero; velocity.Parent = root
			orientation.Name = "OLOFlyOrientation"; orientation.Attachment0 = flight.attachment
			orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
			orientation.MaxTorque = math.huge; orientation.Responsiveness = 25; orientation.Parent = root
			humanoid.AutoRotate = false; humanoid.PlatformStand = true
		end
		local direction = Vector3.zero
		if focused and not inputService:GetFocusedTextBox() then
			if following then
				local distance = offset.Magnitude
				-- Stop five studs away and cap the final step to avoid overshooting.
				if distance > 5 then
					direction = offset.Unit * math.min(hunting and localSettings.AutoBounty.Speed or localSettings.AutoFollow.Speed, (distance - 5) / math.max(dt or 1 / 60, 0.001))
				end
			else
				local function down(key) return inputService:IsKeyDown(key) and 1 or 0 end
				direction = camera.CFrame.LookVector * (down(Enum.KeyCode.W) - down(Enum.KeyCode.S))
					+ camera.CFrame.RightVector * (down(Enum.KeyCode.D) - down(Enum.KeyCode.A))
					+ Vector3.yAxis * (down(Enum.KeyCode.Space) - down(Enum.KeyCode.LeftControl))
			end
		end
		if not following then
			if direction.Magnitude > 1 then direction = direction.Unit end
			direction *= localSettings.Fly.Speed
		end
		updateFollowCollisions(character, following and direction.Magnitude > 0)
		flight.velocity.VectorVelocity = direction
		flight.orientation.CFrame = hunting and offset.Magnitude > 0.01 and CFrame.lookAt(root.Position, bounty.Root.Position).Rotation or camera.CFrame.Rotation
	end
	table.insert(aimConnections, inputService.WindowFocusReleased:Connect(function()
		focused = false
		restoreFollowCollisions()
		if flight then flight.velocity.VectorVelocity = Vector3.zero end
	end))
	table.insert(aimConnections, inputService.WindowFocused:Connect(function() focused = true end))
	table.insert(aimConnections, players.LocalPlayer.CharacterRemoving:Connect(function()
		stopFlight()
	end))
	gui.Destroying:Connect(function() stopFlight() end)

	local hud = create("Frame", gui, {Name = "HUD", Visible = false, Active = true,
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(300, 388),
		Position = UDim2.fromOffset(0, 12)})
	local hudHeader = create("TextButton", hud, {Name = "DragHandle", Text = "",
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = accent, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36), Active = true, AutoButtonColor = false})
	bindDrag(hudHeader, hud)
	local fpsLabel = label(hud, "FPS: --", 40, 28, 16, white, false); fpsLabel.Name = "FPS"
	local pingLabel = label(hud, "Ping: --", 70, 28, 16, white, false); pingLabel.Name = "Ping"
	local list = create("ScrollingFrame", hud, {Name = "PlayerList", BackgroundTransparency = 1,
		BorderSizePixel = 0, Position = UDim2.fromOffset(10, 104), Size = UDim2.new(1, -20, 0, 270),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0,
		ScrollBarImageColor3 = accent})
	local listLabel = label(list, "", 0, 0, 14, white, false)
	listLabel.AutomaticSize = Enum.AutomaticSize.Y
	listLabel.TextYAlignment = Enum.TextYAlignment.Top
	bindDrag(fpsLabel, hud)
	bindDrag(pingLabel, hud)
	bindDrag(listLabel, hud)
	local hudMoved = false
	local function layoutHUD()
		local view = gui.AbsoluteSize
		hud.Size = UDim2.fromOffset(math.min(300, math.max(1, view.X - 24)), math.min(388, math.max(1, view.Y - 24)))
		if not hudMoved then hud.Position = UDim2.fromOffset(math.max(0, view.X - hud.AbsoluteSize.X - 12), 12) end
		clampPosition(hud, hud.Position.X.Offset, hud.Position.Y.Offset)
	end
	-- HUD dragging is independent of whether the main window was moved.
	for _, handle in ipairs({hudHeader, fpsLabel, pingLabel, listLabel}) do
		handle.Active = true
		table.insert(dragConnections, handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then hudMoved = true end
		end))
	end
	table.insert(aimConnections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHUD))
	local function refreshHUD()
		local state = localSettings.HUD
		hud.Visible = state.Enabled
		fpsLabel.Visible = state.FPS; pingLabel.Visible = state.Ping; list.Visible = state.PlayerList
		local y = 0
		for _, item in ipairs({fpsLabel, pingLabel}) do
			if item.Visible then item.Position = UDim2.fromOffset(10, y); y += 30 end
		end
		list.Position = UDim2.fromOffset(10, y)
		list.Size = UDim2.new(1, -20, 1, -y - 12)
		if not state.Enabled or not state.PlayerList then return end
		local localPlayer = players.LocalPlayer
		local character = localPlayer.Character
		local origin = character and character:FindFirstChild("HumanoidRootPart")
		local roster = players:GetPlayers()
		table.sort(roster, function(a, b) return a.Name:lower() < b.Name:lower() end)
		local lines = {}
		local count = 0
		for _, player in ipairs(roster) do
			if player == localPlayer then
				count += 1
				table.insert(lines, player.DisplayName .. " (@" .. player.Name .. ")")
			else
				local targetChar = player.Character
				local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
				local show = true
				if origin and targetRoot then
					local distance = (targetRoot.Position - origin.Position).Magnitude
					if distance > 2000 then show = false end
				end
				if show then
					count += 1
					table.insert(lines, player.DisplayName .. " (@" .. player.Name .. ")")
				end
			end
		end
		table.insert(lines, 1, "Players (" .. tostring(count) .. ")")
		listLabel.Text = table.concat(lines, "\n")
	end
	table.insert(aimConnections, players.PlayerAdded:Connect(refreshHUD))
	table.insert(aimConnections, players.PlayerRemoving:Connect(function(leaving)
		-- PlayerRemoving fires before GetPlayers drops the departing player.
		task.defer(function() if aim.alive then refreshHUD() end end)
	end))
	local elapsed, frames = 0, 0
	table.insert(aimConnections, runService.RenderStepped:Connect(function(dt)
		local ok, reason = pcall(updateFlight, dt)
		if not ok then
			localSettings.Fly.Enabled = false; localSettings.AutoFollow.Enabled = false
			localSettings.AutoBounty.Enabled = false; bounty.Stop()
			flightError = tostring(reason); stopFlight()
		end
		if not localSettings.HUD.Enabled then elapsed = 0; frames = 0; return end
		elapsed += dt; frames += 1
		if elapsed < 0.5 then return end
		if localSettings.HUD.FPS then fpsLabel.Text = "FPS: " .. tostring(math.floor(frames / elapsed + 0.5)) end
		if localSettings.HUD.Ping then
			local measured, value = pcall(function()
				return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			pingLabel.Text = measured and type(value) == "number" and value == value and value >= 0 and value < math.huge
				and ("Ping: " .. tostring(math.floor(value + 0.5)) .. " ms") or "Ping: unavailable"
		end
		refreshHUD(); elapsed = 0; frames = 0
	end))
	layoutHUD()
	local function localOption(page, title, group, key, y)
		-- A numeric editor must not sit inside an interactive toggle that can consume its clicks.
		local numeric = key == "Speed" or group == "AutoBounty" and bounty.Fields[key] ~= nil or group == "Crosshair" and extras.Fields[key] ~= nil
		local range = group == "AutoBounty" and bounty.Fields[key] or group == "Crosshair" and extras.Fields[key]
		local choices = group == "AutoBounty" and (key == "Region" and bounty.Regions or key == "M1Category" and macro.Categories)
		local minValue = range and range[1] or 1
		local increment = range and range[3] or 10
		local maxSpeed = range and range[2] or ((group == "AutoFollow" or group == "Utility") and 400 or 300)
		local props = {Name = key, BackgroundColor3 = background, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, y)}
		if not numeric then
			props.Text = ""; props.Font = Enum.Font.GothamMedium; props.TextSize = 14; props.TextColor3 = white
		end
		local button = create(numeric and "Frame" or "TextButton", page, props)
		finish(button, 6)
		local caption = label(button, title, 0, 38, 14, white, false)
		caption.Position = UDim2.fromOffset(10, 0); caption.Size = UDim2.new(numeric and 0.5 or 0.65, -10, 0, 38)
		local value = numeric and create("TextBox", button, {Name = "Value", Text = "60", TextSize = 14,
			Font = Enum.Font.GothamBold, TextColor3 = accent, BackgroundTransparency = 1,
			ClearTextOnFocus = false, TextEditable = true, Active = true, Selectable = true, ZIndex = 2})
			or label(button, "", 0, 38, 14, accent, true)
		value.Position = UDim2.fromScale(numeric and 0.5 or 0.65, 0)
		value.Size = UDim2.new(numeric and 0.5 or 0.35, numeric and -90 or -10, 0, 38)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local editing = false
		local function sync()
			if numeric and (editing or value:IsFocused()) then return end
			local current = localSettings[group][key]
			value.Text = type(current) == "boolean" and (current and "ON" or "OFF") or tostring(current)
		end
		table.insert(visualControls, sync); sync()
		if numeric then
			value.Focused:Connect(function() editing = true end)
			value.FocusLost:Connect(function()
				local number = tonumber(value.Text)
				if number and number == number and math.abs(number) < math.huge then
					localSettings[group][key] = math.clamp(math.floor(number + 0.5), minValue, maxSpeed)
					if group == "AutoBounty" and key == "MinPlayers" then localSettings.AutoBounty.MaxPlayers = math.max(localSettings.AutoBounty.MaxPlayers, localSettings.AutoBounty.MinPlayers) end
					if group == "AutoBounty" and key == "MaxPlayers" then localSettings.AutoBounty.MinPlayers = math.min(localSettings.AutoBounty.MinPlayers, localSettings.AutoBounty.MaxPlayers) end
				end
				editing = false
				-- Commit even if IsFocused still reports true during the FocusLost callback.
				value.Text = tostring(localSettings[group][key])
			end)
			for index, delta in ipairs({-increment, increment}) do
				local step = create("TextButton", button, {Name = delta < 0 and "Decrease" or "Increase",
					Text = delta < 0 and "−" or "+", TextSize = 20, Font = Enum.Font.GothamBold,
					TextColor3 = accent, BackgroundTransparency = 1, ZIndex = 2,
					Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -86 + (index - 1) * 42, 0, 0)})
				step.Activated:Connect(function()
					localSettings[group][key] = math.clamp(localSettings[group][key] + delta, minValue, maxSpeed)
					if group == "AutoBounty" and key == "MinPlayers" then localSettings.AutoBounty.MaxPlayers = math.max(localSettings.AutoBounty.MaxPlayers, localSettings.AutoBounty.MinPlayers) end
					if group == "AutoBounty" and key == "MaxPlayers" then localSettings.AutoBounty.MinPlayers = math.min(localSettings.AutoBounty.MinPlayers, localSettings.AutoBounty.MaxPlayers) end
					value.Text = tostring(localSettings[group][key])
				end)
			end
		else
			button.Activated:Connect(function()
				if choices then
					local index = table.find(choices, localSettings[group][key]) or 0
					localSettings[group][key] = choices[index % #choices + 1]
				else localSettings[group][key] = not localSettings[group][key] end
				if group == "Fly" then flightError = nil; if not localSettings.Fly.Enabled then stopFlight() end end
				if group == "AutoFollow" then flightError = nil; stopFlight() end
				if group == "Utility" then utility.Reset() end
				if group == "AutoBounty" then bounty.Stop(); stopFlight() end
				if group == "AutoEZ" then extras.Seen = {}; extras.Status = "Ready" end
				if group == "Crosshair" then extras.Draw() end
				if group == "HUD" then refreshHUD() end
				sync()
			end)
		end
		return button
	end
	local function buildFollowTargets(options, y)
		label(options, "Follow Target", y, 28, 14, white, true)
		local targetList = create("ScrollingFrame", options, {
			Name = "FollowTargetList", BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, y + 30), Size = UDim2.new(1, 0, 0, 172),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4,
			ScrollBarImageColor3 = accent,
		})
		local rows = {}
		local function addRow(userId, text, order)
			local button = create("TextButton", targetList, {
				Name = "Target_" .. tostring(userId), Font = Enum.Font.GothamMedium,
				TextSize = 14, TextColor3 = white, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd, BackgroundColor3 = background,
				BorderSizePixel = 0, AutoButtonColor = true, Active = true, Selectable = true,
				Size = UDim2.new(1, -8, 0, 36), Position = UDim2.fromOffset(0, order * 40),
			})
			-- Player names are raw text, never registered for translation.
			button.Text = text
			finish(button, 6)
			button.Activated:Connect(function()
				localSettings.AutoFollow.TargetUserId = userId
				stopFlight()
			end)
			rows[userId] = button
			return button
		end
		local automatic = addRow(0, "", 0)
		local unavailable = label(options, "Selected player unavailable. Waiting.", y + 206, 48, 14, muted, false)
		unavailable.Name = "FollowTargetUnavailable"
		local function refreshTargets(leaving)
			if not aim.alive then return end
			local roster = players:GetPlayers()
			table.sort(roster, function(a, b) return a.Name:lower() < b.Name:lower() end)
			local selected = localSettings.AutoFollow.TargetUserId or 0
			local present = {[0] = true}
			automatic.Text = translate("Auto (Nearest)")
			local order = 1
			for _, player in ipairs(roster) do
				if player ~= players.LocalPlayer and player ~= leaving then
					local userId = player.UserId
					present[userId] = true
					local text = player.DisplayName .. " (@" .. player.Name .. ")"
					local row = rows[userId] or addRow(userId, text, order)
					row.Text = text
					row.Position = UDim2.fromOffset(0, order * 40)
					order += 1
				end
			end
			for userId, row in pairs(rows) do
				if not present[userId] then row:Destroy(); rows[userId] = nil
				else
					row.TextColor3 = userId == selected and accent or white
					row.BackgroundColor3 = userId == selected and line or background
				end
			end
			unavailable.Visible = not present[selected]
		end
		table.insert(aimConnections, players.PlayerAdded:Connect(function() refreshTargets() end))
		table.insert(aimConnections, players.PlayerRemoving:Connect(function(leaving)
			if localSettings.AutoFollow.TargetUserId == leaving.UserId then stopFlight() end
			refreshTargets(leaving)
		end))
		table.insert(visualControls, function() refreshTargets() end)
		refreshTargets()
	end
	local function featureSection(page, name, order)
		return create("Frame", page, {Name = name, BackgroundTransparency = 1,
			LayoutOrder = order, Size = UDim2.new(1, -6, 0, 0)})
	end
	local function featureStack(page)
		page.AutomaticSize = Enum.AutomaticSize.Y; page.Size = UDim2.new(1, -6, 0, 0)
		create("UIListLayout", page, {Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder})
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
	local function validLocalSettings(value)
		if type(value) ~= "table" or type(value.Fly) ~= "table" or type(value.HUD) ~= "table" then return false end
		if type(value.Fly.Enabled) ~= "boolean" or type(value.Fly.Speed) ~= "number"
			or value.Fly.Speed ~= value.Fly.Speed or value.Fly.Speed < 1 or value.Fly.Speed > 300 then return false end
		if value.AutoFollow ~= nil then
			local follow = value.AutoFollow
			if type(follow) ~= "table" or type(follow.Enabled) ~= "boolean" or type(follow.Speed) ~= "number"
				or follow.Speed ~= follow.Speed or follow.Speed < 1 or follow.Speed > 400 then return false end
			local target = follow.TargetUserId
			if target ~= nil and (type(target) ~= "number" or target ~= target or target < 0
				or target > 9007199254740991 or target % 1 ~= 0) then return false end
		end
		if value.AutoEZ ~= nil and (type(value.AutoEZ) ~= "table" or type(value.AutoEZ.Enabled) ~= "boolean") then return false end
		if value.AutoBounty ~= nil and not bounty.Valid(value.AutoBounty) then return false end
		if value.Crosshair ~= nil and not extras.Valid(value.Crosshair) then return false end
		if value.Utility ~= nil and not utility.Valid(value.Utility) then return false end
		if value.Macro ~= nil and not macro.Valid(value.Macro) then return false end
		for _, key in ipairs({"Enabled", "FPS", "Ping", "PlayerList"}) do
			if type(value.HUD[key]) ~= "boolean" then return false end
		end
		if type(value.Wallpaper) ~= "table" or type(value.Wallpaper.Enabled) ~= "boolean" or type(value.Wallpaper.Image) ~= "string" or type(value.Wallpaper.Opacity) ~= "number" then return false end
		return true
	end
	local function configAction(save)
		if configBusy then return false, "Busy. Please wait." end
		configBusy = true
		local ok, message = pcall(function()
			local writer = env.writefile or writefile
			local reader = env.readfile or readfile
			env.__OLOConfigs = env.__OLOConfigs or {}
			if save then
				if not ensureRuntime() then error("Cannot load runtime. Check your connection.") end
				local data = {schema = 1, userId = localPlayer.UserId, runtime = combat.ExportConfig(), language = language,
					window = positionOf(panel), icon = positionOf(launcher), hud = positionOf(hud), features = localSettings}
				local encoded = httpService:JSONEncode(data)
				if type(writer) == "function" then writer(configPath, encoded) end
				env.__OLOConfigs[configPath] = encoded
				return type(writer) == "function" and "Configuration saved to file." or "Saved for this session (filesystem unavailable)."
			end
			local encoded
			if type(reader) == "function" then
				local readOK, result = pcall(reader, configPath)
				if readOK then encoded = result end
			end
			encoded = encoded or env.__OLOConfigs[configPath]
			if not encoded then error("No saved configuration. Save one first.") end
			local data = httpService:JSONDecode(encoded)
			if type(data) ~= "table" or data.schema ~= 1 or data.userId ~= localPlayer.UserId
				or not validPosition(data.window) or not validPosition(data.icon)
				or (data.language ~= nil and data.language ~= "en" and data.language ~= "ja")
				or (data.hud ~= nil and not validPosition(data.hud))
				or (data.features ~= nil and not validLocalSettings(data.features)) then
				error("Invalid configuration format or account mismatch.")
			end
			if not ensureRuntime() then error("Cannot load runtime. Check your connection.") end
			local applied, reason = combat.ImportConfig(data.runtime)
			if not applied then error("Cannot load configuration: " .. tostring(reason)) end
			local state = combat.GetStatus()
			aim.enabled, aim.prediction = state.Enabled, state.Prediction
			if data.features then
				bounty.Stop(); stopFlight(); macro.Stop(); utility.Reset(); macro.Binding = nil; localSettings = data.features; flightError = nil
				localSettings.AutoBounty = bounty.Normalize(localSettings.AutoBounty)
					localSettings.Utility = localSettings.Utility or utility.Defaults()
					localSettings.Utility.FastMode = nil
				for _, key in ipairs({"AutoPvP", "NoCameraShake"}) do
						if localSettings.Utility[key] == nil then localSettings.Utility[key] = false end
					end
				localSettings.AutoEZ = localSettings.AutoEZ or {Enabled = false}
				localSettings.Crosshair = localSettings.Crosshair or extras.Defaults()
				extras.Seen = {}; extras.Status = "Ready"; extras.Draw()
				localSettings.Macro = macro.Normalize(localSettings.Macro or macro.Defaults())
				localSettings.AutoFollow = localSettings.AutoFollow or {Enabled = false, Speed = 60}
				localSettings.AutoFollow.TargetUserId = localSettings.AutoFollow.TargetUserId or 0
			end
			panelMoved = true
			clampPosition(panel, data.window.x, data.window.y)
			clampPosition(launcher, data.icon.x, data.icon.y)
			if data.hud then hudMoved = true; clampPosition(hud, data.hud.x, data.hud.y) end
			if data.language then language = data.language end
			refreshLanguage()
			refreshHUD()
			for _, sync in ipairs(visualControls) do sync() end
			return "Configuration loaded."
		end)
		configBusy = false
		return ok, tostring(message)
	end

	-- Home statistics: read replicated values again so late Data and race changes are reflected.
	local homeStats = {}
	function homeStats.Read(player, elapsed)
		local data = player:FindFirstChild("Data")
		local result = {}
		for _, key in ipairs({"Level", "Race", "Beli", "Fragments"}) do
			local node = data and data:FindFirstChild(key)
			local value = node and node.Value
			result[key] = (type(value) == "number" or type(value) == "string") and tostring(value) or "unavailable"
		end
		local seconds = math.max(0, math.floor(elapsed))
		result.Session = string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
		return result
	end
	-- End Home statistics.
	local function buildHome(page)
		label(page, "Welcome, " .. localPlayer.DisplayName, 4, 36, 24, white, true)
		label(page, "@" .. localPlayer.Name, 44, 28, 17, accent, false)
		label(page, "Account age: " .. tostring(localPlayer.AccountAge) .. " days", 80, 28, 16, muted, false)
		local stats = create("Frame", page, {Name = "SessionStats", BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 12, 0, 80), Size = UDim2.new(0.5, -12, 0, 300)})
		local rows = {}
		local specs = {{"Session", "Session time"}, {"Level", "Level"}, {"Race", "Race"}, {"Beli", "Money"}, {"Fragments", "Fragments"}}
		for index, spec in ipairs(specs) do
			local row = label(stats, "", (index - 1) * 56, 48, 17, white, false)
			row.Name = spec[1]; rows[spec[1]] = row
		end
		local function refreshStats()
			local values = homeStats.Read(localPlayer, time())
			for _, spec in ipairs(specs) do rows[spec[1]].Text = spec[2] .. ": " .. values[spec[1]] end
		end
		refreshStats()
		local lastStatsSecond = -1
		table.insert(visualControls, function()
			local second = math.floor(time())
			if second ~= lastStatsSecond then lastStatsSecond = second; refreshStats() end
		end)
		local portrait = create("ImageLabel", page, {Name = "AvatarPreview", Image = "",
			Position = UDim2.fromOffset(0, 188), Size = UDim2.fromOffset(240, 240),
			BackgroundColor3 = Color3.fromHex("101C19"), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit})
		finish(portrait, 12)
		local status = label(page, "Loading headshot...", 440, 48, 14, muted, false)
		status.Name = "AvatarStatus"
		local alive = true
		gui.Destroying:Connect(function() alive = false end)
		task.spawn(function()
			for attempt = 1, 3 do
				local ok, image, ready = pcall(function()
					return players:GetUserThumbnailAsync(localPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
				end)
				if not alive then return end
				if ok and ready and type(image) == "string" and image ~= "" then
					portrait.Image = image; status.Text = ""; status.Visible = false; return
				end
				if attempt < 3 then task.wait(1); if not alive then return end end
			end
			status.Text = "Headshot unavailable. Reopen OLO to retry."
		end)
	end

	local pages = {
		{name = "Home", title = "Home", height = 500, build = buildHome},
		{name = "Visuals", title = "Visual", build = function(page)
			featureStack(page)
			local esp = featureSection(page, "ESPSection", 1)
			label(esp, "Player ESP", 4, 28, 20, white, true)
			visualStatus = label(esp, "Player ESP: OFF. Enable to start.", 36, 48, 14, muted, false)
			visualOption(esp, "Player ESP", "Enabled", 96, nil, false)
			local details = featureOptions(esp, esp:FindFirstChild("Enabled"), 142, 700, "Player ESP")
			local options = {
				{"Box Style", "Box", "Corner", {"Corner", "2D", "Off"}},
				{"Chams Highlights", "Highlights", false}, {"Health Bar", "HealthBar", true},
				{"Skeleton", "Skeleton", false}, {"Tracers", "Tracers", false},
				{"Offscreen Arrows", "Arrows", true}, {"Hide Allies / Team", "TeamCheck", false},
				{"Max Distance", "MaxDistance", 12000}, {"Name & Level", "NameLevel", true},
				{"Health Text", "HealthText", true}, {"Distance (m)", "Distance", true},
				{"Bounty / Safe / Ken", "BountyStatus", true}, {"Fruit / Tool", "WeaponFruit", true},
				{"Show SafeZone", "ShowSafeZone", true},
			}
			for i, option in ipairs(options) do
				visualOption(details, option[1], option[2], (i - 1) * 46, option[4], option[3])
			end
			label(details, "Click to change. Max Distance: 250 to 20000, in steps of 250.", 644, 48, 14, muted, false)
			local section = featureSection(page, "HUDSection", 2)
			local enabled = localOption(section, "HUD", "HUD", "Enabled", 0)
			local hudOptions = featureOptions(section, enabled, 46, 138, "HUD")
			localOption(hudOptions, "FPS Counter", "HUD", "FPS", 0)
			localOption(hudOptions, "Ping", "HUD", "Ping", 46)
			localOption(hudOptions, "Player List", "HUD", "PlayerList", 92)
			local shake = featureSection(page, "NoCameraShakeSection", 3)
			local shakeButton = localOption(shake, "Auto turn Off Camera shake", "Utility", "NoCameraShake", 0)
			local shakeOptions = featureOptions(shake, shakeButton, 46, 90, "Auto turn Off Camera shake")
			label(shakeOptions, "Disable camera shake scripts and the game CameraShaker while enabled. Turning off restores changed settings.", 0, 90, 14, muted, false)
		end},
		{name = "Combat", title = "Combat", build = function(page)
			featureStack(page)
			local section = featureSection(page, "AimSection", 1)
			label(section, "Combat", 0, 28, 20, white, true)
			local enabled = visualOption(section, "Silent Aim", "enabled", 40, nil, false, setCombat)
			local details = featureOptions(section, section:FindFirstChild("enabled"), 86, 280, "Silent Aim")
			visualOption(details, "3D Prediction", "prediction", 0, nil, true, setCombat)
			local settings = create("TextButton", details, {
				Name = "CombatSettings", Text = "Combat Settings", TextSize = 16,
				Font = Enum.Font.GothamMedium, TextColor3 = white,
				BackgroundColor3 = background, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 46),
			})
			finish(settings, 6)
			settings.Activated:Connect(function()
				if ensureRuntime() then combat.ShowSettings() end
			end)
			aimStatus = label(details, "Combat runtime not loaded.", 92, 96, 14, accent, false)
			label(details, "Configure targets, prediction and keybinds in Combat Settings. Player ESP is in Visual. Changes apply immediately.", 196, 76, 14, muted, false)
			local hunt = featureSection(page, "AutoBountySection", 5)
			local huntButton = localOption(hunt, "Auto Bounty/Honor", "AutoBounty", "Enabled", 0)
			local huntOptions = featureOptions(hunt, huntButton, 46, 660, "Auto Bounty/Honor")
			localOption(huntOptions, "Speed (studs/s)", "AutoBounty", "Speed", 0)
			localOption(huntOptions, "Macro Slot", "AutoBounty", "Slot", 46)
			localOption(huntOptions, "Chase time (s)", "AutoBounty", "ChaseSeconds", 92)
			localOption(huntOptions, "Server Hop", "AutoBounty", "Hop", 138)
			localOption(huntOptions, "Minimum players", "AutoBounty", "MinPlayers", 184)
			localOption(huntOptions, "Maximum players", "AutoBounty", "MaxPlayers", 230)
			localOption(huntOptions, "Region", "AutoBounty", "Region", 276)
			localOption(huntOptions, "Server stay (min)", "AutoBounty", "StayMinutes", 322)
			localOption(huntOptions, "M1 during cooldown", "AutoBounty", "M1", 368)
			localOption(huntOptions, "M1 weapon", "AutoBounty", "M1Category", 414)
			label(huntOptions, "Follow an eligible enemy and repeat the selected Macro slot at close range. Skips allies and safe zones. Fly and Auto Follow take priority. Enable PvP separately. Server rewards and cooldowns still apply.", 460, 100, 14, muted, false)
			label(huntOptions, "Chase: 10-120s. Hop when no target or server stay expires (3-15 min from script start). Population is before joining, 1-12, excluding full/current servers. Region requires verified metadata; unknown regions never match. M1 only when all enabled skills show cooldown; unknown cooldowns never trigger M1.", 562, 64, 12, muted, false)
			local huntStatus = label(huntOptions, "Ready", 628, 32, 14, muted, false)
			table.insert(visualControls, function() huntStatus.Text = bounty.Status end)
			local ez = featureSection(page, "AutoEZSection", 4)
			local ezButton = localOption(ez, "Auto EZ", "AutoEZ", "Enabled", 0)
			local ezOptions = featureOptions(ez, ezButton, 46, 132, "Auto EZ")
			label(ezOptions, "Send EZ once after a player death attributed to you. Unattributed deaths and NPCs are ignored. Chat restrictions still apply.", 0, 92, 14, muted, false)
			local ezStatus = label(ezOptions, "Ready", 96, 32, 14, muted, false)
			table.insert(visualControls, function() ezStatus.Text = extras.Status end)
			local follow = featureSection(page, "AutoFollowSection", 3)
			local followButton = localOption(follow, "Auto Follow", "AutoFollow", "Enabled", 0)
			local followOptions = featureOptions(follow, followButton, 46, 458, "Auto Follow")
			localOption(followOptions, "Speed (studs/s)", "AutoFollow", "Speed", 0)
			local description = label(followOptions, "Choose a player below, or Auto (Nearest). Stop 5 studs away. Pass through obstacles only while moving to the target. Fly takes priority. Speed: 1 to 400 studs/s.", 46, 116, 14, muted, false)
			description.Name = "FollowDescription"
			buildFollowTargets(followOptions, 202)
			local followStatus = label(followOptions, "", 168, 32, 14, muted, false)
			table.insert(visualControls, function()
				followStatus.Text = flightError and ("Fly error: " .. flightError) or (localSettings.AutoFollow.Enabled and "Auto Follow: ON" or "Auto Follow: OFF")
			end)
		end},
		{name = "Utility", title = "Utility", build = function(page)
			featureStack(page)
			local intro = featureSection(page, "UtilityIntro", 0)
			intro.Size = UDim2.new(1, -6, 0, 108)
			label(intro, "Utility", 0, 28, 20, white, true)
			label(intro, "Auto Haki maintains Armament Haki. V3 retries when available; V4 activates with a full race meter. Unlocks and server cooldowns still apply. Automatic abilities pause while typing or running a macro.", 34, 74, 14, muted, false)
			for index, item in ipairs({{"Walk on Water", "WalkOnWater"}, {"Auto Haki", "AutoHaki"}, {"Auto Use V3", "AutoV3"}, {"Auto Use V4", "AutoV4"}}) do
				local section = featureSection(page, item[2] .. "Section", index)
				section.Size = UDim2.new(1, -6, 0, 38)
				localOption(section, item[1], "Utility", item[2], 0)
			end
			local pvp = featureSection(page, "AutoPvPSection", 7)
			local pvpButton = localOption(pvp, "Auto turn on PvP", "Utility", "AutoPvP", 0)
			local pvpOptions = featureOptions(pvp, pvpButton, 46, 70, "Auto turn on PvP")
			label(pvpOptions, "Enable PvP when the disabled indicator is visible. Server cooldowns still apply.", 0, 70, 14, muted, false)
				local cross = featureSection(page, "CrosshairSection", 8)
			local crossButton = localOption(cross, "Crosshair Editor", "Crosshair", "Enabled", 0)
			local crossOptions = featureOptions(cross, crossButton, 46, 494, "Crosshair Editor")
			for index, item in ipairs({{"Length", "Length"}, {"Gap", "Gap"}, {"Thickness", "Thickness"},
				{"Red", "Red"}, {"Green", "Green"}, {"Blue", "Blue"}, {"Opacity (%)", "Opacity"}, {"Center Dot", "Dot"}}) do
				localOption(crossOptions, item[1], "Crosshair", item[2], (index - 1) * 46)
			end
			label(crossOptions, "Draw a custom crosshair at screen center. Right-click to edit its shape and color. This does not change Silent Aim.", 372, 110, 14, muted, false)
			local fly = featureSection(page, "FlySection", 6)
			local flyButton = localOption(fly, "Fly", "Fly", "Enabled", 0)
			local flyOptions = featureOptions(fly, flyButton, 46, 148, "Fly")
			localOption(flyOptions, "Speed (studs/s)", "Fly", "Speed", 0)
			label(flyOptions, "WASD: move with the camera. Space: up. Left Ctrl: down. Speed: 1 to 300 studs/s.", 46, 60, 14, muted, false)
			local status = label(flyOptions, "", 110, 32, 14, muted, false)
			table.insert(visualControls, function()
				status.Text = flightError and ("Fly error: " .. flightError) or (localSettings.Fly.Enabled and "Fly: ON" or "Fly: OFF")
			end)
			local section = featureSection(page, "WalkSpeedSection", 5)
			local enabled = localOption(section, "Walk Speed", "Utility", "WalkSpeed", 0)
			local options = featureOptions(section, enabled, 46, 120, "Walk Speed")
			localOption(options, "Speed (studs/s)", "Utility", "Speed", 0)
			label(options, "Walk Speed: 1 to 400 studs/s. Default: 16. Turning it off restores your previous speed. Water walking supports Terrain water, WaterBase and Map/WaterBase-Plane oceans, and pauses during Fly or Auto Follow.", 46, 74, 14, muted, false)
		end},
		{name = "Macro", title = "Macro", build = function(page)
			featureStack(page)
			local intro = featureSection(page, "MacroIntro", 0)
			intro.Size = UDim2.new(1, -6, 0, 274)
			label(intro, "Macro", 0, 28, 20, white, true)
			label(intro, "Roblox-only input, without moving the cursor. Enable Silent Aim separately for aiming. F keeps its existing aim behavior. Start times are earliest times from macro start; busy skills delay the next step. Hold duration is seconds. Tap releases after 0.03 seconds. Press the bound key again to stop.", 34, 116, 14, muted, false)
			label(intro, "Choose a weapon category for each key. Current keeps your equipped weapon. Missing weapons stop the macro. Each skill waits for the previous cast and action animation to finish.", 154, 68, 14, muted, false)
			label(intro, "Each slot has 10 steps. Click a key to choose Z/X/C/V/F. Steps 6-10 start disabled.", 226, 48, 14, muted, false)
			local function button(parent, name, text, x, y, width, action)
				local control = create("TextButton", parent, {Name = name, Text = text, TextSize = 13,
					Font = Enum.Font.GothamMedium, TextColor3 = accent, BackgroundColor3 = background,
					BorderSizePixel = 0, Position = UDim2.new(x, 0, 0, y), Size = UDim2.new(width, -6, 0, 34)})
				finish(control, 6); control.Activated:Connect(action)
				return control
			end
			local slotTabs = featureSection(page, "SlotTabs", 1)
			slotTabs.Size = UDim2.new(1, -6, 0, 36)
			local slotPages = featureSection(page, "SlotPages", 2)
			featureStack(slotPages)
			local slots = {}
			local function selectSlot(selected)
				for index, item in ipairs(slots) do
					item.page.Visible = index == selected
					item.button.TextColor3 = index == selected and accent or muted
				end
				body.CanvasPosition = Vector2.zero
			end
			for index = 1, 3 do
				local slotIndex = index
				local tab = button(slotTabs, "Slot" .. index, "Slot " .. index, (index - 1) / 3, 0, 1 / 3, function() selectSlot(slotIndex) end)
				local section = featureSection(slotPages, "MacroSlot" .. index, index)
				slots[index] = {page = section, button = tab}
				section.Size = UDim2.new(1, -6, 0, 1244)
				label(section, "Slot " .. index, 0, 28, 18, white, true)
				local bind = button(section, "Bind", "", 0, 34, 0.5, function() macro.Stop(); macro.Binding = slotIndex end)
				button(section, "ClearBind", "Clear bind", 0.5, 34, 0.5, function()
					macro.Stop(); macro.Binding = nil; localSettings.Macro[slotIndex].Bind = ""
				end)
				button(section, "Run", "Run / Stop", 0, 74, 0.5, function()
					macro.Binding = nil
					if macro.Running and macro.Running.Slot == slotIndex then macro.Stop(); macro.Status = "Stopped"
					else macro.Start(slotIndex) end
				end)
				local status = label(section, "Ready", 74, 34, 13, muted, false)
				status.Position = UDim2.new(0.5, 0, 0, 74); status.Size = UDim2.new(0.5, -6, 0, 34)
				for order = 1, 10 do
					local stepIndex = order
					local row = create("Frame", section, {Name = "Step" .. order, BackgroundTransparency = 1,
						Position = UDim2.fromOffset(0, 120 + (order - 1) * 112), Size = UDim2.new(1, 0, 0, 108)})
					local keyButton = button(row, "Key", "", 0, 70, 0.18, function()
						macro.Stop()
						local step = localSettings.Macro[slotIndex].Steps[stepIndex]
						local selected = table.find(macro.Keys, step.Key) or 1
						step.Key = macro.Keys[selected % #macro.Keys + 1]
					end)
					label(row, tostring(order), 0, 26, 14, white, true).Size = UDim2.new(0.18, 0, 0, 26)
					local enabled = button(row, "Enabled", "", 0, 30, 0.18, function()
						macro.Stop(); local s = localSettings.Macro[slotIndex].Steps[stepIndex]; s.Enabled = not s.Enabled
					end)
					local mode = button(row, "Mode", "", 0.45, 30, 0.25, function()
						macro.Stop(); local s = localSettings.Macro[slotIndex].Steps[stepIndex]; s.Mode = s.Mode == "Tap" and "Hold" or "Tap"
					end)
					local category = button(row, "Category", "", 0.18, 70, 0.82, function()
						macro.Stop()
						local step = localSettings.Macro[slotIndex].Steps[stepIndex]
						local selected = table.find(macro.Categories, step.Category or "Current") or 1
						step.Category = macro.Categories[selected % #macro.Categories + 1]
					end)
					local editors = {}
					for _, spec in ipairs({{"At", "Start (s)", 0.18, 0.27}, {"Duration", "Hold (s)", 0.7, 0.3}}) do
						local field = spec[1]
						local caption = label(row, spec[2], 0, 26, 12, muted, false)
						caption.Position = UDim2.new(spec[3], 0, 0, 0); caption.Size = UDim2.new(spec[4], -6, 0, 26)
						local editor = create("TextBox", row, {Name = field, Text = "", TextSize = 14,
							Font = Enum.Font.Gotham, TextColor3 = white, BackgroundColor3 = background, BorderSizePixel = 0,
							ClearTextOnFocus = false, Position = UDim2.new(spec[3], 0, 0, 30), Size = UDim2.new(spec[4], -6, 0, 34)})
						finish(editor, 6); editors[field] = editor
						editor.FocusLost:Connect(function()
							macro.Stop()
							local value = tonumber(editor.Text)
							local step = localSettings.Macro[slotIndex].Steps[stepIndex]
							if value and value == value and math.abs(value) < math.huge then
								step[field] = math.clamp(value, field == "At" and 0 or 0.01, 60)
							end
							editor.Text = tostring(step[field])
						end)
					end
					table.insert(visualControls, function()
						local step = localSettings.Macro[slotIndex].Steps[stepIndex]
						enabled.Text = step.Enabled and "ON" or "OFF"; mode.Text = step.Mode
						keyButton.Text = step.Key
						category.Text = "Weapon: " .. translate(step.Category or "Current")
						for field, editor in pairs(editors) do
							if not editor:IsFocused() then editor.Text = tostring(step[field]) end
							editor.TextColor3 = field == "Duration" and step.Mode == "Tap" and muted or white
						end
					end)
				end
				table.insert(visualControls, function()
					bind.Text = macro.Binding == slotIndex and "Press a key (Esc cancels)" or ("Bind: " .. (localSettings.Macro[slotIndex].Bind ~= "" and localSettings.Macro[slotIndex].Bind or "None"))
					status.Text = macro.Running and (macro.Running.Slot == slotIndex and "Running" or "Ready") or macro.Status
				end)
			end
			selectSlot(1)
		end},
		{name = "Settings", title = "Settings", height = 520, build = function(page)
			label(page, "Save / Load Configuration", 4, 36, 24, white, true)
			local languageButton = create("TextButton", page, {Name = "Language", Text = "Language: English",
				Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 32),
				TextSize = 16, TextColor3 = accent, Font = Enum.Font.GothamMedium,
				BackgroundColor3 = background, BorderSizePixel = 0, AutoButtonColor = true})
			finish(languageButton, 6)
			languageButton.Activated:Connect(function()
				language = language == "en" and "ja" or "en"
				refreshLanguage()
			end)
			label(page, "Save all feature options and positions, including Fly and HUD. Loading restores the saved ON/OFF states.", 88, 64, 16, muted, false)
			local status = label(page, "File: " .. configPath, 224, 80, 14, muted, false)
			status.Name = "ConfigStatus"
			for index, spec in ipairs({{"SaveConfig", "Save Config", true}, {"LoadConfig", "Load Config", false}}) do
				local button = create("TextButton", page, {
					Name = spec[1], Text = spec[2], TextSize = 17, Font = Enum.Font.GothamMedium,
					TextColor3 = spec[3] and accent or white, BackgroundColor3 = background,
					BorderSizePixel = 0, Size = UDim2.new(0.5, -6, 0, 48),
					Position = UDim2.new((index - 1) * 0.5, (index - 1) * 6, 0, 164),
				})
				finish(button, 8)
				button.Activated:Connect(function()
					local ok, message = configAction(spec[3])
					status.Text = message .. "\nFile: " .. configPath
					status.TextColor3 = ok and accent or Color3.fromHex("FF9D9D")
				end)
			end
			label(page, "Wallpaper", 232, 32, 20, white, true)
			local wallpaperEnabled = create("TextButton", page, {Name = "WallpaperEnabled", Text = "Wallpaper: OFF", Position = UDim2.fromOffset(0, 264), Size = UDim2.new(1, 0, 0, 38), TextSize = 16, TextColor3 = muted, Font = Enum.Font.GothamMedium, BackgroundColor3 = background, BorderSizePixel = 0, AutoButtonColor = true})
			finish(wallpaperEnabled, 6)
			wallpaperEnabled.Activated:Connect(function()
				localSettings.Wallpaper.Enabled = not localSettings.Wallpaper.Enabled
				wallpaperEnabled.Text = "Wallpaper: " .. (localSettings.Wallpaper.Enabled and "ON" or "OFF")
				wallpaperEnabled.TextColor3 = localSettings.Wallpaper.Enabled and accent or muted
				wallpaper.Visible = localSettings.Wallpaper.Enabled and localSettings.Wallpaper.Image ~= ""
			end)
			label(page, "Image URL or Asset ID", 312, 24, 14, muted, false)
			local wallpaperInput = create("TextBox", page, {Name = "WallpaperInput", Text = "", Position = UDim2.fromOffset(0, 336), Size = UDim2.new(1, 0, 0, 38), TextSize = 14, TextColor3 = white, Font = Enum.Font.Gotham, BackgroundColor3 = Color3.fromHex("101C19"), BorderSizePixel = 0, ClearTextOnFocus = false})
			finish(wallpaperInput, 6)
			local wallpaperOpacity = create("TextBox", page, {Name = "WallpaperOpacity", Text = "50", Position = UDim2.fromOffset(0, 384), Size = UDim2.new(0.5, -6, 0, 38), TextSize = 14, TextColor3 = accent, Font = Enum.Font.GothamBold, BackgroundColor3 = Color3.fromHex("101C19"), BorderSizePixel = 0, ClearTextOnFocus = false})
			finish(wallpaperOpacity, 6)
			local wallpaperApply = create("TextButton", page, {Name = "WallpaperApply", Text = "Apply", Position = UDim2.new(0.5, 6, 0, 384), Size = UDim2.new(0.5, -6, 0, 38), TextSize = 16, TextColor3 = accent, Font = Enum.Font.GothamMedium, BackgroundColor3 = background, BorderSizePixel = 0, AutoButtonColor = true})
			finish(wallpaperApply, 6)
			local wallpaperStatus = label(page, "", 432, 48, 13, muted, false)
			wallpaperApply.Activated:Connect(function()
				local id = (wallpaperInput.Text or ""):match("%d+") or ""
				local opacity = tonumber(wallpaperOpacity.Text)
				if opacity and opacity >= 0 and opacity <= 100 then
					localSettings.Wallpaper.Image = id
					localSettings.Wallpaper.Opacity = opacity / 100
					wallpaper.Image = id and ("rbxassetid://" .. id) or ""
					wallpaper.ImageTransparency = 1 - localSettings.Wallpaper.Opacity
					wallpaper.Visible = localSettings.Wallpaper.Enabled and id ~= ""
					wallpaperStatus.Text = "Wallpaper applied."
					wallpaperStatus.TextColor3 = accent
				else
					wallpaperStatus.Text = "Invalid opacity (0-100)."
					wallpaperStatus.TextColor3 = Color3.fromHex("FF9D9D")
				end
			end)
			wallpaperInput.FocusLost:Connect(function()
				local id = (wallpaperInput.Text or ""):match("%d+") or ""
				wallpaper.Image = id and ("rbxassetid://" .. id) or ""
				wallpaper.Visible = localSettings.Wallpaper.Enabled and id ~= ""
			end)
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
	-- Dynamic status strings use the same reversible localization as static labels.
	table.insert(aimConnections, runService.RenderStepped:Connect(refreshLanguage))
	gui.Destroying:Connect(function()
		for _, connection in ipairs(textConnections) do connection:Disconnect() end
		table.clear(textConnections); table.clear(textRecords)
	end)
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
