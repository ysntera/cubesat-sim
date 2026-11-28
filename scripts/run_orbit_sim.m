function [results, sim_out] = run_orbit_sim(params, options)
%RUN_ORBIT_SIM 設定値 params で軌道シミュレーション（cubesat_orbit_sim）を実行する
%
%   results = run_orbit_sim(params)
%   [results, sim_out] = run_orbit_sim(params)
%
%   入力
%     params : init_params で作った設定値。1つなら1回、配列 [p1, p2, ...] なら条件の数だけ実行する
%   出力
%     results : 結果をまとめた構造体（extract_results を参照）。params と同じ数の配列になる
%     sim_out : Simulink の出力そのもの（Simulink.SimulationOutput）
%
%   例：高度 600 km、J2 なしで実行
%     results = run_orbit_sim(init_params("altitude_km", 600, "use_j2", false));
%   例：高度 500 km と 600 km をまとめて実行
%     results = run_orbit_sim([init_params("altitude_km", 500), init_params("altitude_km", 600)]);
%
%   Simulink.SimulationInput を使うので、モデルファイルを書き換えずに条件だけを変えて実行できる。

arguments
    params (1,:) struct {mustBeNonempty}
    options.model (1,1) string = "cubesat_orbit_sim"
    options.show_progress (1,1) logical = false   % 複数実行のとき、進み具合を表示するか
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

% 条件の数だけ SimulationInput（1回分の実行条件）を作る
num_runs = numel(params);
sim_in = repmat(Simulink.SimulationInput(options.model), 1, num_runs);
for k = 1:num_runs
    sim_in(k) = Simulink.SimulationInput(options.model);
    sim_in(k) = sim_in(k).setVariable('params', params(k));   % この実行だけ params を差しかえる
    % 計算だけを速く行うため、3D 表示（Unreal Engine）とペース（実時間に合わせる機能）は OFF にする。
    % 3D 表示を見たいときは、モデルを開いて ▶（実行）を押す（README・cubesat_demo を参照）
    sim_in(k) = sim_in(k).setVariable('enable_3d', 0);
    sim_in(k) = sim_in(k).setModelParameter('EnablePacing', 'off');
end

if num_runs == 1
    sim_out = sim(sim_in);
else
    sim_out = sim(sim_in, 'ShowProgress', options.show_progress);
end

% 1つずつエラーを確かめてから、結果を取り出す
for k = num_runs:-1:1
    if ~isempty(sim_out(k).ErrorMessage)
        error('run_orbit_sim:sim_failed', '%d 番目のシミュレーションが途中で止まりました：\n%s', ...
            k, sim_out(k).ErrorMessage);
    end
    results(k) = extract_results(sim_out(k), params(k));
end
end
