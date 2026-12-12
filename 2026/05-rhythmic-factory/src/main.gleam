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
}

fn part2(buttons: List(String)) -> Int {
  // dumbest solution: just push a lot of random buttons
  let #(results, _) =
    int.range(from: 0, to: 100_000_000, with: #(set.new(), 0), run: fn(acc, _i) {
      let #(result_set, display) = acc
      // pick random button
      let button = case list.sample(buttons, 1) {
        [first] -> first
        _ -> panic
      }
      let display = push_button(display, button, 9999)
      let result_set = set.insert(result_set, display)
      #(result_set, display)
    })

  results
  |> set.fold(0, fn(acc, n) -> Int { acc + n })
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

/// Like `update_display`, but ignores the press if the result would exceed `max`.
fn push_button(display: Int, button: String, max: Int) -> Int {
  let updated_display = update_display(display, button)
  case updated_display > max {
    True -> display
    False -> updated_display
  }
}
