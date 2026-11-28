function raan_rad = raan_from_state(r_eci, v_eci)
%RAAN_FROM_STATE 位置と速度から、昇交点赤経 Ω（軌道面の向き）を求める
%
%   raan_rad = raan_from_state(r_eci, v_eci)
%
%   入力
%     r_eci : 位置（ECI）。N x 3（1行が1時刻）
%     v_eci : 速度（ECI）。N x 3
%   出力
%     raan_rad : 昇交点赤経 [rad]（N x 1、0〜2π）
%
%   角運動量 h = r × v は軌道面に垂直なので、h の向きから軌道面の向きが分かる。
%   昇交点の方向は z 軸 × h なので、 Ω = atan2(h_x, −h_y)。

ang_mom = cross(r_eci, v_eci, 2);    % 各行ごとに外積
raan_rad = mod(atan2(ang_mom(:, 1), -ang_mom(:, 2)), 2 * pi);
end
