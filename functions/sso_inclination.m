function inc_rad = sso_inclination(sma_m, mu, re, j2, tropical_year_days)
%SSO_INCLINATION 円軌道の長半径から、太陽同期軌道になる軌道傾斜角を求める
%
%   inc_rad = sso_inclination(sma_m, mu, re, j2, tropical_year_days)
%
%   入力
%     sma_m              : 長半径 a [m]（円軌道なら 地球半径＋高度）
%     mu                 : 地球の重力定数 [m^3/s^2]
%     re                 : 地球の赤道半径 [m]
%     j2                 : J2 係数 [-]
%     tropical_year_days : 1太陽年の日数（地球が太陽の周りを1周する日数）
%   出力
%     inc_rad : 太陽同期の軌道傾斜角 [rad]
%
%   考え方：J2 によって軌道面は1日に少しずつ回る（昇交点赤経の変化 Ω̇）。
%           Ω̇ = −(3/2) n J2 (re/a)^2 cos i  （円軌道の場合）
%   これを、地球が太陽の周りを回る速さ 2π/(1年) に一致させる i を求める。

SECONDS_PER_DAY = 86400;

mean_motion = sqrt(mu / sma_m^3);                               % 平均運動 n [rad/s]
raan_rate_sso = 2 * pi / (tropical_year_days * SECONDS_PER_DAY); % 必要な Ω̇ [rad/s]

cos_inc = -raan_rate_sso / (1.5 * mean_motion * j2 * (re / sma_m)^2);

if abs(cos_inc) > 1
    error('sso_inclination:not_possible', ...
        '長半径 %.0f km では太陽同期軌道にできません（cos i = %.3f が −1〜1 の範囲外）。高度を下げてください。', ...
        sma_m / 1e3, cos_inc);
end

inc_rad = acos(cos_inc);
end
