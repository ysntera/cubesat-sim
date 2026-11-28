function [lat_rad, lon_rad, alt_m] = ecef_to_latlon(r_ecef, re)
%ECEF_TO_LATLON ECEF の位置から、緯度・経度・高度を求める（地球を球とみなす）
%
%   [lat_rad, lon_rad, alt_m] = ecef_to_latlon(r_ecef, re)
%
%   入力
%     r_ecef : 位置（ECEF、3x1、[m]）
%     re     : 地球の半径 [m]（赤道半径を使う）
%   出力
%     lat_rad : 緯度 [rad]（北が正）
%     lon_rad : 経度 [rad]（東が正、-π〜π）
%     alt_m   : 高度 [m]（|r| − re）
%
%   本当の地球は少しつぶれた形（楕円体）だが、紹介用なので球で近似する（設計書 5.2節）。
%   そのため、極の上空では高度が実際より約 20 km 高く出る点に注意。

r_ecef = r_ecef(:);
r_norm = norm(r_ecef);

lat_rad = asin(r_ecef(3) / r_norm);
lon_rad = atan2(r_ecef(2), r_ecef(1));
alt_m   = r_norm - re;
end
