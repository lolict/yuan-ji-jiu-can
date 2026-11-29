## 表格引擎_八_容器自分类.nim
## 容器自分类 = 进制标记（统计活载版）
##
## 规则（用户定义）:
##   1. 容器内包含自己的分类：每个容器携带进制入口标记（数值）
##   2. 只认用户统计过的条目：码位表.toml 里有多少条，就有多少条；
##      没统计的一律不存在（返回 -1）
##   3. 符号经私有码位寻址（U+E000 起），不裸串
##   4. 嵌套：每层容器声明自己的分类，内容只按本段已统计条目索引
##
## 段边界全部由统计文件运行时推导，不硬编码。

import std/[options, strutils, os]

type
  Ingress* = enum
    数字段   = 0
    声母段   = 1
    韵母段   = 2
    韵尾段   = 3
    声调段   = 4
    颜色段   = 5
    声母大写 = 6
    韵母声调 = 7

  Entry* = object
    key*: string
    codepoint*: int

  Segment* = object
    name*: string
    ingress*: int
    start*: int        # 本段起始私有码位
    count*: int        # 用户统计的条目数
    entries*: seq[Entry]

  Stats* = object
    segments*: seq[Segment]
    total*: int        # 用户统计的总条目数

  ContainerRef* = object
    kind*: int          # 0=原子 1=夫妻 2=嵌套子容器
    ingress*: int       # 进制入口：容器自分类
    entity*: int        # 本段内条目序号（键序）
    depth*: int         # 嵌套层数

const INGRESS_NAMES: array[8, string] = [
  "数字", "声母", "韵母", "韵尾组", "声调", "颜色", "声母大写", "韵母声调",
]

proc parseHex*(s: string): int =
  let body = s.replace("U+", "").replace("u+", "")
  let upper = body.toUpper()
  result = 0
  for c in upper:
    case c:
    of '0'..'9': result = result * 16 + (ord(c) - ord('0'))
    of 'A'..'F': result = result * 16 + (ord(c) - ord('A') + 10)
    else: return -1

proc loadStatistics*(path: string): Stats =
  ## 活载用户统计文件：段边界与条目全部来自文件，不自造
  result.segments = @[]
  result.total = 0
  if not fileExists(path):
    return
  var cur: Segment = default(Segment)
  cur.ingress = -1
  for raw in lines(path):
    let line = raw.strip()
    if line.len == 0 or line.startsWith("#"):
      continue
    if line.startsWith("[") and line.endsWith("]"):
      if cur.ingress >= 0:
        result.segments.add(cur)
        result.total += cur.count
      let name = line[1..^2].strip()
      cur = Segment(name: name, ingress: -1, start: -1, count: 0, entries: @[])
      for i, n in INGRESS_NAMES:
        if n == name:
          cur.ingress = i
          break
      continue
    if line.contains("="):
      let parts = line.split("=")
      if parts.len >= 2:
        let key = parts[0].strip()
        let val = parts[1].strip().replace("\"", "")
        let cp = parseHex(val)
        if cp >= 0 and cur.ingress >= 0:
          cur.entries.add(Entry(key: key, codepoint: cp))
          if cur.count == 0:
            cur.start = cp
          cur.count += 1
  if cur.ingress >= 0:
    result.segments.add(cur)
    result.total += cur.count

proc classify*(stats: Stats, codepoint: int): int =
  ## 码位 → 进制入口：只认统计过的条目，未统计 → -1
  for s in stats.segments:
    if codepoint >= s.start and codepoint < s.start + s.count:
      return s.ingress
  return -1

proc indexInSegment*(stats: Stats, ingress: int, codepoint: int): int =
  ## 段内条目序号（用户统计的第几条）
  for s in stats.segments:
    if s.ingress == ingress and codepoint >= s.start and codepoint < s.start + s.count:
      return codepoint - s.start
  return -1

proc codepointOf*(stats: Stats, ingress: int, entity: int): int =
  ## 段内条目序号 → 私有码位（只返回已统计的）
  for s in stats.segments:
    if s.ingress == ingress and entity < s.count:
      return s.start + entity
  return -1

proc newContainer*(kind, ingress: int, entity, depth: int): ContainerRef =
  result.kind = kind
  result.ingress = ingress
  result.entity = entity
  result.depth = depth

proc nest*(parent: ContainerRef, childIngress: int, childEntity: int): ContainerRef =
  newContainer(2, childIngress, childEntity, parent.depth + 1)

when isMainModule:
  echo "=== 容器自分类 · 统计活载验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  let stats = loadStatistics("../hanzi-addr/码位表.toml")

  # 1. 只认统计过的：文件里有几段就是几段
  check("统计: 8 段全部活载", stats.segments.len == 8)
  check("统计: 总条目 454", stats.total == 454)
  check("统计: 数字段 10 条", stats.segments[0].count == 10)
  check("统计: 声母段 24 条", stats.segments[1].count == 24)
  check("统计: 韵母段 6 条", stats.segments[2].count == 6)
  check("统计: 韵尾组 128 条", stats.segments[3].count == 128)
  check("统计: 声调 160 条", stats.segments[4].count == 160)
  check("统计: 颜色 42 条", stats.segments[5].count == 42)
  check("统计: 声母大写 24 条", stats.segments[6].count == 24)
  check("统计: 韵母声调 60 条", stats.segments[7].count == 60)

  # 2. 分类：只认统计过的码位
  check("分类 U+E000 → 数字段", classify(stats, 0xE000) == 0)
  check("分类 U+E009 → 数字段", classify(stats, 0xE009) == 0)
  check("分类 U+E00A → 声母段", classify(stats, 0xE00A) == 1)
  check("分类 U+E171 → 颜色段", classify(stats, 0xE171) == 5)
  check("分类 U+E1C5 → 韵母声调", classify(stats, 0xE1C5) == 7)
  check("未统计 U+E1C6 → -1", classify(stats, 0xE1C6) == -1)
  check("未统计 U+DFFF → -1", classify(stats, 0xDFFF) == -1)

  # 3. 段内序号 ↔ 码位 互转（只统计过的）
  check("序号: 数字段第 0 条 → U+E000", codepointOf(stats, 0, 0) == 0xE000)
  check("序号: 韵母声调第 59 条 → U+E1C5", codepointOf(stats, 7, 59) == 0xE1C5)
  check("序号: 段内第 0 条 → 序号 0", indexInSegment(stats, 0, 0xE000) == 0)
  check("序号: 段末第 59 条 → 序号 59", indexInSegment(stats, 7, 0xE1C5) == 59)

  # 4. 越界序号返回 -1（没统计的不存在）
  check("越界序号 455 → -1", codepointOf(stats, 7, 455) == -1)
  check("段外序号: 数字段索引 10 → -1", codepointOf(stats, 0, 10) == -1)

  # 5. 嵌套自分类
  let root = newContainer(0, 0, 3, 0)
  let child = nest(root, 1, 15)
  check("嵌套深度: 子=根+1", child.depth == 1)
  check("自分类: 子声明声母段", child.ingress == 1)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)