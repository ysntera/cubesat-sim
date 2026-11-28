function [earth_rot, gs_pos, gs_color, sun_rot, sun_pos, sat_pos, sat_rot, sat_color] = ...
    sim3d_fields_from_state(r_eci, sun_eci, gmst, in_sunlight, is_visible, params)
%SIM3D_FIELDS_FROM_STATE シミュレーションの状態を、3D 表示（Unreal Engine）の位置・回転・色に直す
%
%   入力
%     r_eci       : 衛星の位置（ECI、3x1、[m]）
%     sun_eci     : 太陽方向の単位ベクトル（ECI、3x1）
%     gmst        : 地球の回転角 [rad]
%     in_sunlight : 日照フラグ（1:日照、0:日陰）
%     is_visible  : 地上局から見えるか（1:見える、0:見えない）
%     params      : init_params の設定値
%   出力（3D 表示の座標。回転は [ロール ピッチ ヨー]（rad））
%     earth_rot : 地球の回転            gs_pos / gs_color   : 地上局の印の位置・色
%     sun_rot   : 太陽の光の向き        sun_pos             : 太陽の印の位置
%     sat_pos / sat_rot : 衛星の位置・向き    sat_color : 衛星の色
%
%   3D 表示の座標の決まり（Simulink 3D Animation の既定＝Unreal Engine の座標）
%     ・x が前、y が右、z が上の「左手系」。ECI は右手系なので、y の符号を反転して置く：
%         (x, y, z)_ECI → (x, −y, z)_3D
%     ・長さは 1 = 1000 km（地球の半径は 6.378）
%     ・向きは「ヨー（z 軸回り、+x から +y へ）」「ピッチ（上向きが正）」で指定する
%   Simulink のブロックからも呼ぶので、コード生成できる書き方だけを使う。

METERS_PER_UNIT = 1e6;                    % 1000 km = 1e6 m
SUN_MARKER_DISTANCE = 30;                 % 太陽の印を置く距離（見える位置に置くための値）
EARTH_TEXTURE_YAW_OFFSET = pi;            % 地球の画像の経度 0° を +x に合わせるための回転

COLOR_SAT_SUN  = [0.95 0.78 0.30];        % 日照：金色
COLOR_SAT_DARK = [0.20 0.20 0.25];        % 日陰：暗い灰色
COLOR_GS_VISIBLE   = [0.00 0.72 0.58];    % 地上局から見える：青緑
COLOR_GS_INVISIBLE = [0.96 0.45 0.19];    % 見えない：オレンジ

r_eci = r_eci(:);  sun_eci = sun_eci(:);

% ---- 地球：自転軸（z）回りに回す。左手系なので ECI の +gmst は 3D では −gmst ----
earth_rot = [0, 0, EARTH_TEXTURE_YAW_OFFSET - gmst];

% ---- 地上局：ECEF → ECI（地球の回転角だけ回す）→ 3D の座標 ----
gs = params.gs;
gs_ecef = (params.const.re + gs.alt_m) * ...
    [cos(gs.lat_rad) * cos(gs.lon_rad); cos(gs.lat_rad) * sin(gs.lon_rad); sin(gs.lat_rad)];
gs_eci = [cos(gmst), -sin(gmst), 0; sin(gmst), cos(gmst), 0; 0, 0, 1] * gs_ecef;
gs_pos = eci_to_3d(gs_eci) / METERS_PER_UNIT;
if is_visible > 0.5
    gs_color = COLOR_GS_VISIBLE;
else
    gs_color = COLOR_GS_INVISIBLE;
end

% ---- 太陽：光は「太陽 → 地球」の向きに進む ----
sun_3d = eci_to_3d(sun_eci);
sun_rot = rotation_from_forward(-sun_3d);
sun_pos = SUN_MARKER_DISTANCE * sun_3d;

% ---- 衛星：機体の長手方向（3D 表示の物体の x 軸）を地球の中心に向ける ----
sat_pos = eci_to_3d(r_eci) / METERS_PER_UNIT;
sat_rot = rotation_from_forward(-sat_pos);
if in_sunlight > 0.5
    sat_color = COLOR_SAT_SUN;
else
    sat_color = COLOR_SAT_DARK;
end
end

% ---- 補助関数 ----
function v_3d = eci_to_3d(v_eci)
% ECI（右手系）→ 3D 表示（左手系）：y の符号を反転し、1x3 の行ベクトルにする
v_3d = [v_eci(1), -v_eci(2), v_eci(3)];
end

function rot = rotation_from_forward(forward)
% 物体の x 軸（前）を forward の向きに向ける回転 [ロール ピッチ ヨー]（ロールは 0）
yaw = atan2(forward(2), forward(1));
pitch = atan2(forward(3), sqrt(forward(1)^2 + forward(2)^2));
rot = [0, pitch, yaw];
end
