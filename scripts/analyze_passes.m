function passes = analyze_passes(results, options)
%ANALYZE_PASSES 地上局から衛星が見える回（パス）の一覧を作る
%
%   passes = analyze_passes(results)
%   passes = analyze_passes(results, "show_plot", true)
%
%   入力
%     results : run_orbit_sim の結果
%   出力 passes（構造体）
%     table     : パス1回ごとの表（番号・見え始め・見え終わり・時間 [分]・最大仰角 [°]）
%     count     : パスの回数
%     total_min : 見えていた時間の合計 [分]
%
%   流れ
%     1. 仰角 [°] が最低仰角（10°）以上の区間を find_intervals で探す。
%        仰角は連続した値なので、10° をまたぐ時刻を前後2点の直線補間でほぼ正確に求められる
%     2. 区間ごとに、時間と最大仰角（一番高く見えたときの角度）を表にまとめる
%     3. 仰角の時間変化をグラフにする（show_plot が true のとき）
%
%   パスの時間や最大仰角は、通信できる時間（段階④）を見積もるもとになる。

arguments
    results (1,1) struct
    options.show_plot (1,1) logical = false
end

SECONDS_PER_MINUTE = 60;
params = results.params;
min_elevation_deg = rad2deg(params.gs.min_elevation_rad);
elevation_deg = rad2deg(results.elevation);

% 1. 見えている区間
intervals = find_intervals(results.time_s, elevation_deg, min_elevation_deg);
num_passes = size(intervals, 1);

% 2. 1回ごとの最大仰角
max_elevation_deg = zeros(num_passes, 1);
for k = 1:num_passes
    in_pass = results.time_s >= intervals(k, 1) & results.time_s <= intervals(k, 2);
    max_elevation_deg(k) = max(elevation_deg(in_pass));
end

passes.table = table((1:num_passes)', ...
    epoch_datetime(params, intervals(:, 1)), ...
    epoch_datetime(params, intervals(:, 2)), ...
    diff(intervals, 1, 2) / SECONDS_PER_MINUTE, ...
    max_elevation_deg, ...
    'VariableNames', {'No', 'start_utc', 'end_utc', 'duration_min', 'max_elevation_deg'});
passes.count = num_passes;
passes.total_min = sum(passes.table.duration_min);

% 3. グラフ
if options.show_plot
    plot_passes(results, passes, intervals, elevation_deg, min_elevation_deg);
end
end

% ---- 補助関数 ----
function plot_passes(results, passes, intervals, elevation_deg, min_elevation_deg)
% パス1回ごとに小さなグラフを並べる。1日（24時間）の中ではパスは数分しかなく、
% 1枚に描くと細いトゲにしか見えないため、横軸を「見え始めからの分」にして形を見せる。
colors = viz_colors();
SECONDS_PER_MINUTE = 60;
MARGIN_S = 120;                 % 見え始めの前・見え終わりの後も2分ずつ描く
MAX_ELEVATION_AXIS_DEG = 90;
MAX_COLUMNS = 3;

if passes.count == 0
    warning('analyze_passes:no_pass', '地上局から見えるパスがなかったので、グラフは描きません。');
    return
end

num_cols = min(passes.count, MAX_COLUMNS);
num_rows = ceil(passes.count / MAX_COLUMNS);
fig = figure('Name', '地上局から見た仰角', 'Color', 'w', ...
    'Position', [100, 100, 380 * num_cols, 300 * num_rows + 60]);
layout = tiledlayout(fig, num_rows, num_cols, 'TileSpacing', 'compact', 'Padding', 'compact');

for k = 1:passes.count
    ax = nexttile(layout);
    in_window = results.time_s >= intervals(k, 1) - MARGIN_S & ...
                results.time_s <= intervals(k, 2) + MARGIN_S;
    minutes_from_start = (results.time_s(in_window) - intervals(k, 1)) / SECONDS_PER_MINUTE;
    plot(ax, minutes_from_start, elevation_deg(in_window), 'Color', colors.series(1, :), 'LineWidth', 2);
    hold(ax, 'on');
    yline(ax, min_elevation_deg, '--', 'Color', colors.reference, 'LineWidth', 1.2);
    % 見えていた区間を、横軸の上に太い線で示す
    plot(ax, [0, passes.table.duration_min(k)], [0, 0], 'Color', colors.series(1, :), 'LineWidth', 6);
    hold(ax, 'off');

    style_axes(ax);
    ax.YLim = [0, MAX_ELEVATION_AXIS_DEG];
    ax.XLim = [minutes_from_start(1), minutes_from_start(end)];
    title(ax, sprintf('No.%d  %s 開始', k, string(passes.table.start_utc(k), 'HH:mm')));
    subtitle(ax, sprintf('%.1f 分、最大仰角 %.0f°', passes.table.duration_min(k), ...
        passes.table.max_elevation_deg(k)), 'Color', colors.text_secondary);
    xlabel(ax, '見え始めからの時間 [分]');
    ylabel(ax, '仰角 [°]');
end

title(layout, sprintf('地上局（東京付近）から見た衛星の仰角（UTC、%s）', ...
    string(passes.table.start_utc(1), 'yyyy-MM-dd')), 'FontWeight', 'bold', 'Color', colors.text_primary);
subtitle(layout, sprintf('見えた回数 %d 回、合計 %.1f 分。破線は最低仰角 %.0f°、横軸の太線は見えていた区間', ...
    passes.count, passes.total_min, min_elevation_deg), 'Color', colors.text_secondary);
end
