function accel_eci = orbit_accel_j2(r_eci, mu, re, j2, use_j2)
%ORBIT_ACCEL_J2 二体問題＋J2摂動による衛星の加速度を計算する
%
%   accel_eci = orbit_accel_j2(r_eci, mu, re, j2, use_j2)
%
%   入力
%     r_eci  : 衛星の位置（ECI、3x1、[m]）
%     mu     : 地球の重力定数 [m^3/s^2]
%     re     : 地球の赤道半径 [m]
%     j2     : J2 係数（地球のふくらみの大きさを表す数）[-]
%     use_j2 : true なら J2 を含める、false なら二体問題だけ
%   出力
%     accel_eci : 加速度（ECI、3x1、[m/s^2]）
%
%   Simulink の MATLAB Function ブロックからも呼ぶので、
%   コード生成（C言語への変換）できる書き方だけを使っている。

r_eci = r_eci(:);          % 行・列どちらで渡されても 3x1 の列ベクトルにそろえる
r_norm = norm(r_eci);      % 地球中心からの距離 |r|

if r_norm <= re
    % 衛星が地球の中に入っている＝初期値や積分がおかしい
    % ※ Simulink のブロックから呼ぶ関数なので、メッセージは英語にしている
    %   （日本語だとコード生成の文字コード変換でエラーになるため）
    error('orbit_accel_j2:inside_earth', ...
        'Satellite is inside the Earth (|r| = %.1f m). Check the initial conditions.', r_norm);
end

% --- 二体問題：a = -mu * r / |r|^3 ---
accel_eci = -mu * r_eci / r_norm^3;

% --- J2 摂動（設計書 5.2節の式）---
if use_j2
    z2_over_r2 = (r_eci(3) / r_norm)^2;              % (z/r)^2
    coef = -1.5 * j2 * mu * re^2 / r_norm^5;         % 3成分に共通の係数
    accel_j2 = coef * [r_eci(1) * (1 - 5 * z2_over_r2); ...
                       r_eci(2) * (1 - 5 * z2_over_r2); ...
                       r_eci(3) * (3 - 5 * z2_over_r2)];
    accel_eci = accel_eci + accel_j2;
end
end
