function comparison = compare_orbit_propagator(options)
%COMPARE_ORBIT_PROPAGATOR 自作の軌道計算と、Aerospace Blockset の Orbit Propagator ブロックを比べる
%
%   comparison = compare_orbit_propagator()
%   comparison = compare_orbit_propagator("params", init_params("altitude_km", 600))
%
%   出力 comparison（構造体）
%     time_s          : 時刻 [s]
%     position_diff_m : 2つの計算の位置の差 [m]
%     max_diff_km     : 位置の差の最大 [km]
%
%   見どころ（設計書 3.2節「分岐A」、V-8）
%     ・自作：二体問題＋J2 の式を MATLAB Function ブロックに書き、Integrator 2段で積分
%     ・専用ブロック：Orbit Propagator ブロック1つに、初期の位置・速度と「J2」を設定するだけ
%     同じ条件なら、1日たっても位置の差は数 km 以内に収まる。
%
%   Aerospace Blockset がない環境では、エラーで止まらずにメッセージを出して終わる。

arguments
    options.params (1,1) struct = init_params()
    options.show_plot (1,1) logical = true
end

comparison = struct([]);
if ~has_aerospace_blockset()
    fprintf(['この機能には Aerospace Blockset が必要です（Orbit Propagator ブロックを使うため）。\n' ...
        '比較を飛ばします。自作の軌道計算（cubesat_orbit_sim）はそのまま使えます。\n']);
    return
end

REFERENCE_MODEL = "orbit_propagator_compare";
METERS_PER_KM = options.params.const.meters_per_km;
SECONDS_PER_HOUR = options.params.const.seconds_per_hour;

% 1. 自作のモデル
own = run_orbit_sim(options.params);

% 2. Orbit Propagator ブロックのモデル
sim_in = Simulink.SimulationInput(REFERENCE_MODEL);
sim_in = sim_in.setVariable('params', options.params);
ref_out = sim(sim_in);
if ~isempty(ref_out.ErrorMessage)
    error('compare_orbit_propagator:sim_failed', 'Orbit Propagator のモデルが途中で止まりました：\n%s', ...
        ref_out.ErrorMessage);
end
ref_values = ref_out.logsout.getElement('r_icrf').Values;
ref_position = squeeze(ref_values.Data);
if size(ref_position, 1) == 3 && size(ref_position, 2) ~= 3
    ref_position = ref_position';          % 3 x N → N x 3
end
% 自作の結果と同じ時刻に合わせる（ログの時刻は同じだが、念のため補間する）
ref_position = interp1(ref_values.Time, ref_position, own.time_s);

% 3. 差を求める
comparison(1).time_s = own.time_s;
comparison.position_diff_m = vecnorm(own.r_eci - ref_position, 2, 2);
comparison.max_diff_km = max(comparison.position_diff_m) / METERS_PER_KM;
fprintf('自作と Orbit Propagator の位置の差：最大 %.3f km（%.1f 時間の計算）\n', ...
    comparison.max_diff_km, own.time_s(end) / SECONDS_PER_HOUR);

if options.show_plot
    colors = viz_colors();
    fig = figure('Name', 'Orbit Propagator との比較', 'Color', 'w');
    ax = axes(fig);
    plot(ax, own.time_s / SECONDS_PER_HOUR, comparison.position_diff_m / METERS_PER_KM, ...
        'Color', colors.series(1, :), 'LineWidth', 1.5);
    style_axes(ax);
    xlabel(ax, '計算開始からの時間 [時間]');
    ylabel(ax, '位置の差 [km]');
    title(ax, '自作の軌道計算 と Orbit Propagator ブロック（J2）の位置の差');
    subtitle(ax, sprintf('最大 %.3f km。どちらも二体問題＋J2 で、同じ初期値から計算', ...
        comparison.max_diff_km), 'Color', colors.text_secondary);
end
end

% ---- 補助関数 ----
function tf = has_aerospace_blockset()
% Aerospace Blockset が入っていて、ライセンスが使えるか
tf = license('test', 'Aerospace_Blockset') && ~isempty(ver('aeroblks'));
end
