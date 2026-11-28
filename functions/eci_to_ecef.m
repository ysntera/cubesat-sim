function r_ecef = eci_to_ecef(r_eci, gmst_rad)
%ECI_TO_ECEF 位置ベクトルを ECI（宇宙に固定）から ECEF（地球と一緒に回る）に直す
%
%   r_ecef = eci_to_ecef(r_eci, gmst_rad)
%
%   入力
%     r_eci    : 位置（ECI、3x1）
%     gmst_rad : グリニッジ平均恒星時（地球の回転角）[rad]
%   出力
%     r_ecef   : 位置（ECEF、3x1）
%
%   地球は z 軸（自転軸）の回りに回っているだけとみなし、z 軸回りの回転で変換する。
%   （歳差・章動・極運動などの細かい動きは、紹介用なので無視する）

cos_g = cos(gmst_rad);
sin_g = sin(gmst_rad);

% 座標軸を +gmst だけ回したときの回転行列
rot_z = [ cos_g, sin_g, 0; ...
         -sin_g, cos_g, 0; ...
          0,     0,     1];

r_ecef = rot_z * r_eci(:);
end
