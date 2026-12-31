# Pressure page links, words and pictures

The function page now has a plain-language guide, linked terms and a map of the usual calls.
Each listed scalar and batch call has a section that links related calls and a method reading aid.
The individual plain-word pages carry the same relationship guidance after their existing text.
Two SVG drawings show the pipe wall selection sequence and the stress directions in a cylinder.

No signatures were added or changed. This task makes no new numerical accuracy claim.
Existing formulas, ranges, errors, examples, source text and plain-word explanations remain verbatim.
The drawings introduce no physical values; the geometry drawing is marked as an illustration, not to scale.

The Rust test `pressure_page_explains_calls_and_shows_drawings` checks the guide sections,
relationships for the table entries, method links, alternative text and basic SVG requirements.
The page generator, page checker, table checker and plain-word checker validate the existing page conventions.
The task leaves external link verification until after merge, as requested for this offline run.
The full gate is reserved for review by the task packet.
