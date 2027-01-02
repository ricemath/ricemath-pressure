plan: read src/config.rs, port first 3 pub fns to blood/pressure/config.blood, tests, example lines, check inputs
turn ~8: read config.rs/settings.rs; settings not in blood, small (1 const set). Will put Settings minimal + config in config.blood. Next: check blood lang guide, uncertain.blood Measured API, example layout
turn ~12: explored replay: examples/blood_functions/uncertain.rs + check/uncertain_inputs.blood + main.blood replay_uncertain are template; replay.mjs count line must +3. Writing config.blood next.
- 2027-01-02T03:23:26Z launcher: no commit for 60 s; 121 s elapsed. Files changed so far: docs/worker-notes/demand-cb5c2b412cf24b059e8ff2be2cceb2cb.md.
turn ~16: design: config.blood holds minimal settings ns + config ns; offset-based parsing; table lines apply_yaml/apply_env_text/apply_env_var (text arg escaped \n). writing now
turn ~19: config.blood written, running blood check
turn ~30: config.blood compiles; config_tests.blood 96/97 pass; next: fix 1 test, rust example config.rs table, check/config_inputs.blood, main.blood dispatch, replay.mjs count
turn ~36: rust example config.rs done+registered; check/config_inputs.blood + main.blood dispatch written; next build replay & run, replay.mjs count
turn ~40: replay.mjs updated; mini replay of 45 config lines matches Rust. base check pkg broken (scalbn unbound) pre-existing. running mw-test contracts/gate
turn ~46: committed; running focused cargo tests
