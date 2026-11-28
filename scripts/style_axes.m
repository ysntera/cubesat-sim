function style_axes(ax)
%STYLE_AXES グラフの軸を、見やすく目立たない形にそろえる
%
%   style_axes(ax)
%
%   データ（線・棒）が主役になるよう、軸・補助線・文字の色を控えめにする。

colors = viz_colors();
FONT_SIZE = 11;

ax.FontSize = FONT_SIZE;
ax.Color = 'w';
ax.XColor = colors.text_secondary;
ax.YColor = colors.text_secondary;
ax.Title.Color = colors.text_primary;
ax.Title.FontWeight = 'bold';
ax.GridColor = colors.grid;
ax.GridAlpha = 1;
ax.Box = 'off';
ax.TickDir = 'out';
ax.YGrid = 'on';
ax.XGrid = 'off';
end
