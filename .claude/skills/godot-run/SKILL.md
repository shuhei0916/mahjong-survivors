---
name: godot-run
description: mahjong-survivors の Godot をヘッドレスで動かす手順。GUT テストの実行（全体・ファイル指定・テスト名指定）、シーンを起動して入力（キー・マウス・メソッド呼び出し）を流したあとのシーンツリーをテキストで取得する動作確認、見えないデスクトップでのスクリーンショット撮影に使う。テストを回すとき、実装後に実際のゲームで動くか確かめたいとき、見た目を確認したいときに使う。
---

# godot-run

Godot は原則 **ヘッドレス** で実行する（ウィンドウを開かない）。描画の見た目の確認が必要なときだけ `tools/screenshot.sh` で撮影する。
スクリーンショットは必ず `tools/screenshot.sh` でとること。ゲームを普通に起動して撮ってはならない（ウィンドウが前面に出て、ユーザーの作業の邪魔になる）。
スクリプトはどれも Bash で、プロジェクトルートを自動で解決するのでどこから実行してもよい。

## Godot の場所

`tools/find_godot.sh` が以下の順で探す。パスを直書きしないこと。

1. 環境変数 `GODOT`
2. PATH 上の `godot` / `godot4`
3. よくある設置場所（`C:\Tools\Godot*` など。Windows ではコンソール版 `*_console.exe` を優先）

見つからない場合は推測で探し回らず、ユーザーに `GODOT` の設定を依頼する。

## テスト実行

```bash
tools/run_tests.sh                          # test/ 以下の全テスト
tools/run_tests.sh -gselect=test_stage.gd   # ファイル指定
tools/run_tests.sh -gunit_test_name=move    # テスト名の部分一致
```

- 事前に `--import` を実行するので、新規 `class_name` を追加した直後でも正しく解決される。
- 出力の末尾の Totals（Tests / Passing Tests）を確認する。`| tail -20` で要約、失敗時は `| grep -B2 -A10 "\[Failed\]"` で詳細。
- Red の確認では「失敗したこと」だけでなく **失敗理由のメッセージ** が意図どおりかを確認する。

## 動作確認（シーンツリーの取得）

```bash
tools/dump_tree.sh [options]
```

| option | 意味 |
|---|---|
| `--scene=res://...` | 起動するシーン（既定: `project.godot` の main_scene = `res://main.tscn`） |
| `--do=<steps>` | `;` 区切りの入力シナリオ（下表） |
| `--root=<NodePath>` | 出力するサブツリーの起点（シーンルートからの相対） |
| `--depth=<n>` | 出力する最大深さ |
| `--props=a,b` | 追加で出すプロパティ（持っているノードのみ表示） |
| `--frames=<n>` | シナリオ開始前に待つフレーム数（既定 2） |

| step | 動作 |
|---|---|
| `key:SPACE` | キーを押して離す（`W`, `ESCAPE` など） |
| `action:ui_accept` | InputMap のアクションを押して離す |
| `move:400,300` / `click:400,300` / `rclick:400,300` | ビューポート座標でマウス操作 |
| `moveto:<NodePath>` / `clickon:<NodePath>` | ノードの画面位置へマウス移動 / 左クリック（カメラ変換込み） |
| `mdrag:400,300,500,250` | 中ボタンを押したまま 1点目→2点目へドラッグ |
| `wait:10` | フレーム待機 |
| `call:_start_stage` / `call:Path/method` | メソッドを呼んで戻り値を表示（引数なしのみ。パスを省くとシーンルート） |
| `script:res://tools/scenarios/x.gd` | シナリオの `run(scene)` を実行（await 可）。キーの押しっぱなしや複数フレームの観察など、ステップで書けない操作に使う |
| `shot:<絶対パス.png>` | 画面を PNG に保存（screenshot.sh で起動したときのみ） |

各ノードは `名前 (class_name:組み込みクラス)` と、既定値から変わったものだけ
（`pos` / `rot` / `scale` / `rect` / `text` / `HIDDEN` / `modulate` / `z` / `color`）を表示する。

```bash
tools/dump_tree.sh --depth=4                          # 起動直後（配牌の画面）の構成
tools/dump_tree.sh "--do=call:_start_stage;wait:60" --depth=1   # ウェーブを始めて1秒後
tools/dump_tree.sh "--do=call:_start_stage;key:ESCAPE" --depth=4  # 一時停止メニュー
```

### このプロジェクトでよく使う操作

- ウェーブを始める: `call:_start_stage`（合間の画面の GO ボタンと同じ。起動直後は配牌の画面で、まだ始まっていない）
- 合間の画面を出す: `call:_show_intermission`
- 一時停止メニュー: `key:ESCAPE`
- ウェーブ中のデバッグ表示（湧き方のグラフと敵の内訳）: `key:F3`
- UI はコードで組み立てている。主なノードには名前を付けてあり（`StageView` / `Intermission` / `PauseMenu`）、ほかは自動名になる（下の注意を参照）

### シナリオ
`tools/scenarios/` に `extends RefCounted` で `func run(scene: Node) -> void` を持つスクリプトを置く。
`scene` は起動したシーンのルート。観察結果は `print` で出力する。追加したらこの一覧に一行で説明を書く。

- `visual_stage_range.gd`: 見た目確認用。射程と素早さを伸ばしてウェーブを始め、射程の端に倒れない的を2体置いて弾を撃たせる（射程の円と飛んでいる弾を撮る）。環境変数 `RANGE` で射程に足す値（既定 200）、`PROJECTILES` で投射物の数（既定 1）、`PIERCE` で貫通（既定 0）
- `finish_stage.gd`: 環境変数 `STAGE`（既定 10＝最後のウェーブ）をクリアした直後の状態を作り、合間の画面に移ったあとの次のウェーブ・ルート・メッセージを出力する。ランの完走の確認に使う（ヘッドレスで動く）
- `visual_enemies.gd`: 見た目確認用。ウェーブ（`STAGE`、既定 8）を `SECONDS` 秒（既定 15）湧くに任せ（プレイヤーは倒れない）、突進の溜め・弾を撃つ敵・盲目と毒の敵を近くに置いて F3 のデバッグ表示（湧き方のグラフ）を出す
- `hand_screen.gd`: 見た目確認用。環境変数 `HAND`（`159m124p555s135z7z` のように書いた順に並ぶ）と `POOL`（場の牌、`123m55z`）の牌を持たせて合間の画面を出す。`ACTIONS=p0,h3,p0>h2,h1>p,go` を本物のマウス入力で順に行い、そのたびに牌を出力する（**screenshot.sh で動かす**）。`h` は手牌、`p` は場の牌（番号なしなら牌のない所）、数字は左からの番号。1つならクリック、`>` でつなぐとドラッグ＆ドロップ、`go` は次へ進むボタン。`HOVER=h0` で最後にその牌へカーソルを重ねて説明を出す
- `visual_drops.gd`: 見た目確認用。プレイヤーの周りに34種類の牌を落とす
- `balance.gd`: 難しさの確認用。逃げ回る自動操縦でいくつかの手牌を戦わせ、ウェーブごとのクリア率・残りHP・倒した割合を出す（ヘッドレスで動く）。環境変数 `STAGES`（既定 1,3,5,7,10）、`TRIALS`（既定 4）、`LOOSE`（組になっていない武器の威力に掛ける倍率。カンマ区切り）
- `run_progress.gd`: 手牌の育ち方の確認用。自動操縦（`tools/auto_hand.gd` が牌を選ぶ）で1ランを何度も通し、ウェーブごとの完成率・翻・理論DPMを出す（ヘッドレスで動く）。環境変数 `RUNS`（既定 200）、`PLANS`（`fast,flush,triplets,fast_then_flush`）、`KILL`（敵を倒す割合、既定 1）、`BATTLE=1`（割合を使わず実際に戦う。1ラン約10秒かかる）
- `sound_log.gd`: 効果音の確認用。ウェーブを環境変数 `SECONDS`（既定 15）秒遊ばせて鳴った効果音の回数を出し、続けて合間の画面の GO ボタンで鳴る音を出す（ヘッドレスで動く）

## スクリーンショット（描画の確認）

```bash
tools/screenshot.sh "--do=wait:10;shot:<scratchpad の絶対パス>/hand.png;call:_start_stage;wait:300;shot:<scratchpad の絶対パス>/stage.png" --depth=0
```

- 引数は dump_tree.sh と同じで、`shot:<絶対パス.png>` ステップで画面を保存する（Read で画像を見られる）。1回の起動で何枚でも撮れる。
- Windows では見えない別のデスクトップで起動する（`tools/run_hidden.ps1`）ので、ウィンドウは画面に出ず、フォーカスも奪わない。
- 音は出ない（`--audio-driver Dummy` で起動する）。ヘッドレスの dump_tree.sh・run_tests.sh も同じく無音。
- 解像度は環境変数 `RESOLUTION`（既定 1280x720）。環境変数 `TIMEOUT`（秒、既定 120）を過ぎたら強制終了する。
- 出力（シーンツリーや `print`）はゲームの終了後にまとめて表示される。

## 注意

- 動的に生成したノードは `@Button@327` のような自動名になる。番号は構成が変わるとずれるので、
  一度 `--depth` 付きで出力して名前を確かめてから `moveto:` / `clickon:` に使う。
- ヘッドレスでは描画されない。`_draw()` の実際の見た目は screenshot.sh で確認する。
- **マウス操作はヘッドレスでは確かめられない**。ウィンドウの大きさが 0 になり、マウスの座標が正しく変換されないため。マウスを使う確認は screenshot.sh（描画あり）で動かし、結果は `print` やシーンツリーで見る。
- マウスの入力イベントは **ウィンドウの座標** で送る。画面の伸縮（stretch）があるので、キャンバスの座標には `scene.get_viewport().get_final_transform()` を掛ける（`move:` / `click:` ステップはウィンドウの座標として扱われる）。
- 最初のマウス移動は「ウィンドウに入った」扱いになり、ホバーの判定に届かない。数フレームに分けて何回か送る。
- 見えないデスクトップでは OS のカーソル位置が壊れた値になるので、`get_global_mouse_position()` に頼るコードはそこで正しく動かない。入力イベントの位置を使う。
- ツール本体は `tools/dump_scene_tree.gd`。足りない機能はそちらに追加する。
- `tools/run_hidden.ps1` は ASCII のみで書くこと（Windows PowerShell 5.1 は BOM なし UTF-8 を読み違える）。

