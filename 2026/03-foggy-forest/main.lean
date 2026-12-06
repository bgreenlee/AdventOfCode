import Std.Data.HashSet
open Std


structure Point where
  x : Int
  y : Int
deriving BEq, Hashable, Repr, Ord
instance : LE Point := leOfOrd

def buildTreeSet (input : String) : HashSet Point := Id.run do
  let mut trees : HashSet Point := {}
  let lines := input.splitOn "\n"

  for (line, y) in lines.zipIdx do
    for (c, x) in line.toList.zipIdx do
      if c == '#' then
        trees := trees.insert {x, y}

  return trees

def countSquares (grid : HashSet Point) : Nat :=
  let maxX := grid.fold (fun mx p => max mx p.x) 0
  grid.fold (fun c p =>
    c + (1...=maxX-p.x).toList.foldl (fun c i =>
      let corners := [{x := p.x + i, y := p.y}, {x := p.x, y := p.y + i}, {x := p.x + i, y := p.y + i}]
      if corners.all grid.contains then
        c + 1
      else
        c
      ) 0
  )
  0

def countRotatedSquares (grid : HashSet Point) : Int := Id.run do
  let (maxX, maxY) := grid.fold (fun (mx, my) p => (max mx p.x, max my p.y)) (0, 0)
  let mut found : HashSet (List Point) := {}
  for p in grid do
    for dx in 1...=maxX-p.x do
      for dy in 0...=maxY-p.y do
        let corners := [
          p,
          {x := p.x + dx, y := p.y + dy},
          {x := p.x + dx - dy, y := p.y + dy + dx},
          {x := p.x - dy , y := p.y + dx}
        ].mergeSort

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
