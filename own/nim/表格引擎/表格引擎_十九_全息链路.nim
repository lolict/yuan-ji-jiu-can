## 表格引擎_十九_全息链路.nim
## 全息链路: 参数化建模 + 布尔判断 + 时序自维持 三层合一（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 三层频率梯度在同一条时序里闭合运转
##   2. 参数化层: 每个时步用梯度调参（tune）
##   3. 布尔层: 公解数+公和数叠加态每步投正负两极、做极性判断
##   4. 时序层: 读自身 → 感知 → 演化 → 公解数并入公和数
##   5. 全程无人干预, 只靠时序梯度代数; 确定性轨迹

type
  Param* = object
    value*: int
    dir*: int
    scale*: int
    relation*: int

  ParamSet* = object
    params*: seq[Param]
    baseline*: int

proc base*(v, scale: int): int =
  v * scale

proc applyGradient*(p: Param): int =
  var acc = base(p.value, p.scale)
  if p.dir == 1:
    acc += p.scale
  elif p.dir == 2:
    if p.value mod 2 == 1:
      acc += 1
  elif p.dir == 3:
    acc += p.relation
  acc

proc paramOf*(v, dir, scale, relation: int): Param =
  Param(value: v, dir: dir, scale: scale, relation: relation)

proc tune*(p: Param, delta: int): Param =
  Param(value: p.value + delta, dir: p.dir, scale: p.scale,
        relation: p.relation + delta)

proc gcdN*(a, b: int): int =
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

proc publicSolution*(a: seq[int]): int =
  if a.len == 0:
    return 0
  var g = a[0].abs
  if g == 0:
    return 0
  for i in 1..<a.len:
    g = gcdN(g, a[i].abs)
    if g == 1:
      break
  g

proc polarityScalar*(a, b: int): int =
  if a > b:
    result = 1
  elif a < b:
    result = -1
  else:
    result = 0

type
  LinkState* = object
    bits*: seq[int]
    pubSum*: int
    pubSol*: int
    posPole*: int
    negPole*: int
    tick*: int

proc perceive*(s: LinkState, target: seq[int]): int =
  var d = 0
  for i in 0..<min(s.bits.len, target.len):
    d += abs(s.bits[i] - target[i])
  d

proc inverseDerive*(target, current: seq[int]): seq[int] =
  var next = current
  for i in 0..<next.len:
    if i < target.len:
      if target[i] > next[i]:
        next[i] = next[i] + 1
      elif target[i] < next[i]:
        next[i] = next[i] - 1
  next

proc linkTick*(s: LinkState, target: seq[int], p: Param, threshold: int): LinkState =
  ## 一个时步: 参数化调参 + 布尔叠加 + 时序演化 三层合一
  var d = perceive(s, target)
  var next = s
  # 参数化层: 感知梯度驱动调参
  let tuned = tune(p, d)
  # 时序层: 超阈值才演化
  if d > threshold:
    next.bits = inverseDerive(target, s.bits)
    next.pubSol = publicSolution(next.bits)
    next.pubSum = next.pubSum + next.pubSol
  # 布尔层: 叠加态投正负两极 + 极性判断
  next.posPole = applyGradient(tuned) + next.pubSum
  next.negPole = applyGradient(tuned) - next.pubSum
  next.tick = s.tick + 1
  next

proc run*(s: LinkState, target: seq[int], p: Param, threshold, steps: int): seq[LinkState] =
  var traj: seq[LinkState] = @[]
  var cur = s
  traj.add(cur)
  for i in 0..<steps:
    cur = linkTick(cur, target, p, threshold)
    traj.add(cur)
  traj

proc converged*(traj: seq[LinkState]): bool =
  if traj.len < 3:
    return false
  let n = traj.len
  traj[n - 1].bits == traj[n - 2].bits and traj[n - 2].bits == traj[n - 3].bits

when isMainModule:
  echo "=== 全息链路 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  let target = @[1, 0, 1, 1]
  let p0 = paramOf(2, 1, 2, 0)
  let s0 = LinkState(bits: @[0, 0, 0, 0], pubSum: 0, pubSol: 0,
                     posPole: 0, negPole: 0, tick: 0)

  # 1. 三层各自工作
  check("参数化: 调参 2→5 (梯度3)", tune(p0, 3).value == 5)
  check("参数化: 应用 = 5×2+2 = 12", applyGradient(tune(p0, 3)) == 12)
  check("布尔: 极性标量 12>5 → +1", polarityScalar(12, 5) == 1)

  # 2. 三层合一的时步
  let t1 = linkTick(s0, target, p0, 1)
  check("时步1: 演化到位", t1.bits == @[1, 0, 1, 1])
  check("时步1: 公解数=1 并入公和数 → 1", t1.pubSum == 1)
  check("时步1: 调参后正值 12+1=13", t1.posPole == 13)
  check("时步1: 调参后负值 12-1=11", t1.negPole == 11)

  # 3. 离开人控制的全息链路
  let traj = run(s0, target, p0, 1, 5)
  check("轨迹: 6 个状态", traj.len == 6)
  check("轨迹: 末态到位", traj[^1].bits == target)
  check("轨迹: 收敛（定论）", converged(traj))
  check("轨迹: 公和数 = 1（不再积累）", traj[^1].pubSum == 1)

  # 4. 确定性
  let traj2 = run(s0, target, p0, 1, 5)
  var same = true
  for i in 0..<traj.len:
    if traj[i].bits != traj2[i].bits or traj[i].posPole != traj2[i].posPole:
      same = false
  check("确定性: 两条全息轨迹全同", same)

  # 5. 高阈值静止（能量边界）
  let still = run(s0, target, p0, 10, 3)
  check("高阈值: 位不变", still[^1].bits == s0.bits)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)