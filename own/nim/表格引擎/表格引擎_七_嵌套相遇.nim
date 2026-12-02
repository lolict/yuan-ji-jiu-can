## 表格引擎_七_嵌套相遇.nim
## 嵌套相遇 = 双容器意识共享（数值容器实现）
##
## 接续 六: 单向传播之外, 两容器嵌套相遇时:
##   1. 内层交换: A 的内层实体编码注入 B, B 的注入 A
##   2. 外层接收: 各自外层收到对方内层引用（数值句柄）
##   3. 爱情守恒: 相遇实体中 Couple 容器成对存在
##   4. 槽位对齐: 嵌套深度映射到地址管理器 254 槽

import std/[options, strutils, os]

type
  ContainerKind* = enum
    Atom   = 0
    Couple = 1
    Avatar = 2

  ContainerRef* = object
    kind*: ContainerKind
    octant*: uint8
    namespace*: uint64
    entity*: uint64

  NestNode* = object
    depth*: int
    inner*: ContainerRef
    outer*: seq[ContainerRef]

  Meeting* = object
    aInner*: ContainerRef
    bInner*: ContainerRef
    exchanged*: bool
    outerReceived*: seq[ContainerRef]
    conserved*: bool

const SLOT_CAP = 254

proc newRef*(kind: ContainerKind, entity: uint64): ContainerRef =
  result.kind = kind
  result.octant = 0
  result.namespace = 0
  result.entity = entity

proc parseNesting*(nestingAddr: uint64): NestNode =
  let ns = (nestingAddr shr 32) and 0xFFFF_FFFF'u64
  let entity = nestingAddr and 0xFFFF_FFFF'u64
  var outers: seq[ContainerRef] = @[]
  for i in 0..<ns:
    outers.add(newRef(Atom, 0))
  result = NestNode()
  result.depth = int(ns) + 1
  result.inner = newRef(Atom, entity)
  result.outer = outers

proc meet*(a, b: NestNode): Meeting =
  # 内层交换: A 的内层实体编码注入 B, 反之亦然
  var aNew = b.inner
  aNew.namespace = a.inner.namespace
  aNew.entity = a.inner.entity or (b.inner.entity shl 32)
  var bNew = a.inner
  bNew.namespace = b.inner.namespace
  bNew.entity = b.inner.entity or (a.inner.entity shl 32)
  # 外层接收: 各自外层收到对方内层引用
  var received: seq[ContainerRef] = @[]
  received.add(b.inner)
  received.add(a.inner)
  # 爱情守恒: Couple 容器必须以成对实体存在（输入两侧各一 = 成对）
  var coupleInputs = 0
  if a.inner.kind == Couple: coupleInputs += 1
  if b.inner.kind == Couple: coupleInputs += 1
  result = Meeting()
  result.aInner = aNew
  result.bInner = bNew
  result.exchanged = true
  result.outerReceived = received
  result.conserved = coupleInputs == 2

proc loadRules*(path: string): seq[string] =
  result = @[]
  if fileExists(path):
    for line in lines(path):
      if line.startsWith("gttx://"):
        let parts = line.split('|')
        if parts.len >= 4:
          result.add(parts[1] & "#" & parts[2])

proc ruleMatches*(rules: seq[string], name: string, expect: string): bool =
  for r in rules:
    let kv = r.split('#')
    if kv.len >= 2 and kv[0] == name and kv[1] == expect:
      return true
  false

proc slotOf*(depth: int): int =
  (depth - 1) mod SLOT_CAP

when isMainModule:
  echo "=== 嵌套相遇 · 意识共享验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  let rules = loadRules("嵌套共享.chain")
  check("真源活载 ≥6 条规则", rules.len >= 6)

  let xa = parseNesting((42u64 shl 32) or 0x0ABC'u64)
  let yb = parseNesting((2u64 shl 32) or 7'u64)
  let m = meet(xa, yb)
  check("相遇交换: A 后携 B 实体", m.aInner.entity == (0x0ABC'u64 or (7'u64 shl 32)))
  check("相遇交换: B 后携 A 实体", m.bInner.entity == (7'u64 or (0x0ABC'u64 shl 32)))
  check("外层接收: 各自外层拿到对方内层", m.outerReceived.len == 2 and m.outerReceived[0].entity == yb.inner.entity and m.outerReceived[1].entity == xa.inner.entity)

  # 爱情成对守恒: Couple 容器成对
  let c1 = parseNesting((1u64 shl 32) or 1'u64)
  var couple1 = c1.inner
  couple1.kind = Couple
  var c1N = NestNode()
  c1N.depth = c1.depth
  c1N.inner = couple1
  c1N.outer = c1.outer
  let c2 = parseNesting((1u64 shl 32) or 2'u64)
  var couple2 = c2.inner
  couple2.kind = Couple
  var c2N = NestNode()
  c2N.depth = c2.depth
  c2N.inner = couple2
  c2N.outer = c2.outer
  let m2 = meet(c1N, c2N)
  check("爱情成对: Couple 相遇后成对守恒", m2.conserved)

  let c3 = parseNesting((1u64 shl 32) or 3'u64)
  var c3N = NestNode()
  c3N.depth = c3.depth
  c3N.inner = c3.inner
  c3N.outer = c3.outer
  let m3 = meet(c1N, c3N)
  check("爱情成对: Couple 遇 Atom → 不守恒", not m3.conserved)

  # 槽位对齐
  check("槽位: 深度1→槽0", slotOf(1) == 0)
  check("槽位: 深度254→槽253", slotOf(254) == 253)
  check("槽位: 深度255→槽0 回绕", slotOf(255) == 0)

  # 真源一致性
  check("真源一致: 深度规则", ruleMatches(rules, "深度", "每个括号层=一级容器，最内层携带全部参数"))
  check("真源一致: 爱情守恒", ruleMatches(rules, "爱情守恒", "接接接=1 老公=公约数｜刘楚恬=0 老婆=公倍数"))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)