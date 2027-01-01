# Perl pressure batch and settings metadata calls

The Perl package exports the eight C pressure batch names. Each takes one array
reference per scalar input, in the same order, and returns an array reference.
Empty arrays return an empty array. Unequal lengths fail before calling C.
The error from a rejected C row includes its zero based `bad_index`.

`settings_info_count()` returns the number of settings metadata entries.
`settings_info($index, $field)` returns one text field; fields are `key`, `unit`,
`citation`, `locator` and `text`, or their integer values in the C header.

Accuracy is checked against every applicable existing oracle row in `tests/data/`
using the existing tolerance (relative 1e-12 plus 1e-12 times the largest input)
and against the scalar call with exact double bytes, including varied row order.
The focused run has zero bit mismatches.
The settings metadata is replayed from `spec/settings.tsv`. The focused replay
checks input preservation, empty and unequal arrays, wrong arity, invalid types,
a failing middle row and invalid metadata indices and fields.

No mathematical formula or Rust result changes. Uncertainty array calls and
remaining Perl uncertainty names are outside this task.
