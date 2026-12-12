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

  // loop until our result set is stable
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

  let ans =
    results
    |> set.fold(0, fn(acc, n) -> Int { acc + n })

  io.println("Part 2: " <> int.to_string(ans))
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
