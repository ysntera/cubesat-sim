function gmst_rad = gmst_from_time(jd)
%GMST_FROM_TIME グリニッジ平均恒星時（地球の回転角）を簡易式で求める
%
%   gmst_rad = gmst_from_time(jd)
%
%   入力
%     jd : ユリウス日（UT1。紹介用なので UTC と同じとみなす）
%   出力
%     gmst_rad : グリニッジ平均恒星時 [rad]（0〜2π）
%              ＝ ECI の x 軸（春分点の方向）から、グリニッジ子午線までの角度
%
%   IAU-82 の式から、影響の小さい T^2・T^3 の項を省いたもの（誤差は 0.001° 以下）。

JD_J2000         = 2451545.0;          % J2000.0 のユリウス日
GMST_AT_J2000    = 280.46061837;       % J2000.0 の恒星時 [deg]
GMST_RATE        = 360.98564736629;    % 恒星時の進む速さ [deg/日]（1日で約1回転＋太陽の分）

days_from_j2000 = jd - JD_J2000;
gmst_deg = mod(GMST_AT_J2000 + GMST_RATE * days_from_j2000, 360);
gmst_rad = deg2rad(gmst_deg);
end
