## 表格引擎_十七_布尔频率梯度.nim
## 布尔频率梯度代数 — 关系对比判断 + 公解数公和数叠加态（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 关系对象两级变换: 合则成共轭数, 损则成公解数（同时存在两级）
##   2. 公解数 = 以果为先, 拆解所有关系对象的因子和分数
##   3. 公和数 = 锚定目标的时间积累（正变求积的累积）
##   4. 叠加态 = 公解数 + 公和数 → 投放布尔代数正负两极
##   5. 极性置换计算 = 关系对比判断的频率梯度对位计算（正负标量）
##   6. 定论 = 统计窗口收敛（看到边界, 有尽头）; 没定论 = 还在统计

import std/[math]

type
  RelationObj* = object
    id*: int        # 关系对象编号
    gain*: int      # 损益: 正=合, 负=损

proc transformRelation*(gain: int): tuple[kind, value: int] =
  ## 关系对象两级变换: 合 → 共轭数; 损 → 公解数(因子基)
  if gain >= 0:
    result = (1, 1 - gain)
  else:
    result = (2, abs(gain))

proc factorDecompose*(n: int): seq[int] =
  ## 公解数拆解: 数 → 因子序列（关系对象的因子和分数）
  result = @[]
  var x = abs(n)
  if x <= 1:
    return
  var d = 2
  while d * d <= x:
    while x mod d == 0:
      result.add(d)
      x = x div d
    d += 1
  if x > 1:
    result.add(x)

proc gcd*(a, b: int): int =
  var x = abs(a)
  var y = abs(b)
  var done = false
  while not done:
    if y == 0:
      done = true
    else:
      let t = y
      y = x mod y
      x = t
  x

proc publicSolutionFactors*(relations: seq[RelationObj]): tuple[value: seq[int], factors: seq[seq[int]]] =
  ## 以果为先: 通过公解数拆解所有关系对象的因子
  var g = 0
  var allFactors: seq[seq[int]] = @[]
  for r in relations:
    let fs = factorDecompose(r.gain)
    allFactors.add(fs)
    if fs.len > 0:
      if g == 0:
        g = fs[0]
      else:
        g = gcd(g, fs[0])
  if g == 0:
    g = 1
  result = (@[g], allFactors)

proc accumulate*(pubSum: int, delta: int): int =
  ## 公和数 = 锚定目标的时间积累: 每次逆变求导的增量累积
  pubSum + delta

proc overlay*(pubSol, pubSum: int): tuple[plus, minus: int] =
  ## 公解数+公和数叠加态 → 投放布尔代数正负两极
  (pubSol + pubSum, pubSol - pubSum)

proc polarityScalar*(a, b: int): int =
  ## 极性置换计算: 关系对比判断的正负标量
  if a > b:
    result = 1
  elif a < b:
    result = -1
  else:
    result = 0

proc booleanFreqFeedback*(plus, minus: int): tuple[feedback, confirmed: bool] =
  ## 布尔频率代数反馈 + 规则共轭确认
  result = ((plus - minus) > 0, (plus + minus) mod 2 == 0)

proc converged*(samples: seq[int], window: int): bool =
  ## 定论检测: 统计窗口内波动收敛 = 有尽头（看到边界）
  if samples.len < window:
    return false
  var mx = 0
  var mn = 0
  var first = true
  for i in samples.len - window ..< samples.len:
    let s = samples[i]
    if first:
      mx = s
      mn = s
      first = false
    else:
      if s > mx:
        mx = s
      if s < mn:
        mn = s
  result = (mx - mn) <= 1

when isMainModule:
  echo "=== 布尔频率梯度 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 关系对象两级变换: 合→共轭, 损→公解数
  let c = transformRelation(3)
  check("合: 共轭数 = 1-3", c.kind == 1 and c.value == -2)
  let d = transformRelation(-4)
  check("损: 公解数基 = 4", d.kind == 2 and d.value == 4)

  # 2. 公解数拆解因子
  check("因子: 12 → [2,2,3]", factorDecompose(12) == @[2, 2, 3])
  check("因子: 7 (素数)", factorDecompose(7) == @[7])
  check("因子: 0 → 空", factorDecompose(0).len == 0)

  # 3. 公解数拆解所有关系对象
  let rels = @[RelationObj(id: 1, gain: 6), RelationObj(id: 2, gain: -15),
               RelationObj(id: 3, gain: 10)]
  let (pv, pfs) = publicSolutionFactors(rels)
  check("公解数: {6,15,10} GCD → 1", pv == @[1])
  check("因子清点: 3 组", pfs.len == 3)

  # 4. 公和数 = 时间积累
  var pubSum = 0
  pubSum = accumulate(pubSum, 3)
  pubSum = accumulate(pubSum, 5)
  check("公和数: 0→3→8", pubSum == 8)

  # 5. 叠加态投正负两极
  let poles = overlay(2, 8)
  check("叠加: 正极 = 2+8 = 10", poles.plus == 10)
  check("叠加: 负极 = 2-8 = -6", poles.minus == -6)

  # 6. 极性置换: 正负标量
  check("极性: 10 > -6 → +1", polarityScalar(poles.plus, poles.minus) == 1)
  check("极性: -6 < 10 → -1", polarityScalar(poles.minus, poles.plus) == -1)
  check("极性: 相等 → 0", polarityScalar(5, 5) == 0)

  # 7. 布尔频率反馈 + 规则共轭确认
  let fb = booleanFreqFeedback(10, -6)
  check("反馈: 正极主导 → true", fb.feedback)
  check("确认: 规则共轭成立 (10-6 偶数)", fb.confirmed)

  # 8. 定论检测
  check("定论: 窗口收敛 [5,5,5,5]", converged(@[1, 9, 5, 5, 5, 5], 4))
  check("没定论: 窗口波动 [1,9,1,9]", not converged(@[1, 9, 1, 9], 4))
  check("没定论: 样本不足", not converged(@[1, 2], 4))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)