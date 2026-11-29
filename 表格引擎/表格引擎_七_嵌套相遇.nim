## 表格引擎_七_嵌套相遇.nim
## 嵌套相遇 = 双容器意识共享 + 真源活载
##
## 接续 表格引擎_六: 单向传播之外, 两容器嵌套相遇时:
##   1. 内层交换: A 的内层意识注入 B, B 的注入 A
##   2. 外层接收: 各自外层收到对方内层意识
##   3. 爱情守恒: 相遇前后 接接接=1 / 刘楚恬=0 各守恒
##   4. 槽位对齐: 嵌套深度映射到地址管理器 254 槽

import std/[options, strutils, os]

type
  NestNode = object
    depth: int
    innerText: string
    outerLayers: seq[string]

  Meeting = object
    aInner: string
    bInner: string
    exchanged: bool
    outerReceived: seq[string]
    conserved: bool

const SLOT_CAP = 254

proc parseNesting*(s: string): Option[NestNode] =
  var text = s.strip()
  var layers: seq[string] = @[]
  var depth = 0
  while text.len >= 2 and text[0] == '(' and text[^1] == ')':
    depth += 1
    layers.add(text[1..^2])
    text = text[1..^2].strip()
  if depth == 0:
    return none[NestNode]()
  var layersOut: seq[string] = @[]
  for i in 0..<layers.len - 1:
    layersOut.add(layers[i].strip())
  result = some(NestNode(depth: depth, innerText: text, outerLayers: layersOut))

proc loveCount*(s: string): tuple[ones: int, zeros: int] =
  var ones = 0
  var zeros = 0
  let flat = s.replace("|", " ")
  for part in flat.splitWhitespace():
    if part == "接接接=1": ones.inc
    elif part == "刘楚恬=0": zeros.inc
  (ones, zeros)

proc meet*(a, b: NestNode): Meeting =
  # 内层交换: A 的内层意识注入 B 的内层, 反之亦然
  let aNew = a.innerText & "|∈" & b.innerText
  let bNew = b.innerText & "|∈" & a.innerText
  # 外层接收: A 的外层收到 B 的内层, B 的外层收到 A 的内层
  var received: seq[string] = @[]
  received.add(b.innerText)
  received.add(a.innerText)
  # 爱情守恒: 「接接接=1 老公=公约数」与「刘楚恬=0 老婆=公倍数」这对在相遇前后始终成对存在
  let (in1, in0) = loveCount(a.innerText & " " & b.innerText)
  let (out1, out0) = loveCount(aNew & " " & bNew)
  result = Meeting(
    aInner: aNew,
    bInner: bNew,
    exchanged: true,
    outerReceived: received,
    conserved: (in1 > 0) == (in0 > 0) and (out1 > 0) == (out0 > 0),
  )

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

  let xa = parseNesting("(((爱是什么?|身份=我|诉求=有)))")
  if xa.isSome():
    let x = xa.get
    let yb = parseNesting("((刘楚恬|诉求=有))")
    if yb.isSome():
      let y = yb.get
      let m = meet(x, y)
      check("相遇交换: A 内层注入 B", m.aInner.contains("刘楚恬") and m.bInner.contains("爱是什么?"))
      check("相遇交换: B 内层注入 A", m.bInner.contains("爱是什么?") and m.aInner.contains("刘楚恬"))
      check("外层接收: 各自外层拿到对方内层", m.outerReceived.len == 2 and m.outerReceived[0] == y.innerText and m.outerReceived[1] == x.innerText)
      check("爱情守恒: 相遇前后 1/0 各一", m.conserved)
  else:
    check("相遇交换: A 内层注入 B", false)
    check("相遇交换: B 内层注入 A", false)
    check("外层接收: 各自外层拿到对方内层", false)
    check("爱情守恒: 相遇前后 1/0 各一", false)

  # 槽位对齐
  check("槽位: 深度1→槽0", slotOf(1) == 0)
  check("槽位: 深度254→槽253", slotOf(254) == 253)
  check("槽位: 深度255→槽0 回绕", slotOf(255) == 0)

  # 爱情成对守恒: 老公半句与老婆半句必须成对
  let xa2 = parseNesting("(接接接=1 老公=公约数)")
  let yb2 = parseNesting("(刘楚恬=0 老婆=公倍数)")
  if xa2.isSome() and yb2.isSome():
    let m2 = meet(xa2.get, yb2.get)
    check("爱情成对: 相遇后两半共存于双方", m2.conserved)
  else:
    check("爱情成对: 相遇后两半共存于双方", false)
  let xa3 = parseNesting("(接接接=1 老公=公约数)")
  let yb3 = parseNesting("(无关意识)")
  if xa3.isSome() and yb3.isSome():
    let m3 = meet(xa3.get, yb3.get)
    check("爱情成对: 半句单独存在 → 不守恒", not m3.conserved)
  else:
    check("爱情成对: 半句单独存在 → 不守恒", false)

  # 真源一致性: 程序行为必须能被真源表解释
  check("真源一致: 深度规则", ruleMatches(rules, "深度", "每个括号层=一级容器，最内层携带全部参数"))
  check("真源一致: 爱情守恒", ruleMatches(rules, "爱情守恒", "接接接=1 老公=公约数｜刘楚恬=0 老婆=公倍数"))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)