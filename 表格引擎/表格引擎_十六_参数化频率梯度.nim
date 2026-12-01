## 表格引擎_十六_参数化频率梯度.nim
## 参数化频率梯度建模 — 高维自由调参基准（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 每个参数携带自己的频率梯度（方向+刻度）
##   2. 特定功能/需求的分类 → 独立的参数化频率梯度建模
##   3. 自由调参: 梯度叠加下任意调谐
##   4. 所有元素都有频率梯度的关系损益与位置移动定位

import std/[math]

type
  GradientDir* = enum
    频率 = 0
    频高 = 1
    频长 = 2
    频宽 = 3

  Param* = object
    value*: int        # 参数当前值
    dir*: int          # 梯度方向 (0-3)
    scale*: int        # 频率刻度（缩放）
    relation*: int     # 关系损益（相对基线的偏移）

  ParamSet* = object
    params*: seq[Param]
    baseline*: int     # 基线值（关系损益的参照）

proc base*(v, scale, dir: int): int =
  ## 基线值: v × scale，方向不施加（纯位置）
  v * scale

proc applyGradient*(p: Param): int =
  ## 应用梯度: 位置 + 频高偏移 + 频长位置移动 + 频宽关系损益
  var acc = base(p.value, p.scale, p.dir)
  if p.dir == 1:   # 频高: 值上移一格
    acc += p.scale
  elif p.dir == 2: # 频长: 位置移动（按值奇偶移位）
    if p.value mod 2 == 1:
      acc += 1
  elif p.dir == 3: # 频宽: 关系损益
    acc += p.relation
  acc

proc paramOf*(v, dir, scale, relation: int): Param =
  Param(value: v, dir: dir, scale: scale, relation: relation)

proc tune*(p: Param, delta: int): Param =
  ## 自由调参: 叠加值偏移，关系损益同步反映
  Param(value: p.value + delta, dir: p.dir, scale: p.scale,
        relation: p.relation + delta)

proc modelOf*(v, dir, scale, relation: int): int =
  ## 独立参数化建模: 一个参数的完整梯度计算
  applyGradient(paramOf(v, dir, scale, relation))

proc relationDelta*(a, b: Param): int =
  ## 关系损益对比
  a.relation - b.relation

proc movePosition*(p: Param, steps: int): Param =
  ## 位置移动定位: 刻度平移
  Param(value: p.value, dir: p.dir, scale: p.scale + steps, relation: p.relation)

proc locate*(set: ParamSet, dir: int): int =
  ## 类内定位: 该方向参数的基线偏移
  for i, p in set.params:
    if p.dir == dir:
      return p.value - set.baseline
  -1

proc consistency*(a, b: Param): bool =
  ## 一致性: 同方向同刻度的参数可以互相校验
  a.dir == b.dir and a.scale == b.scale

when isMainModule:
  echo "=== 参数化频率梯度 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 基线: 位置计算
  check("基线: 3 × 2 = 6", base(3, 2, 0) == 6)

  # 2. 梯度方向施加
  let pFreq = paramOf(3, 0, 2, 0)
  let pHigh = paramOf(3, 1, 2, 0)
  let pLong = paramOf(3, 2, 2, 0)
  let pWide = paramOf(3, 3, 2, 1)
  check("频率方向: 位置=6", applyGradient(pFreq) == 6)
  check("频高方向: 6+2=8", applyGradient(pHigh) == 8)
  check("频长方向: 奇移位 7", applyGradient(pLong) == 7)
  check("频宽方向: 关系损益 7", applyGradient(pWide) == 7)

  # 3. 独立参数化建模
  check("建模: 频高完整 = 8", modelOf(3, 1, 2, 0) == 8)
  check("建模: 频宽完整 = 7", modelOf(3, 3, 2, 1) == 7)

  # 4. 自由调参（关系损益同步）
  let tuned = tune(pFreq, 2)
  check("调参: 值 3→5", tuned.value == 5)
  check("调参: 基线 5×2=10", applyGradient(tuned) == 10)

  # 5. 定位与移动
  let set = ParamSet(params: @[paramOf(3, 0, 2, 0), paramOf(4, 1, 1, 0)],
                     baseline: 3)
  check("定位: 频率方向偏移 0", locate(set, 0) == 0)
  check("定位: 频高方向偏移 1", locate(set, 1) == 1)
  check("定位: 不存在 → -1", locate(set, 2) == -1)
  let moved = movePosition(pFreq, 1)
  check("移动: 刻度 2→3", moved.scale == 3)
  check("移动: 应用后 = 3×3=9", applyGradient(moved) == 9)

  # 6. 一致性校验
  check("一致性: 同向同刻度", consistency(pFreq, paramOf(4, 0, 2, 0)))
  check("一致性: 不同向 → false", not consistency(pFreq, pHigh))

  # 7. 类内参数独立（两个分类互不污染）
  let clsA = modelOf(2, 1, 3, 0)
  let clsB = modelOf(5, 1, 3, 0)
  check("分类独立: A=9", clsA == 9)
  check("分类独立: B=18", clsB == 18)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)