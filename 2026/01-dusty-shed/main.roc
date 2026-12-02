import "input.dat" as input : Str

main! = |_| {
	ids = input
		.split_on("\n")
		.map(|line| U64.from_str(line).ok_or(0))

	sorted_ids = count_ids(ids)
		.to_list()
		.sort_by(|v| v.1)
		.map(|v| v.0)

	part1 = sorted_ids.take_last(3).iter().product().ok_or(0)
	part2 = sorted_ids.take_first(3).iter().product().ok_or(0)

	echo!("Part 1: ${part1.to_str()}\n")
	echo!("Part 2: ${part2.to_str()}\n")

	Ok({})
}

count_ids : List(k) -> Dict(k, U64) where [k.is_eq : k, k -> Bool, k.to_hash : k, Hasher -> Hasher]
count_ids = |lines|
	List.fold(
		lines,
		Dict.empty(),
		|counts, line| {
			Dict.update(
				counts,
				line,
				|v| match v {
					Err(Missing) => Ok(1)
					Ok(count) => Ok(count + 1)
				},
			)
		},
	)
