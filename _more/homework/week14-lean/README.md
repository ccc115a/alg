# Week 14 — Lambda Calculus in Lean

用 **Lean 語法**（`fun x => ...`）直接重做 lambda calculus，
而不是寫一個 lambda calculus 直譯器。

核心想法：Lean 本身就是 lambda calculus 的宿主語言。
一個 term 只有變數、抽象 `fun x => body`、應用 `f a` 三種構造，
Lean 的 reduction 就是 β-reduction，`rfl` 就是「反覆規約到相同形式」。

## 檔案

- `LambdaCalculus.lean` — 全部範例
- `lakefile.toml` / `lean-toolchain` — Lake 專案設定（Lean 4.36）

## 內容

1. 組合子 I / K / S / B / C，並用 `rfl` 證明其 β-reduction 行為
2. Church Booleans（true / false / not / and / or）
3. Church Numerals（0–3、succ / add / mul）
4. Church Pairs（pair / fst / snd）
5. 進階：pow、pred（示範有型 λ-calculus 需要多型）
6. Y 組合子與 `partial`：有型 vs 無型 λ-calculus 的差異
7. 裸 `fun` 語法：Lean 本身就是 λ-calculus

## 執行

```bash
lake build      # 編譯並印出所有 #eval 結果
# 或
lean LambdaCalculus.lean
```

## 重點觀察

- Church encoding 的數字／布林都是**函數**，不是資料。
- 有型 λ-calculus 裡 `x x`（自我套用）不合法，所以 Y 組合子改用 `partial`。
- 有些經典無型寫法（如 `pow m n = n m`、`and = λp q. p q p`）
  在有型且 predicative 的 Lean 中需要調整型別（本檔有示範）。
