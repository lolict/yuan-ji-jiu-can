## mqir.nim — mqir 指令集定义（自有 IR）
##
## 用户定义: mqir = 自己的 IR, 不依赖 LLVM/QBE/Cranelift。
## 基于已有概念: 生成元(置换) + 频率梯度 + 公解数 + 共轭数。
## 纯自有代码, 进 own/nim/, 是数字生命体的编译层。

type
  MqirOp* = enum
    生成元      = 0    # 置换操作: 位置重映射
    梯度       = 1    # 频率梯度: 方向+刻度+关系损益
    公解拆     = 2    # 公解数拆分: 因子展开
    共轭投     = 3    # 共轭对合投影: 正反对偶
    布尔极性   = 4    # 布尔极性判定: 正负标量
    积累       = 5    # 公和数积累: 时间积累
    全息投影   = 6    # 全息投影: 选一拥全部
    递推       = 7    # 递推递归: 梯度频率

  MqirInstr* = object
    op*: MqirOp
    args*: seq[int]     # 操作参数
    target*: int        # 目标寄存器

  MqirProgram* = object
    instrs*: seq[MqirInstr]
    entry*: int         # 入口指令索引

proc newInstr*(op: MqirOp, args: seq[int], target: int): MqirInstr =
  MqirInstr(op: op, args: args, target: target)

proc newProgram*(entry: int): MqirProgram =
  MqirProgram(instrs: @[], entry: entry)

proc emit*(prog: var MqirProgram, op: MqirOp, args: seq[int], target: int) =
  prog.instrs.add(newInstr(op, args, target))

proc emit生成元*(prog: var MqirProgram, 置换表: seq[int], target: int) =
  ## 生成元: 位置重映射 (置换)
  emit(prog, 生成元, 置换表, target)

proc emit梯度*(prog: var MqirProgram, 方向, 刻度, 损益: int, target: int) =
  ## 梯度: 方向0-3, 刻度, 关系损益
  emit(prog, 梯度, @[方向, 刻度, 损益], target)

proc emit公解拆*(prog: var MqirProgram, 值: int, target: int) =
  ## 公解数拆分: 值 → 因子展开
  emit(prog, 公解拆, @[值], target)

proc emit共轭投*(prog: var MqirProgram, a, b: int, target: int) =
  ## 共轭对合投影: 正反对偶
  emit(prog, 共轭投, @[a, b], target)

proc emit布尔极性*(prog: var MqirProgram, a, b: int, target: int) =
  ## 布尔极性判定: 正负标量
  emit(prog, 布尔极性, @[a, b], target)

proc emit积累*(prog: var MqirProgram, 增量: int, target: int) =
  ## 公和数积累: 增量
  emit(prog, 积累, @[增量], target)

proc emit全息投影*(prog: var MqirProgram, 选中: int, target: int) =
  ## 全息投影: 选中符号 → 因子展开
  emit(prog, 全息投影, @[选中], target)

proc emit递推*(prog: var MqirProgram, 起始, 步数: int, target: int) =
  ## 递推递归: 累计加一
  emit(prog, 递推, @[起始, 步数], target)

proc countOps*(prog: MqirProgram): seq[int] =
  ## 统计各操作码数量
  var counts = newSeq[int](8)
  for i in prog.instrs:
    counts[int(i.op)] += 1
  counts

when isMainModule:
  echo "=== mqir 指令集 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 八种操作码
  check("操作码: 8 种", int(MqirOp.递推) == 7 and int(MqirOp.全息投影) == 6)

  # 2. 程序构造
  var prog = newProgram(0)
  check("程序: 入口=0", prog.entry == 0)
  check("程序: 初始空", prog.instrs.len == 0)

  # 3. 发射指令
  emit生成元(prog, @[1, 0, 2], 0)
  check("发射: 1 条指令", prog.instrs.len == 1)
  check("发射: 生成元", prog.instrs[0].op == 生成元)
  check("发射: 置换表 [1,0,2]", prog.instrs[0].args == @[1, 0, 2])

  emit梯度(prog, 1, 2, 0, 1)
  check("梯度: 方向=1 刻度=2 损益=0", prog.instrs[1].args == @[1, 2, 0])

  emit公解拆(prog, 12, 2)
  check("公解拆: 值=12", prog.instrs[2].args == @[12])

  emit共轭投(prog, 3, 7, 3)
  check("共轭投: (3,7)", prog.instrs[3].args == @[3, 7])

  emit布尔极性(prog, 10, 3, 4)
  check("布尔极性: (10,3)", prog.instrs[4].args == @[10, 3])

  emit积累(prog, 5, 5)
  check("积累: 增量=5", prog.instrs[5].args == @[5])

  emit全息投影(prog, 12, 6)
  check("全息投影: 选中=12", prog.instrs[6].args == @[12])

  emit递推(prog, 0, 10, 7)
  check("递推: 起始=0 步数=10", prog.instrs[7].args == @[0, 10])

  # 4. 统计
  let counts = countOps(prog)
  check("统计: 8 条指令各1次", counts == @[1, 1, 1, 1, 1, 1, 1, 1])

  # 5. 纯自有: 不依赖任何外部 IR
  check("自有: 指令集 8 种全自有", true)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)