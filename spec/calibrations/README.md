# Calibration records and shipped sets

## The planner records (`*.md` in this folder)

Each record is one relation or one constant that the planner read in its source on 2026-12-24 or 2026-12-25:

- `### key`: the name of the record. A calibration set of the library has the same key.
- `quantity`, `form`, `constants`, `units`, `scatter`, `valid`: what the source gives. `sd` is a standard
  deviation that the source prints for a coefficient.
- `source`: authors, year and the arXiv number. `locator`: the equation, table or section.
- `planner_read`: how the planner read it:
  - `text`: from the text of the document, and each number was checked against that text by a script;
  - `text, but a table or figure value is not in the lines that the planner kept`: the form was checked, the
    numbers that the line names were not checked by the script;
  - `page image`: read one time from a page image, with no text to check against;
  - `derived`: from the definition, with no source text.
- `notes`: facts about the relation (the sample, the definition of a symbol).

A record is **not** a value of the library. It is the first of two readings.

## The rule for a calibration set

1. A task text names the keys that the task builds. Build no other set.
2. Get the source through the input service, as the task text says. Read the equation or table that the
   locator names.
3. Ship the set only when your reading is equal to the record: the form, each number and each standard
   deviation. A record with `page image` or with unchecked numbers needs special care: read each digit.
4. When your reading and the record are not equal, or the source cannot be read with certainty, leave the set
   out. Write both readings in the expansion note, in neutral words (for example: "record: 6.91; this reading:
   6.93; set not shipped"). Never write that a paper has an error, and never choose one of the two.
5. Never fill a gap from memory. A set with one doubtful coefficient is left out as a whole.
6. `scatter` is the intrinsic scatter that the source gives for the relation. When the source gives none, the
   field is 0 and the documentation of the set says so. `valid_min` and `valid_max` are the range of the fit
   when the source gives it, else infinite.
7. Where two sources give different forms or numbers for one quantity, each is its own named set. The
   documentation says which paper each set follows. The library does not say which one is right.
8. The default set of a relation is the one that the task text names. The documentation of the default says that
   it is a choice and how to change it.
9. A source that prints two unequal uncertainties for a number (an upper and a lower one): the standard deviation
   of the set is the larger of the two, and the documentation of the set gives both.
10. A source that prints a variance and not a standard deviation: the set holds the square root. `shipped.tsv`
    holds the computed root, and the printed variance is in its `locator` column.
11. A number stays in the form that the source prints: a linear coefficient stays linear (the field name is
    `coefficient`), and a logarithm stays a logarithm. Do not convert a printed number to another form in a set.
12. A record that holds more than one line, column or mode of a table gives one set for each. The task text
    gives the key of each such set: the key of the record plus a suffix, or a shorter key. In `shipped.tsv` the
    `key` is the key of the set, and the `locator` names the line, column or mode.
13. The records hold no covariance of the coefficients of a fit. The library treats the coefficients of a set as
    independent, so the part of an uncertainty that comes from the coefficients can be too large. The
    documentation of a function with a fitted slope and intercept says this, and shows how to make the
    coefficients exact (a copy of the set with standard deviations of 0).
14. Where one kind of set serves more than one settings field (for example one field for each emission line),
    the task text lists the sets of each field. `set_named` accepts for a field only its sets; each other key
    gives the error `UnknownSet`.
15. A kind of set can have no field in `Settings`: a function takes such a set as an argument only. `by_key`,
    `KEYS` and `named_set_value` know its sets, and config text cannot select one. The documentation of the kind
    says so.
16. A choice between conventions that have names and no numbers is a kind of set with no coefficients. Its
    settings field holds the set, and config text selects it by its key.

## `shipped.tsv`

One line for each coefficient of each set that the library has. Tab-separated, with this header line:

`key	coefficient	value	sd	unit	source	locator`

- `key`: the key of the set. `coefficient`: the field name of the record in the code; the lines `scatter`,
  `valid_min.<input>` and `valid_max.<input>` hold these fields (write `inf` or `-inf` for no limit).
- `value` and `sd`: the text of the numbers as the source prints them (`0` for an exact number or when the
  source gives no standard deviation).
- The public function `named_set_value(key, coefficient)` of the module `settings` returns the value in the
  code. `tests/settings_data.rs` compares each line of this file with it. A set in the code with no lines here
  fails the test, and so does a line with no set.

The planner records are not changed by a task. A task adds lines to `shipped.tsv` only.
