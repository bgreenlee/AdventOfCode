import Std.Data.HashSet
open Std


structure Point where
  x : Int
  y : Int
deriving BEq, Hashable, Repr, Ord
instance : LE Point := leOfOrd
instance : Add Point := ⟨fun p q => {x := p.x + q.x, y := p.y + q.y}⟩


def buildTreeSet (input : String) : HashSet Point := Id.run do
  let mut trees := {}
  let lines := input.splitOn "\n"

  for (line, y) in lines.zipIdx do
    for (c, x) in line.toList.zipIdx do
      if c == '#' then
        trees := trees.insert {x, y}

  return trees


def countSquares (grid : HashSet Point) : Nat := Id.run do
  let maxX := grid.fold (fun mx p => max mx p.x) 0
  let mut count := 0
  for p in grid do
    for i in 1...=maxX-p.x do
      let corners := [p + ⟨i, 0⟩, p + ⟨0, i⟩, p + ⟨i, i⟩]
      if corners.all grid.contains then
        count := count + 1

  return count


def countRotatedSquares (grid : HashSet Point) : Nat := Id.run do
  let (maxX, maxY) := grid.fold (fun (mx, my) p => (max mx p.x, max my p.y)) (0, 0)
  let mut found : HashSet (List Point) := {}
  for p in grid do
    for dx in 1...=maxX-p.x do
      for dy in 0...=maxY-p.y do
        let corners := [p, p + ⟨dx, dy⟩, p + ⟨dx - dy, dx + dy⟩, p + ⟨-dy, dx⟩].mergeSort
        -- let corners := [p, p.rot, p.rot.rot, p.rot.rot.rot].mergeSort
        if corners.all grid.contains && !found.contains corners then
          found := found.insert corners

  return found.size


def main : IO Unit := do
  let input ← (← IO.getStdin).readToEnd
  let trees := buildTreeSet input

  let ans := countSquares trees
  IO.println s!"Part 1: {ans}"

  let ans2 := countRotatedSquares trees
  IO.println s!"Part 2: {ans2}"
