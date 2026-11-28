function eclipse = analyze_eclipse(results, options)
%ANALYZE_ECLIPSE 日陰（地球の影に入っている時間）を、1回ごとに集計する
%
%   eclipse = analyze_eclipse(results)
%   eclipse = analyze_eclipse(results, "show_plot", true)
%
%   入力
%     results : run_orbit_sim の結果
%   出力 eclipse（構造体）
%     table              : 日陰1回ごとの表（番号・始まり・終わり・時間 [分]・途中で切れていないか）
%     ratio_pct          : 計算期間のうち日陰だった割合 [%]
%     mean_duration_min  : 1回あたりの日陰時間の平均 [分]（途中で切れた回は除く）
%     max_duration_min   : 1回あたりの日陰時間の最大 [分]（同上）
%     theory_max_min     : 理論上の最大値 [分]（太陽が軌道面の中にあるとき）
%
%   流れ
%     1. 日照フラグ（1:日照、0:日陰）を「日陰フラグ」に反転し、find_intervals で日陰の区間を探す
%     2. 1回ごとの時間を表にまとめる。計算の最初・最後で切れた回は「途中」として印を付ける
%     3. 理論上の最大値と比べられるよう、棒グラフにする（show_plot が true のとき）
%
%   1周回るあいだに日陰は1回なので、「日陰1回ごと」＝「1周ごと」と考えてよい。

arguments
    results (1,1) struct
    options.show_plot (1,1) logical = false
end

FLAG_THRESHOLD = 0.5;           % 0/1 のフラグの切り替わり（まん中）を境目とする
SECONDS_PER_MINUTE = 60;
params = results.params;

% 1. 日陰の区間
in_eclipse = 1 - results.in_sunlight;
intervals = find_intervals(results.time_s, in_eclipse, FLAG_THRESHOLD);
num_eclipses = size(intervals, 1);

% 2. 表にまとめる
is_complete = intervals(:, 1) > results.time_s(1) & intervals(:, 2) < results.time_s(end);
eclipse.table = table((1:num_eclipses)', ...
    epoch_datetime(params, intervals(:, 1)), ...
    epoch_datetime(params, intervals(:, 2)), ...
    diff(intervals, 1, 2) / SECONDS_PER_MINUTE, ...
    is_complete, ...
    'VariableNames', {'No', 'start_utc', 'end_utc', 'duration_min', 'is_complete'});

total_duration_s = results.time_s(end) - results.time_s(1);
eclipse.ratio_pct = 100 * sum(diff(intervals, 1, 2)) / total_duration_s;

complete_durations = eclipse.table.duration_min(is_complete);
if isempty(complete_durations)
    eclipse.mean_duration_min = 0;
    eclipse.max_duration_min = 0;
else
    eclipse.mean_duration_min = mean(complete_durations);
    eclipse.max_duration_min = max(complete_durations);
end

% 理論上の最大値：軌道の円のうち、地球の影（半径 Re の円柱）に入る部分の割合 × 周期
% 影に入る角度の半分は asin(Re / a)
half_angle_rad = asin(params.const.re / params.orbit.sma_m);
eclipse.theory_max_min = (2 * half_angle_rad) / (2 * pi) * params.orbit.period_s / SECONDS_PER_MINUTE;

% 3. グラフ
if options.show_plot
    plot_eclipse(eclipse, params);
end
end

% ---- 補助関数 ----
function plot_eclipse(eclipse, params)
colors = viz_colors();
fig = figure('Name', '日陰時間', 'Color', 'w');
ax = axes(fig);

complete_rows = eclipse.table(eclipse.table.is_complete, :);
bar(ax, complete_rows.No, complete_rows.duration_min, 0.6, ...
    'FaceColor', colors.series(1, :), 'EdgeColor', 'none');
hold(ax, 'on');
yline(ax, eclipse.theory_max_min, '--', sprintf('理論上の最大 %.1f 分', eclipse.theory_max_min), ...
    'Color', colors.reference, 'LineWidth', 1.2, 'LabelHorizontalAlignment', 'left', ...
    'FontSize', 10);
hold(ax, 'off');

style_axes(ax);
AXIS_STEP_MIN = 5;   % 縦軸の上端を、理論上の最大値より上の 5 分刻みにする
ax.YLim = [0, ceil(eclipse.theory_max_min / AXIS_STEP_MIN) * AXIS_STEP_MIN];
xlabel(ax, '日陰の回（≒ 周回の番号）');
ylabel(ax, '日陰の時間 [分]');
title(ax, sprintf('1周ごとの日陰時間（高度 %.0f km、LTAN %s）', ...
    params.orbit.altitude_m / 1e3, ltan_text(params.orbit.ltan_hours)));
subtitle(ax, sprintf('平均 %.1f 分、日陰の割合 %.1f %%（計算の最初・最後で切れた回は除く）', ...
    eclipse.mean_duration_min, eclipse.ratio_pct), 'Color', colors.text_secondary);
end

function text_out = ltan_text(ltan_hours)
% 10.5 → "10:30" のように時刻の表記にする
MINUTES_PER_HOUR = 60;
hours_part = floor(ltan_hours);
minutes_part = round((ltan_hours - hours_part) * MINUTES_PER_HOUR);
text_out = sprintf('%d:%02d', hours_part, minutes_part);
end
