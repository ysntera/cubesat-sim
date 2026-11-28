function params = init_params(options)
%INIT_PARAMS シミュレータの設定値（衛星・軌道・地上局・計算条件・物理定数）をまとめる
%
%   params = init_params()                         % 標準の設定（設計書 4章）
%   params = init_params("altitude_km", 600)       % 高度だけ変える
%   params = init_params("ltan_hours", 6, "duration_s", 30*86400, "use_j2", false)
%
%   条件を変えたいときは、この関数の引数を変えるだけでよい（中身を書き換えなくてよい）。
%   値はすべて「架空の値」で、実在の衛星の値ではない。
%
%   ※ 設計書では「スクリプト」としていたが、高度の比較（run_altitude_sweep.m）で
%     高度だけ変えた設定を何個も作るため、引数を受け取れる「関数」にしている。

arguments
    options.altitude_km (1,1) double {mustBePositive} = 550        % 円軌道の高度 [km]
    options.ltan_hours  (1,1) double {mustBeBetween(options.ltan_hours, 0, 24)} = 10.5  % 昇交点の地方時 [時]
    options.epoch (1,1) datetime = datetime(2027, 3, 21, 0, 0, 0, "TimeZone", "UTC")   % 計算開始の日時
    options.duration_s  (1,1) double {mustBePositive} = 86400      % 計算期間 [s]（標準 1日）
    options.use_j2      (1,1) logical = true                       % J2 摂動を入れるか
    options.log_interval_s (1,1) double {mustBePositive} = 10      % ログの間隔 [s]
end

KM_TO_M = 1e3;

%% ---- 物理定数（設計書 4.5節）----
params.const.mu       = 3.986004418e14;   % 地球の重力定数 [m^3/s^2]
params.const.re       = 6378137;          % 地球の赤道半径 [m]
params.const.j2       = 1.08262668e-3;    % J2 係数 [-]
params.const.omega_e  = 7.2921159e-5;     % 地球の自転角速度 [rad/s]
params.const.tropical_year_days = 365.2422;  % 1太陽年 [日]
params.const.seconds_per_day    = 86400;     % 1日の秒数 [s]
params.const.seconds_per_hour   = 3600;      % 1時間の秒数 [s]
params.const.meters_per_km      = 1000;      % 1 km の長さ [m]

%% ---- 衛星（設計書 4.1節）----
params.sat.size_m  = [0.10, 0.10, 0.34];  % 3U の外形 [m]（x, y, z。z が長手方向）
params.sat.mass_kg = 4.0;                 % 質量 [kg]
% 慣性モーメント：一様な直方体  I = m (b^2 + c^2) / 12（段階②で使う）
size_m = params.sat.size_m;
params.sat.inertia_kgm2 = params.sat.mass_kg / 12 * diag([ ...
    size_m(2)^2 + size_m(3)^2, ...
    size_m(1)^2 + size_m(3)^2, ...
    size_m(1)^2 + size_m(2)^2]);

%% ---- 計算開始の日時（元期）----
% ※ Simulink の MATLAB Function ブロックに params を渡すため、datetime 型は入れずに数値で持つ。
%   日時に戻したいときは epoch_datetime(params) を使う。
% ユリウス日：天文学で使う通し番号の日付。モデルの中では jd0 + t/86400 で現在時刻を求める
params.epoch.jd0 = juliandate(options.epoch);
params.epoch.utc_vec = datevec(options.epoch);   % [年 月 日 時 分 秒]（表示用）

%% ---- 軌道（設計書 4.2節）----
params.orbit.altitude_m = options.altitude_km * KM_TO_M;
params.orbit.sma_m      = params.const.re + params.orbit.altitude_m;   % 長半径 a
params.orbit.ecc        = 0;                                           % 離心率（円軌道）
params.orbit.inc_rad    = sso_inclination(params.orbit.sma_m, params.const.mu, ...
    params.const.re, params.const.j2, params.const.tropical_year_days); % 太陽同期の傾斜角
params.orbit.ltan_hours = options.ltan_hours;
params.orbit.raan_rad   = raan_from_ltan(options.ltan_hours, params.epoch.jd0);
params.orbit.argp_rad   = 0;   % 近地点引数（円軌道なので見た目だけ）
params.orbit.true_anom_rad = 0;   % 初期の位置（0 = 昇交点から出発）
params.orbit.period_s   = orbit_period(params.orbit.sma_m, params.const.mu);
params.orbit.use_j2     = options.use_j2;

% 初期の位置・速度（ECI）。モデルの積分器の初期値になる
[params.orbit.r0_eci, params.orbit.v0_eci] = kepler_to_eci( ...
    params.orbit.sma_m, params.orbit.ecc, params.orbit.inc_rad, ...
    params.orbit.raan_rad, params.orbit.argp_rad, params.orbit.true_anom_rad, params.const.mu);

%% ---- 地上局（設計書 4.3節）※特定の施設を示さない、丸めた仮の値 ----
params.gs.lat_rad = deg2rad(35.7);   % 北緯 [rad]
params.gs.lon_rad = deg2rad(139.7);  % 東経 [rad]
params.gs.alt_m   = 0;               % 標高 [m]
params.gs.min_elevation_rad = deg2rad(10);   % これより低いと「見えない」とみなす

%% ---- 計算条件（設計書 4.4節）----
params.sim.duration_s     = options.duration_s;
% ソルバー名（'ode45'）は文字なので params には入れず、モデルの設定に直接書く
params.sim.rel_tol        = 1e-8;    % 相対許容誤差（軌道は誤差がたまりやすいので厳しめ）
params.sim.abs_tol        = 1e-6;    % 絶対許容誤差（位置 [m]・速度 [m/s] に対して）
params.sim.log_interval_s = options.log_interval_s;

%% ---- 3D 表示・ダッシュボード（設計書 5.4節・6.2節）----
% 3D 表示（Unreal Engine）は、シミュレーション時間で frame_step_s ごとに1コマ描く。
% ペース（実時間の何倍で進めるか）を pacing_rate にすると、1秒に pacing_rate / frame_step_s コマになる。
%   例：20 s ごと × 600 倍 → 1秒に 30 コマ、1日分を約 2.4 分で再生
params.viz.frame_step_s = 20;
params.viz.pacing_rate  = 600;
end
