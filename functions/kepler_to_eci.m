function [r_eci, v_eci] = kepler_to_eci(sma_m, ecc, inc_rad, raan_rad, argp_rad, true_anom_rad, mu)
%KEPLER_TO_ECI 軌道要素（軌道の形と向きを表す6つの数）から、位置と速度（ECI）を求める
%
%   [r_eci, v_eci] = kepler_to_eci(sma_m, ecc, inc_rad, raan_rad, argp_rad, true_anom_rad, mu)
%
%   入力
%     sma_m         : 長半径 a [m]
%     ecc           : 離心率 e（0 なら円軌道）
%     inc_rad       : 軌道傾斜角 i [rad]
%     raan_rad      : 昇交点赤経 Ω [rad]（軌道面がどちらを向いているか）
%     argp_rad      : 近地点引数 ω [rad]
%     true_anom_rad : 真近点角 ν [rad]（軌道上のどこにいるか）
%     mu            : 地球の重力定数 [m^3/s^2]
%   出力
%     r_eci : 位置（ECI、3x1、[m]）
%     v_eci : 速度（ECI、3x1、[m/s]）
%
%   流れ：
%     1. 軌道面の中の座標（近点座標、PQW）で位置・速度を求める
%     2. 3回の回転（ω → i → Ω）で ECI に向きを直す

if ecc < 0 || ecc >= 1
    error('kepler_to_eci:invalid_ecc', '離心率は 0 以上 1 未満にしてください（入力 = %g）。', ecc);
end

% 1. 近点座標での位置・速度
semi_latus = sma_m * (1 - ecc^2);                       % 半直弦 p
r_mag = semi_latus / (1 + ecc * cos(true_anom_rad));    % 地球中心からの距離
r_pqw = r_mag * [cos(true_anom_rad); sin(true_anom_rad); 0];
v_pqw = sqrt(mu / semi_latus) * [-sin(true_anom_rad); ecc + cos(true_anom_rad); 0];

% 2. 回転行列（z 軸回り Ω → x 軸回り i → z 軸回り ω の順に回す）
rot_raan = rot_z(raan_rad);
rot_inc  = rot_x(inc_rad);
rot_argp = rot_z(argp_rad);
pqw_to_eci = rot_raan * rot_inc * rot_argp;

r_eci = pqw_to_eci * r_pqw;
v_eci = pqw_to_eci * v_pqw;
end

% ---- この関数の中だけで使う補助関数 ----
function mat = rot_z(angle_rad)
% ベクトルを z 軸回りに angle_rad だけ回す行列
mat = [cos(angle_rad), -sin(angle_rad), 0; ...
       sin(angle_rad),  cos(angle_rad), 0; ...
       0,               0,              1];
end

function mat = rot_x(angle_rad)
% ベクトルを x 軸回りに angle_rad だけ回す行列
mat = [1, 0,               0; ...
       0, cos(angle_rad), -sin(angle_rad); ...
       0, sin(angle_rad),  cos(angle_rad)];
end
