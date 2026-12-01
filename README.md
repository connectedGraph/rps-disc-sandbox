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
猎物近了扑上去，天敌近了掉头就跑。**撞上就分胜负**：输家当场变成赢家，留在原地继续打。
三类加起来形成了永远打不完的拉锯战。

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

## 规则与"为什么它不会变成清一色"

### 碰撞规则

**撞上就分胜负，输家立刻变成赢家，留在原地。** 没有概率、没有延迟：

```js
if (BEATS[a.type] === b.type) { winner = a; loser = b; }
else if (BEATS[b.type] === a.type) { winner = b; loser = a; }
if (loser.cool <= 0) convert(loser, winner.type);
```

早期版本有两个问题，都让"转化"几乎看不见：

1. **`pConvert = 0.005`** —— 只有千分之五的接触会转化，实测每秒才 1.3 次，
   分摊到 124 个物体上，平均 140 秒才轮到一次。改成 1.0（撞上必转）。
2. **输家被挪到赢家旁边**。原代码 `loser.x = winner.x + nx * sep` 把输家搬到赢家身边，
   等于每次碰撞都在制造同色聚集 —— 这是画面分块成三大团的主因。

### 那为什么不会收敛成单色？

改成"撞上必转"后，90 秒内就会全盘统一 —— 因为这是**吸收态**：
A 吃掉 B，那个位置变成 A，A 的边界只会扩张，不会收缩。

解法是引入**生命周期**：每个单位活 `lifeMax` 秒，到点在随机位置以随机类型重生。

```js
if (b.age >= CFG.lifeMax) { b.type = 随机; b.x, b.y = 随机位置; }
```

这一步带来的"空位"和"新血"抵消了吸收态。效果很直接：

| 配置 | 转化频率 | 180 秒后 |
| --- | --- | --- |
| 无生命周期 + pConvert=0.005 | 1.3 次/秒 | 共存，但**看不见转化** |
| 无生命周期 + pConvert=1.0 | 高 | **90 秒全盘单色** |
| **lifeMax=8s + pConvert=1.0** | **60+ 次/秒** | **三类共存，持续震荡** |

这是生态学里循环优势维持共存的真实机制：不是靠"粒子碰撞转化"（那必然吸收），
而是靠**繁殖 + 死亡**持续扰动。

### 指标：`same`

> 每个单位 3 个身位内，同类邻居占的比例。随机混合的基线是 0.33。
> 当前配置稳定在 0.57–0.83，说明有团簇但不形成大色块。

## 调参

`index.html` 顶部的 `CFG` 对象，任意项都能用 URL 查询串临时覆盖：

```
https://connectedgraph.github.io/rps-disc-sandbox/?lifeMax=20&pConvert=1
```

| 参数 | 默认 | 作用 |
| --- | --- | --- |
| `pConvert` | 1.0 | 接触即转化（撞上就分胜负） |
| `cooldown` | 0.5 | 转化后对同一方的免疫时间（秒） |
| `lifeMax` | 8 | **单个单位存活秒数**，到期随机重生。共存的关键 |
| `sense` | 40 | 感知半径（约 4 个身位） |
| `preyAcc` / `fleeAcc` | 250 / 400 | 追击 / 逃跑加速度 |
| `noise` | 2000 | 热扰动，维持流动 |
| `damp` | 0.985 | 每帧阻尼 |
| `maxSpeed` | 160 | 速度上限 |
| `restitution` | 0.88 | 碰撞弹性 |
| `initMode` | `uniform` | 初始分布：`uniform` 交错撒点 / `sector` 三等分扇区 |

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
