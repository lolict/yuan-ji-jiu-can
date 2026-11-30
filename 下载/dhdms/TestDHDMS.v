(* DHDMS 五卷加载测试脚本 *)
Require Import DHDMS_Base.
Require Import DHDMS_Vol1_RootPrimitives.
Require Import DHDMS_Vol2_CarrierConstructs.
Require Import DHDMS_Vol3_DimensionSpace.
Require Import DHDMS_Vol4_OperatorEvolution.
Require Import DHDMS_Vol5_InverseClosure.

(* 测试核心基元定义 *)
Check golden_ratio.
Check ∅.
Check Ω.
Check sub_Ω.

(* 测试第二卷载体构造 *)
Check 𝔼_Point.
Check 𝔼_Line.
Check 𝔼_Surface.
Check 𝔼_Volume.

(* 测试第三卷空间构造 *)
Check 𝔼_Dimension.
Check 𝔼_Space.

(* 测试第四卷算子构造 *)
Check 𝔼_Operator.
Check 𝔼_TauEvolveOp.

(* 测试第五卷逆算子构造 *)
Check 𝔼_InvOperator.
Check 𝔼_InvEvolveOp.
Check 𝔼_InvGlobalClosure.

(* 测试基元定义可访问 *)
Check golden_ratio.

(* 测试成功标识：如果所有Check通过，说明五卷加载成功 *)
Definition DHDMS_Load_Success := True.
Check DHDMS_Load_Success.
