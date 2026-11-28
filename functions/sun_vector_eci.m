function sun_eci = sun_vector_eci(jd)
%SUN_VECTOR_ECI 地球から見た太陽の方向（単位ベクトル、ECI）を簡易式で求める
%
%   sun_eci = sun_vector_eci(jd)
%
%   入力
%     jd : ユリウス日（紀元前4713年からの通算日数。天文学で使う日付の数え方）
%   出力
%     sun_eci : 太陽方向の単位ベクトル（ECI、3x1）
%
%   天文年鑑（The Astronomical Almanac）の低精度の式を使う。誤差は約 0.01°〜1° で、
%   紹介用のシミュレータには十分。Aerospace Toolbox には頼らない。

% --- 式に出てくる係数（天文年鑑の値）---
JD_J2000          = 2451545.0;    % 基準の日時 J2000.0（2000-01-01 12:00 TT）のユリウス日
MEAN_LON_AT_J2000 = 280.460;      % 太陽の平均黄経 [deg]
MEAN_LON_RATE     = 0.9856474;    % 平均黄経の進む速さ [deg/日]
MEAN_ANOM_AT_J2000 = 357.528;     % 平均近点角 [deg]
MEAN_ANOM_RATE    = 0.9856003;    % 平均近点角の進む速さ [deg/日]
EQ_CENTER_1       = 1.915;        % 中心差（楕円軌道による補正）の1次の係数 [deg]
EQ_CENTER_2       = 0.020;        % 中心差の2次の係数 [deg]
OBLIQUITY_AT_J2000 = 23.439;      % 黄道傾斜角（地軸の傾き）[deg]
OBLIQUITY_RATE    = -0.0000004;   % 黄道傾斜角の変化 [deg/日]

days_from_j2000 = jd - JD_J2000;

% 平均黄経 L と平均近点角 g（0〜360° に収める）
mean_lon  = mod(MEAN_LON_AT_J2000 + MEAN_LON_RATE * days_from_j2000, 360);
mean_anom = mod(MEAN_ANOM_AT_J2000 + MEAN_ANOM_RATE * days_from_j2000, 360);

% 黄経 λ（太陽が黄道上のどこにいるか）
ecliptic_lon = mean_lon + EQ_CENTER_1 * sind(mean_anom) + EQ_CENTER_2 * sind(2 * mean_anom);

% 黄道傾斜角 ε
obliquity = OBLIQUITY_AT_J2000 + OBLIQUITY_RATE * days_from_j2000;

% 黄道座標 → 赤道座標（ECI）に直す
sun_eci = [cosd(ecliptic_lon); ...
           cosd(obliquity) * sind(ecliptic_lon); ...
           sind(obliquity) * sind(ecliptic_lon)];
end
