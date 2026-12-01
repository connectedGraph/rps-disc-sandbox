#!/usr/bin/env bash
# 幂等安装：为 rps-disc-sandbox 生成本地启动脚本与桌面入口。
# 纯静态单文件，没有构建步骤，不做任何网络请求。
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENTRY="$HERE/index.html"
BIN_DIR="${HOME}/.local/bin"
DESKTOP_DIR="${HOME}/.local/share/applications"

[ -f "$ENTRY" ] || { echo "缺少 index.html：$ENTRY" >&2; exit 1; }

echo "==> 1/3 检查入口文件"
grep -q 'id="c"' "$ENTRY" || { echo "index.html 结构不对（找不到 canvas）" >&2; exit 1; }
echo "    OK  $(wc -c <"$ENTRY") 字节"

echo "==> 2/3 命令行启动器 → $BIN_DIR/rps-disc"
mkdir -p "$BIN_DIR"
cat > "$BIN_DIR/rps-disc" <<EOF
#!/usr/bin/env bash
# 用默认浏览器打开 rps-disc-sandbox。参数透传给 URL 查询串，例如：
#   rps-disc thermal=1200 separate=200
set -euo pipefail
url="file://$ENTRY"
if [ \$# -gt 0 ]; then
  qs="\$(IFS='&'; echo "\$*")"
  url="\${url}?\${qs}"
fi
exec xdg-open "\$url"
EOF
chmod +x "$BIN_DIR/rps-disc"
echo "    用法：rps-disc [key=value ...]"

echo "==> 3/3 桌面入口 → $DESKTOP_DIR/rps-disc-sandbox.desktop"
mkdir -p "$DESKTOP_DIR"
cat > "$DESKTOP_DIR/rps-disc-sandbox.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Rock Paper Scissors 圆盘沙盒
Comment=石头剪刀布物理沙盒
Exec=${BIN_DIR}/rps-disc
Terminal=false
Categories=Game;
EOF

echo "完成。直接打开：$ENTRY"
