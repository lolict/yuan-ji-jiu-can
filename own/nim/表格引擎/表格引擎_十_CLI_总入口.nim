## 表格引擎_十_CLI_总入口.nim
## CLI 总入口：数字入参 → 数值表行状态（能跑的命令）
##
## 用法:
##   表格引擎_十 总入 <进制入口0-7> <段内序号> <发起方0/1>
##   表格引擎_十 共享 <我方入口> <我方序号> <对方入口> <对方序号> <发起方0/1>
##   表格引擎_十 验
##
## 流程（数值链，不使用 string 引用符号）:
##   统计活载(八) → 码位构造/回环校验 → 表行编码(九) → 共享并(九) → 输出数值

import std/[strutils, os]
import 表格引擎_八_容器自分类
import 表格引擎_九_表格集成

proc render*(row: RowState): string =
  ## 行状态 → 数值展示串（仅展示，不作为引用符号）
  result = "C1:" & $row.c1Kind & "." & $row.c1Ingress & "." & $row.c1Entity &
           " C3:" & $row.c3Viewpoint &
           " C4:" & $row.c4State &
           " C7:" & $row.c7Jurisdiction &
           " C10:" & $row.c10Permission &
           " C12:" & $row.c12Morph &
           " C13:" & $row.c13Identity &
           " C15:" & $row.c15Belief

proc cmd入(args: seq[string]) =
  if args.len != 3:
    echo "用法: 总入 <进制入口0-7> <段内序号> <发起方0/1>"
    quit(1)
  let ingress = parseInt(args[0])
  let entity = parseInt(args[1])
  let initiator = parseInt(args[2])
  let stats = loadStatistics("../hanzi-addr/码位表.toml")
  if ingress < 0 or ingress > 7:
    echo "进制入口: 只认 0-7（未统计 8 段）"
    quit(1)
  if entity < 0:
    echo "段内序号: 负数不存在"
    quit(1)
  let cp = codepointOf(stats, ingress, entity)
  if cp == -1:
    echo "未统计: 该段序号不在你的统计内 → -1"
    quit(1)
  let back = classify(stats, cp)
  if back != ingress:
    echo "码位回环失败: 分类=" & $back
    quit(1)
  let row = if initiator == 0: encodeContainer(ingress, entity, 0)
            else: encodeReceived(ingress, entity, 1)
  echo render(row)

proc cmd共享(args: seq[string]) =
  if args.len != 5:
    echo "用法: 共享 <我方入口> <我方序号> <对方入口> <对方序号> <发起方0/1>"
    quit(1)
  let myIng = parseInt(args[0])
  let myEnt = parseInt(args[1])
  let peerIng = parseInt(args[2])
  let peerEnt = parseInt(args[3])
  let initiator = parseInt(args[4])
  let stats = loadStatistics("../hanzi-addr/码位表.toml")
  if codepointOf(stats, myIng, myEnt) == -1 or codepointOf(stats, peerIng, peerEnt) == -1:
    echo "未统计: 一方不在你的统计内 → -1"
    quit(1)
  let me = if initiator == 0: encodeContainer(myIng, myEnt, 0)
           else: encodeReceived(myIng, myEnt, 1)
  let peer = if initiator == 0: encodeReceived(peerIng, peerEnt, 1)
             else: encodeContainer(peerIng, peerEnt, 0)
  let merged = sharedRow(me, peer)
  echo "发起方: " & render(me)
  echo "接收方: " & render(peer)
  echo "共享后: " & render(merged)

proc cmd验() =
  echo "=== CLI 总入口 · 链路验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name
  let stats = loadStatistics("../hanzi-addr/码位表.toml")
  check("统计活载 8 段 454 条", stats.segments.len == 8 and stats.total == 454)
  check("码位: 声母段第 1 条 → U+E00B", codepointOf(stats, 1, 1) == 0xE00B)
  check("回环: U+E00B → 声母段", classify(stats, 0xE00B) == 1)
  check("未统计: 韵母声调序号 60 → -1", codepointOf(stats, 7, 60) == -1)
  let me = encodeContainer(3, 40, 0)
  let peer = encodeReceived(5, 30, 1)
  let merged = sharedRow(me, peer)
  check("发起方分类写入 C1", me.c1Ingress == 3 and me.c1Entity == 40)
  check("接收方分类写入 C1", peer.c1Ingress == 5 and peer.c1Entity == 30)
  check("共享后双实体并入", (merged.c1Entity and 0xFFFF) == 40 and (merged.c1Entity shr 16) == 30)
  check("共享后分类保持", classifyInRow(merged, 3, 40))
  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)

when isMainModule:
  if commandLineParams().len == 0:
    echo "表格引擎_十 · CLI 总入口"
    echo "总入 <进制入口0-7> <段内序号> <发起方0/1>"
    echo "共享 <我方入口> <我方序号> <对方入口> <对方序号> <发起方0/1>"
    echo "验"
    quit(0)
  let all = commandLineParams()
  case all[0]:
  of "总入":
    cmd入(all[1..^1])
  of "共享":
    cmd共享(all[1..^1])
  of "验":
    cmd验()
  else:
    echo "未知子命令: " & all[0]
    quit(1)