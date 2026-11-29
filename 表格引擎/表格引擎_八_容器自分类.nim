## 表格引擎_八_容器自分类.nim
## 容器自分类 = 进制标记（不使用 string 引用符号）
##
## 规则（用户定义）:
##   1. 容器内包含自己的分类：每个容器携带进制入口标记（数值 0-7）
##   2. 分类标记是数值算术：内容索引落入哪个段就是哪类
##   3. 符号经私有码位寻址（U+E000 起按段顺序分配），不裸串
##   4. 嵌套：每层容器声明自己的分类，内容只按本段索引
##
## 段界来源: hanzi-addr/码位表.toml（8 段共 454 码位）

type
  # 进制入口 = 容器自分类标记（数值）
  Ingress* = enum
    数字段   = 0
    声母段   = 1
    韵母段   = 2
    韵尾段   = 3
    声调段   = 4
    颜色段   = 5
    声母大写 = 6
    韵母声调 = 7

  ContainerRef* = object
    kind*: int          # 0=原子 1=夫妻(Couple) 2=嵌套子容器
    ingress*: int       # 进制入口：容器自分类（0-7）
    entity*: int        # 本段内内容索引
    depth*: int         # 嵌套层数

const
  PUA_BASE = 0xE000        # 私有码位起点
  TOTAL_CAP = 454           # 全量码位 = 各段容量之和（码位表 8 段）

  # 各段边界 [起, 止]（源自码位表容量累进）
  SEG_DIGIT    = (0, 9)      # 数字 10
  SEG_SHENG    = (10, 33)    # 声母 24
  SEG_YUN      = (34, 39)    # 韵母 6
  SEG_YUNWEI   = (40, 167)   # 韵尾组 128
  SEG_SHENGDU  = (168, 327)  # 声调 160
  SEG_COLOR    = (328, 369)  # 颜色 42
  SEG_SHENGD   = (370, 393)  # 声母大写 24
  SEG_YUNSD    = (394, 453)  # 韵母声调 60

const SEG_BOUNDS: array[8, tuple[a, b: int]] = [
  SEG_DIGIT, SEG_SHENG, SEG_YUN, SEG_YUNWEI, SEG_SHENGDU, SEG_COLOR, SEG_SHENGD, SEG_YUNSD,
]

proc classify*(codepoint: int): int =
  ## 码位 → 进制入口（数值算术判定，不查表不字符串）
  if codepoint < PUA_BASE:
    return -1
  let local = codepoint - PUA_BASE
  if local > TOTAL_CAP - 1:
    return -1
  var seg = 0
  while seg < 8:
    if local >= SEG_BOUNDS[seg][0] and local <= SEG_BOUNDS[seg][1]:
      return seg
    seg += 1
  return -1

proc codepointOf*(ingress: int, entity: int): int =
  ## 段内索引 → 私有码位（数值构造）
  if ingress < 0 or ingress > 7: return -1
  if entity < SEG_BOUNDS[ingress][0] or entity > SEG_BOUNDS[ingress][1]: return -1
  result = PUA_BASE + entity

proc newContainer*(kind, ingress: int, entity, depth: int): ContainerRef =
  result.kind = kind
  result.ingress = ingress
  result.entity = entity
  result.depth = depth

proc nest*(parent: ContainerRef, childIngress: int, childEntity: int): ContainerRef =
  ## 嵌套：子容器继承父深度+1，携带自己的分类标记
  newContainer(2, childIngress, childEntity, parent.depth + 1)

when isMainModule:
  echo "=== 容器自分类 · 进制标记验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 码位 → 进制入口（8 段数值判定）
  check("码位 U+E000 → 数字段", classify(0xE000) == 0)
  check("码位 U+E009 → 数字段", classify(0xE009) == 0)
  check("码位 U+E00A → 声母段", classify(0xE00A) == 1)
  check("码位 U+E021 → 声母段", classify(0xE021) == 1)
  check("码位 U+E022 → 韵母段", classify(0xE022) == 2)
  check("码位 U+E027 → 韵母段", classify(0xE027) == 2)
  check("码位 U+E028 → 韵尾段", classify(0xE028) == 3)
  check("码位 U+E0A7 → 韵尾段", classify(0xE0A7) == 3)
  check("码位 U+E0A8 → 声调段", classify(0xE0A8) == 4)
  check("码位 U+E147 → 声调段", classify(0xE147) == 4)
  check("码位 U+E148 → 颜色段", classify(0xE148) == 5)
  check("码位 U+E171 → 颜色段", classify(0xE171) == 5)
  check("码位 U+E172 → 声母大写", classify(0xE172) == 6)
  check("码位 U+E189 → 声母大写", classify(0xE189) == 6)
  check("码位 U+E18A → 韵母声调", classify(0xE18A) == 7)
  check("码位 U+E1C5 → 韵母声调", classify(0xE1C5) == 7)
  check("码位越界 U+E1C6 → -1", classify(0xE1C6) == -1)

  # 2. 段内索引 → 码位（数值构造，8 段回环一致）
  check("回环: 数字段", classify(codepointOf(0, 0)) == 0)
  check("回环: 声母段", classify(codepointOf(1, 10)) == 1)
  check("回环: 韵尾段", classify(codepointOf(3, 40)) == 3)
  check("回环: 颜色段", classify(codepointOf(5, 328)) == 5)
  check("回环: 声母大写", classify(codepointOf(6, 370)) == 6)
  check("回环: 韵母声调", classify(codepointOf(7, 453)) == 7)

  # 3. 容器自分类：嵌套携带各自标记
  let root = newContainer(0, 0, 3, 0)          # 根容器：数字段索引3
  let child = nest(root, 1, 15)                # 子容器：声母段索引15
  check("嵌套深度: 子=根+1", child.depth == 1)
  check("自分类: 子容器声明声母段", child.ingress == 1)
  check("自分类: 根容器声明数字段", root.ingress == 0)

  # 4. 容器内容按本段索引（不跨段引用）
  check("段内合法: 声母段索引 33", codepointOf(1, 33) == 0xE021)
  check("段外非法: 数字段索引 10 → -1", codepointOf(0, 10) == -1)
  check("段外非法: 颜色段索引 370 → -1", codepointOf(5, 370) == -1)
  check("段外非法: 韵母声调索引 455 → -1", codepointOf(7, 455) == -1)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)