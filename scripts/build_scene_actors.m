function actors = build_scene_actors(world, root_actor, params)
%BUILD_SCENE_ACTORS 3D 表示（Unreal Engine）に置く物体をまとめて作る
%
%   actors = build_scene_actors(world, root_actor, params)
%
%   入力
%     world      : sim3d.World（3D の世界）
%     root_actor : 親にする物体（Simulink の Simulation 3D Actor ブロックでは、ブロック自身の Actor）
%     params     : init_params の設定値（軌道の輪の大きさ・向きに使う）
%   出力
%     actors : 作った物体を名前で引ける構造体（Earth, GroundStation, SunLight, SunMarker,
%              Satellite, OrbitRing）
%
%   作る物体（名前は Simulink のブロックの入力端子 "名前.プロパティ" と対応する）
%     Earth         : 地球（NASA Blue Marble の画像を巻いた球）
%     GroundStation : 地上局の印（小さな球）
%     SunLight      : 太陽の光（平行光）。地球に昼と夜ができる
%     SunMarker     : 太陽の方向の印（黄色の球）
%     OrbitRing     : 軌道の輪（最初の位置・速度から作る細い輪）
%     Satellite     : 3U CubeSat（本体＋展開パネル4枚）。実際の約 150 万倍に拡大して表示
%
%   長さの単位は 1 = 1000 km。座標の決まりは sim3d_fields_from_state.m を参照。
%   Simulink のブロックとも、動画の書き出し（make_video.m）とも共通で使う。

METERS_PER_UNIT = 1e6;
SAT_LENGTH = 0.51;                 % 衛星本体の長さ（34 cm × 150 万倍 ≒ 510 km）
SAT_WIDTH  = 0.15;                 % 衛星本体の幅（10 cm × 150 万倍）
PANEL_LENGTH = 0.48;               % 展開パネルの長さ
PANEL_WIDTH  = 0.42;               % 展開パネルの幅
PANEL_THICK  = 0.01;
RING_TUBE_RADIUS = 0.015;          % 軌道の輪の太さ
GS_MARKER_DIAMETER = 0.3;
SUN_MARKER_DIAMETER = 1.6;
SUN_INTENSITY = 12;                % 太陽の光の強さ（見た目で決めた値）
% 動かす物体は「Movable（動く）」にしておく。既定の「Static（動かない）」のままだと、
% シミュレーション中に位置や向きを変えても画面に反映されない
MOVABLE = sim3d.utils.MobilityTypes.Movable;

root_dir = fileparts(fileparts(mfilename("fullpath")));
texture_file = fullfile(root_dir, "assets", "earth_blue_marble_2048.jpg");
if ~isfile(texture_file)
    error('build_scene_actors:no_texture', '地球の画像が見つかりません：%s', texture_file);
end

% ---- 地球 ----
earth_diameter = 2 * params.const.re / METERS_PER_UNIT;
actors.Earth = sim3d.Actor('ActorName', 'Earth');
createShape(actors.Earth, 'sphere', [earth_diameter, earth_diameter, earth_diameter]);
actors.Earth.Texture = char(texture_file);
actors.Earth.Color = [1 1 1];
% つや（光の反射）を消す。残すと太陽の光が白い点になって地上が見えにくい
actors.Earth.Shininess = 0;
actors.Earth.Specular = 0;
actors.Earth.Metallic = 0;
actors.Earth.Mobility = MOVABLE;
add(world, actors.Earth, root_actor);

% ---- 地上局の印 ----
actors.GroundStation = sim3d.Actor('ActorName', 'GroundStation');
createShape(actors.GroundStation, 'sphere', GS_MARKER_DIAMETER * [1 1 1]);
actors.GroundStation.Color = [0.96 0.45 0.19];
actors.GroundStation.Mobility = MOVABLE;
add(world, actors.GroundStation, root_actor);

% ---- 太陽の光と印 ----
actors.SunLight = sim3d.Light('ActorName', 'SunLight', 'LightType', 'DirectionalLight');
actors.SunLight.Intensity = SUN_INTENSITY;
actors.SunLight.Mobility = MOVABLE;
add(world, actors.SunLight, root_actor);

actors.SunMarker = sim3d.Actor('ActorName', 'SunMarker');
createShape(actors.SunMarker, 'sphere', SUN_MARKER_DIAMETER * [1 1 1]);
actors.SunMarker.Color = [1.0 0.85 0.3];
actors.SunMarker.Mobility = MOVABLE;
add(world, actors.SunMarker, root_actor);

% ---- 軌道の輪：最初の位置・速度から、軌道面の中の円を細い管（トーラス）で作る ----
[ring_vertices, ring_faces, ring_normals] = make_orbit_ring_mesh(params, RING_TUBE_RADIUS);
actors.OrbitRing = sim3d.Actor('ActorName', 'OrbitRing');
createMesh(actors.OrbitRing, ring_vertices, ring_normals, ring_faces);
actors.OrbitRing.Color = [0.15 0.49 0.88];
add(world, actors.OrbitRing, root_actor);

% ---- 衛星：本体（長手方向が物体の x 軸）＋展開パネル4枚（本体の子にして一緒に動かす）----
actors.Satellite = sim3d.Actor('ActorName', 'Satellite');
createShape(actors.Satellite, 'box', [SAT_LENGTH, SAT_WIDTH, SAT_WIDTH]);
actors.Satellite.Color = [0.95 0.78 0.30];
actors.Satellite.Mobility = MOVABLE;
actors.Satellite.Translation = (params.orbit.r0_eci .* [1; -1; 1])' / METERS_PER_UNIT;
add(world, actors.Satellite, root_actor);

panel_offset = (SAT_WIDTH + PANEL_WIDTH) / 2;
panel_specs = { ...
    [0,  panel_offset, 0], [PANEL_LENGTH, PANEL_WIDTH, PANEL_THICK]; ...
    [0, -panel_offset, 0], [PANEL_LENGTH, PANEL_WIDTH, PANEL_THICK]; ...
    [0, 0,  panel_offset], [PANEL_LENGTH, PANEL_THICK, PANEL_WIDTH]; ...
    [0, 0, -panel_offset], [PANEL_LENGTH, PANEL_THICK, PANEL_WIDTH]};
for k = 1:size(panel_specs, 1)
    panel = sim3d.Actor('ActorName', sprintf('Panel%d', k));
    createShape(panel, 'box', panel_specs{k, 2});
    panel.Translation = panel_specs{k, 1};
    panel.Color = [0.10 0.20 0.55];
    panel.Mobility = MOVABLE;
    add(world, panel, actors.Satellite);
end
end

% ---- 補助関数 ----
function [vertices, faces, normals] = make_orbit_ring_mesh(params, tube_radius)
% 軌道の円に沿った細い管（トーラス）の三角形メッシュを作る（3D 表示の座標）
NUM_RING = 180;      % 円周方向の分割数
NUM_TUBE = 6;        % 管の断面の分割数
METERS_PER_UNIT = 1e6;

r0 = params.orbit.r0_eci;  v0 = params.orbit.v0_eci;
ring_radius = norm(r0) / METERS_PER_UNIT;
p_hat = r0 / norm(r0);                         % 軌道面の中の1つ目の向き
h_hat = cross(r0, v0); h_hat = h_hat / norm(h_hat);
q_hat = cross(h_hat, p_hat);                   % 軌道面の中の2つ目の向き

to_3d = @(v) [v(1, :); -v(2, :); v(3, :)];     % ECI → 3D 表示（y を反転）
ring_angles = (0:NUM_RING - 1) * 2 * pi / NUM_RING;
tube_angles = (0:NUM_TUBE - 1) * 2 * pi / NUM_TUBE;

vertices = zeros(NUM_RING * NUM_TUBE, 3);
normals  = zeros(NUM_RING * NUM_TUBE, 3);
for i = 1:NUM_RING
    radial = cos(ring_angles(i)) * p_hat + sin(ring_angles(i)) * q_hat;   % 輪の中心から外向き
    center = ring_radius * radial;
    for j = 1:NUM_TUBE
        normal_eci = cos(tube_angles(j)) * radial + sin(tube_angles(j)) * h_hat;
        idx = (i - 1) * NUM_TUBE + j;
        vertices(idx, :) = to_3d(center + tube_radius * normal_eci)';
        normals(idx, :)  = to_3d(normal_eci)';
    end
end

faces = zeros(NUM_RING * NUM_TUBE * 2, 3);
count = 0;
for i = 0:NUM_RING - 1
    i_next = mod(i + 1, NUM_RING);
    for j = 0:NUM_TUBE - 1
        j_next = mod(j + 1, NUM_TUBE);
        a = i * NUM_TUBE + j;       b = i_next * NUM_TUBE + j;
        c = i_next * NUM_TUBE + j_next;  d = i * NUM_TUBE + j_next;
        faces(count + 1, :) = [a, b, c];
        faces(count + 2, :) = [a, c, d];
        count = count + 2;
    end
end
% 頂点番号：sim3d の createMesh は 0 始まり
end
