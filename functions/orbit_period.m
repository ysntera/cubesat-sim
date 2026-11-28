function period_s = orbit_period(sma_m, mu)
%ORBIT_PERIOD 軌道の周期（1周にかかる時間）を求める（ケプラーの第3法則）
%
%   period_s = orbit_period(sma_m, mu)
%
%   入力
%     sma_m : 長半径 a [m]
%     mu    : 地球の重力定数 [m^3/s^2]
%   出力
%     period_s : 周期 [s]   T = 2π √(a^3 / μ)

if sma_m <= 0
    error('orbit_period:invalid_sma', '長半径は正の値にしてください（入力 = %g m）。', sma_m);
end

period_s = 2 * pi * sqrt(sma_m^3 / mu);
end
