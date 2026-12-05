import "input.dat" as input : Str

colors = "roygbv".to_utf8()

main! = |_| {
	ans = score(input)

	echo!("Part 1: ${ans.to_str()}\n")

	resorted = resort(input)
	echo!("Part 2: ${score(resorted).to_str()}\n")
	Ok({})
}

resort : Str -> Str
resort = |s| {
	bytes = s.to_utf8()
		.sort_with(
			|a, b| {
				a_idx = colors.find_first_index(|c| c == a) ?? 0
				b_idx = colors.find_first_index(|c| c == b) ?? 0
				if (a_idx == 0)
					if (b_idx == 0)
						Same
					else
						Before
				else if (b_idx == 0)
					After
				else
					b_idx.order_relative_to(a_idx)
			},
		)
	Str.from_utf8(bytes) ?? ""
}

score = |s| {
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
