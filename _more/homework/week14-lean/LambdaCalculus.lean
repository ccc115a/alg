/-!
# Lambda Calculus, 用 Lean 語法重做

重點：這**不是** lambda calculus 直譯器。
我們直接用 Lean 的 `fun x => ...`（λ 語法）寫出 lambda term，
讓 Lean 自己的 reduction 去算 —— 也就是把 Lean 當成 lambda calculus 的宿主語言。

一個 lambda term 只有三種構造：
* 變數：`x`
* 抽象（abstraction）：`fun x => body`（即 λx.body）
* 應用（application）：`f a`

Lean 完全支援這三件事，所以可以直接把 Church encoding 寫進來，
再用 `#eval` 看 Lean 幫我們規約（β-reduction）的結果，
用 `rfl` 證明定義性相等（definitional equality 就是反覆 β-reduction）。
-/

namespace LambdaCalc

/-! ## 1. 最基本的組合子（combinators） -/

/-- I = λx.x -/
def I {α : Type} : α → α := fun x => x

/-- K = λx.λy.x -/
def K {α β : Type} : α → β → α := fun x _ => x

/-- S = λx.λy.λz. x z (y z) -/
def S {α β γ : Type} : (α → β → γ) → (α → β) → α → γ :=
  fun x y z => x z (y z)

/-- B = λx.λy.λz. x (y z)：複合函數 -/
def B {α β γ : Type} : (β → γ) → (α → β) → α → γ :=
  fun x y z => x (y z)

/-- C = λx.λy.λz. x z y：翻轉參數 -/
def C {α β γ : Type} : (α → β → γ) → β → α → γ :=
  fun x y z => x z y

/-! β-reduction 在 Lean 的定義性相等裡直接發生，所以這些都能用 `rfl` 證明。 -/

example {α : Type} (x : α) : I x = x := rfl
example {α β : Type} (x : α) (y : β) : K x y = x := rfl
example {α β γ : Type} (x : α → β → γ) (y : α → β) (z : α) :
    S x y z = x z (y z) := rfl
example {α β γ : Type} (x : β → γ) (y : α → β) (z : α) :
    B x y z = x (y z) := rfl
example {α β γ : Type} (x : α → β → γ) (y : β) (z : α) :
    C x y z = x z y := rfl

/-! ## 2. Church Booleans：用函數編碼真假

   Bool 型別 `CB α = α → α → α`，真假就是「回傳哪一個參數」。
-/

/-- Church 布林的型別：從兩個候選挑一個 -/
abbrev CB (α : Type) := α → α → α

/-- true = λt.λf.t：回傳第一個 -/
def ctrue {α : Type} : CB α := fun t _ => t

/-- false = λt.λf.f：回傳第二個 -/
def cfalse {α : Type} : CB α := fun _ f => f

/-- if b then t else f = b t f -/
def cif {α : Type} (b : CB α) (t f : α) : α := b t f

/-- not = λp.λt.λf. p f t：把兩個候選交換 -/
def cnot {α : Type} (p : CB (CB α)) : CB α := p cfalse ctrue

/-- and = λp.λq.λt.λf. p (q t f) f：p 為真時才看 q -/
def cand {α : Type} (p : CB (CB α)) (q : CB α) : CB α := p q cfalse

/-- or = λp.λq.λt.λf. p t (q t f)：p 為真就短路 -/
def cor {α : Type} (p : CB (CB α)) (q : CB α) : CB α := p ctrue q

-- 用 String 當「值」觀察 Church boolean 的選擇行為
#eval IO.println s!"cif ctrue \"yes\" \"no\"            = {cif ctrue "yes" "no"}"
#eval IO.println s!"cif cfalse \"yes\" \"no\"           = {cif cfalse "yes" "no"}"
#eval IO.println s!"cif (cnot ctrue) \"yes\" \"no\"     = {cif (cnot ctrue) "yes" "no"}"
#eval IO.println s!"cif (cnot cfalse) \"yes\" \"no\"    = {cif (cnot cfalse) "yes" "no"}"
#eval IO.println s!"cif (cand ctrue ctrue) \"yes\" \"no\" = {cif (cand ctrue ctrue) "yes" "no"}"
#eval IO.println s!"cif (cand ctrue cfalse) \"yes\" \"no\" = {cif (cand ctrue cfalse) "yes" "no"}"
#eval IO.println s!"cif (cor cfalse ctrue) \"yes\" \"no\" = {cif (cor cfalse ctrue) "yes" "no"}"
#eval IO.println s!"cif (cor cfalse cfalse) \"yes\" \"no\" = {cif (cor cfalse cfalse) "yes" "no"}"

/-! ## 3. Church Numerals：用「套用 f 幾次」編碼自然數

   cₙ = λf.λx. fⁿ(x)
-/

/-- Church 數字：把 f 套用 n 次 -/
abbrev Ch (α : Type) := (α → α) → α → α

/-- 0 = λf.λx. x -/
def c0 {α : Type} : Ch α := fun _ x => x

/-- 1 = λf.λx. f x -/
def c1 {α : Type} : Ch α := fun f x => f x

/-- 2 = λf.λx. f (f x) -/
def c2 {α : Type} : Ch α := fun f x => f (f x)

/-- 3 = λf.λx. f (f (f x)) -/
def c3 {α : Type} : Ch α := fun f x => f (f (f x))

/-- 後繼：succ = λn.λf.λx. f (n f x) -/
def succ {α : Type} (n : Ch α) : Ch α := fun f x => f (n f x)

/-- 加法：add = λm.λn.λf.λx. m f (n f x) -/
def add {α : Type} (m n : Ch α) : Ch α := fun f x => m f (n f x)

/-- 乘法：mul = λm.λn.λf. m (n f) -/
def mul {α : Type} (m n : Ch α) : Ch α := fun f => m (n f)

-- 把 Church numeral 套到 (+1) 上，觀察真正的整數
#eval IO.println s!"c0 (·+1) 0          = {c0 (· + 1) 0}"
#eval IO.println s!"c3 (·+1) 0          = {c3 (· + 1) 0}"
#eval IO.println s!"succ c3 (·+1) 0     = {succ c3 (· + 1) 0}"
#eval IO.println s!"add c2 c3 (·+1) 0   = {add c2 c3 (· + 1) 0}"
#eval IO.println s!"mul c2 c3 (·+1) 0   = {mul c2 c3 (· + 1) 0}"

/-! ## 4. Church Pairs：用函數打包兩個值 -/

/-- Church pair = λa.λb.λf. f a b -/
abbrev Pr (α : Type) := (α → α → α) → α

def pair {α : Type} (a b : α) : Pr α := fun f => f a b

/-- fst = λp. p (λa.λb. a) -/
def fst {α : Type} (p : Pr α) : α := p (fun a _ => a)

/-- snd = λp. p (λa.λb. b) -/
def snd {α : Type} (p : Pr α) : α := p (fun _ b => b)

#eval IO.println s!"fst (pair \"left\" \"right\") = {fst (pair "left" "right")}"
#eval IO.println s!"snd (pair \"left\" \"right\") = {snd (pair "left" "right")}"

example {α : Type} (a b : α) : fst (pair a b) = a := rfl
example {α : Type} (a b : α) : snd (pair a b) = b := rfl

/-! ## 5. 進階：次方與前驅（需要多型，示範有型 λ-calculus 的細節）

   指數 `pow m n = m^n` 與前驅 `pred` 的經典寫法，會把 Church numeral
   「套用到另一個型別上」（把數字當成高階函數），因此在 Lean 這種
   有型別（且 predicative）的系統中，數字參數需要宣告成多型 `{β} → ...`。
-/

/-- 指數：pow m n = n (mul m) 1，把 n 當成「重複 mul m」 -/
def pow {α : Type} (m : Ch α)
    (n : {β : Type} → (β → β) → β → β) : Ch α :=
  n (fun k => mul m k) c1

/-- 前驅：用 pair 迭代 (prev, curr) → (curr, succ curr)，起點 (0,0) -/
def pred {α : Type} (n : {β : Type} → (β → β) → β → β) : Ch α :=
  fun f x =>
    fst (n (fun p => pair (snd p) (succ (snd p))) (pair c0 c0)) f x

#eval IO.println s!"pow c2 c3 (·+1) 0   = {pow c2 c3 (· + 1) 0}"   -- 2^3
#eval IO.println s!"pred c3 (·+1) 0     = {pred c3 (· + 1) 0}"
#eval IO.println s!"pred c1 (·+1) 0     = {pred c1 (· + 1) 0}"
#eval IO.println s!"pred c0 (·+1) 0     = {pred c0 (· + 1) 0}"   -- 0 的前驅仍是 0

/-! ## 6. 遞迴與 Y 組合子：有型 vs 無型 λ-calculus 的差異

   無型 λ-calculus 用 Y = λf.(λx. f (x x)) (λx. f (x x)) 製造遞迴。
   但 `x x`（自我套用）在 Lean 的有型別系統裡會造成型別循環，
   所以 Lean 用 `partial` 表達「可能不停機的一般遞迴」，
   這正是「有型 λ-calculus」和「無型 λ-calculus」最大的差別。
-/

/-- 用 Lean 原生遞迴寫階乘（等於 Y 組合子能達到的效果） -/
partial def fact (n : Nat) : Nat :=
  if n == 0 then 1 else n * fact (n - 1)

#eval IO.println s!"fact 5 = {fact 5}"

/-! ## 7. 裸的 Lean λ 語法：Lean 本身就是 λ-calculus

   下面完全不靠自訂定義，直接寫 `fun` 並讓 Lean 規約。 -/

-- β-reduction：(λx. x + 1) 41 = 42
#eval IO.println s!"(fun x => x + 1) 41           = {(fun x => x + 1) 41}"

-- Currying：(λx.λy. x + y) 3 4 = 7
#eval IO.println s!"(fun x y => x + y) 3 4        = {(fun x => fun y => x + y) 3 4}"

-- 直接內聯的 Church numeral 3，套到 (+10) 與 0
#eval IO.println s!"(fun f x => f (f (f x))) (+10) 0 = {(fun f x => f (f (f x))) (· + 10) 0}"

-- 用定義性相等證明 β-reduction：((λx.λy.x) a) b = a
example {α β : Type} (a : α) (b : β) :
    (fun (x : α) (_ : β) => x) a b = a := rfl

end LambdaCalc
