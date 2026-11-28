function [quat, omega_body] = nadir_attitude(r_eci, v_eci)
%NADIR_ATTITUDE 地球の中心を向く姿勢（地心指向）を、位置と速度から作る
%
%   [quat, omega_body] = nadir_attitude(r_eci, v_eci)
%
%   入力
%     r_eci : 衛星の位置（ECI、3x1、[m]）
%     v_eci : 衛星の速度（ECI、3x1、[m/s]）
%   出力
%     quat       : 姿勢のクォータニオン（ECI→機体、4x1、スカラー部が先頭）
%     omega_body : 角速度（機体座標、3x1、[rad/s]）
%
%   段階①には姿勢の計算がないので、表示用に「いつも地球の中心を向いている」姿勢を作る。
%   機体の軸の決め方：
%     +z（長手方向）：地球の中心の向き（真下、−r の向き）
%     +y           ：軌道面に垂直（角運動量 h = r×v の逆向き）
%     +x           ：y × z（円軌道ならちょうど進行方向）
%   こうすると、衛星は1周するあいだに機体の y 軸回りに1回転する。

r_eci = r_eci(:);
v_eci = v_eci(:);

ang_mom = cross(r_eci, v_eci);           % 角運動量 h（軌道面に垂直）
if norm(ang_mom) == 0
    % 位置と速度が平行なため、軌道面が決まらない
    % ※ Simulink のブロックから呼ぶ関数なので、メッセージは英語にしている
    %   （日本語だとコード生成の文字コード変換でエラーになるため）
    error('nadir_attitude:no_orbit_plane', ...
        'Position and velocity are parallel, so the orbit plane is undefined.');
end

z_body = -r_eci / norm(r_eci);
y_body = -ang_mom / norm(ang_mom);
x_body = cross(y_body, z_body);

% ECI のベクトルを機体の座標に直す行列（各行が機体の軸の向き）
dcm_eci_to_body = [x_body'; y_body'; z_body'];
quat = dcm_to_quat(dcm_eci_to_body);

% 機体の座標の回る速さ ＝ 軌道を回る角速度 |h|/|r|^2、向きは h（機体の −y）
orbit_rate = norm(ang_mom) / norm(r_eci)^2;
omega_body = [0; -orbit_rate; 0];
end
