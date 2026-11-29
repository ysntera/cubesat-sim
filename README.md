# cubesat-sim：CubeSat 軌道シミュレータ（Simulink 紹介デモ）

Simulink で、地球を回る CubeSat（3U、架空の衛星）の軌道を計算し、
**日照・日陰の時間**、**地上局から見える時間**、**高度による違い**を求めて、**3D で見せる**デモです。

![3D 表示（全体ビューと近接ビュー）](docs/images/cubesat_orbit.gif)

**動画**（リンクを開くと GitHub の画面で再生できます）

| 動画 | 長さ | 内容 |
|---|---|---|
| [約 2 周（3 時間分）](docs/media/cubesat_orbit_3h.mp4) | 18 秒 | 動画の 1 秒 ＝ 10 分。日陰に入る・地上局から見える様子をじっくり |
| [1 日分の早回し](docs/media/cubesat_orbit_1day.mp4) | 32 秒 | 動画の 1 秒 ＝ 45 分。15 周のあいだに地球が 1 回転し、パスが何度も来る |

![1日分の動画から6コマ](docs/images/video_filmstrip.png)

> **このリポジトリについて**
> 「Simulink を使うと、こんなことができる」を紹介し、学ぶためのデモです。
> 衛星の設計が妥当か・実現できるかを判断するためのものでは**ありません**。
> 衛星・軌道・地上局の値はすべて**架空**です（地上局は東京付近の丸めた仮の地点）。

---

## 1. できること

| 見せるもの | 中身 | 使う機能 |
|---|---|---|
| 軌道の計算 | 二体問題＋J2 摂動。MATLAB Function ブロックで加速度を計算し、Integrator 2段で積分 | Simulink |
| 日照・日陰 | 円柱影モデルで、1周ごとの日陰時間と日陰率 | Simulink、MATLAB |
| 地上局から見える時間 | 仰角 10° 以上のパスの一覧（見え始め・見え終わり・最大仰角） | Simulink、MATLAB |
| 高度の比較 | 高度 400〜700 km をまとめて実行し、周期・日陰率・パス回数などを比較 | `Simulink.SimulationInput` |
| J2 の効果 | J2 あり/なしで 30 日間の軌道面の回転を比べ、太陽同期軌道のしくみを見せる | Simulink、MATLAB |
| 3D アニメーション | 地球・衛星・太陽の光・軌道・地上局。日陰に入ると衛星の色が変わる | Simulink 3D Animation（Unreal Engine） |
| ダッシュボード | 高度メーター・日照ランプ・可視ランプ・仰角グラフを、計算と一緒に動かす | Simulink Dashboard |
| 動画の書き出し | 全体ビュー＋近接ビューの mp4 | Simulink 3D Animation、Computer Vision Toolbox |
| 専用機能との比較 | Orbit Propagator ブロック・地球儀ビューア・`access` 関数と自作の結果を比べる | Aerospace Blockset / Toolbox |

| 日陰時間（1周ごと） | 地上局から見た仰角 |
|---|---|
| ![日陰時間](docs/images/eclipse.png) | ![仰角](docs/images/passes.png) |

| 高度による違い（7日平均） | J2 による軌道面の回転 |
|---|---|
| ![高度の比較](docs/images/altitude_sweep.png) | ![J2 の効果](docs/images/j2_effect.png) |

---

## 2. 必要なもの

| 製品 | 必須かどうか | 使うところ |
|---|---|---|
| MATLAB / Simulink **R2026a**（R2025a 以降を想定） | 必須 | すべて |
| Simulink 3D Animation | 3D 表示に必要 | 3D アニメーション・動画 |
| Computer Vision Toolbox | あれば使う | 動画に文字を重ねる（なければ文字なしで書き出す） |
| Image Processing Toolbox | なくてよい | — |
| Aerospace Blockset | あれば使う | Orbit Propagator ブロックとの比較 |
| Aerospace Toolbox | あれば使う | 地球儀ビューア・`access` との比較 |

- **計算の中心（軌道・日陰・可視判定・解析）は、MATLAB と Simulink だけで動きます。**
  Aerospace 系がない環境では、その機能だけ「この機能には ○○ が必要です」と表示して飛ばします。
- 3D 表示には GPU を使います。初回は 3D のウィンドウが開くまで数十秒かかります。

---

## 3. 動かし方

### 3.1 準備

1. このリポジトリをダウンロード（またはクローン）する
2. MATLAB で `CubeSatSim.prj` をダブルクリックして、プロジェクトを開く
   （`functions/`・`scripts/`・`models/` が自動でパスに入ります）

### 3.2 いちばん簡単な実行

```matlab
run_single        % 標準の設定で1日分を計算し、日陰・可視パス・地上軌跡を表示
```

### 3.3 紹介用デモ（上から順に実行）

`demo/cubesat_demo.m`（ライブスクリプト）を開き、節ごとに実行します。
最初の節の `altitude_km`・`ltan_hours`・`num_days` を書きかえると、条件を変えられます。

### 3.4 3D アニメーションとダッシュボード

```matlab
open_system("cubesat_orbit_sim")
enable_3d = 1;                 % 3D 表示を ON（0 にすると計算だけ）
sim("cubesat_orbit_sim")       % 実時間の 600 倍で、1日分を約 2.4 分で再生
```

### 3.5 条件を変えて計算する（スクリプトから）

```matlab
params  = init_params("altitude_km", 600, "ltan_hours", 6);   % 高度 600 km、ドーン・ダスク軌道
results = run_orbit_sim(params);                              % 3D 表示は OFF で速く計算
eclipse = analyze_eclipse(results, "show_plot", true);
passes  = analyze_passes(results, "show_plot", true);
sweep   = run_altitude_sweep("num_days", 7);                  % 高度 400〜700 km の比較
make_video(results, "duration_hours", 3);                     % results/ に mp4 を保存
```

### 3.6 テスト

```matlab
runtests("tests")
```

---

## 4. 標準の設定（すべて架空の値）

| 項目 | 値 |
|---|---|
| 衛星 | 3U CubeSat（10 × 10 × 34 cm、4.0 kg）、展開パネル4枚 |
| 軌道 | 太陽同期軌道、高度 550 km の円軌道、傾斜角 97.59°（高度から自動計算）、LTAN 10:30 |
| 計算開始 | 2027-03-21 00:00 UTC、標準 1 日 |
| 地上局 | 北緯 35.7°、東経 139.7°（東京付近の丸めた仮の地点）、最低仰角 10° |
| 計算条件 | 可変ステップ `ode45`、相対許容誤差 1e-8、ログ 10 秒ごと |

値は `scripts/init_params.m` にまとめてあり、引数で変えられます。

---

## 5. 確かめたこと（計算がおかしくないか）

| No. | 確認すること | 目安 | 結果 |
|---|---|---|---|
| V-1 | 高度 550 km の周期 | 95.65 ± 0.5 分 | 95.65 分 |
| V-2 | J2 なしで 1 日計算したときのエネルギーの変化 | 1e-6 以下 | 8 × 10⁻¹² |
| V-3 | J2 ありで 30 日計算したときの軌道面の回る速さ | 0.9856 ± 0.05 °/日 | 0.990 °/日 |
| V-4 | 高度の変化 | 数 km 以内 | 542.6〜550.0 km |
| V-5 | LTAN 10:30 の 1 周あたりの日陰時間 | 30〜35.6 分 | 34.5〜34.7 分 |
| V-6 | LTAN 6:00 の日陰時間 | 10:30 より大幅に短い | 0 分 |
| V-7 | 東京付近から 1 日に見えるパス | 3〜6 回、1 回数分〜10 分 | 3 回、6.0〜7.6 分 |
| V-8 | Orbit Propagator ブロック（J2）との位置の差 | 1 日で数 km 以内 | 最大 0.78 km |
| V-9 | `access` 関数との見え始め・見え終わりの差 | 数十秒以内 | 最大 10.7 秒 |

すべて `tests/` の単体テストで自動的に確かめています。

---

## 6. フォルダ構成

```
cubesat-sim/
├─ CubeSatSim.prj        MATLAB プロジェクト
├─ models/
│   ├─ cubesat_orbit_sim.slx          軌道シミュレータ本体（3D 表示・ダッシュボード付き）
│   └─ orbit_propagator_compare.slx   Orbit Propagator ブロックでの計算（比較用）
├─ scripts/              設定・実行・解析・3D 表示・動画のスクリプト
├─ functions/            モデルとスクリプトの両方から使う計算の関数
├─ demo/cubesat_demo.m   紹介用のライブスクリプト
├─ tests/                単体テスト
├─ assets/               地球の画像
├─ docs/images/          README の画像
└─ results/              実行結果・動画（Git には入れない）
```

モデル `cubesat_orbit_sim` の最上位：

![モデルの最上位](docs/images/model_root.png)

---

## 7. 注意

- **衛星は見やすいように約 150 万倍に拡大して表示**しています（実際の大きさでは見えないため）。
- 地球は球とみなして緯度・経度・高度を求めています（極の上空では高度が約 20 km 高く出ます）。
- 太陽方向・恒星時は簡易式です（誤差は約 1° 以下）。紹介用としては十分ですが、精密な解析には向きません。
- R2026a では、従来方式（VRML）の 3D 表示画面が削除されているため、新方式（Unreal Engine）を使っています。
- 実行時に「既定のツールチェーンを特定できません」という警告が出ることがあります。
  PC の C コンパイラが MATLAB に登録されていないときの警告で、結果には影響しません。

---

## 8. 今後（構想）

段階② 姿勢（Stateflow でモードを切り替え、リアクションホイール・磁気トルカで向きを変える）、
段階③ 電力（太陽電池の発電とバッテリー残量）、段階④ 通信（回線計算・ドップラーシフト）を追加する予定です。
信号はバス（`OrbitBus`・`AttitudeBus`・`PowerBus` など）で受け渡しているので、部品を足していけます。

---

## 9. 出典・ライセンス

- 地球の画像：NASA Visible Earth「Blue Marble: Land Surface, Shallow Water, and Shaded Topography」
  （Reto Stöckli, NASA Goddard Space Flight Center、パブリックドメイン）を 2048 × 1024 に縮小して使用
  <https://visibleearth.nasa.gov/images/57752>
- コード：MIT License（[LICENSE](LICENSE)）
