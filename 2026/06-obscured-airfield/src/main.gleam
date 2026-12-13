import gleam/dict.{type Dict}
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/set.{type Set}
import gleam/string
import simplinput

pub fn main() {
  let ans =
    simplinput.read()
    |> result.unwrap("")
    |> string.split("\n")
    |> parse_input
    |> build_connections()
    |> find_center()

  io.println("Part 1: " <> int.to_string(ans))
}

fn str_to_int(str: String) -> Int {
  int.parse(str) |> result.unwrap(0)
}

fn parse_input(lines: List(String)) -> Dict(Int, Set(Int)) {
  list.fold(lines, dict.new(), fn(acc, line) {
    case string.split(line, on: "-") {
      [id, connected] -> {
        let vals =
          string.split(connected, on: ",")
          |> list.map(fn(i) { str_to_int(i) })
        dict.insert(acc, str_to_int(id), set.from_list(vals))
      }
      _ -> panic
    }
  })
}

// connections are bidirectional, so create keys for all the values in the map
fn build_connections(map: Dict(Int, Set(Int))) -> Dict(Int, Set(Int)) {
  dict.fold(map, map, fn(acc, id, neighbors) {
    set.fold(neighbors, acc, fn(acc, neighbor) {
      dict.upsert(acc, neighbor, fn(existing) {
        case existing {
          Some(neighbor_ids) -> set.insert(neighbor_ids, id)
          None -> set.from_list([id])
        }
      })
    })
  })
}

// find the center of the map by recursively removing the outer
// layers until we have one element left
fn find_center(map: Dict(Int, Set(Int))) -> Int {
  case dict.size(map) == 1 {
    True -> dict.keys(map) |> list.first() |> result.unwrap(0)
    False -> {
      let keys_to_remove =
        dict.filter(map, fn(_, v) { set.size(v) < 4 })
        |> dict.keys()

      let keys_to_remove_set = set.from_list(keys_to_remove)
      dict.drop(map, keys_to_remove)
      |> dict.map_values(fn(_k, v) { set.difference(v, keys_to_remove_set) })
      |> find_center
    }
  }
}
