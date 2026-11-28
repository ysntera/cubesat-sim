function quat = dcm_to_quat(dcm)
%DCM_TO_QUAT 回転行列（方向余弦行列、DCM）をクォータニオンに直す
%
%   quat = dcm_to_quat(dcm)
%
%   入力
%     dcm  : 3x3 の回転行列。v_body = dcm * v_eci（ECI のベクトルを機体の座標に直す）
%   出力
%     quat : クォータニオン [q0; q1; q2; q3]（4x1、q0 がスカラー部、q0 >= 0）
%            Aerospace Toolbox の dcm2quat と同じ決め方
%
%   クォータニオン：向き（回転）を4つの数で表す方法。回転行列（9個の数）より少なく、
%   角度の計算で「ジンバルロック」（特定の向きで計算が壊れる現象）が起きない。
%
%   計算方法：Shepperd の方法。4つの候補のうち一番大きいものから計算し、
%   小さい数で割って誤差が大きくなるのを防ぐ。

trace_val = dcm(1,1) + dcm(2,2) + dcm(3,3);
candidates = [trace_val, dcm(1,1), dcm(2,2), dcm(3,3)];
[~, idx] = max(candidates);

quat = zeros(4, 1);
switch idx
    case 1
        quat(1) = 0.5 * sqrt(1 + trace_val);
        scale = 0.25 / quat(1);
        quat(2) = (dcm(2,3) - dcm(3,2)) * scale;
        quat(3) = (dcm(3,1) - dcm(1,3)) * scale;
        quat(4) = (dcm(1,2) - dcm(2,1)) * scale;
    case 2
        quat(2) = 0.5 * sqrt(1 + 2 * dcm(1,1) - trace_val);
        scale = 0.25 / quat(2);
        quat(1) = (dcm(2,3) - dcm(3,2)) * scale;
        quat(3) = (dcm(1,2) + dcm(2,1)) * scale;
        quat(4) = (dcm(1,3) + dcm(3,1)) * scale;
    case 3
        quat(3) = 0.5 * sqrt(1 + 2 * dcm(2,2) - trace_val);
        scale = 0.25 / quat(3);
        quat(1) = (dcm(3,1) - dcm(1,3)) * scale;
        quat(2) = (dcm(1,2) + dcm(2,1)) * scale;
        quat(4) = (dcm(2,3) + dcm(3,2)) * scale;
    otherwise
        quat(4) = 0.5 * sqrt(1 + 2 * dcm(3,3) - trace_val);
        scale = 0.25 / quat(4);
        quat(1) = (dcm(1,2) - dcm(2,1)) * scale;
        quat(2) = (dcm(1,3) + dcm(3,1)) * scale;
        quat(3) = (dcm(2,3) + dcm(3,2)) * scale;
end

% q と −q は同じ向きを表すので、スカラー部を正にそろえる
if quat(1) < 0
    quat = -quat;
end
quat = quat / norm(quat);
end
