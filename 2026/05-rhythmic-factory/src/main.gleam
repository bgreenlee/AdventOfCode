import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplinput

pub fn main() {
  let input = simplinput.read_line() |> result.unwrap("")
  let buttons = parse_input(input)
  let ans =
    permutations_up_to(buttons, 3)
    |> list.fold([], fn(results, buttons) -> List(Int) {
      let display =
        list.fold(buttons, 0, fn(display, button) -> Int {
          update_display(display, button)
        })
      [display, ..results]
    })
    |> list.unique
    |> list.sort(by: int.compare)
    |> list.fold(0, fn(acc, n) -> Int { acc + n })

  io.println("Part 1: " <> int.to_string(ans))
}

fn parse_input(input: String) -> List(String) {
  string.trim(input)
  |> string.remove_prefix("[")
  |> string.remove_suffix("]")
  |> string.split(on: "] [")
}

/// Returns all permutations with replacement of lengths 0 through `k`.
fn permutations_up_to(items: List(a), max_length k: Int) -> List(List(a)) {
  case k < 0 {
    True -> []
    False -> do_permutations(items, k, [[]], [[]])
  }
}

fn do_permutations(
  items: List(a),
  remaining: Int,
  current_level: List(List(a)),
  acc: List(List(a)),
) -> List(List(a)) {
  case remaining {
    0 -> acc
    _ -> {
      let next_level =
        list.flat_map(current_level, fn(perm) {
          list.map(items, fn(item) { [item, ..perm] })
        })

      do_permutations(
        items,
        remaining - 1,
        next_level,
        list.append(acc, next_level),
      )
    }
  }
}

fn str_to_int(str: String) -> Int {
  int.parse(str) |> result.unwrap(0)
}

fn update_display(display: Int, button: String) -> Int {
  case button {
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
}
