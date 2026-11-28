%[text] # CubeSat 軌道シミュレータ デモ
%[text] Simulink で地球を回る CubeSat（3U、架空の衛星）の軌道を計算し、日照・日陰、地上局から見える時間、高度による違いを求めて、3D で見せるデモです。上の節から順に実行すると、一通り紹介できます。
%[text] このデモは「Simulink でこんなことができる」を紹介するためのもので、衛星の設計が妥当かどうかを判断するものではありません。値はすべて架空です。
%[text:tableOfContents]{"heading":"目次"}
%%
%[text] ## 1\. 設定
%[text] 条件を変えたいときは、この節の3つの値を書きかえてから、上から順に実行し直します。
%[text] - `altitude_km`：円軌道の高度 \[km\]（400〜700 くらい）
%[text] - `ltan_hours`：昇交点の地方時。10\.5 なら 10:30。6 にすると「ほとんど日陰に入らない」ドーン・ダスク軌道
%[text] - `num_days`：計算する日数 \
altitude_km = 550;
ltan_hours = 10.5;
num_days = 1;
params = init_params("altitude_km", altitude_km, "ltan_hours", ltan_hours, "duration_s", num_days * 86400);
orbit_summary = table(altitude_km, params.orbit.period_s / 60, rad2deg(params.orbit.inc_rad), ...
    'VariableNames', ["高度 [km]", "周期 [分]", "太陽同期の傾斜角 [°]"])
%%
%[text] ## 2\. 軌道を計算する
%[text] Simulink モデル `cubesat_orbit_sim` を、設定した条件で実行します。モデルの中では、二体問題＋J2 摂動の加速度を MATLAB Function ブロックで計算し、Integrator ブロックを2段使って「加速度 → 速度 → 位置」と積分しています。
%[text]{"align":"center"} $ \\ddot{\\mathbf{r}} = -\\frac{\\mu}{r^3}\\mathbf{r} + \\mathbf{a}\_{J2} $
%[text] 計算が終わったら、衛星の真下の点が地図上で描く線（地上軌跡）を最初の3周分だけ描きます。
results = run_orbit_sim(params);
plot_ground_track(results, "num_orbits", 3);
%%
%[text] ## 3\. 日照・日陰の時間
%[text] 地球の影を「太陽と反対側に伸びる円柱」とみなし（円柱影モデル）、衛星が影に入っている時間を1周ごとに集計します。電力（太陽電池の発電量やバッテリーの大きさ）を考えるときのもとになる数字です。
eclipse = analyze_eclipse(results, "show_plot", true);
eclipse_summary = table(eclipse.mean_duration_min, eclipse.max_duration_min, eclipse.theory_max_min, eclipse.ratio_pct, ...
    'VariableNames', ["平均 [分]", "最大 [分]", "理論上の最大 [分]", "日陰の割合 [%]"])
%%
%[text] ## 4\. 地上局から見える時間（パス）
%[text] 東京付近の仮の地上局から見た衛星の仰角を求め、10° 以上なら「見える（通信できる）」とします。1回の通過（パス）ごとに、見え始め・見え終わり・最大仰角をまとめます。通信できるデータ量を見積もるもとになる数字です。
passes = analyze_passes(results, "show_plot", true);
passes.table
%%
%[text] ## 5\. 高度による違い
%[text] 高度 400〜700 km（50 km 刻み）で同じ計算を7回まとめて実行し（`Simulink.SimulationInput` の配列）、周期・傾斜角・日陰率・パスの回数などを並べます。パスの回数は1日だけだとばらつくので、ここでは7日分で平均しています（少し時間がかかります）。
sweep = run_altitude_sweep("ltan_hours", ltan_hours, "num_days", 7);
sweep.table
%%
%[text] ## 6\. J2 の効果（太陽同期軌道のしくみ）
%[text] 地球が赤道方向に少しふくらんでいる（J2）ため、軌道面はゆっくり回ります。J2 あり・なしで30日間計算し、軌道面の向き（昇交点赤経）の変化を比べます。J2 ありの線が「平均の太陽の動き」と重なれば、太陽との位置関係が保たれる＝太陽同期軌道です。
j2_effect = analyze_j2_effect("num_days", 30);
j2_effect.table
%%
%[text] ## 7\. 専用ブロックとの比較（Aerospace Blockset）
%[text] 同じ初期値から、Aerospace Blockset の Orbit Propagator ブロック（J2 あり）でも計算し、自作の計算との位置の差を見ます。専用ブロックを使うと、ブロック1つで同じ計算ができます。Aerospace Blockset がない環境では、メッセージを出して飛ばします。
comparison = compare_orbit_propagator("params", params);
%%
%[text] ## 8\. 地球儀ビューア（Aerospace Toolbox）
%[text] 計算した位置を `satelliteScenario` に読み込み、地球儀の上で再生します。地上軌跡と、地上局から見える区間（`access`）も表示されます。別のウィンドウが開きます。あわせて、`access` が求めた見え始め・見え終わりと、自作の計算の差を表示します。
scenario = show_satellite_scenario(results);
%%
%[text] ## 9\. 3D アニメーションとダッシュボード（Simulink 3D Animation）
%[text] Simulink モデルを開いて、3D 表示（Unreal Engine）を ON にして実行します。実時間の 600 倍で進むので、1日分を約 2\.4 分で見られます。モデルの左側のダッシュボードでは、高度・日照/日陰・地上局から見えるか・仰角が、計算と一緒に動きます。
%[text] 3D のウィンドウが開くまで、数十秒かかります。途中で止めたいときは、Simulink の停止ボタンを押します。
open_system("cubesat_orbit_sim");
enable_3d = 1;
sim_out_3d = sim("cubesat_orbit_sim");
%%
%[text] ## 10\. 動画に書き出す
%[text] 記録した結果を 3D で再生し、mp4 の動画にします（全体ビューの右下に近接ビューをはめ込み、日時と状態を文字で重ねます）。最初の3時間分（約2周）で、数分かかります。動画は `results/` フォルダに保存されます。
video_file = make_video(results, "duration_hours", 3)

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
