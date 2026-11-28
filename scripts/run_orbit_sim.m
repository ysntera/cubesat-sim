function [results, sim_out] = run_orbit_sim(params, options)
%RUN_ORBIT_SIM 設定値 params で軌道シミュレーション（cubesat_orbit_sim）を1回実行する
%
%   results = run_orbit_sim(params)
%   [results, sim_out] = run_orbit_sim(params)
%
%   入力
%     params : init_params で作った設定値
%   出力
%     results : 結果をまとめた構造体（extract_results を参照）。グラフや集計にそのまま使える
%     sim_out : Simulink の出力そのもの（Simulink.SimulationOutput）
%
%   例：高度 600 km、J2 なしで実行
%     results = run_orbit_sim(init_params("altitude_km", 600, "use_j2", false));
%
%   Simulink.SimulationInput を使うので、モデルファイルを書き換えずに条件だけを変えて実行できる。

arguments
    params (1,1) struct
    options.model (1,1) string = "cubesat_orbit_sim"
end

% バスの定義はベースワークスペースに必要なので、なければ作る
if ~evalin('base', 'exist(''OrbitBus'', ''var'')')
    evalin('base', 'define_buses');
end

% 「既定のツールチェーンを特定できません」という警告を、この関数の中だけ止める。
% MATLAB Function ブロックを C 言語に変換するとき、PC の C コンパイラが MATLAB に
% 登録されていないと出る警告で、シミュレーションの結果には影響しない。
% onCleanup を使うと、関数を抜けたとき（エラーで止まったときも）元の設定に戻る。
TOOLCHAIN_WARNING_ID = 'coder_compile:toolchain:DefaultToolchainNotInRegistry';
old_warning = warning('off', TOOLCHAIN_WARNING_ID);
restore_warning = onCleanup(@() warning(old_warning));

sim_in = Simulink.SimulationInput(options.model);
sim_in = sim_in.setVariable('params', params);   % このシミュレーションだけ params を差しかえる

sim_out = sim(sim_in);

if ~isempty(sim_out.ErrorMessage)
    error('run_orbit_sim:sim_failed', 'シミュレーションが途中で止まりました：\n%s', sim_out.ErrorMessage);
end

results = extract_results(sim_out, params);
end
