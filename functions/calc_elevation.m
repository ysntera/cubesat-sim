function [elevation_rad, azimuth_rad, slant_range_m] = calc_elevation(r_ecef, gs_lat_rad, gs_lon_rad, gs_alt_m, re)
%CALC_ELEVATION 地上局から見た衛星の仰角・方位角・距離を求める
%
%   [elevation_rad, azimuth_rad, slant_range_m] = calc_elevation(r_ecef, gs_lat_rad, gs_lon_rad, gs_alt_m, re)
%
%   入力
%     r_ecef     : 衛星の位置（ECEF、3x1、[m]）
%     gs_lat_rad : 地上局の緯度 [rad]
%     gs_lon_rad : 地上局の経度 [rad]
%     gs_alt_m   : 地上局の標高 [m]
%     re         : 地球の半径 [m]
%   出力
%     elevation_rad : 仰角 [rad]（地平線から上向きの角度。負なら地平線の下）
%     azimuth_rad   : 方位角 [rad]（北から東回り、0〜2π）
%     slant_range_m : 地上局から衛星までの直線距離 [m]
%
%   流れ：
%     1. 地上局の位置を ECEF で求める（地球は球とみなす。ecef_to_latlon と同じ近似）
%     2. 地上局→衛星のベクトルを作る
%     3. それを地上局の「東・北・上」の3方向（地平座標、ENU）に分解する
%     4. 「上」の成分から仰角、「東」「北」の成分から方位角を求める

r_ecef = r_ecef(:);

sin_lat = sin(gs_lat_rad);  cos_lat = cos(gs_lat_rad);
sin_lon = sin(gs_lon_rad);  cos_lon = cos(gs_lon_rad);

% 地上局の「上・東・北」の向き（ECEF での単位ベクトル）
up_dir    = [ cos_lat * cos_lon;  cos_lat * sin_lon; sin_lat];
east_dir  = [-sin_lon;            cos_lon;           0      ];
north_dir = [-sin_lat * cos_lon; -sin_lat * sin_lon; cos_lat];

% 1. 地上局の位置
gs_ecef = (re + gs_alt_m) * up_dir;

% 2. 地上局 → 衛星のベクトル
los_ecef = r_ecef - gs_ecef;          % line of sight（視線）ベクトル
slant_range_m = norm(los_ecef);

% 3. 東・北・上の成分に分解
los_east  = dot(los_ecef, east_dir);
los_north = dot(los_ecef, north_dir);
los_up    = dot(los_ecef, up_dir);

% 4. 仰角・方位角
elevation_rad = asin(los_up / slant_range_m);
azimuth_rad   = mod(atan2(los_east, los_north), 2 * pi);
end
