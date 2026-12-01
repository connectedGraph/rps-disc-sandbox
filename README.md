# rps-disc-sandbox

石头剪刀布圆盘物理沙盒 —— 零依赖单文件网页。

<p align="center">
  <img src="assets/preview.png" alt="预览" width="820" />
</p>

## 这是什么

一个圆盘里同时跑着几百个石头 / 布 / 剪刀。任意两个不同类相撞，
输的一方按概率变成赢的一方并弹开。看着三类此消彼长、成团、迁徙，
最后总是处在一个动态平衡里 —— 就是那种「oddly satisfying」的画面。

灵感来自 YouTube Shorts 账号 **Oddly Physics**（`@OddlyPhysicsLab`），
该账号只发短片、不公开源码。这里的实现是根据画面行为独立写的，
不是对某个具体游戏的重建，也没有使用任何第三方素材。

## 直接玩

```bash
xdg-open index.html     # 或双击
```

装过 `install.sh` 之后可以直接：

```bash
rps-disc                                  # 打开
rps-disc thermal=1200 separate=200        # 带参数打开
```

桌面菜单里也会出现「Rock Paper Scissors 圆盘沙盒」。

## 操作

| 输入 | 行为 |
| --- | --- |
| 点击盘内 | 放置一个当前选中的物体 |
| 按住拖动再松手 | 沿拖动方向甩出 3 个 |
| `1` `2` `3` | 切换 石头 / 布 / 剪刀 |
| `W` | 开关圆盘边界；关掉后物体可以溢出到盘外 |
| `空格` | 暂停 / 继续 |
| `R` | 重开，并切到下一个 Stage 名 |

底部三条色带是三类实时占比，数字在转化时会跳动一下。

## 实现要点

单文件、零依赖，全部逻辑在 `index.html` 里的一个 IIFE 中：

- **渲染**：Canvas 2D，`devicePixelRatio` 上限 2。三个物体都是矢量手绘 ——
  石头是按种子生成的 8 边形加面片高光和投影，布是带折角与文字线的纸片，
  剪刀是两片刀身 + 橙色手柄环 + 中轴，各自带旋转和落地阴影。
- **空间索引**：`Map` 做均匀网格散列，格子边长 128px（必须 ≥ 感知半径，
  才能靠 3×3 邻域覆盖整个感知圈）。
- **积分**：固定步长 1/60，累加器最多补 5 步，避免切回标签页时炸帧。
- **数量与尺寸自适应**：圆盘半径由视口和上下 HUD 留白算出，
  目标填充率 22%，所以手机窄屏和宽屏都不会挤爆或太空。

## 调参（`index.html` 里的 `CFG`）

这些值不是凭感觉定的。初版 5 秒内就会让全盘变成同一种，于是写了一个
Node 同构模拟器扫了 400+ 组参数，才定位到下面这两个真正的坑：

| 参数 | 值 | 作用 |
| --- | --- | --- |
| `chase` | 20 | 朝猎物加速 |
| `flee` | 60 | 远离天敌，比追击更强，否则会被瞬间吃光 |
| `separate` | 170 | 异类互斥，防止混成一坨后连锁雪崩 |
| `thermal` | 900 | 每帧随机冲量 |
| `cooldown` | 0.35 | 转化后的免疫时间 |
| `pConvert` | 0.85 | 接触时转化概率 |

任意项都可以用 URL 查询串临时覆盖，方便调手感：

```
index.html?thermal=1200&separate=200&flee=90
```

### 两个踩过的坑

1. **连锁雪崩**：转化后如果两个物体仍然重叠，下一帧会立刻再次判定转化，
   几秒内整盘变成同一类。必须分离到 `(r1 + r2) * 1.08`，
   原来用 0.9 倍就是「5 秒全盘统一」的元凶。
2. **静止晶格**：强互斥 + 阻尼会让粒子挤成一块后彻底不动，画面冻结成静态图。
   必须保留一个热扰动源（`thermal`）。这也是为什么调「更有秩序」的参数
   反而更容易出问题。

## 目录

```
index.html              全部实现
assets/preview.png      预览截图
install.sh              幂等安装：命令行启动器 + 桌面入口
```

## 同类开源项目

| 项目 | 栈 | 说明 |
| --- | --- | --- |
| [orosmatthew/rock-paper-scissors](https://github.com/orosmatthew/rock-paper-scissors) | C++20 + Raylib | MIT，31★，有 Emscripten 网页版，质感最接近参考视频 |
| [lewdev/rock-paper-scissors-battle](https://github.com/lewdev/rock-paper-scissors-battle) | 纯 JS | MIT，含蜥蜴-史波克等多种规则集，规则表写得很干净 |
| [jjaju/rock-paper-scissors](https://github.com/jjaju/rock-paper-scissors) | p5.js | 手绘风，有在线 demo |
| [vishal2376/rps-simulator](https://github.com/vishal2376/rps-simulator) | Kotlin Multiplatform | 向量物理 + Compose UI，Android/Desktop/Web |
| [codebysnorlax/RPC-Live](https://github.com/codebysnorlax/RPC-Live) | React + Matter.js | 粒子特效与实时统计做得比较完整 |
| [asweigart/rpsarena](https://github.com/asweigart/rpsarena) | Python | `pip install rpsarena`，最省事的本地版 |
| [b001io/rock-paper-scissors-simulation](https://github.com/b001io/rock-paper-scissors-simulation) | Python | 43★，纯粒子模拟，适合看算法本身 |
| [frgoe003/LivingRPS](https://github.com/frgoe003/LivingRPS) | 纯 JS | 有 GitHub Pages demo，可调吸引/排斥参数 |
