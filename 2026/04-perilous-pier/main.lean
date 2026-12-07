import Std.Data.HashMap
open Std


def shortestRepeat (s : String) : Nat := Id.run do
  let sArr := s.toList.toArray
  for len in [1:s.length] do
    let mut modMap : HashMap Nat (Option Char) := {}
    let mut ok := true
    for i in [0:sArr.size] do
      if sArr[i]? != some '?' then
        match modMap.get? (i % len) with
        | some c =>
          if c != sArr[i]? then
            ok := false
            break
        | none => modMap := modMap.insert (i % len) sArr[i]?

    if ok then return len

  return s.length

def part1 (lines : List String) : Nat :=
  lines.foldl (fun total line =>
    let minRepeat := shortestRepeat line
    total + minRepeat
  ) 0


def part2 (lines : List String) : Nat :=
  let line := String.join lines
  let minRepeat := shortestRepeat line
  minRepeat


def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let lines := input.splitOn "\n"

  IO.println s!"Part 1: {part1 lines}"
  IO.println s!"Part 2: {part2 lines}"
