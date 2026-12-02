## 表格引擎_二十七_全息投影守恒.nim
## 全息=选一个拥全部 + 动态守恒（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   1. 全息 = 选择一个, 就拥有全部. 全部是这一个上面投影出来的.
##      投影用代数入口接入, 频率携带所有投影信息.
##      投影基于这一个符号代理出来的全息数组.
##   2. 选中 vs 未选中: 全部基于这一个符号代理出来的全息数组,
##      跟其他所有没被选中的单字符全都不一样.
##      这种不一样只是数值的不一样: 增加了或减少了.
##   3. 数的比较级关系变化: 增加=比较级上升, 减少=比较级下降.
##   4. 守恒 = 静态不变: 时间长度不变 + 空间长度不变 + 关系长度不变.
##      静态不变 ≠ 静态 ≠ 不变.
##      守恒 ≠ 静态, 可能是动态中保持不变.

type
  投影参数* = object
    选中符号*: int       # 被选中的那一个符号
    代数入口*: int       # 投影接入的代数入口 (0-7)
    频率*: int           # 携带所有投影信息的频率
    全息数组*: seq[int]  # 代理出来的全息数组

  比较级* = enum
    减少 = 0
    相等 = 1
    增加 = 2

  守恒判定* = object
    时间守恒*: bool      # 时间长度不变
    空间守恒*: bool      # 空间长度不变
    关系守恒*: bool      # 关系长度不变
    动态*: bool          # 是否在动态中 (true=动态, false=静态)

  守恒观测* = object
    时刻*: int
    值*: int
    范围*: int
    关系*: int

proc project*(选中: int, 入口: int, 频率: int): 投影参数 =
  ## 全息投影: 选一个符号, 投影出全部
  ## 全息数组 = 该符号的因子展开 (公解数拆分)
  var 因子: seq[int] = @[]
  var x = 选中.abs
  if x > 1:
    var d = 2
    while d * d <= x:
      while x mod d == 0:
        因子.add(d)
        x = x div d
      d += 1
    if x > 1:
      因子.add(x)
  投影参数(选中符号: 选中, 代数入口: 入口, 频率: 频率, 全息数组: 因子)

proc compare*(选中数组, 未选中数组: seq[int]): 比较级 =
  ## 数的一致: 选中 vs 未选中的数值比较
  var sSum = 0
  var uSum = 0
  for v in 选中数组: sSum += v
  for v in 未选中数组: uSum += v
  if sSum < uSum:
    result = 减少
  elif sSum > uSum:
    result = 增加
  else:
    result = 相等

proc 守恒*(观测序列: seq[守恒观测]): 守恒判定 =
  ## 守恒判定: 时间/空间/关系三维度各自是否不变
  result = 守恒判定()
  if 观测序列.len < 2:
    return
  # 时间维度: 值在时间序列里不变
  var 时间不变 = true
  for i in 1..<观测序列.len:
    if 观测序列[i].值 != 观测序列[i-1].值:
      时间不变 = false
  result.时间守恒 = 时间不变
  # 空间维度: 范围不变
  var 空间不变 = true
  for i in 1..<观测序列.len:
    if 观测序列[i].范围 != 观测序列[i-1].范围:
      空间不变 = false
  result.空间守恒 = 空间不变
  # 关系维度: 关系码不变
  var 关系不变 = true
  for i in 1..<观测序列.len:
    if 观测序列[i].关系 != 观测序列[i-1].关系:
      关系不变 = false
  result.关系守恒 = 关系不变
  # 动态判定: 三维度中有任意一个在时间轴上变化 = 动态
  result.动态 = not (时间不变 and 空间不变 and 关系不变)

proc 动态守恒*(观测序列: seq[守恒观测]): bool =
  ## 核心: 守恒 ≠ 静态, 可能是动态中保持不变
  ## 动态守恒 = 在动态中, 某个维度变化但整体不变量守恒
  var 判断 = 守恒(观测序列)
  if not 判断.时间守恒 and not 判断.空间守恒 and not 判断.关系守恒:
    return false  # 三维全变 = 不守恒
  # 至少一维守恒 + 有动态 = 动态守恒
  判断.动态 and (判断.时间守恒 or 判断.空间守恒 or 判断.关系守恒)

when isMainModule:
  echo "=== 全息投影守恒 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 全息投影: 选一个, 投影全部
  let proj = project(12, 0, 100)
  check("投影: 选中符号=12", proj.选中符号 == 12)
  check("投影: 代数入口=0", proj.代数入口 == 0)
  check("投影: 频率=100", proj.频率 == 100)
  check("投影: 全息数组=[2,2,3] (12的因子)", proj.全息数组 == @[2, 2, 3])

  # 2. 选中 vs 未选中: 只是数值不一样
  let proj1 = project(12, 0, 100)
  let proj2 = project(15, 0, 100)
  check("比较: 12因子和=7 < 15因子和=8 → 减少", compare(proj1.全息数组, proj2.全息数组) == 减少)
  check("比较: 15 vs 12 → 增加", compare(proj2.全息数组, proj1.全息数组) == 增加)

  # 3. 数的一致: 相等
  let proj3 = project(12, 0, 100)
  check("比较: 同一个符号 → 相等", compare(proj1.全息数组, proj3.全息数组) == 相等)

  # 4. 守恒 = 三维度不变
  let staticObs = @[守恒观测(时刻: 0, 值: 42, 范围: 10, 关系: 5),
                    守恒观测(时刻: 1, 值: 42, 范围: 10, 关系: 5),
                    守恒观测(时刻: 2, 值: 42, 范围: 10, 关系: 5)]
  let sd = 守恒(staticObs)
  check("守恒: 时间不变", sd.时间守恒)
  check("守恒: 空间不变", sd.空间守恒)
  check("守恒: 关系不变", sd.关系守恒)
  check("守恒: 非动态 (静态不变)", not sd.动态)

  # 5. 动态守恒: 动态中保持不变
  # 值在变 (42→43→42), 但关系/范围不变 = 动态中守恒
  let dynamicObs = @[守恒观测(时刻: 0, 值: 42, 范围: 10, 关系: 5),
                     守恒观测(时刻: 1, 值: 43, 范围: 10, 关系: 5),
                     守恒观测(时刻: 2, 值: 42, 范围: 10, 关系: 5)]
  let dd = 守恒(dynamicObs)
  check("动态守恒: 时间维度在变", not dd.时间守恒)
  check("动态守恒: 空间守恒", dd.空间守恒)
  check("动态守恒: 关系守恒", dd.关系守恒)
  check("动态守恒: 是动态", dd.动态)
  check("动态守恒: 动态中守恒", 动态守恒(dynamicObs))

  # 6. 守恒 ≠ 静态: 动态守恒 ≠ 静态守恒
  check("核心: 静态守恒 ≠ 动态守恒", not (sd.动态 and 动态守恒(staticObs)))
  check("核心: 动态守恒是真不同的", 动态守恒(dynamicObs) and not 动态守恒(staticObs))

  # 7. 动态守恒在动态中: 时间变化但整体守恒
  # 时间在流动 (时刻 0→1→2), 关系是守恒的
  check("动态守恒: 时间在流动, 关系在守恒", 动态守恒(dynamicObs))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)