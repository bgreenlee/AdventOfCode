import Std.Data.HashSet
open Std

def String.repeat (s : String) (n : Nat) : String := String.join (List.replicate n s)

def shortestRepeat (s : String) : String := Id.run do
  for len in [1:s.length] do
    let substr := s.take len
    let expanded := (substr.toString.repeat (s.length/len + 1)).take s.length
    if expanded == s then
      return substr.toString

  return s


def combinationsWithRep (chars : List Char) : Nat → List String
  | 0 => [""]
  | n + 1 =>
    (combinationsWithRep chars n).flatMap fun rest =>
      chars.map fun c => String.singleton c ++ rest


-- Given a string with 0 or more '?' chars, generate all possible fills with the given characters
def fillQuestions (s : String) : List String := Id.run do
  let uniqCharSet : HashSet Char := HashSet.insertMany {} (s.toList.filter (· != '?'))
  let chars := uniqCharSet.toList
  if chars.isEmpty then return ["r".repeat s.length] -- no chars means anything works

  let qs := s.toList.zipIdx.filterMap fun (x, i) => if x == '?' then some i else none
  if qs.isEmpty then return [s]
  let mut results := []
  let mut sArr := s.toList.toArray
  let combos := combinationsWithRep chars qs.length
  for combo in combos do
    for (i, c) in qs.zip combo.toList do
      sArr := sArr.set! i c
    results := (String.ofList sArr.toList) :: results

  return results


def part1 (lines : List String) : Nat :=
  lines.foldl (fun total line =>
    -- let maxMinRepeat := shortestRepeat line
    let fills := fillQuestions line --maxMinRepeat
    let minRepeat := ((fills.map shortestRepeat).map String.length).min?.getD 0
    -- dbg_trace s!"{line} → {maxMinRepeat} → {minRepeat}"
    total + minRepeat
  ) 0


def part2 (lines : List String) : Nat :=
  let line := String.join lines
  let fills := fillQuestions line
  ((fills.map shortestRepeat).map String.length).min?.getD 0


def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let lines := input.splitOn "\n"

  IO.println s!"Part 1: {part1 lines}"
  -- IO.println s!"Part 2: {part2 lines}"
