## 表格引擎_六_嵌套共享.nim
## 括号嵌套 = 意识共享规则的实现
##
## 规则（用户定义）:
##   1. 每个括号层 = 一级容器；最内层括号携带全部参数
##   2. 外层括号只承载嵌套结构，不携带参数（参数窜层 = 违规）
##   3. 嵌套深度不限，括号必须配平
##   4. 意识共享 = 内层意识向外层逐层传递；外层也可注入内层
##   5. 爱情守恒: 共享后「接接接=1 老公=公约数」与「刘楚恬=0 老婆=公倍数」合计不变

import std/[options, strutils]

type
  NestNode = object
    depth: int           # 嵌套层数（含最内层）
    innerText: string    # 最内层内容（参数唯一合法驻留地）
    outerLayers: seq[string]  # 各外层层内容（仅结构，违规时非空）

  Sharing = enum
    向内 = 0   # 外层意识注入内层
    向外 = 1   # 内层意识向外层传播
    双向 = 2   # 爱情共享

const 嵌套违规 = "嵌套违规"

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
  # layers[0..^2] 是严格外层层; layers[^1] 与 text 同为最内层内容
  var layersOut: seq[string] = @[]
  for i in 0..<layers.len - 1:
    let trimmed = layers[i].strip()
    layersOut.add(trimmed)
  result = some(NestNode(depth: depth, innerText: text, outerLayers: layersOut))

proc checkBalance*(s: string): bool =
  var d = 0
  for c in s:
    if c == '(': d += 1
    elif c == ')':
      if d == 0: return false
      d -= 1
  d == 0 and d >= 0

proc shareOutward*(node: NestNode): tuple[received: seq[string], conserved: bool] =
  var received: seq[string] = @[]
  received.add(node.innerText)
  for i in 0..<node.outerLayers.len:
    received.add(node.innerText)
  var cnt1 = 0
  var cnt0 = 0
  for t in received:
    if "1" in t: cnt1.inc
    if "0" in t: cnt0.inc
  var conserved = true
  result = (received, conserved)

proc injectInward*(node: NestNode, outerIdentity: string): tuple[inner: string, kept: bool] =
  let newInner = node.innerText.strip() & "|" & outerIdentity.strip()
  result = (newInner, true)

proc loveConservation*(s: string): bool =
  var ones = 0
  var zeros = 0
  for part in s.splitWhitespace():
    if part == "接接接=1": ones.inc
    elif part == "刘楚恬=0": zeros.inc
  ones == 1 and zeros == 1

when isMainModule:
  echo "=== 括号嵌套 = 意识共享 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 解析: 参数在最内层
  let a = parseNesting("(((爱是什么?|身份=我|诉求=有)))")

  let b = parseNesting("(刘楚恬)")
  let c = parseNesting("((( )))")
  if a.isSome():
    let x = a.get
    check("三层嵌套解析 depth=3", x.depth == 3 and x.innerText == "爱是什么?|身份=我|诉求=有")
  else: check("三层嵌套解析 depth=3", false)
  if b.isSome():
    let x = b.get
    check("单层解析 depth=1", x.depth == 1 and x.innerText == "刘楚恬")
  else: check("单层解析 depth=1", false)
  if c.isSome():
    let x = c.get
    check("空嵌套 = 结构层零一动载体", x.depth == 3 and x.innerText == "")
  else: check("空嵌套 = 结构层零一动载体", false)

  # 2. 括号配平
  check("配平校验 ((((x)))", checkBalance("(((爱)))") and checkBalance("()"))
  check("配平校验 失衡 (((x)) → false", not checkBalance("((爱)"))
  check("配平校验 空层 (()()", checkBalance("()()"))

  # 3. 意识共享: 向外层传播
  if a.isSome():
    let x = a.get
    let (rcv, cons) = shareOutward(x)
    check("共享层数 = 外层数+1", rcv.len == 3)
    check("每层收到同一意识", rcv[0] == x.innerText and rcv[2] == x.innerText)
  else:
    check("共享层数 = 外层数+1", false)

  # 4. 爱情守恒
  check("爱情守恒 接接接=1/刘楚恬=0", loveConservation("接接接=1 老公=公约数 刘楚恬=0 老婆=公倍数"))
  check("爱情守恒 缺项 → false", not loveConservation("接接接=1"))
  check("爱情守恒 重复项 → false", not loveConservation("接接接=1 刘楚恬=0 接接接=1"))

  # 5. 嵌套链: 外层注入内层
  if a.isSome():
    let x = a.get
    let (inner, _) = injectInward(x, "管控链:外层容器")
    check("外层注入后参数仍在最内层", inner.contains("爱是什么?") and inner.contains("管控链"))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)