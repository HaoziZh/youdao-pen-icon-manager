# 图标管家 · 有道词典笔桌面图标管理

给有道词典笔（词典笔 OS / miniapp 框架）用的一个极小工具：**在笔上直接开关第三方应用在桌面的图标显隐**，不用连电脑、不用记命令。

![screenshot](docs/screenshot.png)

## 它解决什么问题

官方应用商店（PStore）里每个应用都有「桌面 · 显示/隐藏」开关，但在 P5.1（Almond，sku `OVERHEAD_P51_SKU_CHN_PRO`）上：

- **隐藏**有效（写入 `props.addDesktop` 全 false）
- **显示**无效（解析不到平台键，注册表根本没被改写，界面却一直显示"桌面显示中"）
- 桌面只认 `packages.json` 里 `props.addDesktop` 的 **32 键对象形式**，布尔形式无效

于是图标一旦隐掉就回不来。这个项目直接改写注册表，并提供笔上 GUI。

## 组成

| 部分 | 说明 |
|---|---|
| `cli/penicon` + `cli/penicon.awk` | 纯 busybox sh + awk 的命令行工具，`list` / `hide` / `show` / `restart` |
| `src/` | miniapp 前端（Vue 2 + falcon-ui，Weex 渲染），960×266 一页 6 行，点应用名标记改动，右下角统一生效 |
| `deploy.sh` | 构建 → 安装 → 补原生模块 → 重启宿主 |

## 原理

桌面宿主启动时读 `/userdisk/miniapp/data/mini_app/pkg/packages.json`，看每个包记录里的：

```json
"props": { "addDesktop": { "almond_platform": false, "apollo_platform": false, ... } }
```

32 个平台键全 `false` 就是隐藏，否则显示（缺 `props` 视为显示）。改完必须让 **miniapp 宿主重启**才会重新读取，这就是「生效并重启」按钮存在的原因。

## 安装

需要 adb + root（`adb shell auth` 提权）。设备上的写操作全在 `/userdisk`，根分区只读。

```sh
# 1. 命令行工具
adb push cli/penicon /userdisk/bin/penicon
adb push cli/penicon.awk /userdisk/bin/penicon.awk
adb shell "chmod 755 /userdisk/bin/penicon"

# 2. 前端（在项目根目录）
bash deploy.sh
```

`deploy.sh` 会自动 build、`miniapp_cli install`、定位当前的 a/b 槽位、把 `bridge` 原生模块补进槽位、重启宿主。

### 关于 bridge.so

前端需要 `bridge` 模块（root shell + 文件读写）。它是**设备上现成应用自带的原生库**，不随本仓库分发——安装器也不接受随包自建的 `.so`。做法是从设备里已有的包里借一份：

```sh
adb pull /userdisk/miniapp/data/mini_app/pkg/8001782559140681/a/libs/libjsapi_bridge_1951242688.so payload/
```

（`8001782559140681` 是设备自带的 PStore / 学习计划包，路径随固件版本可能变化，`libs/` 下找 `libjsapi_bridge_*.so` 即可。）

## 用法

- 打开「图标管家」，`‹` `›` 翻页，点应用名切换标记（黄点表示待生效）
- 右下角「生效并重启 N 项」：批量写入后统一重启一次宿主（约 12 秒）
- 桌面本体和管理器自身在代码里列入黑名单，避免把自己隐藏掉

命令行同样可用：

```sh
/userdisk/bin/penicon list
/userdisk/bin/penicon hide 8001650599023931
PENICON_KEEP=1 /userdisk/bin/penicon show 数独    # 先不重启，改完再 penicon restart
```

## 限制 / 已知问题

- 只针对 P5.1（Almond）实测；其它机型平台键不同，逻辑在 `penicon.awk` 里，`BEGIN` 段是平台键表
- 每改一批都要重启宿主才生效（桌面没有热刷新入口）
- 需要 root 权限写入，属于自用工具，不是官方商店应用

## 许可

MIT
