function intervals = find_intervals(time_s, value, threshold)
%FIND_INTERVALS 値がしきい値以上になっている区間（始まり・終わりの時刻）を求める
%
%   intervals = find_intervals(time_s, value, threshold)
%
%   入力
%     time_s    : 時刻 [s]（N 個、増えていく順）
%     value     : 各時刻の値（N 個）。例：仰角、日陰フラグ
%     threshold : しきい値。value >= threshold の区間を探す
%   出力
%     intervals : M x 2 の行列。各行が [始まり, 終わり] の時刻 [s]
%
%   ログは 10 s ごとなので、そのままだと時刻が最大 10 s ずれる。
%   そこで、しきい値をまたいだ前後2点の間を直線で結び（線形補間）、
%   ちょうどしきい値になる時刻を求める。
%   ・仰角のような連続した値 → ほぼ正確な時刻になる
%   ・0/1 のフラグ → 2点のまん中の時刻になる（誤差は最大でログ間隔の半分）
%   計算期間の最初・最後で区間の途中だった場合は、その時刻で区切る。

time_s = time_s(:);
value  = value(:);
if numel(time_s) ~= numel(value)
    error('find_intervals:size_mismatch', ...
        '時刻（%d 個）と値（%d 個）の数が合っていません。', numel(time_s), numel(value));
end

is_above = value >= threshold;
change = diff([false; is_above; false]);   % +1：入った、−1：出た
start_idx = find(change == 1);             % 入った最初の点
end_idx   = find(change == -1) - 1;        % 出る直前の点

num_intervals = numel(start_idx);
intervals = zeros(num_intervals, 2);
for k = 1:num_intervals
    intervals(k, 1) = crossing_time(time_s, value, threshold, start_idx(k) - 1, start_idx(k));
    intervals(k, 2) = crossing_time(time_s, value, threshold, end_idx(k), end_idx(k) + 1);
end
end

% ---- 補助関数 ----
function t_cross = crossing_time(time_s, value, threshold, idx_a, idx_b)
% idx_a と idx_b の間でしきい値をまたぐ時刻を、線形補間で求める
num_points = numel(time_s);
if idx_a < 1
    t_cross = time_s(1);          % 計算の最初から区間の中だった
    return
end
if idx_b > num_points
    t_cross = time_s(end);        % 計算の最後まで区間の中だった
    return
end
ratio = (threshold - value(idx_a)) / (value(idx_b) - value(idx_a));
t_cross = time_s(idx_a) + ratio * (time_s(idx_b) - time_s(idx_a));
end
