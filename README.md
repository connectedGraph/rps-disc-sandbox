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
rps-disc sense=60                     # 带参数打开，实时调手感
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

- **渲染** — Canvas 2D，`devicePixelRatio` 上限 2。三个物体都是矢量手绘：
  石头是按种子生成的 8 边形，带面片高光和投影；布是带折角与文字线的纸片；
  剪刀是两片刀身 + 橙色手柄环 + 中轴。各自带慢速自转和落地阴影。
- **空间索引** — `Map` 做均匀网格散列，靠 3×3 邻域找邻居。
- **积分** — 固定步长 1/60，累加器最多补 5 步。切回标签页时不会因为 `dt` 巨大而炸掉整个盘。
- **自适应** — 圆盘半径由视口和上下 HUD 留白算出，目标填充率 22%。

### 移动策略：贪心，只认最近的两个邻居

每个单位每帧只做一次二选一，不叠加、不求加权和：

1. 在感知半径内找出**最近的猎物**（`BEATS[me] === them`）
   和**最近的天敌**（`BEATS[them] === me`）。
2. 比较这两个距离：**哪个更近就听哪个** —— 天敌更近（或不比猎物远）就朝反方向逃，
   猎物更近就奔过去。
3. 朝目标**施加加速度**，而不是把速度覆盖成巡航值。

第 3 点是关键。我最初用 `v = v*k + target*cruise*(1-k)` 插值，
当多个目标方向互相抵消时速度会精确收敛到 0，全盘沉降成一张静止的晶格图。
改成施加加速度后保留了惯性，追过头会继续滑行，才有持续流动。

另外**逃跑加速度要比追击大**（400 vs 250），否则猎物连逃都逃不掉。

---

## 为什么它不会变成清一色

朴素的石头剪刀布粒子模拟几乎总会在几十秒内变成同色块：
某一类恰好领先一点，吃掉对手后数量更多，于是吃得更快，正反馈一路滚成雪崩。

我在这上面花的时间比写模拟多得多，最后发现**真正决定画面形态的不是追逃策略，
而是转化有多稀疏**。这个结论反直觉，值得单独讲。

### 诊断：什么导致了分块

我加了个指标 `same`：每个单位在 3 个身位内，同类邻居占全部邻居的比例。
- `0.33` = 完全随机混合（三类交错）
- `1.00` = 完全同色分块

做了三组对照（同样 120 秒，全部开追逃）：

| 实验 | `same` | 说明 |
| --- | --- | --- |
| 关闭转化，纯物理 | **0.32–0.36** | 交错，且与密度无关 |
| 开启转化，无追逃 | **1.00** | 立刻分块 |
| 开启转化 + 追逃 | **1.00** | 分块，与密度无关 |

**结论：分块是「转化」造成的，不是追逃，也不是密度。**

机制很直接：A 吃到 B 后 B 变 A，这个新 A 周围全是随机分布的单位。
它不会被同类吃掉，于是这个同色团只会长大、不会缩小。这是纯累加的表面扩散，
最终必然形成分层色块——不管移动规则多聪明。

### 解法：让转化变得稀疏 + 让噪声足够强

| 转化概率 | `same` | 存活 |
| --- | --- | --- |
| 0.85 | 1.00 | 0/2 |
| 0.30 | 1.00 | 0/2 |
| 0.10 | 1.00 | 0/2 |
| **0.005** | **0.34** | **4/4**（300s） |

只有降到千分之五，转化才不再累积成块。

同时**噪声必须很强**（`noise=2000`，不是 200）。它干两件事：维持持续流动，
以及不断把刚开始形成的同色团打散。噪声弱一半，300 秒就会塌。

实测 `pConvert=0.005 + noise=2000` 连跑 4 次 300 秒：
`same` 稳定在 0.36–0.50，三类始终共存，速度 73–81，贴壁 25–31%。

### 另一个坑：扇区初始分布会把分块写死

如果开局就按 120° 三等分（每类占一块），`t=0` 时 `same` 已经是 0.91。
而这个系统**没有把分块抹平的机制**，之后只会强化它。
所以默认改成**三类轮流取模 + 均匀随机撒点**（`initMode: 'uniform'`），
开局 `same=0.32`。扇区模式保留为 `?initMode=sector`，仅作对照。

## 调参

`index.html` 顶部的 `CFG` 对象，任意项都能用 URL 查询串临时覆盖：

```
https://connectedgraph.github.io/rps-disc-sandbox/?sense=60&pConvert=0.02
```

| 参数 | 默认 | 作用 |
| --- | --- | --- |
| `sense` | 40 | 感知半径（约 4 个身位） |
| `preyAcc` | 250 | 追猎物时的加速度 |
| `fleeAcc` | 400 | 逃天敌时的加速度 |
| `noise` | 2000 | 热扰动。**必须够强**，它同时维持流动和打散同色团 |
| `damp` | 0.985 | 每帧阻尼 |
| `maxSpeed` | 160 | 速度上限 |
| `pConvert` | 0.005 | 接触时转化概率。**必须这么小**，否则必然分块 |
| `cooldown` | 2.0 | 转化后的免疫时间（秒） |
| `kick` | 60 | 转化时把双方弹开的冲量 |
| `restitution` | 0.88 | 碰撞弹性 |
| `initMode` | `uniform` | 初始分布：`uniform` 交错撒点 / `sector` 三等分扇区 |
| `floorCount` | 0 | 某类低于比例就补种（低转化率下不需要） |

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
