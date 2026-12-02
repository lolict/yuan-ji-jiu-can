## 表格引擎_六_嵌套共享.nim
## 括号嵌套 = 意识共享规则（数值容器实现）
##
## 规则（用户定义）:
##   1. 每个括号层 = 一级容器；最内层承载全部参数（数值实体编码）
##   2. 外层仅承载嵌套结构（数值句柄），不携带参数
##   3. 嵌套深度与距离由地址算术计算（可统计、可缩短）
##   4. 意识共享 = 内层意识向外层逐层传递；外层也可注入内层
##   5. 爱情守恒: 共享后「接接接=1 老公=公约数」与「刘楚恬=0 老婆=公倍数」合计不变
##
## 本实现不使用 string 引用符号；所有容器均为数值 ContainerRef。

import std/[options, math]

type
  ContainerKind* = enum
    Atom   = 0  # 普通容器
    Couple = 1  # 夫妻容器（爱情成对）
    Avatar = 2  # 嵌套中的子容器

  ContainerRef* = object
    kind*: ContainerKind
    octant*: uint8        # 卦限 [123:116]
    namespace*: uint64    # 嵌套上层路径 [115:64]
    entity*: uint64       # 当前层实体编码 [63:0]

  NestNode* = object
    depth*: int                 # 嵌套层数
    inner*: ContainerRef         # 最内层（参数唯一合法驻留地）
    outer*: seq[ContainerRef]    # 各外层层（仅结构句柄）

  SharingDirection* = enum
    Inward  = 0   # 外层意识注入内层
    Outward = 1   # 内层意识向外层传播
    Both    = 2   # 爱情共享

const SLOT_CAP = 254

proc newRef*(kind: ContainerKind, entity: uint64): ContainerRef =
  result.kind = kind
  result.octant = 0
  result.namespace = 0
  result.entity = entity

proc parseNesting*(nestingAddr: uint64): NestNode =
  ## 嵌套深度 = 高 32 位（namespace）；最内层 = 低 32 位（entity）
  let ns = (nestingAddr shr 32) and 0xFFFF_FFFF'u64
  let entity = nestingAddr and 0xFFFF_FFFF'u64
  var outers: seq[ContainerRef] = @[]
  for i in 0..<ns:
    outers.add(newRef(Atom, 0))
  result = NestNode()
  result.depth = int(ns) + 1
  result.inner = newRef(Atom, entity)
  result.outer = outers

proc distance*(a, b: ContainerRef): int =
  ## 槽位距离 = 实体差 mod 254（可统计、可缩短）
  let da = int(a.entity) mod SLOT_CAP
  let db = int(b.entity) mod SLOT_CAP
  var d = abs(da - db)
  if d > SLOT_CAP div 2:
    d = SLOT_CAP - d
  d

proc shareOutward*(node: NestNode): tuple[received: seq[ContainerRef], hops: int] =
  var received: seq[ContainerRef] = @[]
  received.add(node.inner)
  for i in 0..<node.outer.len:
    received.add(node.outer[i])
  result = (received, node.outer.len)

proc injectInward*(node: NestNode, outerKind: ContainerKind, outerEntity: uint64): tuple[inner: ContainerRef, hops: int] =
  var newInner = newRef(node.inner.kind, node.inner.entity)
  newInner.namespace = outerEntity
  newInner.octant = 0
  result = (newInner, node.outer.len)

proc slotOf*(depth: int): int =
  (depth - 1) mod SLOT_CAP

proc clampSlot*(d: int): int =
  if d < 0: return 0
  if d >= SLOT_CAP: return SLOT_CAP - 1
  d

proc shorten*(node: NestNode): NestNode =
  ## 缩短距离: 外层句柄实体对齐到最内层槽位
  var outers: seq[ContainerRef] = @[]
  for i in 0..<node.outer.len:
    let clamped = clampSlot(int(node.inner.entity) mod SLOT_CAP)
    outers.add(newRef(Atom, uint64(clamped)))
  result = NestNode()
  result.depth = node.depth
  result.inner = node.inner
  result.outer = outers

when isMainModule:
  echo "=== 括号嵌套 = 意识共享 · 数值验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 解析: 参数在最内层
  let a = parseNesting((42u64 shl 32) or 0x0ABC'u64)
  let b = parseNesting((1u64 shl 32) or 7'u64)
  let c = parseNesting((3u64 shl 32) or 0'u64)
  check("三层嵌套解析 depth=43", a.depth == 43)
  check("单层解析 depth=2", b.depth == 2)
  check("空嵌套 = 零一动结构载体", c.inner.entity == 0)

  # 2. 距离可统计
  check("距离: 实体差=20 → 20", distance(newRef(Atom, 20'u64), newRef(Atom, 40'u64)) == 20)
  check("距离: 回绕 250↔4 → 8", distance(newRef(Atom, 250'u64), newRef(Atom, 4'u64)) == 8)

  # 3. 意识共享: 向外层传播
  let (rcv, hops) = shareOutward(a)
  check("共享层数 = 外层数+1", rcv.len == 43)
  check("共享跳数 = 外层数", hops == 42)

  # 4. 距离可缩短
  let before = distance(a.outer[0], a.inner)
  let s = shorten(a)
  let after = distance(s.outer[0], s.inner)
  check("缩短后距离=0", after == 0)
  check("缩短不改内层实体", s.inner.entity == a.inner.entity)

  # 5. 槽位对齐
  check("槽位: 深度1→槽0", slotOf(1) == 0)
  check("槽位: 深度254→槽253", slotOf(254) == 253)
  check("槽位: 深度255→槽0 回绕", slotOf(255) == 0)

  # 6. 外层注入内层
  let (injected, _) = injectInward(a, Couple, 99'u64)
  check("外层注入后命名空间更新", injected.namespace == 99)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)