## mqir2c_test.nim — 端到端验收: mqir → C → gcc 编译 → 运行
##
## 最小链第三步: 验证转译器输出的 C 代码能被 gcc 编译并运行。

import mqir, mqir2c, std/[os, strutils, osproc]

when isMainModule:
  echo "=== 端到端: mqir -> C -> gcc 编译 -> 运行 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  + ", name
    else: inc(fail); echo "  x ", name

  # 构造一个完整程序
  var prog = newProgram(0)
  emit梯度(prog, 0, 5, 0, 0)        # 频率: 5*5=25
  emit公解拆(prog, 12, 1)           # 公解拆: 12 → 2*2*3=12
  emit共轭投(prog, 3, 7, 2)         # 共轭投: 3+7=10
  emit积累(prog, 10, 3)             # 积累: r3 += 10
  emit全息投影(prog, 12, 4)         # 全息投影: 12 → 2+2+3=7
  emit递推(prog, 0, 5, 5)           # 递推: 0 起 5 步 → 5
  emit布尔极性(prog, 25, 10, 6)     # 布尔极性: 25 vs 10 → +1

  let c = generateC(prog)
  check("C code generated", c.len > 0)

  # 写入临时文件
  let cFile = "/tmp/opencode/mqir_test.c"
  let binFile = "/tmp/opencode/mqir_test"
  writeFile(cFile, c)
  check("C file written", fileExists(cFile))

  # gcc 编译
  let compileResult = execCmdEx("gcc -o " & binFile & " " & cFile & " -lm")
  check("gcc compile success", compileResult.exitCode == 0)
  check("binary created", fileExists(binFile))

  # 运行
  if fileExists(binFile):
    let runResult = execCmdEx(binFile)
    check("binary runs", runResult.exitCode == 0)
    check("output contains done", runResult.output.contains("done"))

  echo "=== ", pass, " pass / ", fail, " fail ==="
  if fail > 0: quit(1)