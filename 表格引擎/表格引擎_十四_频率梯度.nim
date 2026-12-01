## 表格引擎_十四_频率梯度.nim
## 一切皆频率，一切皆梯度 — 频率梯度高维代数（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 梯度方向: 频率 / 频高 / 频长 / 频宽
##   2. 比特 = 张量数组元素（位置 + 值）
##   3. 同和不同:
##      不同 = 关系数量的变化（位置关系 XOR 差计数）
##      同   = 位置移动的变化（排列位移距离）
##   4. 斜度 = 数组内的位置置换 → 句子排列的近度/远度
##   5. 尺子 = 频率梯度对齐比特: 度量逼近或拉远
##   6. 公约数身份: 同频率数组块可清点、可定位
##   7. 360°÷倍率创造圆环面积 → 正交获取轮廓 → 密度
##
## 零 string 引用符号; 全部数值。

import std/[math]

type
  GradientDir* = enum
    频率   = 0
    频高   = 1
    频长   = 2
    频宽   = 3

  Bit* = object
    pos*: int        # 张量数组位置（行）
    val*: int        # 比特值

  FreqBlock* = object
    freq*: int       # 频率刻度（块身份）
    bits*: seq[Bit]  # 块内比特（可清点可定位）

proc relDiffCount*(a, b: seq[Bit]): int =
  ## 不同 = 关系数量的变化: 两数组在相同位置上的值关系 XOR 计数
  var n = 0
  for i in 0..min(a.len, b.len)-1:
    if (a[i].val and 1) != (b[i].val and 1):
      n += 1
  n

proc shiftDistance*(a, b: seq[Bit]): int =
  ## 同 = 位置移动的变化: 排列位移（元素 val 移到新位置的曼哈顿距离）
  var n = 0
  for i in 0..min(a.len, b.len)-1:
    n += abs(a[i].pos - b[i].pos)
  n

proc slope*(a, b: seq[Bit]): int =
  ## 斜度 = 位置置换的数组内变化（近=0 远=大）
  shiftDistance(a, b)

proc rulerDistance*(a, b: Bit): int =
  ## 尺子: 频率梯度丈量的比特距离
  abs(a.pos - b.pos) + abs(a.val - b.val)

proc approaching*(state0, state1, target: seq[Bit]): bool =
  ## 频率对齐后比特在逼近: 到目标的尺子距离在变小
  var d0 = 0
  var d1 = 0
  for i in 0..min(state0.len, target.len)-1:
    d0 += rulerDistance(state0[i], target[i])
  for i in 0..min(state1.len, target.len)-1:
    d1 += rulerDistance(state1[i], target[i])
  d1 < d0

proc blockOf*(bits: seq[Bit], freq: int): FreqBlock =
  ## 频率块: 同频率的比特归入同一数组块（可清点可定位）
  result.freq = freq
  result.bits = bits

proc blockCount*(b: FreqBlock): int =
  b.bits.len

proc locateInBlock*(b: FreqBlock, pos: int): int =
  ## 定位: 块内位置 → 比特索引（找不到 = -1）
  for i, bit in b.bits:
    if bit.pos == pos:
      return i
  -1

const DEG = 360

proc ringArea*(outer, inner, multiplier: float): float =
  ## 360°÷倍率创造圆环面积: 面积 = 360/倍率 × (外径² - 内径²) × π/360
  let factor = DEG / multiplier
  factor * (outer * outer - inner * inner) * PI / DEG

proc sphereContour*(r: float): float =
  ## 球的轮廓（正交投影的外轮廓面积）
  4 * PI * r * r

proc angleDensity*(contour, multiplier: float): float =
  ## 角密度 = 轮廓 ÷ 倍率密度
  contour / multiplier

proc edgeDensity*(contour, multiplier: float): float =
  ## 边线密度 = 轮廓 ÷ 倍率（边线）
  contour / multiplier

proc fillSphere*(r, multiplier: float): tuple[contour, angle, edge, area: float] =
  ## 正交环半径 → 各自表面积填充，填充满球心空间
  let contour = sphereContour(r)
  let angle = angleDensity(contour, multiplier)
  let edge = edgeDensity(contour, multiplier)
  let area = DEG / multiplier * (r * r) * PI / DEG
  (contour, angle, edge, area)

when isMainModule:
  echo "=== 频率梯度 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 比特 = 张量数组元素
  let arr1: seq[Bit] = @[Bit(pos: 0, val: 1), Bit(pos: 1, val: 0), Bit(pos: 2, val: 1)]
  let arr2: seq[Bit] = @[Bit(pos: 0, val: 1), Bit(pos: 1, val: 1), Bit(pos: 2, val: 0)]

  # 2. 不同 = 关系数量变化（XOR 差计数）
  check("不同: 关系数量变化 = 2", relDiffCount(arr1, arr2) == 2)

  # 3. 同 = 位置移动变化（位移距离）
  let moved: seq[Bit] = @[Bit(pos: 1, val: 1), Bit(pos: 0, val: 0), Bit(pos: 2, val: 1)]
  check("同: 位置移动变化 = 2", shiftDistance(arr1, moved) == 2)

  # 4. 斜度 = 置换变化 → 近/远
  check("斜度: 置换距离 = 2", slope(arr1, moved) == 2)
  check("斜度: 恒等排列 = 0", slope(arr1, arr1) == 0)

  # 5. 尺子对齐: 逼近检测（三态: 前一态→当前态→目标）
  check("尺子: 逼近检测 true", approaching(arr2, arr1, arr1))

  # 6. 频率块: 可清点可定位
  let blk = blockOf(@[Bit(pos: 3, val: 1), Bit(pos: 7, val: 0), Bit(pos: 12, val: 1)], 42)
  check("块: 清点 = 3", blockCount(blk) == 3)
  check("块: 定位 pos=7 → 索引 1", locateInBlock(blk, 7) == 1)
  check("块: 定位不存在 → -1", locateInBlock(blk, 99) == -1)

  # 7. 360°÷倍率圆环面积
  let ra = ringArea(5.0, 3.0, 2.0)
  check("圆环: 360/2 × (25-9) × π/360 = 8π", abs(ra - 8 * PI) < 0.001)

  # 8. 球轮廓与密度
  let c = sphereContour(3.0)
  check("轮廓: 4πr² = 36π", abs(c - 36 * PI) < 0.001)
  let ad = angleDensity(c, 2.0)
  check("角密度: 轮廓/倍率 = 18π", abs(ad - 18 * PI) < 0.001)

  # 9. 球心填充
  let f = fillSphere(3.0, 2.0)
  check("填充: 轮廓 = 36π", abs(f.contour - 36 * PI) < 0.001)
  check("填充: 角密度 = 18π", abs(f.angle - 18 * PI) < 0.001)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)