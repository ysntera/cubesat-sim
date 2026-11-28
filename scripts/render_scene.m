function render_scene(results, frame_indices, on_frame, options)
%RENDER_SCENE 記録したシミュレーション結果を 3D（Unreal Engine）で再生し、1コマずつ画像にする
%
%   render_scene(results, frame_indices, on_frame)
%   render_scene(results, frame_indices, on_frame, "views", ["overview", "close"], ...
%                "image_sizes", {[720 1280], [270 480]})
%
%   入力
%     results       : run_orbit_sim の結果
%     frame_indices : 画像にする時刻の番号（results.time_s の何番目か）の並び
%     on_frame      : 1コマ撮るたびに呼ぶ関数  on_frame(images, idx)
%                     images は views と同じ順の cell 配列（1つのビューにつき1枚の画像）
%     views         : 撮るビューの並び。"overview"（全体ビュー）、"close"（近接ビュー）
%     image_sizes   : ビューごとの画像の大きさ {[縦 横], ...}（ピクセル）
%
%   Simulink を動かさずに、記録した結果だけで 3D の画面を作る。動画の書き出し（make_video.m）で使う。
%   1コマごとに「物体とカメラを動かす（Update）→ カメラで撮る（Output）」をくり返す。

arguments
    results (1,1) struct
    frame_indices (1,:) double {mustBeInteger, mustBePositive}
    on_frame (1,1) function_handle
    options.views (1,:) string {mustBeMember(options.views, ["overview", "close"])} = "overview"
    options.image_sizes (1,:) cell = {[720 1280]}
end

WORLD_NAME = "cubesat_render";
FRAME_STEP = 0.05;                     % 3D の世界の1コマの時間（再生の速さには関係しない）
CAMERA_FOV_DEG = 50;
WARMUP_FRAMES = 3;                     % 最初の数コマは画面が準備中なので捨てる

num_views = numel(options.views);
if numel(options.image_sizes) ~= num_views
    error('render_scene:size_mismatch', 'views（%d 個）と image_sizes（%d 個）の数を合わせてください。', ...
        num_views, numel(options.image_sizes));
end

% 前回の実行で同じ名前の世界が残っていたら消す
try
    delete(sim3d.World.getWorld(WORLD_NAME));
catch
end

state.results = results;
state.frames = [repmat(frame_indices(1), 1, WARMUP_FRAMES), frame_indices];
state.count = 0;
state.on_frame = on_frame;
state.views = options.views;
state.num_warmup = WARMUP_FRAMES;

world = sim3d.World('Name', WORLD_NAME, 'Scene', 'BlankScene', ...
    'Update', @update_frame, 'Output', @output_frame);
cleanup_world = onCleanup(@() delete(world));
world.UserData = state;

root = sim3d.Actor('ActorName', 'SceneRoot');
add(world, root);
world.UserData.actors = build_scene_actors(world, root, results.params);

cameras = cell(1, num_views);
for v = 1:num_views
    cameras{v} = sim3d.sensors.IdealCamera('ActorName', sprintf('RenderCamera%d', v), ...
        'ImageSize', options.image_sizes{v}, 'HorizontalFieldOfView', CAMERA_FOV_DEG);
    add(world, cameras{v});
end
world.UserData.cameras = cameras;

stop_time = (numel(frame_indices) + WARMUP_FRAMES) * FRAME_STEP;
run(world, FRAME_STEP, stop_time);
end

% ---- 1コマごとに呼ばれる関数 ----
function update_frame(world)
% 物体とカメラを、このコマの時刻の状態に動かす
data = world.UserData;
k = min(data.count + 1, numel(data.frames));
idx = data.frames(k);
res = data.results;
[earth_rot, gs_pos, gs_color, sun_rot, sun_pos, sat_pos, sat_rot, sat_color] = ...
    sim3d_fields_from_state(res.r_eci(idx, :)', res.sun_eci(idx, :)', res.gmst(idx), ...
    res.in_sunlight(idx), res.is_visible(idx), res.params);
a = data.actors;
a.Earth.Rotation = earth_rot;
a.GroundStation.Translation = gs_pos;
a.GroundStation.Color = gs_color;
a.SunLight.Rotation = sun_rot;
a.SunMarker.Translation = sun_pos;
a.Satellite.Translation = sat_pos;
a.Satellite.Rotation = sat_rot;
a.Satellite.Color = sat_color;

for v = 1:numel(data.cameras)
    [cam_pos, cam_rot] = camera_pose(data.views(v), sat_pos, res.v_eci(idx, :), sun_pos);
    data.cameras{v}.Translation = cam_pos;
    data.cameras{v}.Rotation = cam_rot;
end
end

function output_frame(world)
% カメラの画像を受け取り、on_frame に渡す（最初の準備中のコマは捨てる）
data = world.UserData;
data.count = data.count + 1;
world.UserData.count = data.count;
k = data.count - data.num_warmup;
if k < 1 || k > numel(data.frames) - data.num_warmup
    return
end
images = cell(1, numel(data.cameras));
for v = 1:numel(data.cameras)
    images{v} = read(data.cameras{v});
end
if all(~cellfun(@isempty, images))
    data.on_frame(images, data.frames(data.count));
end
end

function [cam_pos, cam_rot] = camera_pose(view_name, sat_pos, v_eci, sun_pos)
% カメラの位置と向きを決める
OVERVIEW_DISTANCE = 30;      % 全体ビュー：地球の中心からの距離
OVERVIEW_ELEVATION = 0.35;   % 少し上（北）から見下ろす
CLOSE_SIDE = 3.5;            % 近接ビュー：軌道面の横に離れる距離
CLOSE_UP = 0.9;              % 近接ビュー：衛星より外側（宇宙側）に離れる距離
CLOSE_BACK = 1.2;            % 近接ビュー：少し後ろから見る
CLOSE_LOOK_DOWN = 0.4;       % 近接ビュー：衛星より少し地球側を見る
up = [0 0 1];
if view_name == "overview"
    % 太陽と直角の向きから見る → 地球の昼と夜の境目（明暗境界）が見える
    sun_dir = sun_pos / norm(sun_pos);
    side = cross(up, sun_dir);
    cam_dir = side / norm(side) + OVERVIEW_ELEVATION * up;
    cam_dir = cam_dir / norm(cam_dir);
    cam_pos = OVERVIEW_DISTANCE * cam_dir;
    target = [0 0 0];
else
    % 軌道面の横・少し外側から、衛星と、その下の地球の縁（地平線）を見る
    radial = sat_pos / norm(sat_pos);
    along = [v_eci(1), -v_eci(2), v_eci(3)];        % ECI → 3D 表示（y を反転）
    along = along - dot(along, radial) * radial;
    along = along / norm(along);
    normal = cross(radial, along);                    % 軌道面に垂直な向き
    cam_pos = sat_pos + CLOSE_SIDE * normal + CLOSE_UP * radial - CLOSE_BACK * along;
    target = sat_pos - CLOSE_LOOK_DOWN * radial;
end
forward = target - cam_pos;
yaw = atan2(forward(2), forward(1));
pitch = atan2(forward(3), sqrt(forward(1)^2 + forward(2)^2));
cam_rot = [0, pitch, yaw];
end
