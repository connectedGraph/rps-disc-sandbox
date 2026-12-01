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
每个单位只会做一件很笨的事：找最近的猎物和最近的天敌，哪个更近就听哪个 ——
猎物近了扑上去，天敌近了掉头就跑。三类加起来却形成了永远打不完的拉锯战。

---

## 为什么它不会结束

这大概是这个项目里唯一有点意思的部分。

朴素的石头剪刀布粒子模拟几乎总会在几十秒内变成清一色：
某一类恰好领先一点，吃掉对手后数量更多，于是吃得更快，正反馈一路滚成雪崩。
我在实现里踩了三个具体的坑，都在 [三个必须记住的坑](#三个必须记住的坑) 里写了。

现在的参数下，300 秒内三类始终共存，占比一路剧烈摇摆 —— 跑几次能看到
`37/36/51 → 2/104/18 → 92/18/14 → 44/4/76` 这样的轨迹。总有一方显得要赢，
但总也赢不了。这个不稳定性正是画面好看的原因，也是三类会一块块地迁徙、蚕食的原因。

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
rps-disc fleeSpeed=160                # 带参数打开，实时调手感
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

### 移动策略：贪心，只认最近的两个邻居

每个单位每帧只做一次二选一，不叠加、不求加权和：

1. 在感知半径内找出**最近的猎物**（我吃得掉的，`BEATS[me] === them`）
   和**最近的天敌**（吃得掉我的，`BEATS[them] === me`）。
2. 比较这两个距离。**哪个更近就听哪个** —— 天敌更近（或不比猎物远）就朝反方向逃，
   猎物更近就奔过去。
3. 目标方向用 `inertia` 做插值后再积分，所以转向是"慢慢掰过来的"，不是瞬移。

这条规则里两个速度要分开给，而且**逃跑必须比追捕快得多**（`fleeSpeed` ≈ 2×`preySpeed`）。
两边一样快或者追击更快时，猎物连逃都逃不掉，种群会一边倒地被吃干净。

| 参数 | 值 | 为什么是这个值 |
| --- | --- | --- |
| `preySpeed` | 55 | 追捕慢，接触需要时间，才有"追与被追"的观感 |
| `fleeSpeed` | 110 | 约为猎物两倍。逃得掉，种群才可能维持平衡 |
| `sense` | 110 | 感知半径，约等于 11 个身位 |
| `inertia` | 0.93 | 速度保持率，越小转向越干脆 |
| `noise` | 40 | 轻微随机扰动，打破三类精确绕圈 |
| `cooldown` | 2.5 | 转化后的免疫时间 |

### 初始状态：三等分扇区

开局时整盘按 120° 切成三块，三种单位各占一块，块内用**环形交错网格**铺开
（先二分出能塞下 N 个点的最小间距，再一圈圈放，奇数圈错开半格）。
所以打开页面第一眼是三个干净的扇形，而不是均匀混杂的一片 ——
然后它们会从边界开始互相蚕食。

### 兜底：种群下限

纯靠"捕获 vs 躲避"的系统，**灭绝态本身就是一个吸引子**：某一类掉到个位数后，
再想恢复几乎没有机会。参数调得好时很少被吸进去，但没法保证每个随机种子都安全。

所以留了一层轻量保护：某一类少于总量的 8% 时补种回 8%，
补种遵守总量上限（不会越补越多）。正常运行时它很少触发；
真触发时也只是悄悄补回一小撮，不影响观感。

## 三个必须记住的坑

调这个模拟花的时间比写它多。初版 5 秒内全盘变成同一种，我写了个 Node 同构模拟器
按真实密度扫了几百组参数才定位到问题：

**坑一 · 连锁雪崩。** 转化发生时，如果两个物体仍然重叠，下一帧会立刻再次判定转化，
于是一次碰撞沿接触链传遍整盘。修正方法是把双方分离到 `(r1 + r2) * 1.08`。
原来用的是 0.9 倍 —— 看起来只差一点，实际就是「5 秒全盘统一」的元凶。

**坑二 · 三类精确绕圈，整盘冻住。** 贪心规则有个漂亮的副作用：
三类会形成互相追逐的循环，整体安静地旋转，谁都不咬到谁 —— 转化率降到接近 0，
速度掉到个位数，画面看着像一张静态图。加一点随机扰动（`noise`）就能打散这种共振。

**坑三 · 猎物天敌写反。** 这是真实发生过的 bug：`BEATS[x]` 表示"x 吃谁"，
但代码里把 `BEATS[b] === a`（b 能吃 a，即 b 是天敌）当成了猎物。
结果每个单位都在**追着天敌跑、躲着猎物**，开局 8 秒全盘变成同一类。
写这类规则时，把 `BEATS` 的语义在注释里钉死，比省两行代码重要得多。

## 调参

`index.html` 顶部的 `CFG` 对象，任意项都能用 URL 查询串临时覆盖：

```
https://connectedgraph.github.io/rps-disc-sandbox/?fleeSpeed=160&preySpeed=70
```

| 参数 | 默认 | 作用 |
| --- | --- | --- |
| `preySpeed` | 55 | 扑向猎物时的巡航速度 |
| `fleeSpeed` | 110 | 逃离捕食者时的巡航速度 |
| `sense` | 110 | 感知半径 |
| `inertia` | 0.93 | 速度保持率，越小转向越干脆 |
| `noise` | 40 | 随机扰动 |
| `cooldown` | 2.5 | 转化后的免疫时间（秒） |
| `pConvert` | 0.85 | 接触时转化的概率 |
| `restitution` | 0.88 | 碰撞弹性 |
| `maxSpeed` | 170 | 速度上限 |
| `floorCount` | 0.08 | 某类低于总数的这个比例就补种；设 0 关闭 |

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
