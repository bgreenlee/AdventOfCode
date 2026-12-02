import "input.dat" as input : Str

main! = |_| {
	# map input to a dict of ids : counts
	counts = input
		.split_on("\n")
		.keep_oks(U64.from_str)
		.fold(Dict.empty(), |acc, id| acc.update(id, |v| Ok(v.ok_or(0) + 1)))

	# sort ids by their counts
	sorted_ids = counts
		.to_list()
		.sort_by(|(_, count)| count)
		.map(|(id, _)| id)

	# part1 is the product of the top 3 counts
	part1 = sorted_ids.take_last(3).iter().product().ok_or(0)
	echo!("Part 1: ${part1.to_str()}\n")

	# part2 is the product of the bottom 3 counts
	part2 = sorted_ids.take_first(3).iter().product().ok_or(0)
	echo!("Part 2: ${part2.to_str()}\n")

	Ok({})
}
