import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import simplinput

pub fn main() {
  let input = simplinput.read_line() |> result.unwrap("")
  let buttons = parse_input(input)

  io.println("Part 1: " <> int.to_string(part1(buttons)))
  io.println("Part 2: " <> int.to_string(part2(buttons)))
}

fn part1(buttons: List(String)) -> Int {
  let nodes = set.new() |> set.insert(0)
  build_graph(nodes, 0, buttons, 3)
  |> set.fold(0, fn(acc, n) -> Int { acc + n })
}

fn part2(buttons: List(String)) -> Int {
  let nodes = set.new() |> set.insert(0)
  build_graph2(nodes, 0, buttons)
  |> set.fold(0, fn(acc, n) -> Int { acc + n })
}

fn build_graph(
  nodes: set.Set(Int),
  display: Int,
  buttons: List(String),
  presses_remaining: Int,
) -> set.Set(Int) {
  case presses_remaining {
    0 -> nodes
    _ ->
      list.fold(buttons, nodes, fn(seen, button) {
        let updated_display = push_button(display, button, 999)
        let seen = set.insert(seen, updated_display)
        build_graph(seen, updated_display, buttons, presses_remaining - 1)
      })
  }
}

fn build_graph2(
  nodes: set.Set(Int),
  display: Int,
  buttons: List(String),
) -> set.Set(Int) {
  list.fold(buttons, nodes, fn(seen, button) {
    let updated_display = push_button(display, button, 9999)
    case set.contains(seen, updated_display) {
      True -> seen
      False -> {
        let seen = set.insert(seen, updated_display)
        build_graph2(seen, updated_display, buttons)
      }
    }
  })
}

fn parse_input(input: String) -> List(String) {
  string.trim(input)
  |> string.remove_prefix("[")
  |> string.remove_suffix("]")
  |> string.split(on: "] [")
}

fn str_to_int(str: String) -> Int {
  int.parse(str) |> result.unwrap(0)
}

fn push_button(display: Int, button: String, max: Int) -> Int {
  let updated_display = case button {
    "*" <> a -> display * str_to_int(a)
    "/" <> a -> display / str_to_int(a)
    "oct" -> int.to_base8(display) |> str_to_int()
    "bksp" -> display / 10
    _ ->
      case string.split(button, on: "->") {
        [a, b] ->
          int.to_string(display)
          |> string.replace(each: a, with: b)
          |> str_to_int()
        [a] -> display * 10 + str_to_int(a)
        _ -> display
      }
  }
  case updated_display > max {
    True -> display
    False -> updated_display
  }
}
