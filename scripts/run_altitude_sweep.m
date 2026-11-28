function sweep = run_altitude_sweep(options)
%RUN_ALTITUDE_SWEEP 高度を変えて何回もシミュレーションし、結果を並べて比べる
%
%   sweep = run_altitude_sweep()                                   % 400〜700 km（50 km 刻み）
%   sweep = run_altitude_sweep("altitudes_km", 400:100:700)
%   sweep = run_altitude_sweep("show_plot", false)
%   sweep = run_altitude_sweep("num_days", 7)       % 7日分計算して、1日あたりの平均にする
%
%   出力 sweep.table：高度ごとの
%     周期 [分]、太陽同期の傾斜角 [°]、日陰率 [%]、1周の日陰時間の平均 [分]、
%     1日あたりのパス回数、1日あたりの合計可視時間 [分]
%
%   ※ パスの回数は、その日に軌道が地上局の近くを通るかどうかで変わる。1日分だけだと
%     高度によって回数がばらつくので、傾向を見たいときは num_days を増やして平均する。
%
%   流れ
%     1. 高度の数だけ init_params で設定を作る（傾斜角は高度ごとに自動で太陽同期の値になる）
%     2. run_orbit_sim にまとめて渡し、Simulink.SimulationInput の配列として一度に実行する
%     3. 1回ごとに analyze_eclipse・analyze_passes で集計し、表にする
%     4. 横軸を高度にした小さなグラフを並べる（縦軸の単位がちがう量は、別々のグラフにする）

arguments
    options.altitudes_km (1,:) double {mustBePositive} = 400:50:700
    options.ltan_hours (1,1) double = 10.5
    options.num_days (1,1) double {mustBePositive} = 1   % 計算する日数
    options.show_plot (1,1) logical = true
end

SECONDS_PER_MINUTE = 60;
SECONDS_PER_DAY = 86400;
altitudes_km = options.altitudes_km(:)';
num_cases = numel(altitudes_km);

% 1. 設定を作る
for k = num_cases:-1:1
    params_list(k) = init_params("altitude_km", altitudes_km(k), "ltan_hours", options.ltan_hours, ...
        "duration_s", options.num_days * SECONDS_PER_DAY);
end

% 2. まとめて実行
fprintf('高度 %d 通りのシミュレーションを実行します...\n', num_cases);
results_list = run_orbit_sim(params_list);

% 3. 集計
period_min = zeros(num_cases, 1);
inclination_deg = zeros(num_cases, 1);
eclipse_ratio_pct = zeros(num_cases, 1);
eclipse_mean_min = zeros(num_cases, 1);
pass_count = zeros(num_cases, 1);
visible_total_min = zeros(num_cases, 1);
for k = 1:num_cases
    p = params_list(k);
    eclipse = analyze_eclipse(results_list(k));
    passes = analyze_passes(results_list(k));
    period_min(k) = p.orbit.period_s / SECONDS_PER_MINUTE;
    inclination_deg(k) = rad2deg(p.orbit.inc_rad);
    eclipse_ratio_pct(k) = eclipse.ratio_pct;
    eclipse_mean_min(k) = eclipse.mean_duration_min;
    pass_count(k) = passes.count / options.num_days;          % 1日あたり
    visible_total_min(k) = passes.total_min / options.num_days; % 1日あたり
end

sweep.table = table(altitudes_km', period_min, inclination_deg, eclipse_ratio_pct, ...
    eclipse_mean_min, pass_count, visible_total_min, ...
    'VariableNames', {'altitude_km', 'period_min', 'sso_inclination_deg', ...
    'eclipse_ratio_pct', 'eclipse_mean_min', 'pass_count', 'visible_total_min'});
sweep.results = results_list;

% 4. グラフ
if options.show_plot
    plot_sweep(sweep.table, options.ltan_hours, options.num_days);
end
end

% ---- 補助関数 ----
function plot_sweep(tbl, ltan_hours, num_days)
colors = viz_colors();
% 1枚のグラフに1つの量だけ描く（縦軸を2本にしない）
panels = {
    'period_min',          '周期',               '[分]'
    'sso_inclination_deg', '太陽同期の傾斜角',   '[°]'
    'eclipse_ratio_pct',   '日陰率',             '[%]'
    'eclipse_mean_min',    '1周の日陰時間（平均）', '[分]'
    'pass_count',          '1日あたりのパス回数',     '[回]'
    'visible_total_min',   '1日あたりの合計可視時間', '[分]'};

fig = figure('Name', '高度の比較', 'Color', 'w', 'Position', [100, 100, 1100, 620]);
layout = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:size(panels, 1)
    ax = nexttile(layout);
    plot(ax, tbl.altitude_km, tbl.(panels{k, 1}), '-o', 'Color', colors.series(1, :), ...
        'LineWidth', 1.5, 'MarkerSize', 6, 'MarkerFaceColor', colors.series(1, :), ...
        'MarkerEdgeColor', 'w');
    style_axes(ax);
    ax.XLim = [min(tbl.altitude_km), max(tbl.altitude_km)] + [-20, 20];
    if strcmp(panels{k, 1}, 'pass_count') && num_days == 1
        % 1日分なら回数は整数なので、目盛りも整数だけにし、0 から始める
        ax.YLim = [0, max(tbl.pass_count) + 1];
        ax.YTick = 0:max(tbl.pass_count) + 1;
    end
    title(ax, panels{k, 2});
    ylabel(ax, panels{k, 3});
    xlabel(ax, '高度 [km]');
end
MINUTES_PER_HOUR = 60;
ltan_text = sprintf('%d:%02d', floor(ltan_hours), round(mod(ltan_hours, 1) * MINUTES_PER_HOUR));
title(layout, sprintf('高度による違い（太陽同期軌道、LTAN %s、%g 日分）', ltan_text, num_days), ...
    'FontWeight', 'bold', 'Color', colors.text_primary);
end
