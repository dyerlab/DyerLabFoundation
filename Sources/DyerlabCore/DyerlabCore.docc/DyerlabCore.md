# ``DyerlabCore``

The values a plot is made of, and extensions for statistics, dates and natural language, with no interface.

## Overview

`DyerlabCore` has no dependencies and no UI, so any target or app can use it. `DyerlabContract`, `PresentationZenCore`
and `PresentationZen` re-export it.

### Plots as values

- ``FigureColumn`` — a named column of numbers, text or dates, with the ``DataColumnRole`` it plays in a plot. It can be
  saved, sent and read by R.
- ``PlotForm`` — the standard ways a table is drawn (`histogram`, `density`, `bars`, `scatter`, ...), with their stored
  names.
- ``PlotLine`` — a line fitted to the points of a scatter plot.

### Statistics

- `Array.sum()`, `mean()`, `median()`, `quantile(_:)` and `sd()` on arrays of `Double`, and `discretize`, which
  counts each value.

### Dates

- `Date.get(_:calendar:)` for calendar components, `startOfDay`/`endOfDay`, `onThisDay(day:)`,
  `daysInMonth(_:_:)`, `startOfMonth(currentDate:)`/`endOfMonth(currentDate:)`, `daysOfMonth(containing:)`,
  `mdy(_:)` to parse month/day/year text, and `randomDates(count:days:)` for examples.

### Text and natural language

- `String.csvQuoted` — a field quoted for CSV when it needs it.
- `String.sentiment`, `sentenceLevelSentiment`, `meanSentenceSentiment` and `Double.sentimentEmoji` — NaturalLanguage
  sentiment scores.
- `String.words`, `sentences`, `paragraphs`, `firstWord` and `ARI` (the automated readability index).
- ``NLPTags`` — a word and the tag `NLTagger` gave it, from `String.languageTags(scheme:)`.
