import Std.Data.HashSet
open Std


structure Point where
  x : Int
  y : Int
deriving BEq, Hashable, Repr, Ord
instance : LE Point := leOfOrd
instance : Add Point := ⟨fun p q => {x := p.x + q.x, y := p.y + q.y}⟩
instance : Sub Point := ⟨fun p q => {x := p.x - q.x, y := p.y - q.y}⟩
def Point.rotate (p : Point) : Point := ⟨-p.y, p.x⟩


def buildTreeSet (input : String) : HashSet Point := Id.run do
  let mut trees := {}
  let lines := input.splitOn "\n"

  for (line, y) in lines.zipIdx do
    for (c, x) in line.toList.zipIdx do
      if c == '#' then
        trees := trees.insert {x, y}

  return trees


def countSquares (trees : HashSet Point) : Nat := Id.run do
  let maxX := trees.fold (fun mx p => max mx p.x) 0
  let mut count := 0
  for p in trees do
    for i in 1...=maxX-p.x do
      let corners := [p + ⟨i, 0⟩, p + ⟨0, i⟩, p + ⟨i, i⟩]
      if corners.all trees.contains then
        count := count + 1

  return count


def countRotatedSquares (trees : HashSet Point) : Nat := Id.run do
  let mut count := 0
  for p in trees do
    for q in trees do
      if p == q then continue
      let d := (q - p).rotate
      if trees.contains (p + d) && trees.contains (q + d) then
        count := count + 1

  return count / 4


def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let trees := buildTreeSet input

  let ans := countSquares trees
  IO.println s!"Part 1: {ans}"

  let ans2 := countRotatedSquares trees
  IO.println s!"Part 2: {ans2}"
