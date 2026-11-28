%RUN_SINGLE 標準の設定で1回シミュレーションし、日陰・可視パス・地上軌跡を表示する
%
%   使い方：プロジェクト（CubeSatSim.prj）を開いてから、コマンドウィンドウで
%     run_single
%
%   条件を変えたいときは、下の「設定」の行を書きかえる。例：
%     params = init_params("altitude_km", 600, "ltan_hours", 6);
%
%   図は results/ フォルダにも PNG で保存する（Git には入らない）。

%% 設定
params = init_params();
SAVE_FIGURES = true;

%% シミュレーション
fprintf('シミュレーションを実行します（高度 %.0f km、計算期間 %.1f 日）...\n', ...
    params.orbit.altitude_m / 1e3, params.sim.duration_s / 86400);
results = run_orbit_sim(params);

%% 日陰の集計
eclipse = analyze_eclipse(results, "show_plot", true);
if SAVE_FIGURES, save_figure(gcf, "eclipse.png"); end
fprintf('\n=== 日照・日陰 ===\n');
fprintf('1周あたりの日陰時間：平均 %.1f 分、最大 %.1f 分（理論上の最大 %.1f 分）\n', ...
    eclipse.mean_duration_min, eclipse.max_duration_min, eclipse.theory_max_min);
fprintf('計算期間のうち日陰の割合：%.1f %%\n', eclipse.ratio_pct);

%% 可視パスの一覧
passes = analyze_passes(results, "show_plot", true);
if SAVE_FIGURES, save_figure(gcf, "passes.png"); end
fprintf('\n=== 地上局から見えるパス ===\n');
disp(passes.table);
fprintf('合計 %d 回、%.1f 分\n', passes.count, passes.total_min);

%% 地上軌跡
plot_ground_track(results, "num_orbits", 3);
if SAVE_FIGURES, save_figure(gcf, "ground_track.png"); end
