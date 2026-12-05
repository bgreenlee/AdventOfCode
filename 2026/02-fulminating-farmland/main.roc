app [main!] { cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }
import cli.Stdin
import cli.Stdout

main! = |_| {
	input = Str.from_utf8(Stdin.read_to_end!()?)?

	ans = score(input)
	Stdout.line!("Part 1: ${ans.to_str()}")?

	ans_resorted = score(resort(input))
	Stdout.line!("Part 2: ${ans_resorted.to_str()}")?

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
