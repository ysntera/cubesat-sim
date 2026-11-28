function epoch_dt = epoch_datetime(params, elapsed_s)
%EPOCH_DATETIME 元期（計算開始の日時）、またはそこから elapsed_s 秒後の日時を datetime で返す
%
%   epoch_dt = epoch_datetime(params)              % 計算開始の日時
%   epoch_dt = epoch_datetime(params, time_s)      % シミュレーション時刻 time_s [s] の日時
%
%   params には datetime 型を入れていない（Simulink に渡すため）ので、
%   グラフの横軸などで日時が欲しいときはこの関数で作る。

if nargin < 2
    elapsed_s = 0;
end
epoch_dt = datetime(params.epoch.utc_vec, "TimeZone", "UTC") + seconds(elapsed_s);
end
