## 表格引擎_十五_自观测演化.nim
## 自观测动态演化 + 公解/公和/共轭数论（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 布尔代数极限置换: 位置计算 + 关系计算 = 比特数组两轴
##   2. 公解数: 解集的结构公约数（GCD of 解向量）
##   3. 公和数: 排列无关的守恒和（置换不变）
##   4. 共轭数: 逆变求导中的共轭对 (x ↔ 1-x)
##   5. 时空一体: 从属关系 vs 拥有关系对比 → 正负极求导
##   6. 目标驱动逆变拆解 + 锚定方向积累

import std/[math]

type
  State* = object
    bits*: seq[int]     # 比特值序列（位置=索引）
    anchor*: int        # 锚定方向（积累的正负）
    perceived*: int     # 自感知值（最近一次梯度）

proc relCount*(a: seq[int]): int =
  ## 关系数量 = 值为 1 的比特数（激活关系数）
  var n = 0
  for v in a:
    if v == 1:
      n += 1
  n

proc posCount*(a: seq[int]): int =
  ## 位置数量 = 数组长度（基准位）
  a.len

proc permute*(a: seq[int]): seq[int] =
  ## 置换: 任意重排（远度由调用方决定）
  result = a

proc gcd*(a, b: int): int =
  var x = a.abs
  var y = b.abs
  var done = false
  while not done:
    if y == 0:
      done = true
    else:
      let t = y
      y = x mod y
      x = t
  x

proc publicSolution*(solutions: seq[int]): int =
  ## 公解数: 解集的结构公约数
  if solutions.len == 0: return 0
  var g = solutions[0]
  for i in 1..<solutions.len: g = gcd(g, solutions[i])
  g.abs

proc publicSum*(arr: seq[int]): int =
  ## 公和数: 排列无关的守恒和
  var s = 0
  for v in arr: s += v
  s

proc isPermutationInvariant*(a, b: seq[int]): bool =
  ## 公和数守恒检验: 两排列和相等
  publicSum(a) == publicSum(b)

proc conjugate*(x: float): float =
  ## 共轭数: x ↔ 1-x（逆变求导共轭对）
  1.0 - x

proc subordinationDelta*(own, held: int): tuple[diff, sign: int] =
  ## 时空一体: 从属关系 vs 拥有关系 → 对比求导
  ## diff = 自己拥有的 - 从属持有的; sign = +1 拥有主导 / -1 从属主导
  let diff = own - held
  if diff >= 0:
    result = (diff, 1)
  else:
    result = (diff.abs, -1)

proc inverseDifferentiate*(target, current: seq[int]): tuple[step, anchor: int] =
  ## 目标驱动逆变拆解: 当前态向目标的逆方向推进一步
  var step = 0
  var anchor = 0
  for i in 0..<target.len:
    if i < current.len:
      let d = target[i] - current[i]
      if d != 0:
        step += d
        anchor += (if d > 0: 1 else: -1)
  (step, anchor)

proc perceive*(state: State, target: seq[int]): State =
  ## 自观测: 读自身梯度并更新感知
  var p = 0
  for i in 0..<min(state.bits.len, target.len):
    p += abs(state.bits[i] - target[i])
  result = State(bits: state.bits, anchor: state.anchor, perceived: p)

proc evolve*(state: State, target: seq[int], threshold: int): tuple[next: State, moved: bool] =
  ## 动态演化: 梯度超阈值才动（能量守恒式自维持）
  var s = perceive(state, target)
  if s.perceived > threshold:
    let (step, anchor) = inverseDifferentiate(target, state.bits)
    var nb = state.bits
    for i in 0..<nb.len:
      if i < target.len:
        var delta = 0
        if target[i] > nb[i]:
          delta = 1
        elif target[i] < nb[i]:
          delta = -1
        nb[i] = nb[i] + delta
    return (State(bits: nb, anchor: state.anchor + anchor, perceived: s.perceived), true)
  return (State(bits: state.bits, anchor: state.anchor, perceived: s.perceived), false)

when isMainModule:
  echo "=== 自观测演化 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 位置计算 + 关系计算 = 两轴
  let arr = @[1, 0, 1, 1, 0, 1]
  check("位量: 6 位置", posCount(arr) == 6)
  check("关系量: 4 激活", relCount(arr) == 4)

  # 2. 公和解数
  check("公解数: {6, 9, 12} → 3", publicSolution(@[6, 9, 12]) == 3)
  check("公解数: {15, 25} → 5", publicSolution(@[15, 25]) == 5)

  # 3. 公和数守恒（置换不变）
  let a1 = @[1, 2, 3, 4]
  let a2 = @[4, 3, 2, 1]
  check("公和数: 置换守恒", publicSum(a1) == 10 and publicSum(a2) == 10)
  check("守恒检验: isPermutationInvariant", isPermutationInvariant(a1, a2))

  # 4. 共轭数
  check("共轭: 0.3 → 0.7", abs(conjugate(0.3) - 0.7) < 0.0001)
  check("共轭: 0.7 → 0.3", abs(conjugate(0.7) - 0.3) < 0.0001)
  check("共轭: 二次共轭还原", abs(conjugate(conjugate(0.2)) - 0.2) < 0.0001)

  # 5. 时空一体: 从属 vs 拥有
  let (d1, s1) = subordinationDelta(7, 3)
  check("拥有主导: 差 4, 正号", d1 == 4 and s1 == 1)
  let (d2, s2) = subordinationDelta(2, 5)
  check("从属主导: 差 3, 负号", d2 == 3 and s2 == -1)

  # 6. 目标驱动逆变拆解
  let (step, anchor) = inverseDifferentiate(@[1, 0, 1], @[0, 0, 0])
  check("逆变拆解: step = 2", step == 2)
  check("锚定: 方向积累 = 2", anchor == 2)

  # 7. 自观测演化: 梯度超阈值才动
  let state0 = State(bits: @[0, 0, 0], anchor: 0, perceived: 0)
  let r1 = evolve(state0, @[1, 0, 1], 1)
  check("演化: 首次移动", r1.moved)
  check("演化: 感知梯度 = 2", r1.next.perceived == 2)
  let r2 = evolve(r1.next, @[1, 0, 1], 1)
  check("演化: 第二次不动（梯度=0）", not r2.moved)
  check("演化: 感知梯度归 0", r2.next.perceived == 0)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)