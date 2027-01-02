# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Use Xcode's toolchain — Command Line Tools lacks Swift Testing and SwiftData macros
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter MatrixTests
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter GraphTests
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift package resolve
```

Alternatively: `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` once, then plain `swift build` / `swift test`.

This path has moved before (was `/Users/rodney/Downloads/Xcode-beta.app` as of 2026-08-xx; back to `/Applications/Xcode-beta.app` as of 2026-08-31; Xcode-beta gone and release `/Applications/Xcode.app` used as of 2026-10-23) — if `swift build` fails with "missing DEVELOPER_DIR path", run `mdfind "kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'"` to find its current location rather than assuming it's gone.

## Working conventions

These were agreed with the user over many sessions. They also live in Claude's per-machine memory, which doesn't
travel between workstations, so they're repeated here.

- **Commits and versions:** the user makes every commit. Leave changes uncommitted and don't offer to commit.
  Don't create or suggest version tags unless asked.
- **Sole developer:** the user is the only developer on this package and its consumers (Linguistics,
  GeneticStudio, gstudio). Flag breaking changes, but their "confirmed compatible" is enough; no feature-branch
  gating is needed.
- **Thoroughness over speed.** Ground every claim in the code you've read. Raise genuine judgment calls as
  questions, bundled together rather than one at a time. Architecture discussion counts as part of the work.
- **No code from other people's programs.** The license isn't decided, and other people's code and
  even published equations have errors: the user found an R package's comparison routine with a very high false
  positive rate and misestimated components, and a wrong variance coefficient in the published AMOVA paper. So
  understand the mathematics, derive it, and build it from DyerlabFoundation's own tools. Don't read a third-party
  program's source, or port it. Check a published formula by deriving it again and by simulating data with known
  parameters: estimates should be unbiased and the false positive rate should be the nominal one. Another program's
  output is a comparison, not the truth. gstudio is the user's own and can be ported.
- **R parity:** R parity is checked with fixtures that R scripts write to `Tests/*/Fixtures/`.
  - Where the R code is gstudio's own (with `RMersenneTwister`), parity is bit-exact.
  - Where exact parity would mean porting a third-party library's internals (igraph, for example), functional
    equivalence is fine: port the documented algorithm, and test invariants plus statistical agreement.
- **Extensible categories** use open string-backed structs (`AnalysisTag`, `LogType`, `AnalysisType`), not
  closed enums.
- **SwiftUI:** keep views shallow. Avoid single-child wrapper containers, and extract blocks repeated 3+ times into
  small subviews, so Xcode previews keep working.
- **Swift code** follows `~/BrainTree/Reference/Agents/coding-guidelines-swift.md` (called the "Swift Coding Protocol"
  elsewhere in this file). Read it before creating or substantially editing any `.swift` file; it isn't summarized here,
  so that the two can't disagree. If the vault isn't on this machine, say so and match the surrounding code.
- **Plans not finished:** the gravity-field plot (`GravityFieldPlan.md` in the repo root, rewritten 2026-12-30: the
  surface is done as `GravitySurface`, the rest not started; the renderer is still the user's call, 2D `Canvas` or
  RealityKit) and a multi-topology "chromosome walk" persistence schema (deferred
  until that app exists). That app will hold many graphs with the same nodes but different edge sets, each built
  from a different subset of loci, so each graph needs its own list of SNP reference names, and a table rather than
  JSON lists at that scale. Expected shape: shared nodes, a `graphs` table, and `graph_schema_version` 2, with
  existing files migrating so their edges become graph 1. All apps keep using `ProjectStore`'s schemes.
- **Middle layer, built 2026-12-30** (design and open items in the vault note
  "DyerLabFoundation - Service Design"). An analysis
  describes itself with `Capability` (`DyerlabContract/Models/Capability/`; the genetic ones in
  `PopulationGenetics/Capabilities/`), `DyerlabService`'s `CapabilityCatalog.standard` lists it, and `AnalysisService`
  checks and runs requests. `~/Coding/DyerLabMCP` (its own package, MCP Swift SDK) turns every capability into an MCP
  tool. The user's requirements: it must be a valid MCP server for any model, and **GeneticStudio is a shell on the
  service** (its chat workspace, on branch `develop`, since 2026-12-30; the document app on `main` isn't).
  - To add an analysis: conform to `Capability`, add it to the catalog, and write its words beside it in
    `X+Requests.swift` (`cues`, `examples`, `counterexamples`; `options(from:)` for its own options) and any help in
    `X+Help.swift` (`guidance`, `explains`). `ConformanceTests` (DyerlabLanguageTests) then reads and runs every example.
    If it gives P, add it to `FalsePositiveTests.cases`, which simulates null data.
  - The descriptions are what a model reads, and turning the user's words into the right settings is the part that
    matters most. After changing one, score it: `python3 Evaluation/score.py local:default` in `DyerLabMCP`, against a
    model the user is serving with Rapid-MLX (their choice over Ollama). **Don't score with Haiku or any paid model
    without asking** (user, 2026-12-30). Haiku got 58–61 of 66 and `qwen3.5-9b-4bit` 60 of 62
    with a matching tool (before `not_available`; not measured since) and 12 of 17 without (5 before it). `DyerLabMCP/README.md` "Choose a model" holds the results table.
  - **Several tools can give the same answer, and all of them are right** (user, 2026-12-30): the scorer's `either(…)`
    accepts each.
  - **The genetic tools are gateways, as in gstudio** (user, 2026-12-30): one tool per kind of question, with the
    statistic as an option and the most common one as the default, as `genetic_diversity()` and `genetic_structure()`
    are for the user's students. `genetic_diversity`, `genetic_structure`, `genetic_distance`, `genetic_isolation`;
    each summary starts with the question it answers. Primitives such as `mantel_test` stay, and name the gateway to
    try first. Φ_ST is the default for `genetic_structure`, overall and by locus; Gst only when asked for by name.
    gstudio's default is Gst without permutations because R is slow.
  - When a capability is renamed or merged, add the old id to `RenamedCapability.standard`: saved notebooks hold it.
    `CapabilityCatalog.current` translates requests and provenance; the app's reader and search use it.
  - `UnavailableAnalysis.standard` lists what no capability does, for the app's refusals and the server's
    `not_available` tool. Take an entry off when a capability is added for it. `RequestProblem.missingName` marks a name
    the dataset doesn't have, so the server can tell a model not to swap in another.
  - A small model misreports what it is given, so don't send it half of anything: plots with more than 50 values go
    without them, and `--text-only` leaves out pictures (Rapid-MLX's chat passes them to the model as raw data).
    P-values under 0.001 are written "P < 0.001" (`AnalysisReport.pValue`).
  - The MCP server only reads, only in `--allow` folders, and refuses projects whose `local_only` metadata is `"true"`.
  - `BetweennessCentrality` counts one arbitrary path when several tie, so it can change between runs; capabilities use
    `GraphSnapshot.normalizedBetweenness()` (matches igraph) instead.
- **`DyerlabContract` (built 2027-01-01; the vault note "DyerLabFoundation - Contract and Language Design" has
  the steps left):** what every analysis declares
  and what a result holds, with no interface. Nobody else writes analyses, so it can change freely (user). Still to build,
  asking before each step: a command-line tool (on hold, user 2027-01-01). English only: a model translates for MCP users, and ids and option values are never translated.
  - **A result has Results and Methods, and either may be empty** (user): no filler for what is self-evident. An analysis
    that gives a P-value must have both, which `ConformanceTests` checks. Results start with the answer in one sentence.
  - **Order (user):** title and settings, figures and tables (`exhibits`), warnings (always in view), Methods, Results.
    **The analysis sets the order of its figures and tables** by the order of its `blocks`, and no client changes it: a
    variance table comes before its permutations, and other analyses put the figure first. Legends and captions say what is shown, never how it was computed.
  - **Notes are `ResultNote`s:** `.method` (what was left out or assumed), `.result` (what was found) or `.warning` (changes
    how to read the figures). Files keep the Results under `findings`, and notes as strings beside `note_kinds`.
  - **Values go out, not appearance:** `ResultPlot` carries its density and violin shapes (`PlotShape`) and fitted lines
    (`PlotLine`), so every client draws the same. Pairs are a scatter with `from` and `to` columns. What must stay a matrix
    is a `ResultGrid` (nothing makes one yet).
  - **Numbers in a result's sentences use `reportText`**, never `.formatted()`, which follows the Mac's region. Tables never
    have commas, so they can be pasted into R.
- **`DyerlabLanguage` (2027-01-01):** `RequestReader` turns words into `AnalysisRequest`s, a refusal or `.unrecognized`, and
  `HelpRequest` recognizes a leading `?`. Each analysis declares its own words (see
  "To add an analysis"); shared ones are in `DiversityWords` (PresentationZen) and `GeneticTerms` (PopulationGenetics). It runs nothing and shows nothing. The suggestions and the on-device model
  (`RequestClassifier`) are still the app's. Its test genotypes are 10 individuals from each population of the app's example.
- **AMOVA over loci with missing genotypes (2027-01-01):** df is the mean over loci, and SS, MS and σ² are summed over loci
  (`VarianceParts`), so MS still estimates σ² and nothing is blank. With equal df this is the usual table.
- **Data library (2026-12-30):** `DyerlabService/Models/Library/` (`DataLibrary`, `DataSession`) and the `.requests`
  component (`datasets`, `dataset_columns`, `requests`, `request_results`; format in `RequestStorage.md`, a public format
  R reads, so a schema change updates it and `requests_schema_version`). Files are `.gstudio`
  (user, 2027-01-01: for two days they were `.dyerlab`; the gstudio R package is to read them). iCloud ignores SQLite
  locks, so sessions work on a copy outside the folder and replace the file on disconnect; never open a library file for
  writing. `ProjectStore.saveSnapshot` doesn't carry `.requests`.
  - **One dataset per file, called a notebook in the app** (user, 2026-12-30): extracted genotypes and every graph get
    their own file (`DataLibrary.needsOwnFile`/`makeFile`); only distance tables stay. A condition inside a request
    applies to that analysis only: `AnalysisService.run(…, after: [RequestStep])`, recorded in `Provenance.steps`.
  - **Decorating** (user, 2026-12-30): `DataSession.decorate(_:withFileAt:)` adds a CSV's facts in place, matched by name
    (`Decoratable`, `DecorationTable`, `DecorationMatch` in PresentationZen). Populations take coordinates and any other
    column (`ImportedDataset.attributes`), individuals coordinates, loci a chromosome and position, graph nodes
    everything. Genotypes and edges never change. Importing keeps extra columns that agree within populations.
    `filter_populations` takes any added number (`ParameterDescription.Values.choiceOrName`); `select_groups` takes added
    text and the larger strata, and picks individuals, since one population can hold two species or clusters. Not yet:
    using a fact as an analysis axis. The MCP server can filter by facts but can't decorate.
  - **Deleting**: `DataLibrary.trash` (never outright), `DataSession.remove` for a dataset inside a file.
  - **A popgraph estimated from genotypes gets its own file** (user, 2026-12-30),
    linked by `file_id`/`parent_file_id`, with nodes decorated so it needs no genotypes
    (`PopulationGraphBuilder.decorated`: coordinates, strata, N, A, Ae, Ho, He, Fis). Older files
    with several datasets inside still open.
  - The user is considering a `graphset` kind: many edge sets on one node set, for congruence across them (the
    chromosome walk). It would extend the `columns` parts with a graph column on `edges`.
- **Help (user, 2026-12-31):** a leading `?` asks for help, as in R (`?` or `help` alone shows what can be asked); without
  it, words are a request, so "? What is Ae" explains Ae and "What is Ae?" estimates it. Help is a card in the thread;
  the "…" menu on a result opens the same topic in a popover. The file keeps only `HelpReference` (topic id and words,
  `kind` `help`), so the text can change without touching notebooks.
  - `HelpLibrary` (DyerlabService) writes each analysis's topic from its description, `examples`, `guidance` and the
    statistics it `explains`, which are in Markdown beside the analysis, in `X+Help.swift`. Statistics are explained for
    `genetic_diversity` and `genetic_structure` so far; `everyStatisticIsExplained` checks those.
  - **Definitions and assumptions belong to the analyses, not the app** (user, 2026-12-31): work on them here and in
    gstudio's documentation, so both say the same.
  - A "What is…" question that would make a new notebook gets help on it instead. Follow-ups skip help.
  - The Help window (`Documentation`, `Help/help.json`) still describes the document app. Whether Background uses the
    user's *Applied Population Genetics* book, the course modules or both is undecided.
- **Sidebar (user, 2026-12-31):** as in Xcode's navigators, a sliding selector above the list shows one kind (all,
  adults, families, network, landscape; nothing makes landscape data yet) and the (+) and a filter field are at the
  bottom. The field searches names and `project_metadata`, which `LibraryFile.metadata` and the library's index hold,
  so no file is opened. The selector (`LibraryFilterBar`) is
  the system's `.pickerStyle(.tabs)` (macOS 27), the segmented control for choosing what a pane shows. The (i) button, the row's context menu and every import (but not the example) open it to edit
  (`NotebookInfo`, `DataSession.updateMetadata`); `MetadataKey.structural` keys are never shown. Files made from
  others inherit `local_only` and `species`.
- **N in plots (user, 2026-12-31):** `N ~ population`, latitude or a grouping is `population_summary` (everyone sampled);
  `N ~ locus position`, contig or locus is `locus_summary` with `by` (adults genotyped at each locus); `He ~ N` is
  `genetic_diversity` with `by: sample_size`, where N counts adults genotyped at one or more of the loci used, exactly at
  one locus, with a note if it varies among loci. The document app's sample-size axis counts the same way.
- **Permutation tests (user, 2026-12-31):** `StructureAnalysis` draws the shuffles from one generator and evaluates them
  on every core (`Resampling.concurrentPermutations`), so a seed still gives the same P. `StructureShares` computes only
  the statistic tested: from `SharedAlleles`, the loci added up into one matrix among individuals, when the genotypes are
  complete, at least a million, and from at most 5,000 individuals (Φ only); otherwise by counting alleles at each locus,
  which rounds exactly as `StructureLoci` does. Filling in missing genotypes to use the matrix was rejected, as it would
  change Φ. Capabilities call `context.show(_:testing:)` with the estimates, then `context.observer(of:)`; the app draws
  them with P forming (`RunningResultView`), and Stop gives a `StopSignal`, which keeps the permutations drawn. So far
  only `genetic_structure` does. The finished card keeps the graphs (user: they help students), saved whole as the block
  `permutations` (`PermutationNull`; format in `RequestStorage.md`). Mantel tests still give only a percentage. Debug builds are about 100 times slower than
  release here, so time things in release.
- **The AMOVA is a choice (user, 2027-01-01):** `genetic_structure` tests `phi_st_genotypes` by default: one level, with
  Smouse & Peakall's distances between genotypes, as most people begin there and as gstudio does. `theta` adds a level for
  individuals within populations, and `phi_st_gene_copies`, the default until now, treats gene copies as independent.
  In a request `phi_st` means genotypes; in provenance saved before, `RenamedChoice` reads it as gene copies, so old filters
  choose the same loci. `phi_st` in `genetic_distance` and `genetic_isolation` was always of genotypes.
  - Φ_ST of genotypes = 2θ / (2θ + (1 − θ)(1 + F_IS)) (derived; `InbreedingCheckTests` checks it by simulation), about
    2θ / (1 + θ) with random mating. Its permuted values center on 0; those of gene copies center on about F_IT / 2n.
  - `InbreedingCheck` adds a note when F_IS is at least 0.05 either way and over 2 jackknife standard errors (5 or more
    loci; the thresholds are Claude's, not yet confirmed).
  - The user's workflow: import, look at θ over the loci, filter them, then estimate multilocus structure.
- **Conformance and false positives (2027-01-01):** `ConformanceTests` reads and runs every declared example.
  `FalsePositiveTests` simulates 400 null datasets for each test: all are near 0.05 except `graph_congruence` (0.17, as its
  pairs of nodes aren't independent; its warning says so) and the exact Hardy–Weinberg test (0.02, as its values are
  discrete). `outlier_loci` has its own tests.
- **Export to Keynote (2027-01-01):** `ResultDocument.keynoteSlides(prompt:)` and `KeynotePresentation` (PresentationZen)
  write Apple's `.keyx`, a slide for each figure and table, checked against Apple's schema and in Keynote itself. Bars and
  plain scatter plots are Keynote charts, tables are tables (20 rows at most), and everything else is a picture.
  - Naming a theme doesn't bring its text styles, so titles are styled explicitly, or copied from the theme's own Title Only
    layout in a file that Keynote exported.
  - Keynote opens a `.keyx` as a new, unsaved presentation, so edits are saved as `.key`, and later exports don't reach them
    unless it is exported as `.keyx` again.
  - The app keeps the path in the notebook (`MetadataKey.keynoteFile`) and the sandbox's permission in its settings.
- **Distributions across populations (user, 2026-12-31):** "the distribution of Fis across populations" is
  `genetic_diversity` with `by: population`, `output: density`: one value for each population in one density
  (`ValueSpread`). "Density of He by population" is still violins over the loci of each.
- **One statistic against another (user, 2026-12-31):** "Fis ~ Ho" is `genetic_diversity` with `against: Ho`, a point for
  each locus (from all adults pooled), or for each population or group in `by` (`DiversityCapability+Relation`). A
  scatter or position plot whose table binds `label` names the point under the pointer (`PointInspector`). An x-axis the
  app doesn't know is refused. "Fst ~ He" and
  other differentiation against diversity aren't done. Options left out that mean
  "none" aren't listed on the card.
- **Rewritten from first principles (2026-12-31): outlier loci, Kamada–Kawai and the Mantel test.** The user removed
  the first versions because other programs' source had been read while writing them. These were derived from the
  published algorithms and checked by simulation. Don't read the original programs, or the old versions in the git
  history. `RMersenneTwister` and `RandomizeGraph` were kept: they keep results in parity with R and gstudio.
  - `MantelAnalysis` needs square, symmetric matrices and a complete predictor. It gives vegan's stored permutations and
    the same P. Its false positive rate is 0.05 for independent data but about 0.13 when both variables are spatially
    autocorrelated, so `mantel_test`'s result carries a note.
  - `KamadaKawaiSolver` moves one node at a time by Newton steps that always lower the energy. There is no velocity, so
    nothing drifts, and each component is solved alone, then set side by side (user: they must not flow apart).
  - `graph_plot` (block `network`, `ResultNetworkView`) draws a graph in its own space with it, with `size` as in
    `graph_map`; `ComponentPacking` turns the separate parts and packs them into the page. On a graph, "plot" or "show" means `graph_plot`, and "map" means `graph_map`.
  - It is the default 2-D layout (user, 2026-12-31: much better than Fruchterman–Reingold), with up to 500 moves per
    node, stopping at rest. The presets `smallGraph`, `largeGraph` and `distanceWeightedGraph` tune forces, so they choose
    Fruchterman–Reingold.
  - The spectral randomization (`MoranSpectralRandomization`) and BORICE stay as they are (user).
- **Outlier loci (2026-12-31):** `OutlierAnalysis` (`Algorithms/Outliers/`) has two methods, both run by default, and its
  results are always worded as **suggestions** (user: neither is definitive). Biallelic loci only.
  - `chi_square` (OutFLANK's idea): a chi-square fitted by truncated maximum likelihood to the middle 90% of Fst; upper tail
    only; 100 loci or more. `island_model` (FDIST's idea): loci drawn from Wright's stationary beta distribution at the
    estimated Fst, with the data's sample sizes, compared at like He; 10 loci or more.
  - Measured on forward-simulated neutral loci (10 populations of 30, 1,770 loci): at 0.01, 0.011 and 0.010 among islands,
    but 0.028 and 0.054 in a stepping stone, where 1.7 and 25.7 neutral loci a scan are called at FDR 0.05. Fitted degrees
    of freedom under 0.75 of (populations − 1) add a warning.
  - Defaults, confirmed by the user, each an option: 5 adults per population (`minimum_adults`), 90% of populations
    (`populations_genotyped`), He ≥ 0.1 (`minimum_he`). Also 5% trimmed, 0.75 and 200,000 simulated loci (Claude's). P for
    low Fst is only counted, so with thousands of loci it needs more simulations.
- **Compute what is asked, explain it in a note, and never filter for the user** (user, 2026-12-31). What looks like a
  bad value may be the point: loci with θ = 1 can map a suture zone. The aim is a comprehensive set of tools to filter and
  partition data. A note says why a value is as it is and gives the words that would leave it out.
- **Filtering loci (user, 2026-12-31):** `filter_loci` keeps or removes loci by any per-locus diversity statistic, `theta`,
  `phi_st`, `gst`, `gst_prime` or `dest`, including `between`. A filter always makes a new dataset in its own file. "Filter"
  keeps, as in R, and "filter out" or "remove" removes (Claude's reading).
- **MAF is the second most common allele's frequency** (user, 2026-12-31), with a note when a locus has more than two
  (`minorAlleleNote`). The user prefers Ae as the filter, but people default to MAF, so the help gives equivalents for two
  alleles: MAF 0.01, 0.05, 0.1 = Ae 1.020, 1.105, 1.220. Rarefaction leaves MAF out, and gstudio has none.
- **θ of 1 and 0.5 (user, 2026-12-31):** `LocusExtremes` gives `genetic_structure` by locus two notes. θ, Φ_ST or Gst of 1
  is a fixed difference ("filter loci where theta < 1"). θ near 0.5 (0.49–0.56) is noted when 3 or more loci owe it to a
  population with under 5 genotypes: a lone heterozygote gives 1 / (2 − Σ(n/N)²) ("filter populations where N > 4").
- **P while permuting** is on a log scale in `NullDistributionView` (user's suggestion, 2026-12-31).
- **Named point plots:**
  `series`, `lower` and `upper` columns draw kinds of points and limits in `NamedPointPlot`.
- **Cards (user, 2026-12-31):** `FoldingCard` has a shaded title band with the analysis's symbol, so people learn it, and
  clicking the symbol folds the card. “Collapse all”,
  “expand help” and the like (`FoldCommand`) and the View menu (⌥⌘← and ⌥⌘→) do it too; they aren't kept in the thread, nor is what is folded saved.
  Help's band and (?) are purple (`HelpCardView.color`). Add a symbol to
  `AnalysisSymbol.names` (app) for each new capability; a test checks. Cards from before today show the date, not the
  time.
- **Pictures of figures (user, 2027-01-01):** right-click a figure for Copy Image, or drag it into another app or the Finder
  (`View.figurePicture`, in PresentationZenCore; the file is named by `\.figureTitle`). Apple's map is moved by dragging, so
  it only copies, as it looks on screen: `MapSnapshot` draws over `MKMapSnapshotter`'s background, whose points are measured
  from the bottom on macOS, and without a network the plain map is copied.
- **Maps and diversity without a partition (2026-12-30):** `ResultDocument.Block.map(ResultMap)`
  (`DyerlabContract/Models/ResultDocument/`; format in `RequestStorage.md`) comes from `population_map` (genotypes) and
  `graph_map`, with `size` naming what the circles show. `ResultMapView` fetches Apple's tiles for Standard and
  Satellite; its Plain background (`PlainMap`, also used for pictures) uses no network. `genetic_diversity` defaults to
  `by: none`, the density over loci from all adults pooled (user, 2026-12-30: thousands of loci are coming); `by` also
  takes any of `populationGroupings`. `by: locus` is pooled too, as in gstudio, so both show the same values. **Plots
  follow X** (user, 2026-12-30): `Y ~ X`, read by the app as "plot Y by X", is a scatter for a continuous X, bars
  for a category with one value each (`N ~ population`, one locus, or "mean Ae"), and violins (`PlotForm.violins`,
  `ViolinPlot`; boxes over 40 groups) for a category with a value per locus: population, any grouping, contig
  (`LocusSpread`). "Across contigs" with a position gives a panel for each.
- **Loci as a whole (2026-12-30):** `LocusValues` shows any per-locus statistic as a density, a summary or
  along contigs (`PlotForm.positions`, `PositionPlot`); `genetic_diversity` (`by: none`/`position`) and
  `genetic_structure` (`output: density`/`position`) use it. Positions are `Locus.contig`/`location`, usually
  from decorating with a loci CSV; 0 means unknown. Over `LocusValues.tableLimit` (20) loci, per-locus results (also
  `hardy_weinberg`) put a density and summary before the table unless a table alone is asked for; the app draws the
  first 20 rows of a table over 25 and copies them all (user, 2026-12-30). `locus_summary` describes the kinds of loci.
  Say **contig**, not chromosome, in names and text (user, 2026-12-30); "chromosome", "scaffold" and "linkage group"
  are still understood when typed or as a column heading.
- **pgraph and the point-and-click GeneticStudio may be retired** (user, 2026-12-31, not decided): the chat app may make
  them unnecessary. Other apps that link to this package are to be dealt with later.
- **The iPad version is paused** (user, 2026-12-30): don't build or check it until they say so.
- **Matrices schema v2 (2026-11-08):** the `matrices` table gained a nullable `spec` TEXT column (app-defined JSON,
  like a figure's `spec`); v1 files read with no spec and migrate in place when opened read-write — the first
  component migration. **Distance matrices are computed, never stored** (the user's decision, 2026-11-08: 5,000
  individuals compute in ~90 ms but are ~450 MB of JSON and take ~3 s to decode). `PopulationGenetics/Models/Distance/`:
  `DistanceSpec`, `DistanceAnalysis`, haversine with R = 6371 km and strata at the mean of their distinct coordinates,
  both matching gstudio's `strata_distance()`/`strata_coordinates()` (`Fixtures/generate_distance_fixtures.R`).
  Genetic measures (`DistanceSpec+Measure`, raw values = gstudio `genetic_distance()` modes, plus `phi_st`):
  `amova`, `bray` among individuals (for Smouse & Peakall spatial autocorrelation); `nei`, `cavalli`, `dps`,
  `euclidean`, `phi_st`, `cgd`, `dcgd` (directed; 2026-11-21, see below) among strata (`GeneticDistances`). Unlike gstudio (zero-fills missing genotypes),
  each locus uses only units genotyped there, so the R parity fixtures use arapat's complete-data individuals.
  Isolation by distance (`IBDSpec`/`IBDAnalysis`/`IBDResult`, 2026-11-08): genetic vs great-circle among the same
  units, `MantelAnalysis` (`run(options:observing:)` streams permutations), Rousset via
  `IsolationByDistanceAnalysis`; saved as ONE figure (user's choice): form `scatter`, generator `ibd_analysis`, spec =
  `IBDSpec` JSON with inputs *and* `result` (r, p, slope, intercept, r2, pairs; axes and dcGD added 2026-11-21); the page shows `IBDDisplay` (scatter
  + table from `resultsTable`). Format in `FigureStorage.md`. The `matrices`
  table holds only matrices that can't be rebuilt (e.g. from R); what gets saved is distance *analyses* (Mantel/IBD,
  plots, trees), which name their matrices by `DistanceSpec`. Format: `PopulationGenetics.docc/MatrixStorage.md`;
  gstudio doesn't read the table yet.
- **`.graphs` files (2026-11-05):** `GraphsFile` is a `ProjectStore` file with the graph, results, log, matrices and
  rasters components and no genetic data, holding one graph. The pgraph app imports `.pgraph` and saves this format;
  the gstudio R package is to read and write it too. A graph's SNP names live in the `graph.loci` metadata key, read
  through `graphLocusReferences()`, because `graph_loci` needs the `loci` table. Whatever replaces a file's graph must
  also update that key. Saves go through `GraphsFile.update`, which starts from the file on disk and replaces only the
  named node attributes. Text attributes are stored as single-level `node_strata`.

## gstudio 1.17.0 parity pass (2026-12-30)

Decisions confirmed with the user: remove the asymmetry tests, and port every new analysis below.
- **Removed, following R:** `AsymmetryBandwidthTest`, `AsymmetryNetworkTest`, `AsymmetrySignificance`,
  `AsymmetryPermutationTest`, `AsymmetryCI`. `GraphAsymmetries` is internal. `PopulationGraphConditionalDistanceMatrix`
  is gone; use the graph's `weightedDistanceMatrix()`.
- **Changed results:** `HardyWeinbergAnalysis` defaults to the exact test (`HardyWeinbergMethod`), its chi-square's
  continuity correction is clamped at 0, and `degreesOfFreedom` is optional. `PopulationGraph` drops variables constant
  within strata. Nei's distance uses each locus's own gene copies and can be `.infinity`/`.nan`. `PermutePopgraph`
  needs ≥ 4 individuals per stratum. `applyMigration` no longer moves an immigrant again in the same round.
- **Ported** (each with an R fixture): `Algorithms/{Assignment,MatchProbability,Admixture}/`;
  `PopulationGraph/{Contortion,SymmetricNull,Diagnostics}/` and `PopulationGraphDesign`; `Simulation/`
  (`WrightFisherSimulation`, `PopulationSimulation` on a `GenotypePool`); Graph's `EdgeContortions`, `GraphPaths` and
  `GravitySurface`; Matrix's `RMersenneTwister+Distributions`. Seeded results match R draw for draw, except the Gibbs
  sampler (gamma draws differ; its test compares chains with R's chains, as the posterior is multimodal).
- **Exact draws depend on rounding:** `rbinom` uses no random number when p is exactly 1, so `WrightFisherModel` uses
  fused multiply-add as R's matrix product does on Apple silicon, and pooled frequencies are rescaled twice as in R.
  Keep both when editing.
- Simulate serially from one generator, then analyse with `concurrentMap`.
- Not ported: `simulate_pop()`'s data.frame engine and mating functions, clip polygons read from ggplot layers, and
  R's plotting functions.

## dcGD and `genetic_isolation()` parity (2026-11-21)

gstudio 1.15.7 (`af79c0c`) renamed partitioned conditional genetic distance (pGD) to **directional
conditional genetic distance (dcGD)**, the Genetic Gravity manuscript's name; cite it as "Dyer, in review" (Dyer RJ,
Genetic Gravity: Extracting Directional Gene Flow from Population Graphs, *Molecular Ecology*, in review). Decisions
confirmed with the user:
- **Names follow R, with no deprecated aliases:** `DirectionalConditionalGeneticDistance(graph:gamma:)` /
  `...Graph(graph:gamma:)` (Graph), `DirectionalConditionalGeneticDistance(data:groups:gamma:)` (PopulationGenetics),
  `adjustedR2DCGD`, report key `{adjustedR2DCGD}`, axis label `dcGD`. No `pgd` remains in source, tests or fixture
  keys (`gravity_dcgd_fixture.json`; regenerated against 1.15.7, values unchanged).
- **`DistanceSpec.Measure.dcgd`** (raw value `dcgd`, γ = `DistanceAnalysis.defaultGamma` 0.5) is the one directed
  measure (`isDirected`; `isGraphBased` covers cGD and dcGD). `DistanceResult.directed` holds the n × n matrix, read
  row → column, and `values` gives the full matrix for any measure; `matrix` is then the mean of the two directions,
  for code that needs a symmetric matrix. dcGD can't be what genetics is tested *against*.
- **`IBDSpec` is gstudio's `genetic_isolation()`** (one `ibd_analysis` figure format, extended, not a new generator):
  `axis` (`IBDSpec.Axis`: `latitude`/`longitude` = each unit's mean over *all* located adults, as R averages an axis
  column, unlike the distinct-coordinate great-circle centroid; or `positions` by unit name, API-only), `alongAxis`
  (separation |Δa|, default with an axis; `false` = `against` matrix with the axis giving only direction, R's
  `spatial =`), `gamma`. cGD against geographic separation runs Graph's `IsolationByGraphDistanceAnalysis` on the
  population graph in its node order (= `mode = "IBGD"`, P exact); dcGD runs that Mantel test of cGD *and then*
  `DirectionalIsolationByGraphDistanceAnalysis` (= `mode = "dcGD"`), the user's workflow: IBGD as the
  non-directional test, ΔR² for direction. `IBDSpec.Summary`'s Mantel fields are cGD's; directional fields are
  optional (`deltaR2`, `adjustedR2`, slopes, `slopeRatio`, `directedIntercept`, `orderedPairs`). Saved figures add a
  `Direction` series column. Format in `FigureStorage.md`.
- Strata without a separation stay in the population graph (paths pass through them) but leave the fits: both Graph
  analyses now skip nodes/pairs whose separation isn't finite.
- Fixtures: `Tests/PopulationGeneticsTests/Fixtures/generate_isolation_fixtures.R` (gravity on the deme axis plus a
  scrambled axis whose P = 0.41 checks permutations draw for draw; arapat great-circle, latitude, longitude, and
  dcGD with `spatial = km`; `genetic_distance(mode = "dcGD")`). `IBDControls` offers the axes and dcGD's Forward
  direction.

## gstudio 1.15.5 parity pass (2026-11-16)

Divergences that remain, with what would close each, are in `~/Coding/gstudio/SWIFT_PARITY.md`
(excluded from the R build). Decisions confirmed with the user:
- **Gst, G′st and Dest follow mmod/hierfstat:** the multilocus value applies the formula to the mean Hs and Ht.
  gstudio matches per locus and with `multilocus = "average"`, now its default.
- **PhiFT reconstructs a missing mother** (gstudio's `.infer_maternal`, `MaternalInference`; used when the
  likelihood ratio is ≥ 20). The genotype carries `Genotype.isEstimated`, and each reconstruction is an
  `AnalysisNote`.
- **Rarefaction among strata is without replacement:** `StrataRarefactionAnalysis` ports `rarefaction.test()` draw
  for draw. `distributionTable(for:locus:)` holds the per-stratum distributions, not yet drawn
  as violins.
- Also added: Sh, Pex, Dm and Fis; `HardyWeinbergAnalysis` (`hwe.test`); `GravityCongruenceAnalysis` (it merges
  near-ties in S before ranking, unlike gstudio); `CongruenceTopology` keeps both graphs' attributes; and
  `TransitionProbability` (including `freqs =`). Each has an R fixture.
- `population_graph(decorate = TRUE)` needs nothing new: individuals carry only coordinates, and nodes already sit
  at their stratum's mean.
- Pedigree tools and Bruvo distance are deferred.

**Next steps (queued by the user, 2026-11-16; checked 2026-12-30):**
1. Draw the rarefaction distributions by stratum. `PlotForm.violins` now exists; what's left is a table for it and
   the user's agreement on the form.
2. Choose one PhiFT rule for both packages in each of the four situations in `SWIFT_PARITY.md` §6.
3. Make the gstudio fixes left in `SWIFT_PARITY.md`: §4, §5 and §7 (§1–3 were resolved in 1.17.0).
4. mmod's `Gst_Hedrick()` is G″st, not G′st. Correct any docs or tests that compare `Gst_prime()` with it.

## Current state and next steps (2026-12-30)

Everything is committed and pushed: DyerlabFoundation `main`, DyerLabMCP `main`, GeneticStudio `develop` (the chat app;
`main` is still the document app). The user works on two machines with the same `~/Coding` layout. `git log` has the
history, so don't record here what is or isn't committed.

`swift test list` counts test functions: Matrix 239, Graph 133, DyerlabContract 10, PresentationZen 184, PopulationGenetics 632,
DyerlabService 71, DyerlabLanguage 36, DyerlabCore 17, Documentation 7, umbrella 1. The app has 104 and DyerLabMCP 12. PopulationGenetics
takes about 70 s; `swift test` processes wait for
each other even with `--skip-build`, so to run targets side by side call Xcode's `swiftpm-testing-helper` on the built
test bundle.

**Next: move the log out of this file into Obsidian** (user, 2026-12-30; to be done on the laptop). This file keeps the
rules: commands, conventions, decisions still in force and architecture. The history goes to the BrainTree vault
(`~/BrainTree` on the desktop). Proposed, so confirm the details with the user before starting. Started 2026-12-30:
the vault's `References/` folder was renamed back to `Reference/` (Templater's folder templates already used that
name), and `Projects/DyerLabFoundation/` holds one overview note per target, linked from the project page:
- Read `System/BrainTree Vault - Agent Instructions.md` in the vault first. Never name a file there `CLAUDE.md`.
- One short, dated `#Update` note per piece of work in `Reference/Updates`, with `RelatedTo` linking its project
  (`[[DyerLabFoundation]]`, `[[DyerLabMCP]]`, `[[GeneticStudio]]`, `[[gstudio]]`); the project pages list these
  themselves.
- `[[DyerLabMCP]]` and `[[dyerlab]]` (meant as the page for the whole system) exist but are still empty templates.
- Write vault files through the `obsidian` CLI (the vault's `obsidian-cli-usage` skill). It sometimes hangs after
  writing; run loops in the background with `timeout -s KILL`, since it ignores a plain `timeout`.
- Move the dated passes below and above into those notes, keeping any decision still in force here, and aim for about a
  third of this file's 60 KB. Then add a rule to write an update at the end of each session, skipped (and said so) where
  the vault isn't present.
- If it works, do the same for MyDeck (68 KB) and the other projects.

**Also open in DyerLabMCP** (`qwen3.5-9b-4bit` scored 2026-12-30; proposed, not started):
- Constraints on the analyses (user, 2026-12-30: "we will get there in the future"): warn when assumptions aren't met.
  A start exists: `DifferentiationThresholds` flags Gst at loci with 7 or more alleles or Hs over 0.6 (use G′st or Dest),
  and Dest at loci with 3 or fewer alleles or Hs under 0.3.
- PhiFT in `genetic_structure`, once its rules are settled; `genetic_relatedness()` has no capability.
- `mantel_test`'s report says "response distance"; it could use the tables' names.
- Scoring is paused (user, 2026-12-31). When it resumes, rerun all 79 requests once: the last full run counted refused
  calls as wrong where the right call is refused, which is now fixed in `score.py`.
- Score smaller models (ask before downloading any).

**Environment notes for a new machine**
- R fixture scripts need `terra`, `jsonlite` and, for `generate_rsp_fixtures.R`, `gdistance` (1.6.5 was used).
  Install with `install.packages("gdistance")`. The committed JSON fixtures mean R is only needed to regenerate
  them.
- `swift test -c release` doesn't build, because `PopulationGeneticsPreviewData` is debug-only. Time things in a
  debug build or in a standalone `swiftc -O` script.

**Next steps for the RSP work** (see "Resistance distances" below for what exists):
1. An `Analysis` conformer for RSP distances, with a `reportTemplate` and the `CellGraph.notes` carried into the
   report.
2. A helper that averages the directed `[i][j]`/`[j][i]` distances into a symmetric matrix for `MantelAnalysis` and
   IBGD.
3. Fitting θ and resistance contrast against population graphs: the edge-tension objective from the user's note,
   "Randomized Shortest Paths (RSP) and the θ Parameter.pdf", in the repo root (git-ignored, so copy it across by
   hand). One feature-wise surface r = 1 + s·x at a time, over a grid of (log θ, log contrast).
4. **Choose a better worked example with the user.** The bundled Baja DEM / arapat isn't suitable: it stops at
   30° N, which cuts the peninsula off from Sonora.

Other open items:
- Lambert conformal conic (Mexico/INEGI's EPSG:6372) is still rejected. It would be about the same effort as Albers.
- The analysis-template citations were written from memory and need checking before publication.

## Architecture

DyerLabFoundation is a **foundation-tier Swift package** consolidating `MatrixStuff` and `PresentationZen` into a single repo. It exposes ten library products plus an umbrella:

| Product | Depends on | Purpose |
|---|---|---|
| `DyerlabCore` | — | The values a plot is made of (`FigureColumn`, `PlotForm`, `PlotLine`) and UI-free extensions that build everywhere: array statistics (`mean`, `sd`, `quantile`, ...), dates, CSV quoting, NaturalLanguage sentiment/readability, `NLPTags` |
| `Matrix` | — | Linear algebra: matrices, vectors, operators, t-SNE, PCA, `rSourceConvertible` protocol |
| `Graph` | `Matrix` | Generic graph theory: Graph, Node, Edge, Adjacency, Centrality, Path + full force-directed layout engine + its own SwiftUI views (GraphLayoutView, MapView) + file import (.pgraph, GeoJSON) |
| `DyerlabContract` | `DyerlabCore`, `Matrix` | What an analysis declares (`Capability`) and what a result holds (`ResultDocument`), with no interface. Re-exports `DyerlabCore` (2027-01-01) |
| `PresentationZenCore` | `DyerlabCore` | Charts, `DataTable`, figure columns, exports and platform types on Swift Charts + TabularData only — no `Matrix`, no `Graph`. Re-exports `DyerlabCore`. MyDeck's charts use it (2026-11-20) |
| `PresentationZen` | `DyerlabCore`, `DyerlabContract`, `PresentationZenCore`, `Matrix`, `Graph` | What needs `Matrix`/`Graph`: `DataPlot`, `StoredFigure`, analysis charts (`Histogram`, `NullDensityPlot`, `PairwiseScatterPlot`, ...), `DataTable` ↔ `Matrix`/R conversions, Matrix/Vector views, `LogEntry`. Re-exports `PresentationZenCore` and `DyerlabContract` (and so `DyerlabCore`) |
| `PopulationGenetics` | `Matrix`, `Graph`, `PresentationZen` | Diploid genetic-marker storage/import/analysis (see below — folded in wholesale as of 2026-07-14) |
| `DyerlabService` | `Matrix`, `Graph`, `PresentationZen`, `PopulationGenetics` | The middle layer: capability catalog, open datasets, request checking and running, file loading, JSON Schemas (2026-12-30) |
| `DyerlabLanguage` | `DyerlabContract`, `PresentationZen`, `PopulationGenetics`, `DyerlabService` | Reads what a person types as requests for the service (2027-01-01) |
| `Documentation` | — | An app's help: a DocC-style browser (outline with disclosure triangles and search, `WKWebView` page) over a bundled JSON index of HTML pages, plus its window (`DocumentationScene`), Help menu item (`DocumentationCommands`) and (?) button (`DocumentationLink`). No dependencies, so any app can use it (2026-11-07) |
| `DyerLabFoundation` | `Matrix`, `Graph`, `PresentationZen`, `PopulationGenetics`, `DyerlabService`, `DyerlabLanguage`, `Documentation` | Umbrella — re-exports everything via `@_exported import` (`DyerlabContract` and the two Core targets through `PresentationZen`) |

### PresentationZen is the UI layer — except Graph, which owns its own views

**PresentationZenCore split (2026-11-20, `a7caeb0`).** Everything in PresentationZen that needs neither `Matrix` nor
`Graph` moved to `PresentationZenCore`: `DataTable` and its roles/kinds/CSV/Markdown/plot-row readers, `PlotForm`,
`PlotStyle` (`.figure` vs `.compact` chrome), `BarPlot`, `BarListPlot`, `GroupedBarPlot`, `PiePlot`, `ScatterPlot`,
`TimeSeriesPlot`, `DistributionPlot`, `NumberLine`, `FigureColumn`/`FigureGenerator`/`ResultRecord`, the export
types and menus, `DL*` platform types, map types, `Media`, `TabularOutputView`/`DataTableView`. The charting from
MyDeck landed there in the same commit. PresentationZen keeps `DataPlot`, `StoredFigure`, the `Matrix`-backed charts
and conversions, and the Matrix views, and `@_exported import`s Core, so `import PresentationZen` still sees
everything. Core's package-internal helpers (`numericColumn`, `stringColumn`, `RLiteral`, ...) are `package` so
PresentationZen can use them. New code that needs no `Matrix`/`Graph` belongs in Core; symbols move between the two
without breaking `import PresentationZen` callers.

All SwiftUI views for `Matrix`/`Vector` (plus general data-communication views: charts, tables, analyses) live in PresentationZen — import `PresentationZen` for those. `Graph` is a deliberate exception (as of 2026-08-08): its views (`GraphLayoutView`, `MapView`, `NodeInspectorForm`, under `Sources/Graph/Views/`) live alongside its model and force-directed layout engine rather than in PresentationZen, because a graph's rendering is inseparable from the layout-simulation state that drives it. `PresentationZen` still depends on both `Matrix` and `Graph` (for the layout engine and non-view types it re-uses), but no longer supplies Graph's SwiftUI views — code that imported `PresentationZen` only to reach `GraphLayoutView`/`MapView` must now `import Graph` instead.

### Source layout

Reorganized 2027-01-01 (user). **Each target is laid out as if it could be its own package**, and who owns a type decides
where its code goes:
- `Models/<Object>/` holds everything about an object the target defines: the type, its `Type+Topic.swift` extensions,
  its results and its errors. To find something about a graph, look in `Graph/Models/Graph/`.
- **One declaration per file, named after it**, in sources and tests. Operators are one to a file in
  `Matrix/Models/{Matrix,Vector}/Operators/`, named for the operation (`Matrix+ScalarAddition.swift`). A test suite's
  helpers are nested in it or in `<Suite>+Fixtures.swift`; fixtures decode with `JSONDecoder.fixtures`, which turns R's
  snake_case keys into lowerCamelCase properties.
- `Extensions/` holds only extensions of types the target doesn't define, including those of other targets here
  (`Graph/Extensions/AnalysisType+Graph.swift` extends Matrix's type).
- `Types/` holds data types used across the target. An enum that serves one object stays with that object.
- `Algorithms/` (`Analyses/` in PresentationZen), `Capabilities/`, `Protocols/` and `Views/` are as before; an
  extension of a view or an analysis sits beside it.

```
Sources/
  Matrix/          — Algorithms/, Extensions/, Models/{Analysis,Matrix,Random,Raster,Resistance,Vector}/,
                     Protocols/, Types/
  Graph/           — Extensions/, Models/, Views/
                     Models/Graph/ ← Graph, GraphSnapshot, Node, Edge, Path, Adjacency, Centrality, with
                                    Gravity/, Isolation/, Contortion/ and Import/ inside. Also
                                    the downstream popgraph-analysis ports (domain-neutral, so
                                    here not in PopulationGenetics): GraphAsymmetries, AsymmetricWeights /
                                    AsymmetricPopulationGraph, CongruenceTopology / TestCongruence,
                                    Graph.subtractingEdges, GraphNeighborhood (undirected helpers);
                                    RandomizeGraph (seeded, via Matrix's RMersenneTwister, which reproduces
                                    R's set.seed()/sample() bit-for-bit). RandomizeGraph(.degree) ports
                                    igraph::rewire(keeping_degseq()) *functionally* (same Maslov-Sneppen
                                    edge-swap chain, 10·E attempts, loops/multi-edges rejected), so it is
                                    tested by invariants. Regenerate fixtures with
                                    Tests/GraphTests/Fixtures/generate_downstream_fixtures.R; gstudio's
                                    tests/testthat/test-swift-parity.R asserts the R side.
                                    EdgeContortion / GraphPaths / GravitySurface ← edge_contortion(),
                                    to_sf(what = "paths"), gravity_surface() (1.17).
                                    Gravity/ ← gstudio 1.15's genetic-gravity core:
                                    NeighbourhoodWeights / GravityEdges / SourceSinkScores /
                                    DirectionalConditionalGeneticDistance(Graph) (neighbourhood_weights(),
                                    gravity_edges(), source_sink_scores(), dcgd()) — deterministic,
                                    matches R to 1e-10 (Fixtures/generate_gravity_fixtures.R).
                                    SourceSinkTest / IsolationByGraphDistance /
                                    DirectionalIsolationByGraphDistance ← source_sink_test(), ibgd()
                                    (split by mode); Moran spectral randomization (msr_null()) lives in
                                    Matrix as MoranSpectralRandomization. Seeded draws match R exactly:
                                    each MSR replicate Σ s_k r_k v_k is invariant to eigenvector sign
                                    (r_k = cor(z, v_k) flips with v_k), so only eigenvalue *order*
                                    matters — exact while eigenvalues are distinct, distributional
                                    within a repeated eigenvalue. gravity_field()/plotting are R-only so far
                                    (GravityFieldPlan.md); the surface is GravitySurface.
                     Models/Layout/{Camera,Core,Simulation}/
                             Core/KamadaKawaiSolver.swift ← rewritten 2026-12-31 (LayoutAlgorithm.kamadaKawai,
                             selectable alongside Fruchterman–Reingold; gstudio's layout = "kk" is the default
                             weighting). It reaches R's energy or close to it on the fixtures
                             (Tests/GraphTests/KamadaKawaiTests.swift), not R's coordinates.
                     Views/  ← GraphLayoutView (composition root), GraphCanvasView, GraphControlPanel,
                               GraphInspectorPanel, GraphLayoutOptions, MapView, NodeInspectorForm
                               Reality/  ← RealityGraphView, RealityGraphEntityBuilder, RealityGraphOptions
                                          (RealityKit-based 3D visualization; the intended long-term
                                          replacement for GraphCanvasView across iOS/macOS/visionOS — see
                                          realitykit_unification_decision)
                     Models/Graph/Import/ ← file import: importPGraph, importGeoJSON, GraphExampleData
                     Data/   ← bundled example graph files (lopho.pgraph, lopho.geojson)
  DyerlabCore/     — Extensions/, Models/FigureColumn/, Types/ (PlotForm, PlotLine, NLPTags)
  DyerlabContract/ — Models/{Capability,Help,ResultDocument}/, Types/JSONValue
  PresentationZenCore/ — Analyses/ (PointCluster, internal kMeansClustering), Extensions/, Models/{Charts,DataTable}/,
                     Protocols/, Types/, Views/{Calendar,Charts,Tables}/
  PresentationZen/ — Analyses/, Capabilities/{Graph,Table}/, Extensions/ (DataTable's Matrix/R/null-distribution/
                     pairwise/transforms ones too), Models/{Decoration,StoredFigure,TableDataset}/,
                     Views/{Charts,Matrix,Results}/ (Matrix/ has the Matrix + Vector views)
  PopulationGenetics/ — Algorithms/, Capabilities/, Extensions/, Types/, Views/, ExampleData/,
                     Models/{Distance,Diversity,Genetic,GenotypeMatrix,ImportedDataset,Parentage,Persistence,
                     PopGenStore,PopulationGraph,Simulation,Stratum,Structure}/
                     Models/PopulationGraph/  ← also Phase 2b of the downstream popgraph-analysis port
                                          (genotype-driven, so here rather than in Graph):
                                          PermutePopgraph ← permute_popgraph(), re-estimating
                                          PopulationGraph() per draw via RMersenneTwister (bit-exact R parity).
                                          Fixtures: Tests/PopulationGeneticsTests/Fixtures/
                                          generate_permute_popgraph_fixtures.R.
                                          DirectionalConditionalGeneticDistance(data:groups:gamma:) ←
                                          genetic_distance(mode = "dcGD"), verified end to end on gstudio's
                                          `gravity` genotypes (Fixtures/gravity_genotypes.csv).
                                          LocusSubsampleNull ← locus_subsample_null(), also exact.
                                          Earlier: permute_popgraph()'s per-stratum resampling was fixed
                                          2026-09-11 (see gstudio-source-is-canonical-reference memory) to plain
                                          sample(replace=TRUE) instead of sampling::strata(method="srswr"), which
                                          both mis-paired resampled rows with the original unsorted groups vector
                                          on non-stratum-sorted input and wasn't RNG-parity-portable.
  DyerlabLanguage/ — Extensions/, Models/ (AnalysisRequest, OtherDataset, HelpRequest, RequestReader/)
  DyerlabService/  — Extensions/, Models/{AnalysisService,CapabilityCatalog,Datasets,Help,Library}/
  DyerlabFoundation/ — DyerlabFoundation.swift (@_exported imports)
Tests/
  MatrixTests/          GraphTests/          PresentationZenTests/
  PopulationGeneticsTests/   DyerlabFoundationTests/
```

### PopulationGenetics: folded in wholesale (2026-07-14), superseding the earlier promotion pass

Earlier the same day, a "promotion pass" lifted specific domain-neutral types (AMOVA's variance decomposition,
`DistanceMatrix`, `SplitMix64`, `NullDistributionResult`/`AnalysisTag`, resampling engines, `AnalysisResult`,
spatial utilities) out of the standalone `PopulationGenetics` package into Matrix/Graph/PresentationZen, on the
premise that this repo stays domain-neutral and genetics-specific code (`Genetic/*`, `DataStore/PopGenStore*`,
`GeneticDistances/*`, `Simulation/*`, `PopulationGraph/*`) lives only in that separate package.

That premise no longer holds: the `feature/populationgenetics-target` merge (`d4e2082`/`91769d7`) copied the
*entire* `PopulationGenetics` source and test tree into this repo as a fourth product, and the umbrella now
re-exports it (`@_exported import PopulationGenetics` in `DyerlabFoundation.swift`). This was a deliberate
decision, confirmed 2026-07-14: **`Sources/PopulationGenetics/` in this repo is now canonical.**

- The standalone `github.com/dyerlab/PopulationGenetics` repo is **legacy** — do not push further changes there;
  port fixes into this repo's `Sources/PopulationGenetics/` instead. It was tagged `1.1.0` immediately before this
  decision (adding `ExampleDataset` + bundled resources at `Sources/PopulationGenetics/ExampleData/`), and that
  work was re-applied here in the same session — the two trees are in sync as of that tag, but will drift from
  here on since only this repo should receive further edits.
- Downstream consumers that used to depend on the standalone package (e.g. GeneticStudio, once its Xcode project
  is wired up correctly — see the Downstream consumers section) should instead depend on the `PopulationGenetics`
  product of the `dyerlabfoundation` package, or just the `DyerLabFoundation` umbrella.
- The "horizontal foundation, no domain-specific code" framing for `Matrix`/`Graph`/`PresentationZen` still holds
  for *those three* products — `PopulationGenetics` is explicitly the domain-specific exception living alongside
  them in the same repo, not an argument for putting genetics code inside `Matrix`/`Graph`/`PresentationZen`
  themselves.

### Analysis framework (2026-11-02)

Analyses share one interface, defined in `Sources/Matrix/Models/Analysis/`, because every one of them takes matrices or vectors:
- `Analysis` is a `Sendable` value holding already-checked inputs. Its failable `init` returns `nil` on unusable input
  (per the Swift Coding Protocol, analyses don't throw). `run(options: AnalysisOptions)` takes `iterations` and `seed`
  and returns an `AnalysisOutcome?`.
- `AnalysisOutcome` reports `statistic`, `distribution` (`NullDistributionResult?`, either a permutation null or
  resampled estimates), `interval`, `testDirection` and `pValue`. Outcomes that aren't tests (rarefaction, outcrossing,
  correlated paternity, directional IBGD) return `nil` for `pValue`.
- `AnalysisType` (the technique, with its `operands`) and `AnalysisOperandKind` are **open string-backed structs, not
  enums**, so modules above Matrix can add their own with `static let` extensions:
  - Matrix: `.mantel`, `.amova`, `.rarefaction`
  - PopulationGenetics: `.outcrossing`, `.correlatedPaternity`, `.isolationByDistance`
  - Graph: `.isolationByGraphDistance`, `.directionalIsolationByGraphDistance`
  `AnalysisTag` is still the open label for a particular *use* of a technique (`.amovaPhiST` vs `.weirCockerhamTheta`).
- Conformers by target:
  - Matrix: `MantelAnalysis`, `VarianceDecompositionAnalysis`, generic `RarefactionAnalysis<Unit>`
  - PopulationGenetics: `AMOVAAnalysis` (an alias), `DiversityRarefactionAnalysis`, `OutcrossingAnalysis`,
    `CorrelatedPaternityAnalysis`, `IsolationByDistanceAnalysis`
  - Graph: `IsolationByGraphDistanceAnalysis`, `DirectionalIsolationByGraphDistanceAnalysis`. The legacy
    `IsolationByGraphDistance(...)`/`DirectionalIsolationByGraphDistance(...)` functions now delegate to these.
- `MantelAnalysis` (rewritten 2026-12-31) permutes the *predictor* (vegan's first argument) using
  `RMersenneTwister`, so it matches vegan permutation by permutation for n ≥ 8 (smaller n is fully enumerated by
  vegan). It skips pairs whose response isn't finite (`Inf` cGD between disconnected nodes). Fixtures:
  `Tests/MatrixTests/Fixtures/generate_mantel_fixtures.R`.
- `TwoGenerAnalysis` (PopulationGenetics, `Algorithms/TwoGener/`) follows Smouse et al. (2001) eqs. 1–7: each paternal
  gamete is an allele vector and d² = ½Σ(Y_g − Y_h)² summed over loci. Decisions confirmed with the user on 2026-11-02:
  - Pollen-pool frequencies are estimated study-wide, never per mother. The default is EM; `.paternalAverage` (an
    ambiguous gamete counts ½ to each candidate) is the original 2Gener/GenAlEx estimate, kept as an option.
  - A missing mother or offspring genotype at a locus is imputed as the pollen-pool frequency vector.
  - An offspring incompatible with its mother at *any* locus is dropped entirely.
  - Every decision is an `AnalysisNote` (`.assumption`/`.warning`) in `TwoGenerAnalysis.notes`, carried into the
    report by `perform(options:)` and persisted with `ProjectStore.appendLog(report:)`.
  The source papers (Smouse et al. 2001; Dyer et al. 2004, StAMOVA) are kept as local PDFs in the repo root, which
  `.gitignore` excludes.
- Every analysis reports itself (added 2026-11-02 at the user's request: the log should hold manuscript-ready text
  for every run). `Analysis` requires `static var reportTemplate` (an `AnalysisReportTemplate` of Methods and Results
  text with `{key}` placeholders) and `methodsValues(options:)` (values from the data and options), with optional
  `notes: [AnalysisNote]` for decisions made about the data. `AnalysisOutcome` requires `resultsValues` (values from
  the estimates). `perform(options:template:)` returns an `AnalysisRun` (outcome + `AnalysisReport`). A missing value
  stays visible as `{key}`. Common keys: `analysis`, `tag`, `iterations`, `seed`, `statistic`, `pValue`, `interval`.
  Use `AnalysisReport.number/count/pValue/permutationSentence/sentenceCase` so all reports format alike. Each
  conformer's template lives in `<Type>+Report.swift`; wrappers (IBD, IBGD, TwoGener) reuse their inner Mantel/AMOVA
  values and set its labels (`responseLabel`, `statisticLabel`, `unitLabel`, ...). PresentationZen's
  `AnalysisReport.logEntries` gives `.methods`, the notes, then `.results` (new `LogType`s);
  `ProjectStore.appendLog(report:)` writes them in one transaction. The citations in the templates were written from
  memory, so check them before publishing. In particular, BORICE is cited as Koelling, Monnahan & Kelly 2012, while
  the `Outcrossing.swift` comment says "Ritland & Ritland's BORICE".
- Pairwise outcomes conform to `PairwiseScatterRepresentable` and expose a `PairwiseScatter` (series of `PairwisePoint`
  plus a `RegressionLine`), which PresentationZen's `PairwiseScatterPlot` draws.

### Rasters (2026-11-03; projections 2026-11-04)

`Sources/Matrix/Models/Raster/` holds `Raster` (a `Sendable` struct, not a `Matrix` subclass: single band, `[Float]`
row-major with the northernmost row first, `Float.nan` = missing, laid out over a `RasterExtent` in a
`CoordinateReferenceSystem`), `GeographicBounds`, `RasterColorRamp`, the projections (`MapProjection`, `Ellipsoid`),
and a self-contained GeoTIFF reader (`importGeoTIFF`, `TIFFFile`, `TIFFImageLayout`, `TIFFDecompression`,
`GeoKeyDirectory`, `GeoTIFFGeoreference`). Decisions confirmed with the user:
- Univariate only. Categorical data such as NLCD comes in one class per raster layer; multi-band files are rejected.
- Coordinate systems, with no PROJ/GDAL dependency (PROJ would add about 15 MB per app plus XCFramework
  maintenance on five platforms; decided 2026-11-04):
  - Geographic: EPSG:4326 or EPSG:4269. Datum shifts are ignored (1–2 m).
  - Projected in metres: Transverse Mercator (UTM) and Albers equal-area, written natively. TM uses Karney's
    (2011) order-6 Krüger series, not Snyder's (which loses millimetres a few degrees off the central meridian).
    Albers uses Snyder (1987) on the ellipsoid. Both match PROJ to under 1 mm forward and 1e-9° inverse
    (`Fixtures/generate_projection_fixtures.R`, 12 systems including a southern cone and a single-parallel cone).
  - Recognised EPSG codes are in `MapProjection+EPSG.swift`: WGS 84, NAD83, NAD83(2011) and ETRS89 UTM, and NAD83
    Albers for CONUS (5070 is NLCD's), Alaska, California and BC. User-defined TM/Albers GeoKeys are read too, and
    GDAL puts Albers' origin in the natural-origin keys. Anything else (e.g. Mexico's LCC, EPSG:6372, which is
    INEGI's) is rejected with a hint to `terra::project()` first. Lambert conformal conic would be about the same
    effort as Albers if Baja/INEGI data need it.
  - Projected rasters keep their own grid; nothing is resampled on import. `cropTo:` projects the study area and
    takes the enclosing grid rectangle.
  - `CoordinateReferenceSystem.definition` is "EPSG:n", or a PROJ string for a code-less projection, so it can be
    passed straight to terra/sf as `crs`. `init(definition:)` parses both.
- Rasters are cropped on import (`cropTo:`, usually `graph.studyArea()`, a 10% buffered box); only the overlapping
  strips/tiles are decoded. The reader handles classic/BigTIFF, strips/tiles, none/LZW/Deflate/PackBits,
  predictors 2/3, 8–32-bit ints and 32/64-bit floats, and GDAL_NODATA. Fixtures:
  `Tests/MatrixTests/Fixtures/generate_geotiff_fixtures.R` (terra writes each layout, including UTM, CONUS Albers
  and custom TM/Albers; tests compare cell by cell), plus `geotiff/alt_baja.tif`, a real WorldClim 30-arc-second DEM
  of Baja California, checked against terra whole, cropped to the arapat study area, and at each arapat population.
  The projected crop boxes avoid edges that land exactly on cell boundaries, because terra snaps lower and upper
  edges there with different tolerances.
- `Raster.cellSize(atRow:)` gives ground sizes because 4326 cells aren't square. A projected raster returns its grid
  metres, which carry the projection's own scale error (<0.1% in a UTM zone, up to ~1.3% for CONUS Albers).
  Resistance modeling (planned) must use it rather than counting cells.
- Display: `RasterMapView` (Graph/Views) wraps `MKMapView` because SwiftUI `Map` has no image overlay.
  `RasterOverlay` resamples each pixel of a Web Mercator grid over `Raster.geographicBounds` to the cell under it
  (nearest neighbour), which handles geographic and projected rasters alike.
- Persistence: the `.rasters` `StoreComponents` case (`ProjectStore+Rasters.swift`). Layers are keyed by name and
  replaced in place, unlike `.matrices`. `data` is a little-endian Float32 blob, the extent columns are in the
  layer's own units, and `crs` is the definition text, so gstudio can rebuild a `terra` raster in R with
  `crs = row$crs` without this package. The recipe is in `RastersSchemaComponent.swift`'s header (verified with
  RSQLite + terra for geographic layers on 2026-11-03, and for EPSG and custom projected layers on 2026-11-04).
  Change that layout only together with gstudio's reader.

### Resistance distances (2026-11-04)

`Sources/Matrix/Models/Resistance/` builds a `CellGraph` from a resistance `Raster` on the raster's own grid (no
reprojection) and computes least-cost and randomized-shortest-path (`RandomizedShortestPaths`) distances between
sites. Decisions confirmed with the user:
- A step costs its ground length times the mean resistance of the two cells, which is gdistance's
  `transition(r, function(x) 1/mean(x))` followed by `geoCorrection(type = "c")`. Lon/lat lengths are Vincenty
  geodesics between cell centres (`Ellipsoid.distance`), matching raster::pointDistance to under 1e-9. Projected
  rasters use grid metres. `.cellSteps` (1 and √2) is an option for gauging the bias. 8 neighbours by default.
  Missing or infinite cells are impassable; separate regions give `.infinity`.
- The reference walk is `.areaCorrected` by default: steps between rows are also weighted by cos(latitude), as
  geoCorrection type "r" does, but **only in the walk, not the costs**. Stock gdistance can't do this, because its
  type "r" stretches the costs too. `.conductance` reproduces stock `rSPDistance()` after type "c" exactly.
- Each destination is absorbing (its row of W is zeroed) and solved on its own region, so I − W stays well
  conditioned as θ → 0. Measures: `.freeEnergy` (−log z/θ, one solve per destination), `.expectedCost` (gdistance
  "total") and `.netExpectedCost` (gdistance "net"). Distances are directed. θ = 0 is allowed except for free
  energy. Underflow at large θ returns `nil` rather than `.infinity`.
- `CellGraph.notes` are `AnalysisNote`s: assumptions, plus warnings for multiple regions, cells ≥ 0.5°, latitude
  beyond 60°, and cell counting (with the 1 − cos φ bias).
- Solver: `SparseSquareSystem` uses Accelerate sparse LU (QR before macOS 15.5/iOS 18.5/visionOS 2.5). Two LU bugs
  were found on macOS 27.2 and worked around: multi-column *transposed* solves give wrong columns after the first
  (so they're solved one column at a time), and concurrent LU factorizations segfault (so all factorizations are
  serialised by a lock). LU is still about 3× faster than QR at 360k cells. A 128k-node Baja graph takes about
  0.25 s per destination.
- Fixtures: `Tests/MatrixTests/Fixtures/generate_rsp_fixtures.R` (gdistance 1.6.5), with UTM queen/rook and lon/lat
  grids at 30° N and 60° N. It checks step costs, costDistance and all three measures for both walks at several θ
  to 1e-8. Resistances are multiples of 1/8 so Float32 holds R's doubles exactly. The θ limits (θ = 0 gives the
  walk's expected hitting cost; large θ gives least cost, decreasing monotonically) are tested against independent
  dense and Dijkstra solutions.
- Not done yet: an `Analysis` conformer, θ/contrast fitting against population graphs, and a worked example. The
  bundled Baja DEM is unsuitable as the example because it stops at 30° N, which cuts the peninsula off from
  Sonora; a better example is still to be chosen.

### Plots and platform abstraction (2026-11-06)

Moved down from GeneticStudio so other apps can share them. The rule: the package holds mechanics and light UI
elements; file dialogs, pages and app-specific containers stay in apps.

- **`DataPlot` (PresentationZen)** is the seam: a `DataTable` with roles bound plus a `PlotForm`
  (`.histogram(bins:)`, `.density`, `.bars`, `.scatter`). It draws itself and exports from the same table, so
  domain modules only build a table. `DiversityPlotData.plot(spec:)` is the example.
- **Exports:** `DataTable.toR()` (a tibble; `rSourceConvertible`), `csvText`, `tabSeparatedText`; any view's
  `pngData(_:)`, which uses ImageIO so it needs no platform code; `RFigureChunk` for ggplot2 code that matches the
  chart; `DataPlot.export(...)`, which copies clipboard outputs itself and returns a `PlotExportFile` for the app
  to save.
- **`Histogram` styles:** `.binned` (true bin edges) and `.density` (a real KDE, `KernelDensity` in Matrix) were
  added; `.continuous` stays the default. `.continuous` smooths counts and `.discrete` draws fixed-width bars.
- **Platform types follow `DLImage`:** one `DL*` name, a typealias per platform with the same extension API
  (`DLPasteboard`). Default arguments use `.system`, since `.general` would need AppKit imported at each use.
- **Diversity plots (PopulationGenetics, `Diversity/`):** `DiversityPlotSpec`'s JSON is stored in a figure's `spec`,
  so its raw values and `DiversityType`'s must not change.
- **Genotype editing:** `AllelePairText` is the shared split/join. `AllelePairCellView` is the AppKit table cell
  (macOS only) and `AllelePairEditor` is the SwiftUI field for other platforms, which no app uses yet.

### Figures in project files (2026-11-06)

The `.figures` `StoreComponents` case (`FiguresSchemaComponent`, `ProjectStore+Figures`), with a domain-neutral
`StoredFigure` model in PresentationZen. **The tables are a public format that R reads and writes directly**, so they
stay plain SQL plus JSON, with no Swift-only encoding. `PopulationGenetics.docc/FigureStorage.md` is the specification.

- **`Fixtures/generate_figures_fixture.R` is the check against drift:** it holds the reference `read_figures()` /
  `write_figure()` and writes `Fixtures/figures_from_r.gstudio`, which `FigureInteropTests` reads. That test also
  compares R's `CREATE TABLE` text with `createStatements`, so **a schema change means updating the script, rerunning
  it (see its header), and bumping `figures_schema_version`**. gstudio itself has no SQLite reader yet.
- **Three ways to draw:** a known `generator` + `spec` recomputes; a known `form` + columns redraws; else images. What a
  program can't interpret must survive its saves, so don't drop unknown `form`/`generator` values.
- **Stored values go stale on purpose until a save:** apps call `ProjectSnapshot.refreshingFigures()` just before
  writing, so R reads values matching the file's genotypes. A plot that can no longer be drawn keeps its last values.
- **New generators** add a `FigureGenerator` `static let` and a `refreshed`-style path in their own module.

### Moved from GeneticStudio (2026-11-06)

`PopulationClusters`, `FamilyReport`, `GenotypeSummary`, `ImportedDataset+Editing`, `PopulationGraphBuilder`,
`ProjectFile` and the map/family views are now PopulationGenetics; `MapViewport` and the figure list views are
PresentationZen. `ProjectFile` also carries rasters and figures, which the app's copy dropped on save.

### Swift version & platforms

Swift 6 strict concurrency (`swiftLanguageModes: [.v6]`) with `.enableUpcomingFeature("ApproachableConcurrency")` on all targets. Platforms: `.iOS(.v18), .macOS(.v15), .visionOS(.v2), .watchOS(.v11)`. The first three were raised from `.iOS(.v17), .macOS(.v14)` on 2026-08-09 to add visionOS and support `RealityGraphView`'s `RealityView`/`PhysicsDistanceJoint` usage — those APIs require exactly this floor. watchOS 11 was added on 2026-11-02 with `DyerlabCore`, for ObjectiveKit (watchOS 26); `DyerlabCore` is the target meant for the watch, and the MapKit raster views in Graph are guarded with `#if !os(watchOS)`. Which other targets build for watchOS hasn't been checked. No per-symbol `@available` gating is needed anywhere in the package as a result, since every target's minimum already matches.

### `#Preview` guards — removed (2026-08-08)

`#Preview` macros used to be wrapped in `#if !SPM_BUILD` / `#endif`, with `SPM_BUILD` defined unconditionally in every target's `swiftSettings`. That define applies to *any* build of this manifest — including Xcode's — so the guard was permanently suppressing previews in Xcode too, not just in CLI builds as intended; removed once that was noticed. `#Preview` genuinely does fail under the bare Command Line Tools toolchain (`external macro implementation type 'PreviewsMacros.SwiftUIView' could not be found`, confirmed 2026-08-08), but this repo already mandates the full Xcode toolchain for `swift build`/`swift test` regardless (see Commands, above) for Swift Testing/SwiftData macro support — so that toolchain gap was never actually reachable through this project's supported workflow.

### SwiftData note

`PresentationZenCore/Models/Media.swift` uses SwiftData's `@Model` macro. This macro plugin is only resolved by Xcode's build system — build `PresentationZenCore` from Xcode if the CLI toolchain lacks it (the Xcode toolchain in Commands, above, has it). `Matrix` and `Graph` build and test cleanly from the command line.

### DocC documentation

Every target (`DyerlabCore`, `DyerlabContract`, `Matrix`, `Graph`, `PresentationZenCore`, `PresentationZen`, `PopulationGenetics`,
`DyerlabService`, `DyerlabLanguage`, `Documentation`, `DyerlabFoundation`) has a `.docc`
catalog (`Sources/<Target>/<Target>.docc/`) with a hand-written landing page (`Info.json` + `<Target>.md`, titled
`# ``<Target>`` `) giving a one-line abstract and an overview of the target's key public types. All are wired
into `Package.swift` via `resources: [.process("<Target>.docc")]` — none are excluded/deferred anymore. When
adding a landing-page symbol link, only double-backtick-link symbols that belong to the *same* target being
documented; link other targets' symbols with plain code spans (single backticks) instead, since a single
`docc convert` pass only has that one target's symbol graph in scope and cross-module double-backtick links there
resolve unreliably (verified 2026-07-15 by running `xcrun docc convert` against each target's own symbol graph
and checking the diagnostics file was empty). There is no `swift-docc-plugin` dependency in this package — that's
only needed for CLI-driven `swift package generate-documentation`/hosting; Xcode's own "Build Documentation" and
the `xcrun docc convert` verification method above don't need it.

All eleven catalogs convert with zero diagnostics, and every public symbol has a doc comment (2027-01-01). Internal and
private declarations have one too, `body` and stored properties included; keep it so when adding code. To re-verify: `swift package dump-symbol-graph --minimum-access-level public`, copy
`.build/out/symbolgraph/<Target>.symbols.json` plus its `<Target>@*.symbols.json` extension graphs into a
per-target directory, then `xcrun docc convert Sources/<Target>/<Target>.docc --additional-symbol-graph-dir <dir>
--diagnostics-file <file>`.

### Design documents

The design specs are notes in the BrainTree vault, not files here (user, 2027-01-01). They are in
`~/BrainTree/Projects/DyerLabFoundation/`, linked to the project page with `RelatedTo`:
- "DyerLabFoundation - Contract and Language Design": `DyerlabContract`, `DyerlabLanguage` and the steps left.
- "DyerLabFoundation - Service Design": `DyerlabService` and the MCP server.

Read them before changing targets or `Package.swift`, and keep them current through the `obsidian` CLI. A new spec goes there
too. If the vault isn't on this machine, say so. `GravityFieldPlan.md` is still in the repo root, as its work hasn't started.

### Downstream consumers

**Swift Coding Protocol compliance pass (2026-10-23)** — the package was brought in line with the "Swift Coding
Protocol" note (Bear). That pass included these source-breaking renames, which every consumer must absorb:
- Matrix: `permutationTest(designMatrix:response:permutations:)` → `PermutationTest(...)` (the
  `Resampling`/`DistanceVarianceDecomposition` methods named `permutationTest` are unchanged);
  `StandardNormalQuantile`/`ChiSquareQuantileOneDF`/`EmpiricalQuantile` → lowerCamelCase.
- PresentationZen: `dateRegression` → `DateRegression`; `LoadFromAsset`/`DistanceBetween` → `loadFromAsset`/
  `distanceBetween`.
- PopulationGenetics: `rarefaction`/`genotypicRarefaction`/`allelicRarefaction`/`pairwisePhiST` → UpperCamelCase;
  `GenotypePlaccard` → `GenotypePlacard`; the `leftLingage:` label → `leftLineage:`.
- `PopulationGraphDataset.graph` is now a `Sendable` `GraphSnapshot` (Graph) instead of a live `Graph` — call
  `dataset.makeGraph()`. `ProjectStore.writeGraph` still accepts a `Graph` through a `nonisolated` overload that
  snapshots it on the caller's actor. `Graph`/`Node`/`Edge` deliberately stay non-`Sendable` reference types;
  `GraphSnapshot` is the boundary type, just as `Data` is for `Matrix`.
- `PopulationGeneticsPreviewData` is now `@MainActor`.
- `MapView` (Graph) gained a public `init(graph:lineWidth:nodeScaling:)`. Before this it had no public
  initializer and couldn't be constructed outside the module.

**Project metadata (2026-10-24)** — `ProjectStore` files carry a `project_metadata` table of string key/value
pairs, part of every file (not a `StoreComponents` case). It holds the reserved identity keys in
`ProjectStore.MetadataKey` (`project_name`, `species`, `description`, moved out of `meta`) plus any keys an app
adds; `meta` is now purely the store's own bookkeeping (`created_at`, schema versions, `has_*` flags, counts). API:
`metadata()`, `metadata(forKey:)`, `setMetadata(_:forKey:)`, `updateMetadata(_:)` (one transaction; `nil`/empty
removes a key; removing `project_name` throws the new `PersistenceError.invalidMetadata`). `create`/`openOrCreate`/
`saveSnapshot` take `metadata:`; `ProjectSnapshot` gained `metadata` and its identity fields are now computed from
it. No migration: files written before this have no `project_metadata` table and won't read (sole-developer
project, no legacy files to support).

Linguistics (Matrix + PresentationZen) is affected by the Matrix and PresentationZen renames above.

- **PopulationGenetics** — no longer a separate downstream consumer; folded into this repo as of 2026-07-14 (see above). The standalone `github.com/dyerlab/PopulationGenetics` repo is legacy.
- **Linguistics** — uses `Matrix` + `PresentationZen`; resolves `dyerlabfoundation` off `branch: "main"`, not a version tag. Migration to consume newer foundation APIs deferred, but a broken `main` here breaks this too — land nontrivial foundation changes on a feature branch and verify against real downstream consumers before merging. The platform-floor bump to iOS 18/macOS 15/visionOS 2 for `RealityGraphView` (2026-08-09) raises this for the *whole package*, including `Matrix`/`PresentationZen` — Linguistics tracks `main` directly, so it inherits this floor immediately with no opt-out. Confirmed compatible across all downstream artifacts/projects (2026-08-09) — sole-developer setup, verified directly rather than through a feature-branch check.
- **GeneticStudio** — a new app being built directly against this foundation as it evolves; not a stability concern, expected to simply conform. Its project (the newer `project.xcproj` format) references `../DyerlabFoundation` by path and links the umbrella plus `Matrix`, `Graph`, `PopulationGenetics` and `PresentationZen`; its source imports only `DyerlabFoundation` (and `PresentationZen` once). The chat workspace on `develop` runs everything through `DyerlabService`.
- **DyerLabMCP** — `~/Coding/DyerLabMCP`, its own package: `.package(path: "../DyerlabFoundation")`, products `DyerlabService` and `PresentationZen`. `Evaluation/score.py` runs `.build/release/dyerlab-mcp`, so build it with `swift build -c release` first.
- **pgraph** — `~/Coding/pgraph`, the population-graph app that imports `.pgraph` and saves `.graphs`; links the umbrella plus `DyerlabCore`, `Matrix`, `Graph` and `PresentationZen` by path.
- **ObjectiveKit** — `~/Coding/ObjectiveKit`, a package using `DyerlabCore` and `PresentationZenCore` by path; MyDeck and EcoConnect get the foundation's charts through it.
- **MyEDHDeck** — links `Matrix` and `PresentationZen` by path.
- **EcoConnect** — links `PresentationZen` by path, beside ObjectiveKit.
- Every consumer refers to this package by relative path, so a machine needs the same `~/Coding` layout.
  - **`GenotypeMatrixStore` was renamed to `ProjectStore` on 2026-07-25** (breaking — GeneticStudio's build will fail on the old name) as part of making genetic data one of five equal, independently optional components (`StoreComponents`: `.geneticData`, `.graph`, `.results`, `.log`, `.matrices`) instead of a mandatory one, motivated by GeneticStudio's own document-save path (`create(overwrite:true)` + `write` only) silently discarding any graph/results/log data on every save. Migration for GeneticStudio's document/save code specifically:
    - `write(matrix:...)` → `writeGeneticData(matrix:parentage:strata:)`; `projectName`/`species`/`description` moved from that call to `create(at:overwrite:components:projectName:species:description:)`.
    - Replace any `create(at:overwrite:true)` + `write` document-save pattern with `openOrCreate(at:components:projectName:...)` held open across the document session — `writeGeneticData`/`writeGraph` are now replace-in-place (were insert-only before), so re-saving no longer requires destroying the file.
    - `readMatrix()` → `readGeneticData()`.
    - `DatasetSummary`'s `individualCount`/`locusCount`/`markerComposition`/`hasParentage`/`hasGraph`/`hasResults`/`hasLog` are now optional (`nil` = component not present in the file at all, vs. `false`/`0` = present but empty) — plus a new `hasMatrices`.
    - New: `addMatrix(_:name:description:)`/`matrices()`/`matrixData(named:)` for attaching named generic `Matrix` objects (e.g. a derived Fst distance matrix) — works in `Data` (encode/decode via `Matrix`'s existing `Codable` conformance), not a live `Matrix`, since `Matrix` isn't `Sendable`.
    - New `PersistenceError.componentNotPresent(String)` case when reading/writing a component a file wasn't created with.
    - See `Sources/PopulationGenetics/Models/Persistence/ProjectStore.swift` and its `ProjectStore+*.swift` extensions for the full API; `PopGenStore+Persistence.swift` is a worked reference migration.
