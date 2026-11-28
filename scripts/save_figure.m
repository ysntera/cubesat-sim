function file_path = save_figure(fig, file_name)
%SAVE_FIGURE 図を results/ フォルダに PNG で保存する
%
%   file_path = save_figure(fig, "eclipse.png")
%
%   results/ は Git に入れないフォルダ（.gitignore）。スライドやチャットに貼るときに使う。

RESOLUTION_DPI = 150;

root_dir = fileparts(fileparts(mfilename("fullpath")));   % scripts/ の1つ上＝プロジェクトのルート
out_dir = fullfile(root_dir, "results");
if ~isfolder(out_dir)
    mkdir(out_dir);
end

file_path = fullfile(out_dir, file_name);
try
    exportgraphics(fig, file_path, "Resolution", RESOLUTION_DPI, "BackgroundColor", "white");
catch err
    error('save_figure:export_failed', '図を保存できませんでした（%s）：%s', file_path, err.message);
end
end
