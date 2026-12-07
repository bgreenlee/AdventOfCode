def shortestRepeat (s : String) : Nat := Id.run do
  let charsIdx := s.toList.toArray.zipIdx

  for len in [1:charsIdx.size] do
    let mut slots : Array (Option Char) := .replicate len none
    let mut ok := true
    for (c, i) in charsIdx do
      if c != '?' then
        match slots[(i % len)]! with
        | some prevC =>
          if prevC != c then
            ok := false
            break
        | none => slots := slots.set! (i % len) (some c)

    if ok then return len

  return charsIdx.size


def part1 (lines : List String) : Nat := (lines.map shortestRepeat).sum


def part2 (lines : List String) : Nat := shortestRepeat (String.join lines)


def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let lines := input.splitOn "\n"

  IO.println s!"Part 1: {part1 lines}"
  IO.println s!"Part 2: {part2 lines}"
