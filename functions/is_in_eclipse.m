function in_eclipse = is_in_eclipse(r_eci, sun_eci, re)
%IS_IN_ECLIPSE 衛星が地球の影（日陰）に入っているかを判定する（円柱影モデル）
%
%   in_eclipse = is_in_eclipse(r_eci, sun_eci, re)
%
%   入力
%     r_eci   : 衛星の位置（ECI、3x1、[m]）
%     sun_eci : 太陽方向の単位ベクトル（ECI、3x1）
%     re      : 地球の半径 [m]
%   出力
%     in_eclipse : true なら日陰、false なら日照
%
%   円柱影モデル：太陽はとても遠いので、太陽光は平行光とみなせる。
%   すると地球の影は「太陽と反対側にまっすぐ伸びる、半径 re の円柱」になる。
%   次の2つを両方満たすと日陰：
%     (1) r・s < 0                ：衛星が地球の「夜側」にいる
%     (2) |r − (r・s)s| < re      ：太陽の方向の軸からの距離が地球の半径より小さい

r_eci = r_eci(:);
sun_unit = sun_eci(:) / norm(sun_eci);   % 念のため単位ベクトルにそろえる

along_sun = dot(r_eci, sun_unit);                     % 太陽方向の成分 r・s
dist_from_axis = norm(r_eci - along_sun * sun_unit);  % 影の軸からの距離

in_eclipse = (along_sun < 0) && (dist_from_axis < re);
end
