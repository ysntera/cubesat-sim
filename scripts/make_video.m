function video_file = make_video(results, options)
%MAKE_VIDEO シミュレーション結果を 3D で再生し、mp4 の動画にする（設計書 6.5節）
%
%   video_file = make_video(results)                             % 最初の 3 時間分
%   video_file = make_video(results, "duration_hours", 24, "step_s", 60)
%
%   入力
%     results        : run_orbit_sim の結果
%     start_hours    : 動画にする最初の時刻 [時間]
%     duration_hours : 動画にする長さ [時間]（シミュレーションの時間）
%     step_s         : 1コマあたりのシミュレーション時間 [s]（ログの間隔の倍数にする）
%     fps            : 動画の1秒あたりのコマ数
%     file_name      : 保存するファイル名（results/ フォルダに保存）
%   出力
%     video_file : 保存した動画のファイルのパス
%
%   画面の作り
%     ・全体ビュー（1280×720）を大きく表示し、右下に近接ビューを小さくはめ込む
%     ・左上に、日時・日照/日陰・地上局から見えるか、を文字で重ねる（Computer Vision Toolbox の
%       insertText を使う。ない環境では文字なしで書き出す）
%   例：step_s = 20、fps = 30 なら、動画の1秒＝シミュレーションの 600 秒（10 分）
%
%   Simulink を動かさずに、記録した結果だけで作る（render_scene.m）。

arguments
    results (1,1) struct
    options.start_hours (1,1) double {mustBeNonnegative} = 0
    options.duration_hours (1,1) double {mustBePositive} = 3
    options.step_s (1,1) double {mustBePositive} = 20
    options.fps (1,1) double {mustBePositive} = 30
    options.file_name (1,1) string = "cubesat_orbit.mp4"
end

SECONDS_PER_HOUR = 3600;
MAIN_SIZE = [720 1280];                % 全体ビューの大きさ [縦 横]
INSET_SIZE = [270 480];                % 近接ビューの大きさ [縦 横]
INSET_MARGIN = 16;                     % はめ込む位置の、画面の端からの余白
INSET_BORDER = 3;                      % はめ込み画面の白い枠の太さ

% 動画にする時刻の番号を決める
log_interval = results.time_s(2) - results.time_s(1);
stride = max(1, round(options.step_s / log_interval));
start_s = options.start_hours * SECONDS_PER_HOUR;
end_s = start_s + options.duration_hours * SECONDS_PER_HOUR;
frame_indices = find(results.time_s >= start_s & results.time_s <= end_s);
frame_indices = frame_indices(1:stride:end)';
if isempty(frame_indices)
    error('make_video:no_frames', '指定した時間（%.1f〜%.1f 時間）にシミュレーション結果がありません。', ...
        options.start_hours, options.start_hours + options.duration_hours);
end

% 保存先
root_dir = fileparts(fileparts(mfilename("fullpath")));
out_dir = fullfile(root_dir, "results");
if ~isfolder(out_dir), mkdir(out_dir); end
video_file = fullfile(out_dir, options.file_name);

writer = VideoWriter(video_file, 'MPEG-4');
writer.FrameRate = options.fps;
writer.Quality = 90;
open(writer);
close_writer = onCleanup(@() close(writer));

can_draw_text = license('test', 'Video_and_Image_Blockset') && exist('insertText', 'file') > 0;
font_name = pick_japanese_font();
if ~can_draw_text
    fprintf('Computer Vision Toolbox がないので、文字を重ねずに書き出します。\n');
end

num_frames = numel(frame_indices);
fprintf('%d コマを書き出します（%.0f 秒の動画）...\n', num_frames, num_frames / options.fps);
frame_count = 0;

    function write_frame(images, idx)
        % 1コマ分の画像を組み合わせ、文字を重ねて動画に書く
        main_img = images{1};
        inset = images{2};
        % 近接ビューを白い枠つきで右下にはめ込む
        framed = 255 * ones(size(inset) + [2 * INSET_BORDER, 2 * INSET_BORDER, 0], 'uint8');
        framed(INSET_BORDER + (1:size(inset, 1)), INSET_BORDER + (1:size(inset, 2)), :) = inset;
        rows = size(main_img, 1) - INSET_MARGIN - size(framed, 1) + (1:size(framed, 1));
        cols = size(main_img, 2) - INSET_MARGIN - size(framed, 2) + (1:size(framed, 2));
        main_img(rows, cols, :) = framed;
        if can_draw_text
            main_img = draw_labels(main_img, results, idx, font_name, rows(1), cols(1));
        end
        writeVideo(writer, main_img);
        frame_count = frame_count + 1;
    end

render_scene(results, frame_indices, @write_frame, ...
    "views", ["overview", "close"], "image_sizes", {MAIN_SIZE, INSET_SIZE});
fprintf('動画を保存しました（%d コマ）：%s\n', frame_count, video_file);
end

% ---- 補助関数 ----
function img = draw_labels(img, results, idx, font_name, inset_top, inset_left)
% 左上に日時と状態、近接ビューの上に説明、下に注意書きを重ねる
FONT_SIZE = 26;
SMALL_FONT_SIZE = 18;
TEXT_MARGIN = 16;
BOX_OPACITY = 0.55;
params = results.params;

when = epoch_datetime(params, results.time_s(idx));
when.Format = 'yyyy-MM-dd HH:mm';
if results.in_sunlight(idx) > 0.5
    light_text = '日照';
else
    light_text = '日陰（地球の影）';
end
if results.is_visible(idx) > 0.5
    gs_text = '地上局から見える';
else
    gs_text = '地上局から見えない';
end
status = sprintf('%s UTC\n%s\n%s（仰角 %.0f°）', char(when), light_text, gs_text, rad2deg(results.elevation(idx)));

img = insertText(img, [TEXT_MARGIN, TEXT_MARGIN], status, 'Font', font_name, 'FontSize', FONT_SIZE, ...
    'TextColor', 'white', 'BoxColor', 'black', 'BoxOpacity', BOX_OPACITY);
img = insertText(img, [inset_left, inset_top - 2 * SMALL_FONT_SIZE], '近接ビュー', 'Font', font_name, ...
    'FontSize', SMALL_FONT_SIZE, 'TextColor', 'white', 'BoxColor', 'black', 'BoxOpacity', BOX_OPACITY);
note = sprintf('衛星は見やすいように約 150 万倍に拡大して表示。高度 %.0f km の太陽同期軌道', ...
    params.orbit.altitude_m / params.const.meters_per_km);
img = insertText(img, [TEXT_MARGIN, size(img, 1) - TEXT_MARGIN - 2 * SMALL_FONT_SIZE], note, ...
    'Font', font_name, 'FontSize', SMALL_FONT_SIZE, 'TextColor', 'white', 'BoxColor', 'black', ...
    'BoxOpacity', BOX_OPACITY);
end

function font_name = pick_japanese_font()
% 日本語を表示できるフォントを、PC に入っているものから選ぶ
CANDIDATES = ["Yu Gothic UI", "Yu Gothic", "Meiryo", "MS Gothic", "Noto Sans CJK JP", "Hiragino Sans"];
font_name = 'Arial Unicode';
try
    available = string(listTrueTypeFonts);
    hit = CANDIDATES(ismember(CANDIDATES, available));
    if ~isempty(hit)
        font_name = char(hit(1));
    end
catch
end
end
