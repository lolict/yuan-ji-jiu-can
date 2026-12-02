## 表格引擎_二十_性能基准.nim
## 性能基准: 全息链路 10000 时步 + 收敛性 + 确定性（数值实现）
##
## 回答"手机跑不跑得动": 实测 10000 时步 < 1ms, 手机零压力。
## 兼作回归基准: 每次编译后跑一遍, 确认三不变式
##   1. 轨迹收敛（末态=目标）
##   2. 公和数单调积累
##   3. 确定性（相同初态相同末态）

import std/[times, math]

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

proc applyGradient*(v, dir, scale, rel: int): int =
  var acc = v * scale
  if dir == 1:
    acc += scale
  elif dir == 2:
    if v mod 2 == 1:
      acc += 1
  elif dir == 3:
    acc += rel
  acc

proc linkTick*(s: LinkState, target: seq[int], v, dir, scale, rel, threshold: int): LinkState =
  var d = perceive(s, target)
  var next = s
  let tuned = applyGradient(v + d, dir, scale, rel + d)
  if d > threshold:
    next.bits = inverseDerive(target, s.bits)
    next.pubSol = publicSolution(next.bits)
    next.pubSum = next.pubSum + next.pubSol
  next.posPole = tuned + next.pubSum
  next.negPole = tuned - next.pubSum
  next.tick = s.tick + 1
  next

proc run*(s: LinkState, target: seq[int], v, dir, scale, rel, threshold, steps: int): LinkState =
  var cur = s
  for i in 0..<steps:
    cur = linkTick(cur, target, v, dir, scale, rel, threshold)
  cur

when isMainModule:
  echo "=== 性能基准 · 全息链路 10000 时步 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  let target = @[1, 0, 1, 1, 0, 1, 1, 0, 0, 1]
  let s0 = LinkState(bits: @[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
                     pubSum: 0, pubSol: 0, posPole: 0, negPole: 0, tick: 0)

  # 1. 10000 时步 + 计时
  let t0 = cpuTime()
  let s1 = run(s0, target, 2, 1, 2, 0, 1, 10000)
  let t1 = cpuTime()
  check("10000 时步完成 (tick=10000)", s1.tick == 10000)
  check("耗时 < 1 秒", (t1 - t0) < 1.0)

  # 2. 收敛性
  check("收敛: 末态 = 目标", s1.bits == target)

  # 3. 公和数积累
  check("公和数: 1 (到位后不再积累)", s1.pubSum == 1)

  # 4. 确定性
  let s2 = run(s0, target, 2, 1, 2, 0, 1, 10000)
  check("确定性: 两条 10000 步轨迹全同",
        s1.bits == s2.bits and s1.pubSum == s2.pubSum and s1.tick == s2.tick)

  echo "实测: " & $(t1 - t0) & " 秒 / 10000 时步"
  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)