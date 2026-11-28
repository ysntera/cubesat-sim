function scenario = show_satellite_scenario(results, options)
%SHOW_SATELLITE_SCENARIO シミュレーション結果を地球儀ビューアで再生し、access 関数とも比べる（設計書 6.3節）
%
%   scenario = show_satellite_scenario(results)
%   scenario = show_satellite_scenario(results, "show_viewer", false)   % 比べるだけ（画面を出さない）
%
%   出力 scenario（構造体）
%     sc                 : satelliteScenario オブジェクト
%     access_table       : access 関数が求めた「見える区間」の表
%     start_diff_s       : 自作の見え始めとの差 [s]（パスごと）
%     end_diff_s         : 自作の見え終わりとの差 [s]（パスごと）
%
%   流れ
%     1. 計算開始〜終了の時刻で satelliteScenario（衛星・地上局をまとめて扱う入れ物）を作る
%     2. シミュレーションの位置（ECI）を timetable にして、satellite(..., "CoordinateFrame", "inertial") で読み込む
%     3. 地上局を groundStation で置き、access（見えるかどうかの計算）を加える
%     4. satelliteScenarioViewer で、地球儀の上に衛星・地上軌跡・見える区間を表示して再生する
%     5. access の見え始め・見え終わりを、自作の analyze_passes の結果と比べる（V-9）
%
%   Aerospace Toolbox がない環境では、エラーで止まらずにメッセージを出して終わる。

arguments
    results (1,1) struct
    options.show_viewer (1,1) logical = true
    options.playback_speed (1,1) double {mustBePositive} = 600   % 再生の速さ（実時間の何倍か）
end

scenario = struct([]);
if ~(license('test', 'Aerospace_Toolbox') && exist('satelliteScenario', 'file') > 0)
    fprintf(['この機能には Aerospace Toolbox が必要です（satelliteScenario を使うため）。\n' ...
        '地球儀ビューアと access との比較を飛ばします。\n']);
    return
end

params = results.params;
time_step_s = results.time_s(2) - results.time_s(1);
start_time = epoch_datetime(params, results.time_s(1));
stop_time = epoch_datetime(params, results.time_s(end));
start_time.TimeZone = '';      % satelliteScenario は時刻をタイムゾーンなし（UTC とみなす）で扱う
stop_time.TimeZone = '';

% 1〜3. シナリオ・衛星・地上局・access
sc = satelliteScenario(start_time, stop_time, time_step_s);
position_tt = timetable(start_time + seconds(results.time_s - results.time_s(1)), results.r_eci, ...
    'VariableNames', {'position'});
sat = satellite(sc, position_tt, "CoordinateFrame", "inertial", "Name", "CubeSat (simulated)");
gs = groundStation(sc, rad2deg(params.gs.lat_rad), rad2deg(params.gs.lon_rad), ...
    "Altitude", params.gs.alt_m, "MinElevationAngle", rad2deg(params.gs.min_elevation_rad), ...
    "Name", "Ground station (Tokyo area)");
ac = access(sat, gs);
access_table = accessIntervals(ac);

scenario(1).sc = sc;
scenario.access_table = access_table;

% 5. 自作のパスと比べる
passes = analyze_passes(results);
own_start = passes.table.start_utc;  own_start.TimeZone = '';
own_end = passes.table.end_utc;      own_end.TimeZone = '';
% 時刻のタイムゾーンの有無をそろえてから引き算する（どちらも UTC）
access_start = access_table.StartTime;  access_start.TimeZone = '';
access_end = access_table.EndTime;      access_end.TimeZone = '';
% 自作のパス1つずつに、見え始めがいちばん近い access の区間を組み合わせる。
% 最大仰角が最低仰角（10°）ぎりぎりのパスは、地球の形の近似（自作は球、access は楕円体）の
% ちがいで、片方にしか出ないことがある。
MATCH_WINDOW_S = 300;          % 見え始めの差がこれより大きければ「別のパス」とみなす
scenario.start_diff_s = NaN(passes.count, 1);
scenario.end_diff_s = NaN(passes.count, 1);
for k = 1:passes.count
    [gap_s, j] = min(abs(seconds(access_start - own_start(k))));
    if ~isempty(gap_s) && gap_s <= MATCH_WINDOW_S
        scenario.start_diff_s(k) = seconds(access_start(j) - own_start(k));
        scenario.end_diff_s(k) = seconds(access_end(j) - own_end(k));
    end
end
fprintf('access 関数：%d 回、自作：%d 回のパス\n', height(access_table), passes.count);
for k = 1:passes.count
    fprintf('  自作のパス %d（最大仰角 %.1f°）：見え始めの差 %+.1f 秒、見え終わりの差 %+.1f 秒\n', ...
        k, passes.table.max_elevation_deg(k), scenario.start_diff_s(k), scenario.end_diff_s(k));
end
fprintf('  ※ access は %g 秒ごとの計算なので、差には最大 %g 秒ほどの刻みのずれも含まれる\n', ...
    time_step_s, time_step_s);

% 4. 地球儀ビューア
if options.show_viewer
    viewer = satelliteScenarioViewer(sc, "PlaybackSpeedMultiplier", options.playback_speed);
    groundTrack(sat, "LeadTime", params.orbit.period_s, "TrailTime", params.orbit.period_s);
    show(ac);
    scenario.viewer = viewer;
    play(sc);
end
end
