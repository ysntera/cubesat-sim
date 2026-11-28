function fig = plot_ground_track(results, options)
%PLOT_GROUND_TRACK 地上軌跡（衛星の真下の点が地図上で描く線）と地上局を、世界地図に描く
%
%   fig = plot_ground_track(results)
%   fig = plot_ground_track(results, "num_orbits", 3)    % 最初の3周だけ描く
%
%   geoplot（地図に線を描く MATLAB の関数）は追加のツールボックスなしで使える。
%   背景の地図 "grayland" は MATLAB に入っているので、インターネットにつながっていなくても表示できる。

arguments
    results (1,1) struct
    options.num_orbits (1,1) double {mustBePositive} = Inf   % 描く周回の数（Inf なら全部）
end

colors = viz_colors();
LON_JUMP_DEG = 180;   % 経度が +180° → −180° に飛ぶところで線を切る
params = results.params;

% 描く範囲（最初の num_orbits 周）
end_time_s = min(results.time_s(end), options.num_orbits * params.orbit.period_s);
in_range = results.time_s <= end_time_s;
lat_deg = rad2deg(results.lat(in_range));
lon_deg = rad2deg(results.lon(in_range));

% 地図の右端から左端へ飛ぶところに NaN を入れて、横一直線の線が引かれないようにする
jump_idx = find(abs(diff(lon_deg)) > LON_JUMP_DEG);
for k = numel(jump_idx):-1:1
    pos = jump_idx(k);
    lat_deg = [lat_deg(1:pos); NaN; lat_deg(pos + 1:end)];
    lon_deg = [lon_deg(1:pos); NaN; lon_deg(pos + 1:end)];
end

% 地図（メルカトル図法）の縦横比に合わせた大きさにする。横長にすると経度が繰り返し表示される
fig = figure('Name', '地上軌跡', 'Color', 'w', 'Position', [100, 100, 760, 720]);
gx = geoaxes(fig);
geobasemap(gx, 'grayland');
geoplot(gx, lat_deg, lon_deg, 'Color', colors.series(1, :), 'LineWidth', 1.5, ...
    'DisplayName', '地上軌跡');
hold(gx, 'on');
geoplot(gx, rad2deg(params.gs.lat_rad), rad2deg(params.gs.lon_rad), '^', ...
    'MarkerSize', 9, 'MarkerFaceColor', colors.series(2, :), 'MarkerEdgeColor', 'w', ...
    'DisplayName', '地上局（東京付近）');
hold(gx, 'off');
geolimits(gx, [-90, 90], [-180, 180]);
legend(gx, 'Location', 'southoutside', 'Orientation', 'horizontal', 'Box', 'off');
gx.FontSize = 11;

num_drawn = min(options.num_orbits, results.time_s(end) / params.orbit.period_s);
title(gx, sprintf('地上軌跡（%.1f 周分、高度 %.0f km）', num_drawn, params.orbit.altitude_m / 1e3));
end
