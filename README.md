# OLO v0.0.2

OLOのGUI本体は `OLOGui.luau` で開発・管理します。画面構成、配色、Home・Settingsタブ、アイコンによる開閉の変更は、このファイルにまとめます。

| ファイル | 役割 |
| --- | --- |
| `OLOGui.luau` | 主成果物。GUIの生成、レイアウト、入力イベント、重複生成の防止をまとめた単一のLuauファイルです。 |
| `OLO.client.luau` | Robloxクライアント向けの起動用コード。現在のプレイヤーの `PlayerGui` と設定されたアイコンIDを取得し、GUI本体に渡します。 |
| `OLO-icon.png` | 開閉ボタンに使う元画像です。 |
| `OLO.rbxmx` | 以前作成したモデル。現在の開発・更新対象はLuauソースです。 |

## GUI本体の編集

1. `OLOGui.luau` をテキストエディターで開きます。
2. 配色はファイル上部の色定義、タブの表示内容は `pages`、画面サイズに応じた配置は `layout` で管理します。
3. 起動時の設定取得やGUIの配置先を変更するときは、`OLO.client.luau` を編集します。

## 起動用コードとの境界

`OLOGui.luau` を読み込むと `mount` 関数が返ります。起動側から `mount(playerGui, iconId)` を呼ぶと、渡された `PlayerGui` にGUIを生成します。同名のGUIがすでにある場合は生成を省略します。アイコンIDを省略した場合や画像の読み込み中は、ボタンに「OLO」と表示します。

GUI本体は `LocalPlayer` の取得や設定の読み取りを起動側に任せています。実際の描画と入力処理には `Instance` や `GuiButton.Activated` などのRoblox標準APIが必要です。

## 検証状況

今回の確認はソース上の役割分担までです。Roblox Studioでの動作確認は保留です。PC・モバイルでの表示と入力、画像の読み込み、リスポーン後の挙動は実行環境で未検証です。RobloxのGUI APIを備えないLuau環境での実行は想定していません。

## Visuals のテスト対象

Visuals → ESP の 3D Box と Name Tag は初期状態がOFFです。Roblox Studioのプレイテストで、Humanoid と Head を持つキャラクターモデルにタグ OLOTestCharacter を付けると対象になります。プレイヤーキャラクターの場合は、テスト用コードで生成後のモデルにタグを付けます。Studio外ではトグルを無効にしています。
