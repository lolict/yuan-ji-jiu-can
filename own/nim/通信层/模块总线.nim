## 模块总线.nim — 模块间通信层
## 各模块通过总线互相调用
import ../元账本

proc 通信*(甲, 乙: 元元素): 决策 =
  ## 通信: 甲调用乙的配伍判定
  let 判定 = 配伍判定(甲, 乙)
  决策(可决策: true, 可配伍: 判定.配伍, 决策维度: 判定.不配伍维度, 决策类型: 0, 自由空间: 甲.拥有 * 3 + 乙.拥有 * 3)

when isMainModule:
  echo "=== 模块总线通信 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  + ", name
    else: inc(fail); echo "  x ", name

  let 甲 = 元元素(极性: 1, 分类: 0, 聚类: 0, 代数: 1, 主导: 1, 拥有: 1, 连接权: true, 边界: 0, 归属: 1, 视角: 0)
  let 乙 = 元元素(极性: 1, 分类: 0, 聚类: 0, 代数: 0, 主导: 0, 拥有: 0, 连接权: true, 边界: 0, 归属: 1, 视角: 0)
  let 通信结果 = 通信(甲, 乙)
  check("通信: 配伍成立", 通信结果.可配伍)
  check("通信: 自主决策", 通信结果.决策类型 == 0)
  check("通信: 自由空间>0", 通信结果.自由空间 > 0)
  echo "=== ", pass, " pass / ", fail, " fail ==="
  if fail > 0: quit(1)
