Plan: build r/ package ricemathpressure (R wrappers over capi .Call), settings fns, tests, gate hook. Start by studying capi and python/.
Design: tools/gen_r_functions.py writes r/src/functions.c (thunk table), r/R/functions.R, r/R/describe_data.R from header+spec; hand-written r/src/glue.c, R/*.R; gate runs tools/check_r_package.sh via tests/r_package.rs-free path in gate.sh
R package, generator, glue, tests written; fixing test failures (scalar attr bug fixed)
