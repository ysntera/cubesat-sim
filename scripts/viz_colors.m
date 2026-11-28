function colors = viz_colors()
%VIZ_COLORS グラフで使う色をまとめて返す（すべてのグラフで同じ色の決まりにするため）
%
%   colors = viz_colors()
%
%   色の決まり
%     ・系列（線・棒）の色は、series(1,:) → series(2,:) → series(3,:) の順に使う。
%       この3色は、色覚の多様性（色の見え方の違い）があっても見分けやすいことを確かめた組み合わせ
%     ・文字・軸は黒〜灰色。線の色で文字を書かない
%     ・しきい値などの「参考の線」は灰色の破線

hex_to_rgb = @(hex) sscanf(hex(2:end), '%2x%2x%2x', [1 3]) / 255;

colors.series = [hex_to_rgb('#257de0');    % 1：青
                 hex_to_rgb('#f47230');    % 2：オレンジ
                 hex_to_rgb('#00b894')];   % 3：青緑
colors.text_primary   = hex_to_rgb('#191919');   % タイトル・値
colors.text_secondary = hex_to_rgb('#666666');   % 軸ラベル・目盛り
colors.grid           = hex_to_rgb('#d9d9d9');   % 補助線（目立たせない）
colors.reference      = hex_to_rgb('#8c8c8c');   % しきい値などの参考線
colors.night_fill     = hex_to_rgb('#e6e6e6');   % 日陰の区間の塗り
end
