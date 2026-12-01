# Rock Paper Scissors — 圆盘物理沙盒

**▶ 在线试玩：https://connectedgraph.github.io/rps-disc-sandbox/**

<p align="center">
  <a href="https://connectedgraph.github.io/rps-disc-sandbox/">
    <img src="assets/preview.png" alt="预览：圆盘里互相转化的石头、布、剪刀" width="820" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/依赖-零个-brightgreen" alt="零依赖" />
  <img src="https://img.shields.io/badge/代码-单文件%20Canvas-blue" alt="单文件" />
  <img src="https://img.shields.io/badge/移动端-可玩-orange" alt="移动端可玩" />
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT" />
</p>

一个圆盘里同时跑着几百个石头、布、剪刀。任意两个不同类相撞，输的一方按概率变成赢的一方并弹开。
看着三类此消彼长、成团、迁徙 —— 而且**永远不会分出胜负**。

---

## 为什么它不会结束

这大概是这个项目里唯一有点意思的部分。

朴素的石头剪刀布粒子模拟几乎总会在几十秒内变成清一色：
某一类恰好领先一点，吃掉对手后数量更多，于是吃得更快，正反馈一路滚成雪崩。
我在实现里踩了两个具体的坑，都在 [调参](#两个必须记住的坑) 里写了。

现在的参数下，200 秒内三类始终共存，占比在 `41/37/46 → 16/50/58 → 7/49/68` 之间来回摇，
总有一方显得要赢，但总也赢不了。这个不稳定性正是画面好看的原因。

## 玩

```bash
git clone https://github.com/connectedGraph/rps-disc-sandbox.git
cd rps-disc-sandbox
xdg-open index.html        # macOS: open index.html
```

零依赖、无构建、不上传任何数据，直接开文件就行。

也可以跑 `./install.sh`，它会装一个 `rps-disc` 命令和桌面菜单项：

```bash
rps-disc                              # 打开
rps-disc thermal=1200 separate=200    # 带参数打开，实时调手感
```

### 操作

| 输入 | 行为 |
| --- | --- |
| 点击盘内 | 放置一个当前选中的物体 |
| 按住拖动再松手 | 沿拖动方向甩出 3 个 |
| `1` `2` `3` | 切换 石头 / 布 / 剪刀 |
| `W` | 开关圆盘边界；关掉后物体可以溢出到盘外 |
| `空格` | 暂停 / 继续 |
| `R` | 重开，并切到下一个 Stage 名 |

底部三条色带是三类实时占比，计数在转化时会跳动一下。手机上直接能玩，无需缩放。

## 实现

单文件、零依赖，全部逻辑在 `index.html` 里的一个 IIFE 中。

- **渲染** — Canvas 2D，`devicePixelRatio` 上限 2 保证高分屏清晰又不至于掉帧。
  三个物体都是矢量手绘：石头是按种子生成的 8 边形，带面片高光和投影；
  布是带折角与文字线的纸片；剪刀是两片刀身 + 橙色手柄环 + 中轴。各自带慢速自转和落地阴影。
- **空间索引** — `Map` 做均匀网格散列。格子边长 128px，必须 **≥ 感知半径**，
  才能靠 3×3 邻域覆盖整个感知圈；这一步写错的话远处目标会被静默漏掉。
- **积分** — 固定步长 1/60，累加器最多补 5 步。切回标签页时不会因为 `dt` 巨大而炸掉整个盘。
- **自适应** — 圆盘半径由视口和上下 HUD 留白算出，目标填充率 22%，
  所以手机窄屏和宽屏都不会挤爆或太空。

### 每帧在算三件事

1. **感知与转向** — 在感知半径内找最近的猎物和最近的天敌，朝前者加速、背离后者。
   `flee` 故意比 `chase` 强，否则猎物种群会被瞬间清空。
2. **异类互斥** — 相邻的异类互相推开。少了这一项，不同类会混成一坨，
   任何一次转化都会连锁触发，盘面几秒内统一。
3. **热扰动** — 每帧给每个物体一点随机冲量。这不是装饰，是必需品：
   没有它，互斥+阻尼会让粒子挤成一块静止的晶格，画面彻底冻结。

## 两个必须记住的坑

调这个模拟花的时间比写它多。初版 5 秒内全盘变成同一种，我写了个 Node 同构模拟器
扫了 400+ 组参数才定位到问题：

**坑一 · 连锁雪崩。** 转化发生时，如果两个物体仍然重叠，下一帧会立刻再次判定转化，
于是一次碰撞沿接触链传遍整盘。修正方法是把双方分离到 `(r1 + r2) * 1.08`。
原来用的是 0.9 倍 —— 看起来只差一点，实际就是「5 秒全盘统一」的元凶。

**坑二 · 静止晶格。** 把参数往「更有秩序」的方向调，比如加强互斥、加大阻尼，
画面确实更整齐了，但粒子会挤成一块后彻底不动，变成一张静态图。
必须保留一个热扰动源来对抗这一点。这条教训很反直觉：**追求秩序会杀死画面**。

## 调参

`index.html` 顶部的 `CFG` 对象，任意项都能用 URL 查询串临时覆盖：

```
https://connectedgraph.github.io/rps-disc-sandbox/?thermal=1200&separate=200&flee=90
```

| 参数 | 默认 | 作用 |
| --- | --- | --- |
| `chase` | 20 | 朝猎物加速 |
| `flee` | 60 | 远离天敌，比追击更强 |
| `separate` | 170 | 异类互斥，防止连锁雪崩 |
| `thermal` | 900 | 每帧随机冲量，防止冻结 |
| `cooldown` | 0.35 | 转化后的免疫时间（秒） |
| `pConvert` | 0.85 | 接触时转化的概率 |
| `restitution` | 0.88 | 碰撞弹性 |
| `maxSpeed` | 130 | 速度上限 |

调坏了没关系，`R` 重置，或者直接去掉查询串。

## 出处

画面灵感来自 YouTube Shorts 账号 **Oddly Physics**（`@OddlyPhysicsLab`），
它专门发 "oddly satisfying physics simulation" 短片。该账号不公开源码，
GitHub 上也没有对应仓库，所以这里的实现是根据画面行为独立写的，
没有使用任何第三方素材，也不是对某个具体游戏的重建。

如果你想要别的实现路线，这些开源项目值得看：

| 项目 | 栈 | 说明 |
| --- | --- | --- |
| [orosmatthew/rock-paper-scissors](https://github.com/orosmatthew/rock-paper-scissors) | C++20 + Raylib | MIT，31★，有 Emscripten 网页版，质感最接近参考视频 |
| [lewdev/rock-paper-scissors-battle](https://github.com/lewdev/rock-paper-scissors-battle) | 纯 JS | MIT，含蜥蜴-史波克等多种规则集，规则表写得很干净 |
| [jjaju/rock-paper-scissors](https://github.com/jjaju/rock-paper-scissors) | p5.js | 手绘风，有在线 demo |
| [vishal2376/rps-simulator](https://github.com/vishal2376/rps-simulator) | Kotlin Multiplatform | 向量物理 + Compose UI，Android/Desktop/Web |
| [codebysnorlax/RPC-Live](https://github.com/codebysnorlax/RPC-Live) | React + Matter.js | 粒子特效与实时统计做得比较完整 |
| [asweigart/rpsarena](https://github.com/asweigart/rpsarena) | Python | `pip install rpsarena`，最省事的本地版 |
| [b001io/rock-paper-scissors-simulation](https://github.com/b001io/rock-paper-scissors-simulation) | Python | 43★，纯粒子模拟，适合直接读算法 |
| [frgoe003/LivingRPS](https://github.com/frgoe003/LivingRPS) | 纯 JS | 有 Pages demo，可调吸引/排斥参数 |

## 目录

```
index.html              全部实现（渲染 + 物理 + UI）
assets/preview.png      预览截图
install.sh              幂等安装：命令行启动器 + 桌面菜单项
```

## License

[MIT](LICENSE)
