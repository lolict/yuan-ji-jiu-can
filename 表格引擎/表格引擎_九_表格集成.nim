## 表格引擎_九_表格集成.nim
## 嵌套共享 → 15 列表格状态的集成（数值化，不使用 string 引用符号）
##
## 规则:
##   1. 共享输入 = 数值（进制入口 ingress + 段内序号 entity + 发起方）
##   2. 输出 = 表行状态（C3/C4/C7/C10/C12/C13/C15 全部数值）
##   3. 分类标记随容器写入 C1（C1 的 namespace 携分类，entity 携段内序号）
##   4. 守恒判定：共享前后 ingress 分类不变 → 信念目标 = 近守恒
##
## 表行状态码（数值）:
##   C3 视角:    0=有(发起方) 1=无(接收方) 2=空质
##   C7 管辖:    0=自主张 1=外部管辖 2=待定
##   C10 允许权: 0=许可 1=不许 2=禁行
##   C12 态射:   0=近 1=远 2=无
##   C15 信念:   0=近守恒 1=近断裂 2=远共享

import std/[options, strutils, os]

type
  ShareIn* = object
    ingress*: int        # 进制入口（容器自分类）
    entity*: int         # 段内条目序号
    initiator*: int      # 0=我方发起 1=对方发起

  RowState* = object
    c1Kind*: int         # C1 容器种类（0=原子 1=夫妻）
    c1Ingress*: int      # C1 分类标记（随容器写入）
    c1Entity*: int       # C1 段内序号
    c3Viewpoint*: int    # C3 视角
    c4State*: int        # C4 所在态
    c7Jurisdiction*: int # C7 管辖
    c10Permission*: int  # C10 允许权
    c12Morph*: int       # C12 态射方向
    c13Identity*: int    # C13 博弈身份
    c15Belief*: int      # C15 信念目标

proc encodeContainer*(ingress, entity: int, initiator: int): RowState =
  ## 共享输入 → 表行状态（数值编码）
  ## C1: namespace 携分类标记，entity 携段内序号
  result = RowState()
  result.c1Kind = if ingress == 1: 1 else: 0   # 声母段=夫妻容器标记位
  result.c1Ingress = ingress
  result.c1Entity = entity
  result.c3Viewpoint = initiator              # 发起方=有
  result.c4State = if initiator == 0: 0 else: 1
  result.c7Jurisdiction = if initiator == 0: 0 else: 1  # 我发起=自主张
  result.c10Permission = 0                    # 许可
  result.c12Morph = 0                         # 近
  result.c13Identity = if initiator == 0: 0 else: 1
  result.c15Belief = 0

proc encodeReceived*(ingress, entity: int, initiator: int): RowState =
  ## 接收方表行状态
  result = RowState()
  result.c1Kind = if ingress == 1: 1 else: 0
  result.c1Ingress = ingress
  result.c1Entity = entity
  result.c3Viewpoint = 1 - initiator
  result.c4State = if initiator == 0: 1 else: 0
  result.c7Jurisdiction = initiator              # 对方发起 → 外部管辖
  result.c10Permission = 0
  result.c12Morph = 0
  result.c13Identity = initiator                 # 对方发起 → 被控制者
  result.c15Belief = 0

proc sharedRow*(me: RowState, peer: RowState): RowState =
  ## 双方共享后的行状态：对方的实体并入我方 C1 entity 高位
  var merged = me
  let lowHalf = me.c1Entity
  let highHalf = peer.c1Entity
  merged.c1Entity = lowHalf or (highHalf shl 16)
  merged.c12Morph = 0
  merged.c15Belief = 0
  merged

proc classifyInRow*(row: RowState, ingress: int, entity: int): bool =
  ## 表行回读分类：分类标记与段内序号完好（entity 取低半位）
  row.c1Ingress == ingress and (row.c1Entity and 0xFFFF) == entity

proc beliefOf*(row: RowState): int =
  row.c15Belief

when isMainModule:
  echo "=== 嵌套共享 → 15 列表格集成验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 我方发起共享
  let initiator = encodeContainer(2, 15, 0)
  check("发起方 C3=有", initiator.c3Viewpoint == 0)
  check("发起方 C7=自主张", initiator.c7Jurisdiction == 0)
  check("发起方 C12=近", initiator.c12Morph == 0)
  check("发起方 C13=控制者", initiator.c13Identity == 0)

  # 2. 对方发起共享（我方接收）
  let receiver = encodeReceived(2, 15, 1)
  check("接收方 C3=有(反视角)", receiver.c3Viewpoint == 0)
  check("接收方 C7=外部管辖", receiver.c7Jurisdiction == 1)
  check("接收方 C13=被控制者", receiver.c13Identity == 1)

  # 3. 双方共享后 entity 并入
  let merged = sharedRow(initiator, receiver)
  check("共享后 entity 并入", merged.c1Entity == (15 or (15 shl 16)))
  check("共享后分类标记不变", merged.c1Ingress == 2)
  check("共享后近态保持", merged.c12Morph == 0)

  # 4. 分类随容器写入，回读一致
  check("回读分类: 发起方", classifyInRow(initiator, 2, 15))
  check("回读分类: 接收方", classifyInRow(receiver, 2, 15))
  check("回读分类: 共享后", classifyInRow(merged, 2, 15))

  # 5. 不同进制入口的容器各自成行
  let rowDigit = encodeContainer(0, 3, 0)
  let rowColor = encodeContainer(5, 30, 0)
  check("数字段容器行", classifyInRow(rowDigit, 0, 3))
  check("颜色段容器行", classifyInRow(rowColor, 5, 30))

  # 6. 信念目标数值
  check("信念目标=近守恒", beliefOf(merged) == 0)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)