/-!
# Perilous Pier, with a proof of correctness

The usual way to write verified code in Lean has three layers:

1. **Spec.** Say what a correct answer *is*, as simply as possible, with no thought
   for efficiency. These are `Prop`s: logical statements that are never run.
2. **Implementation.** Write the fast algorithm as ordinary code.
3. **Proofs.** Prove theorems connecting (2) to (1).

**What you have to trust.** Once Lean accepts the file, you don't need to read the
implementation or the proofs to believe the answer. You only need to check that the spec
(`Prints`) and the final theorem (`shortestRepeat_correct`) say what you mean. Lean checks
everything else. That small part you have to read yourself is the *trusted base*, so keep
it short and obvious.

**What is *not* proven.** The parsing in `main` (splitting lines, converting strings),
and whether reading the puzzle as "fewest instructions that print a matching barcode" is
right in the first place. The spec only covers what you wrote down.

**How the proof is put together.** Each theorem bridges one gap:

    shortestRepeat  ──firstFrom_spec──▶  check  ──check_iff──▶  Consistent  ──consistent_iff_prints──▶  Prints
      (search loop)                   (fast test)             (no conflicts)                         (the spec)

To follow a proof, open this file in VS Code and put the cursor inside it. The infoview
shows what's left to prove at that point. Proofs are written to be checked, not read
line by line, so the comments below explain the *strategy* at each step.
-/

/-! ## Spec: what "correct" means -/

/-- Repeating `instr` prints a barcode that agrees with every legible char of `s`.

This is the definition everything rests on. It's a direct translation of the puzzle text,
with no cleverness, so you can check it by eye.

Syntax: `(h : i < s.size)` binds a *proof* that the index is in bounds. Lean needs one in
scope before it accepts `s[i]` without a `?`, so out-of-bounds access can't type-check. -/
def Prints (instr : List Char) (s : Array Char) : Prop :=
  ∀ i (h : i < s.size), s[i] ≠ '?' → instr[i % instr.length]? = some s[i]

/-- No two legible chars that the same instruction would print disagree.

This is an *intermediate* spec. It isn't part of the trusted base, since
`consistent_iff_prints` proves it means the same thing as `Prints`. It exists because it
mentions only `s` and `p`, not instructions, so it's much closer to what the algorithm
checks. When the real spec and the algorithm are far apart, a stepping-stone
definition like this makes the proofs manageable. -/
def Consistent (p : Nat) (s : Array Char) : Prop :=
  ∀ i j (hi : i < s.size) (hj : j < s.size),
    i % p = j % p → s[i] ≠ '?' → s[j] ≠ '?' → s[i] = s[j]

/-! ## Implementation: one pass, remembering the first legible char seen in each slot

This is the same algorithm as `main.lean`, reshaped for proving: the `for` loop with
`let mut` is now a `foldl` over one pure `step` function. Proving things about loops
in `do` notation is possible but awkward. A fold or a recursive function has simple
equations, so you can prove things about it by induction. **Writing code so it's easy to
prove is a big part of verified programming.** -/

/-- One loop iteration: process position `k`. The state is `none` once a conflict has been
found, and otherwise holds one slot per instruction, each `none` (empty) or `some c`.

Syntax: `st.bind fun slots => …` stays `none` if `st` is `none`, and otherwise continues
with the contents. `slots[k % p]?` is an `Option (Option Char)` (out of bounds, or a
slot), and `.join` flattens it to one `Option`. Using `?` lookups instead of `!` keeps
the function total, with no panics to reason about. -/
def step (s : Array Char) (p : Nat) (st : Option (Array (Option Char))) (k : Nat) :
    Option (Array (Option Char)) :=
  st.bind fun slots =>
    let c := s[k]?.getD '?'
    if c = '?' then some slots
    else match slots[k % p]?.join with
      | some prev => if prev = c then some slots else none
      | none => some (slots.set! (k % p) (some c))

/-- The whole loop: `step` over positions `0 … k-1`, starting with every slot empty. -/
-- `.replicate p none` uses dot notation on the expected type, so Lean reads it as
-- `Array.replicate p none`.
def run (s : Array Char) (p k : Nat) : Option (Array (Option Char)) :=
  (List.range k).foldl (step s p) (some (.replicate p none))

/-! ## Proofs -/

/-- **The loop invariant.** It describes what the state *means* after `k` steps:
1. there are still `p` slots;
2. every legible char before `k` is recorded in its slot, so nothing was missed;
3. every recorded char came from a legible char before `k`, so nothing was made up.

Finding the invariant is usually the creative part of a verification, and the rest is
bookkeeping. A good test: is it strong enough that, at the end of the loop, it implies
the result you want? Part 3 looks unnecessary at first, but without it you can't show
that a conflict found by `step` is a *real* conflict in `s`. -/
def SlotsInv (s : Array Char) (p k : Nat) (slots : Array (Option Char)) : Prop :=
  slots.size = p ∧
  (∀ i (h : i < s.size), i < k → s[i] ≠ '?' → slots[i % p]?.join = some s[i]) ∧
  (∀ r c, slots[r]?.join = some c → ∃ i, ∃ h : i < s.size, i < k ∧ i % p = r ∧ s[i] = c ∧ c ≠ '?')

/-- Running `k + 1` steps is `k` steps then one more. This equation is what makes
induction over the loop work. -/
theorem run_succ (s : Array Char) (p k : Nat) : run s p (k+1) = step s p (run s p k) k := by
  simp [run, List.range_succ, List.foldl_append]

/-- **The loop is correct.** After `k` steps, either the invariant holds, or the loop stopped
on a conflict and `s` really isn't `Consistent`.

This is the standard shape for proving a loop: induction on the number of iterations.
The base case shows the starting state satisfies the invariant. The inductive step
shows `step` *preserves* it: if it held after `k` steps, it holds after `k + 1`. -/
theorem run_spec (s : Array Char) (p : Nat) (hp : 0 < p) (k : Nat) (hk : k ≤ s.size) :
    (∀ slots, run s p k = some slots → SlotsInv s p k slots) ∧
    (run s p k = none → ¬ Consistent p s) := by
  induction k with
  | zero =>
    -- Base case: every slot is empty, so parts 2 and 3 hold with nothing to check.
    -- `refine ⟨a, ?_⟩` proves an `∧` piece by piece; each `?_` is a hole that becomes
    -- a goal to prove next.
    refine ⟨fun slots h => ?_, by simp [run]⟩
    simp only [run, List.range_zero, List.foldl_nil, Option.some.injEq] at h
    subst h
    refine ⟨by simp, fun _ _ _ => by omega, fun r c h => ?_⟩
    simp [Array.getElem?_replicate] at h
    split at h <;> simp_all   -- `t1 <;> t2` runs `t2` on every goal `t1` produces.
  | succ k ih =>
    -- Inductive step: assume the invariant after `k` steps (`ih`) and follow each path
    -- through `step`. There are four, matching the branches in `step`.
    obtain ⟨ihS, ihN⟩ := ih (by omega)
    rw [run_succ]
    cases h : run s p k with
    | none => simp [step]; exact ihN h   -- An earlier conflict stays a conflict.
    | some slots =>
      obtain ⟨hsz, hA, hB⟩ := ihS slots h
      have hk' : k < s.size := by omega
      have hc : s[k]?.getD '?' = s[k] := by simp [hk']
      simp only [step, Option.bind_some, hc]
      by_cases hq : s[k] = '?'
      · -- Path 1: `s[k]` is `'?'`. The state is unchanged and position `k` adds nothing
        -- to check, so the old invariant carries over.
        simp only [hq, ite_true]
        refine ⟨fun sl hsl => ?_, by simp⟩
        cases hsl
        refine ⟨hsz, fun i hi hik hne => ?_, fun r c hrc => ?_⟩
        · exact hA i hi (by grind) hne
        · obtain ⟨i, hi, hik, h1⟩ := hB r c hrc
          exact ⟨i, hi, by omega, h1⟩
      · simp only [hq, ite_false]
        cases hprev : slots[k % p]?.join with
        | some prev =>
          by_cases he : prev = s[k]
          · -- Path 2: the slot already holds `s[k]`. The state is unchanged, and
            -- position `k` is already recorded correctly.
            simp only [he, ite_true]
            refine ⟨fun sl hsl => ?_, by simp⟩
            cases hsl
            refine ⟨hsz, fun i hi hik hne => ?_, fun r c hrc => ?_⟩
            · by_cases hik' : i = k
              · subst hik'; rw [hprev, he]
              · exact hA i hi (by omega) hne
            · obtain ⟨i, hi, hik, h1⟩ := hB r c hrc
              exact ⟨i, hi, by omega, h1⟩
          · -- Path 3: the slot holds a *different* char, so the loop reports a
            -- conflict. Here part 3 of the invariant earns its place: it gives us
            -- the earlier position `i` where `prev` came from. Together, `i` and `k`
            -- contradict `Consistent`.
            simp only [he, ite_false]
            refine ⟨by simp, fun _ hcons => ?_⟩
            obtain ⟨i, hi, hik, h1, h2, h3⟩ := hB (k % p) prev hprev
            -- `h2 ▸ e` rewrites the type of `e` using the equation `h2`.
            exact he (h2 ▸ hcons i k hi hk' h1 (h2 ▸ h3) hq)
        | none =>
          -- Path 4: the slot was empty, so record `s[k]`. Most of this case is about
          -- array updates: writing to slot `k % p` leaves every other slot as it was.
          -- This is the kind of fact that's "obvious" on paper but has to be spelled
          -- out for Lean.
          refine ⟨fun sl hsl => ?_, by simp⟩
          cases hsl
          refine ⟨by simp [hsz], fun i hi hik hne => ?_, fun r c hrc => ?_⟩
          · by_cases hik' : i = k
            · subst hik'; simp [Array.set!_eq_setIfInBounds, hsz, Nat.mod_lt _ hp]
            · have := hA i hi (by omega) hne
              rw [Array.set!_eq_setIfInBounds, Array.getElem?_setIfInBounds]
              split
              -- `rename_i` names a hypothesis Lean made but left unnamed (`h✝`).
              · rename_i heq; rw [← heq, hprev] at this; simp at this
              · exact this
          · rw [Array.set!_eq_setIfInBounds, Array.getElem?_setIfInBounds] at hrc
            split at hrc
            · rename_i heq
              split at hrc
              · simp at hrc; subst hrc; exact ⟨k, hk', by omega, heq, rfl, hq⟩
              · simp at hrc
            -- A `fun` can take apart its argument with an anonymous-constructor pattern.
            · exact (fun ⟨i, hi, hik, h1⟩ => ⟨i, hi, by omega, h1⟩) (hB r c hrc)

/-- The runnable test: can `p` instructions work? Unlike `Consistent` (a `Prop`), this is a
`Bool` that can actually be computed. -/
def check (s : Array Char) (p : Nat) : Bool := (run s p s.size).isSome

/-- **Code matches spec.** The `Bool` the code computes is `true` exactly when the `Prop`
holds. Proving `↔` (not just `→`) matters: it means `check` has no false positives
(it never accepts a bad length) *and* no false negatives (it never rejects a good one).
Minimality needs the second one.

The proof uses `run_spec` at the end of the loop (`k = s.size`), which is where the
invariant pays off. -/
theorem check_iff (s : Array Char) (p : Nat) (hp : 0 < p) :
    check s p = true ↔ Consistent p s := by
  obtain ⟨hS, hN⟩ := run_spec s p hp s.size (Nat.le_refl _)
  unfold check
  cases h : run s p s.size with
  | none => simpa using hN h
  | some slots =>
    -- The loop finished without a conflict. By part 2 of the invariant, any two legible
    -- chars in the same slot both equal what's recorded there, so they're equal.
    simp only [Option.isSome_some, true_iff]
    obtain ⟨_, hA, _⟩ := hS slots h
    intro i j hi hj hij hni hnj
    have h1 := hA i hi hi hni
    have h2 := hA j hj hj hnj
    rw [hij, h2] at h1
    exact (Option.some.inj h1).symm

/-- Instructions built from the first legible char in each slot.

The program never runs this; it exists only for the proof below. To prove "there
*exist* instructions that work", you have to produce some, and this is them. Functions
written only to support proofs are common in verified code.

Syntax: `s[·]?` is shorthand for `fun i => s[i]?`, and `x |>.getD 'r'` means
`(x).getD 'r'`. -/
def witness (s : Array Char) (p : Nat) : List Char :=
  (List.range p).map fun r =>
    ((List.range s.size).find? fun i => i % p = r ∧ s[i]?.getD '?' ≠ '?').bind (s[·]?) |>.getD 'r'

/-- **The intermediate spec equals the real spec.** "No conflicts" holds exactly when "some
instructions of length `p` work". Notice this theorem says nothing about the algorithm.
It's a fact about the *problem*, and it's what justifies checking for conflicts in the
first place. -/
theorem consistent_iff_prints (s : Array Char) (p : Nat) (hp : 0 < p) :
    Consistent p s ↔ ∃ instr, instr.length = p ∧ Prints instr s := by
  constructor
  · -- (→) Use `witness`. For legible position `i`, the witness took the first legible
    -- `j` in the same slot. One exists because `i` itself qualifies, and with no
    -- conflicts, `s[j] = s[i]`.
    intro hc
    refine ⟨witness s p, by simp [witness], fun i hi hne => ?_⟩
    simp only [witness, List.length_map, List.length_range, List.getElem?_map,
      List.getElem?_range (Nat.mod_lt i hp), Option.map_some, Option.some.injEq]
    cases hf : (List.range s.size).find? (fun j => j % p = i % p ∧ s[j]?.getD '?' ≠ '?') with
    | none =>
      have := List.find?_eq_none.mp hf i (by simp [hi])
      simp [hi, hne] at this
    | some j =>
      have hjp := List.find?_some hf
      have hjm := List.mem_range.mp (List.mem_of_find?_eq_some hf)
      simp only [decide_eq_true_eq] at hjp
      have hjq : s[j] ≠ '?' := by simpa [hjm] using hjp.2
      simp only [Option.bind_some, Array.getElem?_eq_getElem hjm, Option.getD_some]
      exact hc j i hjm hi hjp.1 hjq hne
  · -- (←) Two legible chars in the same slot both equal that slot's instruction.
    -- `rintro` is `intro` that can take apart `∃` and `∧`. The pattern `rfl`
    -- substitutes the equation `instr.length = p` right away.
    rintro ⟨instr, rfl, hpr⟩ i j hi hj hij hni hnj
    have := hpr i hi hni
    rw [hij, hpr j hj hnj] at this
    exact (Option.some.inj this).symm

/-- Search `p, p+1, …, p+fuel` for the first length that passes `check`.

Lean only accepts functions it can see will terminate. Counting down `fuel` makes that
obvious, and replaces the early `return` from a `for` loop. -/
def firstFrom (s : Array Char) (p : Nat) : Nat → Nat
  | 0 => p
  | fuel + 1 => if check s p then p else firstFrom s (p + 1) fuel

/-- Try lengths `1 … s.size`. The empty barcode (a trailing blank line) gives `0`.
The final theorem leaves that case out with `s ≠ #[]`, which shows how the spec
records the edge cases you chose to exclude. -/
def shortestRepeat (s : Array Char) : Nat :=
  if s = #[] then 0 else firstFrom s 1 (s.size - 1)

/-- One instruction per char always works, so the search always finds an answer. -/
theorem consistent_length (s : Array Char) : Consistent s.size s := by
  intro i j hi hj hij _ _
  rw [Nat.mod_eq_of_lt hi, Nat.mod_eq_of_lt hj] at hij
  subst hij; rfl

/-- **The search is correct.** `firstFrom` returns a length that passes, and every smaller
length fails.

This is the same loop-invariant idea as `run_spec`, applied to a recursive search.
The invariant is `hbelow`, "every length below `p` has failed". Each recursive call
preserves it, and at the end it gives minimality.

`induction fuel generalizing p` is needed because the recursive call changes `p`, so
the induction hypothesis has to hold for every `p`, not just the starting one. -/
theorem firstFrom_spec (s : Array Char) (fuel p : Nat) (hp : 0 < p) (hsum : p + fuel = s.size)
    (hbelow : ∀ m, 0 < m → m < p → check s m = false) :
    let r := firstFrom s p fuel
    0 < r ∧ check s r = true ∧ ∀ m, 0 < m → m < r → check s m = false := by
  induction fuel generalizing p with
  | zero =>
    -- Out of fuel means `p = s.size`, which always works (`consistent_length`).
    simp only [firstFrom]
    exact ⟨hp, (check_iff s p hp).mpr (by simpa [← hsum] using consistent_length s), hbelow⟩
  | succ fuel ih =>
    simp only [firstFrom]
    split
    · exact ⟨hp, by assumption, hbelow⟩   -- `p` passed, so it's the answer.
    · -- `p` failed. Recurse on `p + 1` with the invariant extended to cover `p`.
      apply ih (p + 1) (by omega) (by omega)
      intro m hm hmp
      by_cases h : m = p
      -- `‹P›` refers to whichever hypothesis has type `P`, without naming it.
      · subst h; simpa using ‹¬check s m = true›
      · exact hbelow m hm (by omega)

/-- **The headline theorem.** For any nonempty barcode, `shortestRepeat` returns a length
that works, and no shorter length works.

It mentions only `shortestRepeat` and `Prints`. `Consistent`, `check`, and `SlotsInv` are
internal steps and don't appear here. That's deliberate: the statement you have to trust
uses only the plain spec. The proof just chains the bridge theorems together. -/
theorem shortestRepeat_correct (s : Array Char) (hs : s ≠ #[]) :
    let n := shortestRepeat s
    0 < n ∧ (∃ instr, instr.length = n ∧ Prints instr s) ∧
    ∀ m, 0 < m → m < n → ¬ ∃ instr, instr.length = m ∧ Prints instr s := by
  have hlen : 0 < s.size := Array.size_pos_iff.mpr hs
  obtain ⟨hpos, hok, hmin⟩ := firstFrom_spec s (s.size - 1) 1 (by omega) (by omega) (by omega)
  simp only [shortestRepeat, hs, ite_false]
  -- For an `↔`, `.mp` goes left to right and `.mpr` goes right to left.
  refine ⟨hpos, (consistent_iff_prints s _ hpos).mp ((check_iff s _ hpos).mp hok), fun m hm hmn hex => ?_⟩
  have := (check_iff s m hm).mpr ((consistent_iff_prints s m hm).mpr hex)
  simp [hmin m hm hmn] at this

/-! ## Tests

Why still test when there's a proof? A proof only shows that the code meets the spec,
not that the spec says what the puzzle means. These examples come from the puzzle text,
so they check the *spec* against reality. `#guard` runs while the file compiles and fails
the build if the check is `false`. `(shortestRepeat ·.toList.toArray)` is shorthand for
`fun x => shortestRepeat x.toList.toArray`. -/
#guard ["rgbrgbrgbr", "?rv", "o??v???y", "??bg?v??", "??b?????", "???"].map (shortestRepeat ·.toList.toArray)
  = [3, 2, 5, 4, 1, 1]

/-- Unverified glue: reading input and summing. It's kept as thin as possible because
nothing here is proven. -/
def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let lines := input.splitOn "\n"
  IO.println s!"Part 1: {(lines.map (shortestRepeat ·.toList.toArray)).sum}"
  IO.println s!"Part 2: {shortestRepeat (String.join lines).toList.toArray}"
