# mahjong-survivors

麻雀要素のヴァンサバライクゲームを開発します。（Godot 4.7）

敵が落とした牌を集め、戦闘の合間に手牌を整えて強くなる、Brotato 風の戦闘ゲームです（戦闘のひな型は `all-about-skill-tree` から移植）。

## 遊び方

- WASD／矢印キーで移動、攻撃は自動。制限時間まで生き延びればクリア
- 敵を倒すと牌が落ちる。近づくと拾い、残りはクリアしたときにすべて拾う
- 戦闘の合間に、牌をクリックして手牌（14枚まで）に入れる。3枚組を作ると、萬子は攻撃力、筒子は射程、索子は素早さ、字牌はHPが上がる
- 14枚が完成（3枚組4つとペア1つ、または違うペア7組）すると、役の翻の合計に応じて手牌の効果に倍率が掛かる（1翻ごとに +0.2倍）
- 10ステージで1回のランが完走。力尽きるとステージ1からやり直し
- Esc で一時停止、F3 でデバッグ表示

## 開発

テスト駆動開発（GUT）で進める。Git Bash で実行する。Godot の実行ファイルは `tools/find_godot.sh` が探す（見つからなければ環境変数 `GODOT` で指定）。

```bash
tools/run_tests.sh                          # 全テスト（ヘッドレス）
tools/run_tests.sh -gselect=test_stage.gd   # ファイルを指定
tools/dump_tree.sh --depth=4                # シーンツリーをテキストで出力
tools/screenshot.sh "--do=wait:10;shot:<絶対パス>.png" --depth=0   # 見えないデスクトップでスクショ
```

詳しい使い方は `.claude/skills/godot-run/SKILL.md`。

## 構成

| パス | 内容 |
|---|---|
| `src/main.gd` | 画面の組み立てとランの進行 |
| `src/stage.gd`（`stage_enemy.gd` / `stage_projectile.gd`） | 戦闘のロジック。描画から切り離してテストする |
| `src/stage_view.gd` / `src/route_bar.gd` | 戦闘画面と HUD の描画 |
| `src/tile.gd` / `src/hand_judge.gd` | 麻雀牌の番号と表記、手牌の完成形の判定 |
| `src/tile_wall.gd` / `src/tile_hand.gd` / `src/stage_drop.gd` | 牌の山、手牌と控え、地面に落ちた牌 |
| `src/meld_finder.gd` / `src/hand_effects.gd` | 手牌から3枚組を見つけ、ステータスの効果に変える |
| `src/yaku.gd` | 役と、翻で決まる倍率 |
| `src/hand_view.gd`（`tile_button.gd` / `tile_face.gd`） | 戦闘の合間の手牌の画面と、牌の絵柄 |
| `src/stats.gd` / `src/stat_panel.gd` | ステータスの計算と一覧表示 |
| `src/player_level.gd` / `src/stage_route.gd` | レベルとEXP、ランの道のり |
| `src/sfx.gd` / `src/sound_player.gd` | 効果音の合成と再生 |
| `test/unit/` | GUT のテスト |
| `tools/` | テスト実行・シーンツリーの出力・スクショのスクリプト |
