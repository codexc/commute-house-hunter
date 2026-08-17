#!/usr/bin/env bash
# commute-house-hunter 一键安装脚本
# 用法: bash install.sh   （macOS / Linux）
set -euo pipefail

SKILL_NAME="commute-house-hunter"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_DIR="${HOME}/.workbuddy/skills/${SKILL_NAME}"
BEIKE_INSTALL_URL="https://raw.githubusercontent.com/LianjiaTech/beike-ai-platform/master/cli/releases/install.sh"

echo "==> [1/5] 安装 beike CLI（贝壳数据层）"
if command -v beike >/dev/null 2>&1; then
  echo "    已安装: $(beike --version 2>/dev/null | head -1 || echo 'beike')"
else
  echo "    未安装，从官方脚本安装..."
  curl -fsSL "${BEIKE_INSTALL_URL}" | bash
  if ! command -v beike >/dev/null 2>&1; then
    echo "    ⚠️ beike 安装完成但不在 PATH 中，请新开终端或手动加 PATH 后重试"
    exit 1
  fi
fi

echo "==> [2/5] 复制 skill 到 ${DEST_DIR}"
mkdir -p "${DEST_DIR}"
cp -R "${SRC_DIR}/SKILL.md" "${DEST_DIR}/SKILL.md"
cp -R "${SRC_DIR}/references" "${DEST_DIR}/references"
cp -R "${SRC_DIR}/scripts" "${DEST_DIR}/scripts"
echo "    已复制 SKILL.md + references/ + scripts/"

echo "==> [3/5] 检查 Python 与 requests"
PY=""
if command -v python3 >/dev/null 2>&1; then PY="python3"; fi
if [ -z "${PY}" ]; then
  echo "    ❌ 未找到 python3，请先安装 Python 3.10+"
  exit 1
fi
if "${PY}" -c "import requests" >/dev/null 2>&1; then
  echo "    ✅ python3 + requests 就绪"
else
  echo "    ⚠️ 缺少 requests，尝试安装..."
  "${PY}" -m pip install requests 2>/dev/null || "${PY}" -m pip install --user requests
  if "${PY}" -c "import requests" >/dev/null 2>&1; then
    echo "    ✅ requests 安装成功"
  else
    echo "    ❌ requests 安装失败，请手动执行: ${PY} -m pip install requests"
    exit 1
  fi
fi

echo "==> [4/5] 检查腾讯地图 Key"
if [ -f "${HOME}/.tencentmap/tempkey.json" ]; then
  echo "    ✅ 已检测到 Key 配置 (${HOME}/.tencentmap/tempkey.json)"
else
  echo "    ⚠️ 未检测到腾讯地图 Key。"
  echo "       首次使用时，AI 会引导你申请 AI 场景临时体验 Key（手机号+验证码，有效期 1 年，无需付费）。"
  echo "       流程见 ${DEST_DIR}/scripts/tempkey-guide.md"
fi

echo "==> [5/5] 验证 TmapClient 可导入"
if PYTHONPATH="${DEST_DIR}/scripts" "${PY}" -c "from tmap_client import TmapClient; print('    ✅ TmapClient OK')" 2>/dev/null; then
  :
else
  echo "    ⚠️ TmapClient 导入失败（通常缺依赖），安装完成后会在对话中自动重试"
fi

echo ""
echo "✅ 安装完成！skill 已就绪：${DEST_DIR}"
echo ""
echo "下一步："
echo "  1. 贝壳 Key：如果尚未配置，访问 https://building.ke.com/?action=get-key 获取，"
echo "     然后执行: beike auth <KEY> --save"
echo "  2. 腾讯地图 Key：在对话中告诉 AI 你要用通勤找房，AI 会引导你申请临时体验 Key"
echo "  3. 直接说需求，例如：\"我在西二旗上班，预算400万想买两居，通勤45分钟内\""
