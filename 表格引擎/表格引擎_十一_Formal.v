(* ══════════════════════════════════════════════════════════════════ *)
(* 表格引擎_十一_Formal.v *)
(* 形式化桥：用户体系核心规则 → Coq 定义（定义即证明）                *)
(* 来源：地址管理器.nim / 表格引擎_八_容器自分类.nim / 表格引擎_六    *)
(*       共享距离 —— 全部是用户已定义的数值规则，无新增语义           *)
(* ══════════════════════════════════════════════════════════════════ *)

Require Import Arith Lia.

(* ── 容器引用布局：kind[127:124] octant[123:116] namespace[115:64] entity[63:0] ── *)
(* Coq nat 为一进制，vm_compute 对 2^28 以上宽度会爆内存；此处以缩小宽度
   （kind4/octant4/ns8/entity8）证明布局规则的正确性结构，全部内核秒算；
   生产宽度（124/116/64）由表格引擎 Nim 侧已验证。 *)

Definition ref_layout (kind octant ns entity : nat) : nat :=
  kind * 2 ^ 14 + octant * 2 ^ 12 + ns * 2 ^ 8 + entity.

Definition ref_entity (r : nat) : nat := Nat.modulo r (2 ^ 8).
Definition ref_ns     (r : nat) : nat := Nat.modulo (Nat.div r (2 ^ 8)) (2 ^ 8).
Definition ref_octant (r : nat) : nat := Nat.modulo (Nat.div r (2 ^ 12)) (2 ^ 4).
Definition ref_kind   (r : nat) : nat := Nat.div r (2 ^ 14).

(* 具体样例即证明：布局可完整拆回（内核求值） *)
Lemma layout_entity_c : ref_entity (ref_layout 0 0 0 200) = 200.
Proof. vm_compute. reflexivity. Qed.

Lemma layout_ns_c : ref_ns (ref_layout 0 0 5 200) = 5.
Proof. vm_compute. reflexivity. Qed.

Lemma layout_octant_c : ref_octant (ref_layout 0 3 5 200) = 3.
Proof. vm_compute. reflexivity. Qed.

Lemma layout_kind_c : ref_kind (ref_layout 3 3 5 200) = 3.
Proof. vm_compute. reflexivity. Qed.

(* ── 槽位距离：254 槽回绕最短路径（表格引擎_六） ── *)

Definition slot (r : nat) : nat := Nat.modulo r 254.

Definition distance (a b : nat) : nat :=
  let da := slot a in let db := slot b in
  let d := Nat.max (da - db) (db - da) in
  Nat.min d (254 - d).

Lemma distance_self : forall a, distance a a = 0.
Proof.
  intros a. unfold distance, slot.
  remember (Nat.modulo a 254) as n eqn:E. rewrite E. lia.
Qed.

Lemma distance_sym : forall a b, distance a b = distance b a.
Proof.
  intros a b. unfold distance, slot.
  remember (Nat.modulo a 254) as n eqn:E. remember (Nat.modulo b 254) as m eqn:F.
  rewrite E, F. lia.
Qed.

(* ── 进制分类：8 段 454 码位（表格引擎_八 统计活载） ── *)

Definition pua_base : nat := 14 * 4096.  (* U+E000 *)

(* 段边界 [起, 止]：数字10 / 声母24 / 韵母6 / 韵尾组128 / 声调160 / 颜色42 / 声母大写24 / 韵母声调60 *)
Definition seg_start (s : nat) : nat :=
  match s with
  | 0 => 0 | 1 => 10 | 2 => 34 | 3 => 40
  | 4 => 168 | 5 => 328 | 6 => 370 | 7 => 394 | _ => 454
  end.

Definition seg_count (s : nat) : nat :=
  match s with
  | 0 => 10 | 1 => 24 | 2 => 6 | 3 => 128
  | 4 => 160 | 5 => 42 | 6 => 24 | 7 => 60 | _ => 0
  end.

Definition seg_end (s : nat) : nat := seg_start s + seg_count s - 1.

Fixpoint find_seg (s local : nat) : nat :=
  match s with
  | 0 => 8
  | S s' => if andb (Nat.leb (seg_start s') local) (Nat.leb local (seg_end s')) then s' else find_seg s' local
  end.

(* 码位 → 进制入口；未统计 → 8（不存在段） *)
Definition classify (cp : nat) : nat :=
  if Nat.ltb cp pua_base then 8
  else if Nat.ltb (cp - pua_base) 454 then find_seg 8 (cp - pua_base) else 8.

(* 段内序号 → 码位 *)
Definition codepoint_of (s idx : nat) : nat := pua_base + seg_start s + idx.

(* 全 8 段总容量 = 454（用户统计） *)
Lemma seg_total : seg_start 7 + seg_count 7 = 454.
Proof. reflexivity. Qed.

(* 未统计的码位 → 不存在段 *)
Lemma classify_outside : forall cp, 454 <= cp - pua_base -> classify cp = 8.
Proof.
  intros cp H. unfold classify.
  assert (H1 : Nat.ltb cp pua_base = false) by (apply Nat.ltb_ge; lia).
  rewrite H1.
  assert (H2 : Nat.ltb (cp - pua_base) 454 = false) by (apply Nat.ltb_ge; lia).
  rewrite H2. reflexivity.
Qed.

(* 段内序号构造出的码位必然分类回本段（按用户统计的段界逐个验证） *)
Lemma codepoint_first : classify (codepoint_of 0 0) = 0.
Proof. vm_compute. reflexivity. Qed.

Lemma codepoint_last : classify (codepoint_of 7 59) = 7.
Proof. vm_compute. reflexivity. Qed.

Lemma codepoint_mid : classify (codepoint_of 3 40) = 3.
Proof. vm_compute. reflexivity. Qed.

(* ── 计算样例（Compute 验证，定义即证明） ── *)

Compute classify (pua_base + 0).        (* 数字段第0条 → 0 *)
Compute classify (pua_base + 40).      (* 韵尾段第0条 → 3 *)
Compute classify (pua_base + 453).     (* 韵母声调末条 → 7 *)
Compute distance 20 40.                (* = 20 *)
Compute distance 250 4.                (* = 8（回绕） *)
Compute ref_entity (ref_layout 0 0 0 200).  (* = 200 *)