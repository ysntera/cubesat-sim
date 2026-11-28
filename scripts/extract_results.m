function results = extract_results(sim_out, params)
%EXTRACT_RESULTS Simulink のログ（logsout）から、使いやすい形の結果を取り出す
%
%   results = extract_results(sim_out, params)
%
%   Simulink のログは「バス → 要素ごとの timeseries（時系列データ）」の入れ子になっていて、
%   ベクトルは 3x1xN のような形で記録される。グラフや集計で使いやすいように、
%   すべて「1行が1時刻」の行列（N x 3 など）に直してまとめる。
%
%   出力 results のフィールド（N はログの点数）
%     time_s                      : 時刻 [s]（N x 1）
%     r_eci, v_eci, r_ecef        : 位置・速度（N x 3、[m]・[m/s]）
%     lat, lon, alt               : 緯度・経度 [rad]、高度 [m]（N x 1）
%     sun_eci                     : 太陽方向（N x 3）
%     gmst                        : 恒星時 [rad]（N x 1）
%     in_sunlight                 : 日照フラグ（N x 1、1:日照 0:日陰）
%     elevation, azimuth, range   : 地上局から見た仰角・方位角 [rad]、距離 [m]
%     is_visible                  : 可視フラグ（N x 1）
%     q, omega                    : 姿勢クォータニオン（N x 4）、角速度（N x 3）
%     params                      : この結果を出したときの設定値

logs = sim_out.logsout;
orbit_vals  = get_bus_values(logs, 'orbit_bus');
env_vals    = get_bus_values(logs, 'env_bus');
ground_vals = get_bus_values(logs, 'ground_bus');
att_vals    = get_bus_values(logs, 'attitude_bus');

results.time_s = orbit_vals.alt.Time;

% 軌道
results.r_eci  = to_rows(orbit_vals.r_eci.Data);
results.v_eci  = to_rows(orbit_vals.v_eci.Data);
results.r_ecef = to_rows(orbit_vals.r_ecef.Data);
results.lat    = to_rows(orbit_vals.lat.Data);
results.lon    = to_rows(orbit_vals.lon.Data);
results.alt    = to_rows(orbit_vals.alt.Data);

% 環境
results.sun_eci     = to_rows(env_vals.sun_eci.Data);
results.gmst        = to_rows(env_vals.gmst.Data);
results.in_sunlight = to_rows(env_vals.in_sunlight.Data);

% 地上局
results.elevation  = to_rows(ground_vals.elevation.Data);
results.azimuth    = to_rows(ground_vals.azimuth.Data);
results.range      = to_rows(ground_vals.range.Data);
results.is_visible = to_rows(ground_vals.is_visible.Data);

% 姿勢
results.q     = to_rows(att_vals.q.Data);
results.omega = to_rows(att_vals.omega.Data);

results.params = params;
end

% ---- 補助関数 ----
function values = get_bus_values(logs, signal_name)
% logsout から名前でバスの信号を取り出す。見つからなければ原因の分かるエラーを出す
element = logs.getElement(signal_name);
if isempty(element)
    error('extract_results:signal_not_found', ...
        'ログに信号 "%s" がありません。モデルでその線のログ（DataLogging）が ON か確認してください。', signal_name);
end
values = element.Values;
end

function rows = to_rows(data)
% timeseries の Data を「1行が1時刻」の形に直す
%   3x1xN → N x 3、1x1xN → N x 1、N x 1 → そのまま
if ndims(data) == 3
    rows = permute(data, [3, 1, 2]);           % N x 3 x 1
    rows = reshape(rows, size(data, 3), []);   % N x 3
else
    rows = data;
end
end
