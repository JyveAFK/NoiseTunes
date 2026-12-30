# NoiseTunes: notes for Claude

- Read [README.md](README.md) first: what each script does.
- Never build a new feature or change unless Jyve expressly says to. Discussing and designing is fine. Once Jyve has said to
  build something, test it in Godot yourself.
- All work goes up as a PR. Jyve approves before anything merges to main.
- Code style is BubbleCity's: type prefixes (`flt`, `int`, `bol`, `str`, `vc2`, `nod`, `dic`, `arr`, `pck`, `col`, `res`, `snd`, `fx`,
  `obj`, `cb`...) and an explicit type on every declaration, e.g. `var intHealth: int = 100`. Never `:=`.
- No shadowed names: a parameter or local variable never has the same name as a class member, a function or anything else that
  sets off Godot's `SHADOWED_*` warnings. Check for these warnings before opening a PR.
- The music is meant for BubbleCity, web build included: nothing may hold up a frame.
- Claude cannot listen to the result, only measure it. Say so, and let Jyve judge the sound.
