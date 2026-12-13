#!/bin/sh
# 一键构建并部署「图标管家」到词典笔
# 用法: bash deploy.sh  (版本号在 package.json 里改)
set -e
cd "$(dirname "$0")"
export PATH="/d/pen-dev/node-v16.20.2-win-x64:$PATH"

APPID=$(node -p "require('./package.json').appid")
VER=$(node -p "require('./package.json').version")
AMR="$APPID.$(echo $VER | tr '.' '_').amr"

echo "== build $APPID $VER"
node ../env/node_modules/aiot-vue-cli/src/cli.js -q -p 2>&1 | grep -E 'ERROR|构建成功|打包成功'

echo "== install $AMR"
adb push "$AMR" /userdisk/icontool.amr >/dev/null
adb shell "miniapp_cli install /userdisk/icontool.amr"

echo "== 定位活跃槽并补 bridge.so"
SLOT=$(adb shell "grep -o '\"appid\": \"$APPID\".\{0,200\}' /userdisk/miniapp/data/mini_app/pkg/packages.json | grep -o 'pkg/$APPID/[ab]/'" | tr -d '\r' | head -1)
echo "   slot=$SLOT"
adb push ./payload/libjsapi_bridge_1951242688.so /userdisk/bridge_tmp >/dev/null
adb shell "mkdir -p /userdisk/miniapp/data/mini_app/$SLOT/libs && cp /userdisk/bridge_tmp /userdisk/miniapp/data/mini_app/$SLOT/libs/libjsapi_bridge_1951242688.so && chmod 644 /userdisk/miniapp/data/mini_app/$SLOT/libs/*.so && rm -f /userdisk/bridge_tmp"

echo "== 重启宿主"
adb shell "kill -9 \$(pidof miniapp)" || true
sleep 15
adb shell "miniapp_cli start $APPID index"
echo "done"
