## mqir2c.nim — mqir 转译器 (自有 IR → C)
##
## 最小链第二步: mqir 程序 → C 代码。
## 不依赖 LLVM/QBE/Cranelift, 纯自有转译器。
## 输出标准 C, 任何 NDK/gcc 都能编。

import mqir, std/[strutils]

proc generateC*(prog: MqirProgram): string =
  var lines: seq[string] = @[]
  lines.add("#include <stdint.h>")
  lines.add("#include <stdio.h>")
  lines.add("")
  lines.add("int main(void) {")
  lines.add("    int64_t r0 = 0, r1 = 0, r2 = 0, r3 = 0;")
  lines.add("    int64_t r4 = 0, r5 = 0, r6 = 0, r7 = 0;")
  lines.add("    (void)r0;(void)r1;(void)r2;(void)r3;")
  lines.add("    (void)r4;(void)r5;(void)r6;(void)r7;")
  for i, instr in prog.instrs:
    case instr.op:
    of 生成元:
      var perm = ""
      for j, v in instr.args:
        perm.add($(v) & (if j < instr.args.len-1: ", " else: ""))
      lines.add("    // 生成元: 置换")
      lines.add("    { int64_t _t[" & $(instr.args.len) & "] = {" & perm & "};")
      lines.add("      int64_t _r = 0;")
      for j, v in instr.args:
        lines.add("      _r += _t[" & $j & "];")
      lines.add("      r" & $(instr.target) & " = _r; }")
    of 梯度:
      let 方向 = instr.args[0]
      let 刻度 = instr.args[1]
      let 损益 = instr.args[2]
      lines.add("    // 梯度: 方向=" & $(方向) & " 刻度=" & $(刻度) & " 损益=" & $(损益))
      var grad = $(刻度) & " * " & $(刻度)
      if 方向 == 1:
        grad.add(" + " & $(刻度))
      elif 方向 == 2 and 刻度 mod 2 == 1:
        grad.add(" + 1")
      elif 方向 == 3:
        grad.add(" + " & $(损益))
      lines.add("    r" & $(instr.target) & " = " & grad & ";")
    of 公解拆:
      let 值 = instr.args[0]
      var x = 值.abs
      var factors: seq[string] = @[]
      if x > 1:
        var d = 2
        while d * d <= x:
          while x mod d == 0:
            factors.add($(d))
            x = x div d
          d += 1
        if x > 1:
          factors.add($(x))
      if factors.len > 0:
        var fs = ""
        for j, f in factors:
          fs.add(f & (if j < factors.len-1: " * " else: ""))
        lines.add("    // 公解拆: " & $(值) & " -> " & fs)
        lines.add("    r" & $(instr.target) & " = " & fs & ";")
      else:
        lines.add("    // 公解拆: " & $(值) & " -> 无因子")
        lines.add("    r" & $(instr.target) & " = " & $(值) & ";")
    of 共轭投:
      let a = instr.args[0]
      let b = instr.args[1]
      lines.add("    // 共轭投: (" & $(a) & "," & $(b) & ")")
      lines.add("    r" & $(instr.target) & " = (" & $(a) & ") + (" & $(b) & ");")
    of 布尔极性:
      let a = instr.args[0]
      let b = instr.args[1]
      lines.add("    // 布尔极性: (" & $(a) & "," & $(b) & ")")
      lines.add("    if (" & $(a) & " > " & $(b) & ") r" & $(instr.target) & " = 1;")
      lines.add("    else if (" & $(a) & " < " & $(b) & ") r" & $(instr.target) & " = -1;")
      lines.add("    else r" & $(instr.target) & " = 0;")
    of 积累:
      let 增量 = instr.args[0]
      lines.add("    // 积累: +" & $(增量))
      lines.add("    r" & $(instr.target) & " = r" & $(instr.target) & " + " & $(增量) & ";")
    of 全息投影:
      let 选中 = instr.args[0]
      var x = 选中.abs
      var factors: seq[string] = @[]
      if x > 1:
        var d = 2
        while d * d <= x:
          while x mod d == 0:
            factors.add($(d))
            x = x div d
          d += 1
        if x > 1:
          factors.add($(x))
      if factors.len > 0:
        var fs = ""
        for j, f in factors:
          fs.add(f & (if j < factors.len-1: " + " else: ""))
        lines.add("    // 全息投影: " & $(选中) & " -> " & fs)
        lines.add("    r" & $(instr.target) & " = " & fs & ";")
      else:
        lines.add("    // 全息投影: " & $(选中) & " -> 无因子")
        lines.add("    r" & $(instr.target) & " = " & $(选中) & ";")
    of 递推:
      let 起始 = instr.args[0]
      let 步数 = instr.args[1]
      lines.add("    // 递推: " & $(起始) & " 起 " & $(步数) & " 步")
      lines.add("    r" & $(instr.target) & " = " & $(起始) & ";")
      lines.add("    for (int _i = 0; _i < " & $(步数) & "; _i++) r" & $(instr.target) & "++;")
  lines.add("    printf(\"done\\n\");")
  lines.add("    return 0;")
  lines.add("}")
  result = join(lines, "\n")

when isMainModule:
  echo "=== mqir -> C 转译器 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  + ", name
    else: inc(fail); echo "  x ", name

  var prog = newProgram(0)
  emit生成元(prog, @[1, 0, 2], 0)
  emit梯度(prog, 1, 2, 0, 1)
  emit公解拆(prog, 12, 2)
  emit共轭投(prog, 3, 7, 3)
  emit布尔极性(prog, 10, 3, 4)
  emit积累(prog, 5, 5)
  emit全息投影(prog, 12, 6)
  emit递推(prog, 0, 10, 7)

  let c = generateC(prog)
  check("C code generated", c.len > 0)
  check("has main", c.contains("int main(void)"))
  check("has include", c.contains("#include"))
  check("has 生成元", c.contains("生成元"))
  check("has 梯度", c.contains("梯度"))
  check("has 公解拆", c.contains("公解拆"))
  check("has 共轭投", c.contains("共轭投"))
  check("has 布尔极性", c.contains("布尔极性"))
  check("has 积累", c.contains("积累"))
  check("has 全息投影", c.contains("全息投影"))
  check("has 递推", c.contains("递推"))
  check("has for loop", c.contains("for (int _i"))
  check("has printf", c.contains("printf"))
  check("has return 0", c.contains("return 0"))
  check("公解拆 12 -> 2*2*3", c.contains("2 * 2 * 3"))
  check("梯度 方向1 = 2*2+2", c.contains("2 * 2 + 2"))

  echo "=== ", pass, " pass / ", fail, " fail ==="
  if fail > 0: quit(1)