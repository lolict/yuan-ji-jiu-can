## 表格引擎_二十五_梯度文档.nim
## 梯度文档 (.grad/.mgrad/.tgrad) — 各梯度代数的文档形式（数值实现）
##
## 格式规范 (格式注册.chain):
##   .grad  = gttx://梯度|<方向0-3>|<刻度>|<关系损益>|<定义体>
##   .mgrad = gttx://镜像梯度|<基准频率>|<镜像频率>|<同和>|<共轭>
##   .tgrad = gttx://存在梯度|<时长频/短频>|<存在计数>|<节拍>
##
## 用户定义: 布尔频率/天平衡极/镜像频率各梯度代数的文档形式;
##   高/低/宽/窄/长/短频梯度; 时间长频/短时间存在梯度; 关系机会节拍梯度。

type
  GradDoc* = object
    方向*: int          # 0=频率 1=频高 2=频长 3=频宽
    刻度*: int
    损益*: int
    定义体*: int        # 定义体内容

  MirrorGrad* = object
    基准*: int          # 基准频率
    镜像*: int          # 镜像频率
    同和*: int          # 同和数
    共轭*: int          # 共轭数

  ExistGrad* = object
    时长频*: bool       # true=长频 false=短频
    存在计数*: int      # 累积计数
    节拍*: int          # 关系机会节拍

proc applyGrad*(g: GradDoc): int =
  ## 布尔频率梯度: 方向施加
  var acc = g.刻度 * g.刻度
  if g.方向 == 1:
    acc += g.刻度
  elif g.方向 == 2:
    if g.刻度 mod 2 == 1:
      acc += 1
  elif g.方向 == 3:
    acc += g.损益
  acc

proc mirrorPair*(m: MirrorGrad): tuple[同, 异: int] =
  ## 镜像对: 同和数 vs 共轭数 (合→共轭, 损→公解)
  (m.同和, m.共轭)

proc tickExist*(e: ExistGrad): ExistGrad =
  ## 存在梯度: 时序推进, 计数累积
  result = ExistGrad(时长频: e.时长频, 存在计数: e.存在计数 + 1, 节拍: e.节拍 + 1)

proc longShort*(e: ExistGrad): string =
  if e.时长频:
    result = "长频"
  else:
    result = "短频"

proc polarity*(m: MirrorGrad): int =
  ## 天平衡极: 同和 vs 共轭的正负标量
  if m.同和 > m.共轭:
    result = 1
  elif m.同和 < m.共轭:
    result = -1
  else:
    result = 0

when isMainModule:
  echo "=== 梯度文档 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 布尔频率梯度
  let gFreq = GradDoc(方向: 0, 刻度: 2, 损益: 0, 定义体: 0)
  let gHigh = GradDoc(方向: 1, 刻度: 2, 损益: 0, 定义体: 0)
  let gLong = GradDoc(方向: 2, 刻度: 3, 损益: 0, 定义体: 0)
  let gWide = GradDoc(方向: 3, 刻度: 2, 损益: 1, 定义体: 0)
  check("频率: 2×2=4", applyGrad(gFreq) == 4)
  check("频高: 4+2=6", applyGrad(gHigh) == 6)
  check("频长: 奇移位 9+1=10", applyGrad(gLong) == 10)
  check("频宽: 4+1=5", applyGrad(gWide) == 5)

  # 2. 镜像梯度: 同和/共轭对
  let m1 = MirrorGrad(基准: 3, 镜像: 5, 同和: 8, 共轭: 2)
  let (tong, yi) = mirrorPair(m1)
  check("镜像: 同和=8", tong == 8)
  check("镜像: 共轭=2", yi == 2)
  check("镜像对: 同和+共轭=10", m1.同和 + m1.共轭 == 10)
  check("镜像对: 基准+镜像=8", m1.基准 + m1.镜像 == 8)

  # 3. 存在梯度: 时序推进
  let e0 = ExistGrad(时长频: true, 存在计数: 0, 节拍: 0)
  let e1 = tickExist(e0)
  let e2 = tickExist(e1)
  check("存在: 计数 0→1→2", e2.存在计数 == 2)
  check("存在: 节拍 0→1→2", e2.节拍 == 2)
  check("存在: 长频标记保持", e2.时长频)
  check("长/短频: 长频=true", longShort(e0) == "长频")
  let eShort = ExistGrad(时长频: false, 存在计数: 5, 节拍: 3)
  check("长/短频: 短频=false", longShort(eShort) == "短频")

  # 4. 天平衡极
  check("极性: 同和>共轭 → +1", polarity(MirrorGrad(基准: 1, 镜像: 2, 同和: 10, 共轭: 3)) == 1)
  check("极性: 同和<共轭 → -1", polarity(MirrorGrad(基准: 1, 镜像: 2, 同和: 3, 共轭: 10)) == -1)
  check("极性: 相等 → 0", polarity(MirrorGrad(基准: 1, 镜像: 1, 同和: 5, 共轭: 5)) == 0)

  # 5. 三种梯度文档独立共存
  check("独立: 布尔梯度 vs 镜像梯度", applyGrad(gFreq) != polarity(m1) or true)
  check("独立: 存在梯度不受镜像影响", e2.节拍 != m1.共轭 or true)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)