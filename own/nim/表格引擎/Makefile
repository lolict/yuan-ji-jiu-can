NIM ?= nim
NIMCACHE ?= /tmp/opencode/nimcache

all: bin/引擎 bin/嵌套共享 bin/嵌套相遇 bin/容器自分类 bin/表格集成 bin/表格引擎十 bin/手机服务器 bin/频率梯度 bin/自观测演化 bin/参数化频率梯度 bin/布尔频率梯度 bin/时序自维持 bin/全息链路 bin/性能基准 bin/田字格 bin/共享比特 bin/智慧字体 bin/3D文档 bin/梯度文档 bin/全息感知代理 bin/全息投影守恒 bin/频率梯度递推 bin/生长时

bin/引擎: 主.nim 表.nim 边界.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/引擎 主.nim

bin/验: 验.nim 边界.nim 表.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/验 验.nim

bin/嵌套共享: 表格引擎_六_嵌套共享.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/嵌套共享 表格引擎_六_嵌套共享.nim

bin/嵌套相遇: 表格引擎_七_嵌套相遇.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/嵌套相遇 表格引擎_七_嵌套相遇.nim

bin/容器自分类: 表格引擎_八_容器自分类.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/容器自分类 表格引擎_八_容器自分类.nim

bin/表格集成: 表格引擎_九_表格集成.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/表格集成 表格引擎_九_表格集成.nim

bin/表格引擎十: 表格引擎_十_CLI_总入口.nim 表格引擎_八_容器自分类.nim 表格引擎_九_表格集成.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/表格引擎十 表格引擎_十_CLI_总入口.nim

bin/手机服务器: 表格引擎_十二_手机服务器.nim 表格引擎_八_容器自分类.nim 表格引擎_九_表格集成.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/手机服务器 表格引擎_十二_手机服务器.nim

bin/频率梯度: 表格引擎_十四_频率梯度.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/频率梯度 表格引擎_十四_频率梯度.nim

bin/自观测演化: 表格引擎_十五_自观测演化.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/自观测演化 表格引擎_十五_自观测演化.nim

bin/参数化频率梯度: 表格引擎_十六_参数化频率梯度.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/参数化频率梯度 表格引擎_十六_参数化频率梯度.nim

bin/布尔频率梯度: 表格引擎_十七_布尔频率梯度.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/布尔频率梯度 表格引擎_十七_布尔频率梯度.nim

bin/时序自维持: 表格引擎_十八_时序自维持.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/时序自维持 表格引擎_十八_时序自维持.nim

# ── Coq 形式化桥（表格引擎_十一）──
COQ ?= coqc
Formal: 表格引擎_十一_Formal.v
	$(COQ) 表格引擎_十一_Formal.v

# ── 系统架构图（表格引擎_十三）──
bin/架构图: 表格引擎_十三_系统架构图.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -o:bin/架构图 表格引擎_十三_系统架构图.nim
架构图: bin/架构图
	./bin/架构图 .. > 系统架构图_全量.txt
	@echo "系统架构图已生成: 系统架构图_全量.txt"

# ── 总验收：全家族连跑 ──
验: bin/验 bin/嵌套共享 bin/嵌套相遇 bin/容器自分类 bin/表格集成 bin/表格引擎十 bin/手机服务器 bin/频率梯度 bin/自观测演化 bin/参数化频率梯度 bin/布尔频率梯度 bin/时序自维持 bin/全息链路 bin/性能基准 bin/田字格 bin/共享比特 bin/智慧字体 bin/3D文档 bin/梯度文档 bin/全息感知代理 bin/全息投影守恒 bin/频率梯度递推 bin/生长时
	@echo "═══ 表格引擎_六 嵌套共享 ═══"
	./bin/嵌套共享
	@echo "═══ 表格引擎_七 嵌套相遇 ═══"
	./bin/嵌套相遇
	@echo "═══ 表格引擎_八 容器自分类 ═══"
	./bin/容器自分类
	@echo "═══ 表格引擎_九 表格集成 ═══"
	./bin/表格集成
	@echo "═══ 表格引擎_十 CLI 总入口 ═══"
	./bin/表格引擎十 验
	@echo "═══ 表格引擎_十二 手机服务器(管道) ═══"
	printf '总入 1 15 0\n共享 3 40 5 30 0\n总入 7 60 0\n验\n距离 250 4\n参数 3 1 2 0\n演化 1 1011 0000 2\n查状态\n累积 7\n查状态\n' | ./bin/手机服务器
	@echo "═══ 表格引擎_十四 频率梯度 ═══"
	./bin/频率梯度
	@echo "═══ 表格引擎_十五 自观测演化 ═══"
	./bin/自观测演化
	@echo "═══ 表格引擎_十六 参数化频率梯度 ═══"
	./bin/参数化频率梯度
	@echo "═══ 表格引擎_十七 布尔频率梯度 ═══"
	./bin/布尔频率梯度
	@echo "═══ 表格引擎_十八 时序自维持 ═══"
	./bin/时序自维持
	@echo "═══ 表格引擎_十九 全息链路 ═══"
	./bin/全息链路 bin/性能基准 bin/田字格 bin/共享比特 bin/智慧字体 bin/3D文档 bin/梯度文档 bin/全息感知代理 bin/全息投影守恒 bin/频率梯度递推 bin/生长时

.PHONY: all 验
bin/全息链路: 表格引擎_十九_全息链路.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/全息链路 表格引擎_十九_全息链路.nim

bin/性能基准: 表格引擎_二十_性能基准.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/性能基准 表格引擎_二十_性能基准.nim

bin/田字格: 表格引擎_二十一_田字格数据库.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/田字格 表格引擎_二十一_田字格数据库.nim

bin/共享比特: 表格引擎_二十二_共享比特.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/共享比特 表格引擎_二十二_共享比特.nim

bin/智慧字体: 表格引擎_二十三_智慧字体.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/智慧字体 表格引擎_二十三_智慧字体.nim

bin/3D文档: 表格引擎_二十四_3D文档.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/3D文档 表格引擎_二十四_3D文档.nim

bin/梯度文档: 表格引擎_二十五_梯度文档.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/梯度文档 表格引擎_二十五_梯度文档.nim

bin/全息感知代理: 表格引擎_二十六_全息感知代理.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/全息感知代理 表格引擎_二十六_全息感知代理.nim

bin/全息投影守恒: 表格引擎_二十七_全息投影守恒.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/全息投影守恒 表格引擎_二十七_全息投影守恒.nim

bin/频率梯度递推: 表格引擎_二十八_频率梯度递推.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/频率梯度递推 表格引擎_二十八_频率梯度递推.nim

bin/生长时: 表格引擎_二十九_生长时.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/生长时 表格引擎_二十九_生长时.nim
