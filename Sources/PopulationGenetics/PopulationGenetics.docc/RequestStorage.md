# Requests and results in a data file

How a `.gstudio` file keeps its datasets, what was asked of them, and the answers.

## Overview

A `.gstudio` file is a ``ProjectStore`` SQLite file. This component adds the datasets
made from the imported data, and each one's thread of requests. Like the figures, it is plain SQL and JSON so that R can
read it with `RSQLite` and `jsonlite`. Its version is `requests_schema_version` in `meta`, now 1.

### The tables

`datasets`, in `ordinal` order:

| Column | Holds |
|---|---|
| `id` | The dataset's id, such as `d1`. Requests and provenance use it. |
| `name`, `kind` | Its name, and `genotypes`, `graph` or `table`. |
| `counts` | How many it has of each thing, as a JSON object. |
| `source` | Where its data is: see below. |
| `provenance` | The request that made it, as JSON: `dataset`, `steps`, `capability`, `arguments`, `date`. Null if imported. |
| `created_at` | ISO 8601. |

`source` is one of:

- `genotypes`: the file's genotype tables.
- `graph`: the file's population graph.
- `matrix`: the row of `matrices` with the dataset's name.
- `columns`: `dataset_columns`. A graph has the parts `nodes`, `node_attributes` and `edges`; a table has one, `columns`.
- `recipe`: nowhere. Running its `provenance` makes it again. Older files keep filtered
  genotypes this way.

`dataset_columns` has one row for each column, by `dataset_id`, `part` and `position`. `data` is a JSON object with
`name`, `role` (`x`, `y`, `series`, `label`, `from` and `to` for the units of a pair, or `lower` and `upper` for limits
drawn as lines), `kind` (`number`, `text`
  or `date`) and `values`.

`requests`, in `ordinal` order, has the user's words (`prompt`), the `dataset_id` they were about, the `capability` and
`options` read from them, and `problem`, which says why a request wasn't carried out or is null if it was.

`request_results` has a request's results by `position`. `kind` is `result`, `help` or `map` (the dataset's graph, drawn
from the dataset; written only by the earliest versions). `made_dataset` is the dataset the step made. A `help` row marks
where the user asked how something works. Its `content` is `topic`, the id of a help topic or missing, and `words`, what
was asked; the text isn't in the file, because the app supplies it. A `result`'s `content` is JSON:

- `title`, `request` (one line with every option), `methods`, `findings` (the Results) and `provenance`. Methods and
  Results may be empty;
- `notes`, a list of texts, and `note_kinds`, what each is about: `method`, `result`, or `warning` for one that changes how
  to read the figures and tables. Files from before 2027 have no `note_kinds`, and their notes are shown as warnings;
- `blocks`, each with a `type`: `text`; `table` (`caption`, `columns`); `plot` (also `form`, `bins`, `x_label`,
  `y_label`, and if there are any, `lines` and `shapes`: see below); `grid` (see below); `permutations`
  (`statistic`, its symbol; `observed`; and `values`, a column of the permuted statistics in the order drawn; P is the
  number of them at least `observed`, plus 1, over their number plus 1); `map` (`caption`,
  `columns` named `place`, `latitude` and `longitude`, `size`, which names a further column shown by the circles'
  sizes, and `from` and `to`, the places each line joins); or `network`, a graph laid out by its connections (as `map`,
  but its columns are `node`, `x` and `y`, where only distances have meaning, and then the one shown by size).

A plot's `lines` were fitted to its points. Each has an `intercept`, a `slope` and, if it is for one kind of point, that
`series`. Its `shapes` are estimates, kept so that every program draws the same: one for a `density`, and one for each group
of `violins`. Each has the group's `name` (empty for a density), `count`, `mean`, `quartiles` (the lowest value, the three
quartiles and the highest), and the `densities` estimated at `places`, which are empty if there were too few values. They
are of all the values, even if the file keeps only some.

A `grid` has `row_count`, `column_count`, `values` row by row, `caption` and perhaps `units`. It has either `rows` and
`columns`, their names, or `extent` (west, east, south, north) and `crs`, for a map layer whose first row is the
northernmost.

Files from before 2027 may have a block of type `pairwise`, with `series` that each have `from`, `to`, `x`, `y`, `intercept`
and `slope`. Pairs are now a scatter plot with `from` and `to` columns and `lines`.

Missing values are `null`. Infinity is the text `Infinity` or `-Infinity`. A part with more than 500,000 values is
shortened or left out, and a warning says so.

### Conditions

`steps` in a provenance lists the choices of part of the dataset made for that request alone, such as populations above a
latitude, in order. Each has a `capability` and its `arguments`. The part isn't kept as a dataset. Files written before
there were steps don't have the key, which means none.

### Files made from others

A file holds one set of genotypes or one graph. Genotypes extracted from others, and graphs, go in files of their own;
distance tables stay with the request that made them. Older files may hold several datasets, and still open. In `project_metadata`, `file_id` is a file's lasting
identity and `parent_file_id` is that of the file it was made from; `graph.loci` lists the loci used. A dataset in another
file is written as that file's `file_id`, a slash and the dataset's id, in `provenance` and `made_dataset`. The other
file may be missing, and nothing here depends on it.

The graph's `node_attributes` hold what the genotypes say about each stratum: the strata it is nested in, by level, the
number of adults `N`, and `A`, `Ae`, `Ho`, `He` and `Fis` averaged over loci. Coordinates are in `nodes`.

### Facts about populations

Genotypes that were decorated have a part `populations` in `dataset_columns`: a text column `name` with the populations'
names, then a column for each fact, such as an elevation. Coordinates are in `individuals`, and contigs and positions
in `loci`. A decorated graph has the facts in its `node_attributes`.

### Reading results in R

```r
library(DBI)
con <- dbConnect(RSQLite::SQLite(), "data.gstudio", flags = RSQLite::SQLITE_RO)
results <- dbGetQuery(con, "SELECT q.prompt, r.title, r.content FROM request_results r
                            JOIN requests q ON q.uuid = r.request_uuid
                            WHERE r.kind = 'result' ORDER BY q.ordinal, r.position")
dbDisconnect(con)
result <- jsonlite::fromJSON(results$content[2], simplifyVector = FALSE)
values <- function(column) {
  x <- unlist(lapply(column$values, function(v) if (is.null(v)) NA else v))
  if (column$kind == "number") as.numeric(x) else x
}
block <- Find(function(b) b$type == "table", result$blocks)
table <- as.data.frame(lapply(block$columns, values), col.names = vapply(block$columns, `[[`, "", "name"))
```

### Writing to a library file

The app works on a copy, and replaces the library file when it disconnects. If anything else has changed the file in the
meantime, the app keeps both.
