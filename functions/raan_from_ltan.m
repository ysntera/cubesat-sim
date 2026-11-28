function raan_rad = raan_from_ltan(ltan_hours, jd)
%RAAN_FROM_LTAN 昇交点の地方時（LTAN）から、昇交点赤経 Ω を求める
%
%   raan_rad = raan_from_ltan(ltan_hours, jd)
%
%   入力
%     ltan_hours : 昇交点の地方時 [時]（例：10.5 なら 10:30）
%     jd         : そのときのユリウス日（元期）
%   出力
%     raan_rad   : 昇交点赤経 [rad]（0〜2π）
%
%   考え方：地方時 12:00 の場所は、ちょうど太陽の方向にある。
%   地方時が1時間ずれると、経度（赤経）で 15° ずれる（24時間で 360°）。
%     Ω = 太陽の赤経 + (LTAN − 12時) × 15°/時       （設計書 5.2節）

NOON_HOURS = 12;          % 正午
DEG_PER_HOUR = 15;        % 360° / 24時間

sun_eci = sun_vector_eci(jd);
sun_ra_rad = atan2(sun_eci(2), sun_eci(1));     % 太陽の赤経

raan_rad = mod(sun_ra_rad + deg2rad((ltan_hours - NOON_HOURS) * DEG_PER_HOUR), 2 * pi);
end
