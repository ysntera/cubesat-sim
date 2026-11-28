function j2_effect = analyze_j2_effect(options)
%ANALYZE_J2_EFFECT J2（地球のふくらみ）のあり・なしで、軌道面の向きが30日でどう変わるかを比べる
%
%   j2_effect = analyze_j2_effect()                    % 30日
%   j2_effect = analyze_j2_effect("num_days", 60)
%
%   出力 j2_effect.table：J2 あり/なし、それぞれの昇交点赤経の回る速さ [°/日]
%
%   見どころ
%     ・J2 なし：地球を完全な球として計算するので、軌道面は宇宙に対して向きを変えない（0°/日）
%     ・J2 あり：軌道面が1日に約 0.986° ずつ回る。これは地球が太陽の周りを回る速さと同じなので、
%       「太陽の方向」と同じ速さで回り、太陽との位置関係（LTAN）が保たれる＝太陽同期軌道
%   グラフには参考として平均の太陽の動き（360°/1年）も描き、J2 ありの線とほぼ重なることを見せる。

arguments
    options.num_days (1,1) double {mustBePositive} = 30
    options.show_plot (1,1) logical = true
end

SECONDS_PER_DAY = 86400;
LOG_INTERVAL_S = 60;       % 長い期間なので、ログは60秒ごとで十分

duration_s = options.num_days * SECONDS_PER_DAY;
params_list = [ ...
    init_params("duration_s", duration_s, "log_interval_s", LOG_INTERVAL_S, "use_j2", true), ...
    init_params("duration_s", duration_s, "log_interval_s", LOG_INTERVAL_S, "use_j2", false)];
fprintf('%g 日分のシミュレーションを J2 あり・なしで実行します...\n', options.num_days);
results_list = run_orbit_sim(params_list);

% 昇交点赤経の変化量（最初からどれだけ回ったか）と、直線をあてはめた傾き
for k = 2:-1:1
    res = results_list(k);
    raan_deg = rad2deg(unwrap(raan_from_state(res.r_eci, res.v_eci)));
    time_day{k} = res.time_s / SECONDS_PER_DAY;
    raan_change_deg{k} = raan_deg - raan_deg(1);
    fit = polyfit(time_day{k}, raan_deg, 1);
    rate_deg_per_day(k, 1) = fit(1);
end

% 参考：平均の太陽の動き（1年で360°）。
% 本当の太陽の赤経は季節で進み方が変わる（春分のころ約 0.90°/日、夏至・冬至のころ約 1.08°/日）。
% 太陽同期軌道が合わせているのは、1年でならした平均の速さ 360°/1年 のほう。
FULL_TURN_DEG = 360;
params = results_list(1).params;
j2_effect.mean_sun_rate_deg_per_day = FULL_TURN_DEG / params.const.tropical_year_days;
mean_sun_change_deg = j2_effect.mean_sun_rate_deg_per_day * time_day{1};

j2_effect.table = table(["J2 あり"; "J2 なし"], rate_deg_per_day, ...
    'VariableNames', {'case', 'raan_rate_deg_per_day'});

if options.show_plot
    colors = viz_colors();
    fig = figure('Name', 'J2 の効果', 'Color', 'w');
    ax = axes(fig);
    hold(ax, 'on');
    plot(ax, time_day{1}, raan_change_deg{1}, 'Color', colors.series(1, :), 'LineWidth', 2, ...
        'DisplayName', sprintf('J2 あり（%.3f °/日）', rate_deg_per_day(1)));
    plot(ax, time_day{2}, raan_change_deg{2}, 'Color', colors.series(2, :), 'LineWidth', 2, ...
        'DisplayName', sprintf('J2 なし（%.3f °/日）', rate_deg_per_day(2)));
    plot(ax, time_day{1}, mean_sun_change_deg, '--', 'Color', colors.reference, 'LineWidth', 1.2, ...
        'DisplayName', sprintf('参考：平均の太陽の動き（%.4f °/日）', j2_effect.mean_sun_rate_deg_per_day));
    hold(ax, 'off');
    style_axes(ax);
    legend(ax, 'Location', 'northwest', 'Box', 'off');
    xlabel(ax, '経過日数 [日]');
    ylabel(ax, '軌道面の向きの変化（昇交点赤経）[°]');
    title(ax, sprintf('J2 による軌道面の回転（%g 日間）', options.num_days));
    subtitle(ax, 'J2 ありの線が平均の太陽の動きとほぼ同じ速さで回る＝太陽同期軌道', 'Color', colors.text_secondary);
end
end
