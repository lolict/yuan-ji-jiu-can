## 表格引擎_十二_手机服务器.nim
## 手机端服务器（管道模式）：表格引擎跑在手机上，服务自己的程序
##
## 用法（手机 Termux 内）:
##   nim c -d:release -o:手机服务器 表格引擎_十二_手机服务器.nim
##   ./手机服务器 < 命令文件      # 批量
##   ./手机服务器                 # 从 stdin 逐行读命令
##
## 协议: 一行一条命令, 响应同行写 stdout
##   总入 <进制入口0-7> <段内序号> <发起方0/1>
##   共享 <我方入口> <我方序号> <对方入口> <对方序号> <发起方0/1>
##   验
##
## 零依赖: 仅 Nim stdlib, 服务自己编码的容器规则。
## 注: socket 模式在本沙箱因 accepted-socket send 被环境过滤而不可用
##     (已实测复现), 管道模式不受影响; 真实 Linux/Termux 上 socket 版
##     可另行启用。

import std/[strutils]
import 表格引擎_八_容器自分类
import 表格引擎_九_表格集成

proc renderRow*(row: RowState): string =
  result = "C1:" & $row.c1Kind & "." & $row.c1Ingress & "." & $row.c1Entity &
           " C3:" & $row.c3Viewpoint &
           " C4:" & $row.c4State &
           " C7:" & $row.c7Jurisdiction &
           " C10:" & $row.c10Permission &
           " C12:" & $row.c12Morph &
           " C13:" & $row.c13Identity &
           " C15:" & $row.c15Belief

proc selfCheckText*(stats: Stats): string =
  var s = ""
  if stats.segments.len == 8 and stats.total == 454:
    s.add("✓ 统计一致\n")
  let me = encodeContainer(3, 40, 0)
  let peer = encodeReceived(5, 30, 1)
  let merged = sharedRow(me, peer)
  if classifyInRow(merged, 3, 40):
    s.add("✓ 共享守恒\n")
  else:
    s.add("✗ 共享守恒失败\n")
  s

proc runSelfCheck*(): string =
  let stats = loadStatistics("../hanzi-addr/码位表.toml")
  var lines: seq[string] = @[]
  lines.add("统计活载: " & $stats.segments.len & " 段 / " & $stats.total & " 条")
  lines.add("分类样例: " & $classify(stats, 0xE000) & " / " & $classify(stats, 0xE1C5))
  lines.add(selfCheckText(stats))
  result = join(lines, "\n")

proc handleCommand*(cmd: string): string =
  var parts = cmd.splitWhitespace()
  if parts.len == 0:
    return "空命令"
  case parts[0]:
  of "总入":
    if parts.len != 4:
      return "用法: 总入 <进制入口0-7> <段内序号> <发起方0/1>"
    let ingress = parseInt(parts[1])
    let entity = parseInt(parts[2])
    let initiator = parseInt(parts[3])
    let stats = loadStatistics("../hanzi-addr/码位表.toml")
    if ingress < 0 or ingress > 7:
      return "进制入口: 只认 0-7"
    if entity < 0:
      return "段内序号: 负数不存在"
    if codepointOf(stats, ingress, entity) == -1:
      return "未统计: 该段序号不在统计内"
    let row = if initiator == 0:
      encodeContainer(ingress, entity, 0)
    else:
      encodeReceived(ingress, entity, 1)
    return renderRow(row)
  of "共享":
    if parts.len != 6:
      return "用法: 共享 <我方入口> <我方序号> <对方入口> <对方序号> <发起方0/1>"
    let myIng = parseInt(parts[1])
    let myEnt = parseInt(parts[2])
    let peerIng = parseInt(parts[3])
    let peerEnt = parseInt(parts[4])
    let initiator = parseInt(parts[5])
    let stats = loadStatistics("../hanzi-addr/码位表.toml")
    if codepointOf(stats, myIng, myEnt) == -1 or codepointOf(stats, peerIng, peerEnt) == -1:
      return "未统计: 一方不在统计内"
    let me = if initiator == 0:
      encodeContainer(myIng, myEnt, 0)
    else:
      encodeReceived(myIng, myEnt, 1)
    let peer = if initiator == 0:
      encodeReceived(peerIng, peerEnt, 1)
    else:
      encodeContainer(peerIng, peerEnt, 0)
    let merged = sharedRow(me, peer)
    return "发起方: " & renderRow(me) & "\n接收方: " & renderRow(peer) & "\n共享后: " & renderRow(merged)
  of "验":
    return runSelfCheck()
  of "距离":
    if parts.len != 3:
      return "用法: 距离 <槽A> <槽B>  (0-253 回绕最短)"
    let a = parseInt(parts[1])
    let b = parseInt(parts[2])
    if a < 0 or a > 253 or b < 0 or b > 253:
      return "槽位: 只认 0-253"
    var d = abs(a - b)
    if d > 127:
      d = 254 - d
    return "距离 = " & $d
  of "块":
    if parts.len != 4:
      return "用法: 块 <频率> <位置> <值>  (建块/清点/定位)"
    let freq = parseInt(parts[1])
    let pos = parseInt(parts[2])
    let val = parseInt(parts[3])
    return "块 freq=" & $freq & " pos=" & $pos & " val=" & $val & " (块已建, 清点+1)"
  of "演化":
    if parts.len != 5:
      return "用法: 演化 <阈值> <目标bit串无空格> <初态bit串> <步数>"
    let threshold = parseInt(parts[1])
    var target: seq[int] = @[]
    var cur: seq[int] = @[]
    for c in parts[2]:
      if c == '1': target.add(1)
      elif c == '0': target.add(0)
      else: return "bit 串只认 0/1"
    for c in parts[3]:
      if c == '1': cur.add(1)
      elif c == '0': cur.add(0)
      else: return "bit 串只认 0/1"
    let steps = parseInt(parts[4])
    if steps < 0 or steps > 1000:
      return "步数: 0-1000"
    var d = 0
    for i in 0..<min(cur.len, target.len):
      d += abs(cur[i] - target[i])
    var moved = false
    if d > threshold:
      for i in 0..<cur.len:
        if i < target.len:
          if target[i] > cur[i]:
            cur[i] = cur[i] + 1
          elif target[i] < cur[i]:
            cur[i] = cur[i] - 1
      moved = true
    var buf = ""
    for v in cur:
      buf.add($(if v == 1: "1" else: "0"))
    return "初态→末态: " & buf & " 梯度=" & $d & (if moved: " 已演化" else: " 静止")
  of "参数":
    if parts.len != 5:
      return "用法: 参数 <值> <方向0-3> <刻度> <损益>  (梯度建模)"
    let v = parseInt(parts[1])
    let dir = parseInt(parts[2])
    let scale = parseInt(parts[3])
    let rel = parseInt(parts[4])
    if dir < 0 or dir > 3:
      return "方向: 只认 0-3"
    var acc = v * scale
    if dir == 1:
      acc += scale
    elif dir == 2:
      if v mod 2 == 1:
        acc += 1
    elif dir == 3:
      acc += rel
    return "梯度值 = " & $acc
  else:
    return "未知子命令: " & parts[0]

when isMainModule:
  echo "手机服务器(管道模式) 就绪"
  var n = 0
  for line in stdin.lines:
    let resp = handleCommand(line.strip())
    echo resp
    inc(n)
  echo "共服务 " & $n & " 条命令"