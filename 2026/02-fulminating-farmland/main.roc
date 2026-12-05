import "input.dat" as input : Str

main! = |_| {
	ans = score(input)

	echo!("Part 1: ${ans.to_str()}\n")

	resorted = resort(input)
	echo!("Part 2: ${score(resorted).to_str()}\n")
	Ok({})
}

resort : Str -> Str
resort = |s| {
	rank = |c| "rvbgyo".to_utf8().find_first_index(|x| x == c) ?? 0
	bytes = s.to_utf8().sort_with(|a, b| rank(a).order_relative_to(rank(b)))
	Str.from_utf8(bytes) ?? ""
}

score = |s| {
	colors = "roygbv".to_utf8()
	s.to_utf8()
		.fold(
			0,
			|pos, chr| {
				chr_idx = colors.find_first_index(|c| c == chr).ok_or(0)
				pos + if (chr_idx <= pos.mod_by(colors.len()))
					colors.len() - (pos.mod_by(colors.len()) - chr_idx)
				else
					chr_idx - pos.mod_by(colors.len())
			},
		)
}
