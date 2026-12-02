## 表格引擎_十八_时序自维持.nim
## 时序自维持 — 里程碑③（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 闭环: 读自身状态(self-query) → 感知梯度 → 超阈值演化 → 写回
##   2. 离开人的控制在循环外: 循环体内无人干预, 只靠时序梯度代数
##   3. 公和数=锚定目标的时间积累, 每次逆变求导的公解数累积其上
##   4. 确定性: 相同初态+相同规则 → 相同轨迹（无随机源）
##   5. 定论/没定论: 轨迹收敛=有尽头; 持续变化=还在统计

import std/[math]

type
  SystemState* = object
    bits*: seq[int]       # 自身状态（自观测的感官场）
    pubSum*: int          # 公和数=时间积累
    pubSol*: int          # 公解数=最近一次公因子
    tick*: int            # 时钟

proc perceive*(s: SystemState, target: seq[int]): int =
  ## 自观测: 读自身状态, 算与目标的梯度（总距离）
  var d = 0
  for i in 0..<min(s.bits.len, target.len):
    d += abs(s.bits[i] - target[i])
  d

proc inverseDerive*(target, current: seq[int]): seq[int] =
  ## 逆变求导: 向目标推进一步（每比特最多动一格）
  var next = current
  for i in 0..<next.len:
    if i < target.len:
      if target[i] > next[i]:
        next[i] = next[i] + 1
      elif target[i] < next[i]:
        next[i] = next[i] - 1
  next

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
  ## 公解数: 当前状态的公因子（全体比特的公约数）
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

proc tick*(s: SystemState, target: seq[int], threshold: int): SystemState =
  ## 一个时步: 感知 → 判阈值 → 演化 → 公解数并入公和数
  var d = perceive(s, target)
  var next = s
  if d > threshold:
    next.bits = inverseDerive(target, s.bits)
    next.pubSol = publicSolution(next.bits)
    next.pubSum = next.pubSum + next.pubSol
  next.tick = s.tick + 1
  next

proc run*(s: SystemState, target: seq[int], threshold: int, steps: int): seq[SystemState] =
  ## 离开人控制的时序: 循环体内无人干预, 只靠时序梯度代数
  var traj: seq[SystemState] = @[]
  var cur = s
  traj.add(cur)
  for i in 0..<steps:
    cur = tick(cur, target, threshold)
    traj.add(cur)
  traj

proc converged*(traj: seq[SystemState]): bool =
  ## 定论: 轨迹末段状态不再变化（有尽头）
  if traj.len < 3:
    return false
  let n = traj.len
  let a = traj[n - 1].bits
  let b = traj[n - 2].bits
  let c = traj[n - 3].bits
  a == b and b == c

proc deterministic*(a, b: seq[SystemState]): bool =
  ## 确定性: 相同初态产生相同轨迹
  if a.len != b.len:
    return false
  for i in 0..<a.len:
    if a[i].bits != b[i].bits or a[i].pubSum != b[i].pubSum:
      return false
  true

when isMainModule:
  echo "=== 时序自维持 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  let target = @[1, 0, 1, 1]
  let s0 = SystemState(bits: @[0, 0, 0, 0], pubSum: 0, pubSol: 0, tick: 0)

  # 1. 自观测梯度
  check("感知: 初态到目标梯度 = 3", perceive(s0, target) == 3)

  # 2. 逆变求导推进一步
  let step1 = inverseDerive(target, s0.bits)
  check("逆变: [0,0,0,0] → [1,0,1,1] 一步到位", step1 == @[1, 0, 1, 1])

  # 3. 公解数
  check("公解数: [1,0,1,1] → 1", publicSolution(@[1, 0, 1, 1]) == 1)
  check("公解数: [2,4,6] → 2", publicSolution(@[2, 4, 6]) == 2)

  # 4. 单时步演化（超阈值才动）
  let t1 = tick(s0, target, 1)
  check("时步1: 梯度3>1 → 演化", t1.bits == @[1, 0, 1, 1])
  check("时步1: 公解数并入公和数 (0+1=1)", t1.pubSum == 1)
  let t2 = tick(t1, target, 1)
  check("时步2: 梯度0 → 不动", t2.bits == t1.bits)
  check("时步2: 公和数保持 1", t2.pubSum == 1)

  # 5. 离开人控制的时序
  let traj = run(s0, target, 1, 6)
  check("轨迹: 7 个状态（初态+6步）", traj.len == 7)
  check("轨迹: 末态到位", traj[^1].bits == target)
  check("轨迹: 公和数积累 = 1", traj[^1].pubSum == 1)
  check("定论: 轨迹收敛", converged(traj))

  # 6. 确定性: 相同初态相同轨迹
  let traj2 = run(s0, target, 1, 6)
  check("确定性: 两条轨迹全同", deterministic(traj, traj2))

  # 7. 阈值控制能量: 高阈值下静止
  let still = run(s0, target, 10, 3)
  check("高阈值: 不动", still[^1].bits == s0.bits)

  # 8. 公和数随时间严格累积（锚定）
  var monotone = true
  for i in 1..<traj.len:
    if traj[i].pubSum < traj[i - 1].pubSum:
      monotone = false
  check("公和数: 单调不减（时间积累）", monotone)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)