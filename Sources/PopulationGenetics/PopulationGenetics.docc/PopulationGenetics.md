# ``PopulationGenetics``

A high-performance engine for population and landscape genetics: diploid marker storage, import, genetic
distance/diversity statistics, AMOVA, rarefaction, parentage, persistence, and population-graph views.

## Overview

`PopulationGenetics` stores and analyzes diploid marker data at scales from a few microsatellite loci to
chromosome-scale SNP panels. Genotypes are held locus-major as packed columns of allele indices addressed by
individual ordinal, so the same machinery serves both marker classes. It is the one domain-specific product in
this package — `Matrix`, `Graph`, and `PresentationZen` stay domain-agnostic; this is where genetics-specific
logic lives.

### Columnar core

- ``AlleleCodebook`` — per-locus allele index ↔ label map; index `0` is the NULL/missing allele in both SNP and microsatellite data.
- ``GenotypeColumn`` — locus-major column protocol, implemented by ``BiallelicColumn`` (2-bit packed SNP dosage) and ``MultiallelicColumn`` (microsatellite allele-index pairs).
- ``GenotypeMatrix`` — individuals × loci, materialized from a ``PopGenStore`` for algorithms and persistence.
- ``AlleleFrequencies`` — an incremental allele-count accumulator with diversity statistics (`A`, `A95`, `Ae`, `Ho`, `He`).
- ``PollenPoolFrequencies`` — maternal subtraction for mother/offspring parentage and pollen-pool analysis.

### Ergonomic access & import

- ``PopGenStore`` — a facade over the columnar core: growable staging arrays supporting incremental `add`/`set` mutation, for SwiftUI apps, importers, and simulations.
- ``ImportedDataset`` — the result of importing raw data: a `GenotypeMatrix` plus parentage/strata.
- `importPopulationTable`, `importMicrosatTable`, `importVCFTools012` — real-data importers for population/strata tables, microsatellite family tables, and vcftools `--012` SNP panels, configured via ``PopulationImportLayout`` / ``GenotypeImportLayout``.
- ``GenotypeTableLayout`` — detects a genotype CSV's column roles from its header (partitions outer to inner with Population last, ID, Offspring, coordinates, loci), decides adult vs. parent/offspring, and imports through the matching importer.
- ``ExampleDataset`` — bundled sample datasets (`arapat.csv`, `cornus.csv`, the `phylog.012` triplet) imported through these same real import paths, so downstream apps can draw on real data without shipping their own copy. See ``ExampleData`` for raw-text access to the underlying resource files.

### Analysis

- ``GeneticDistanceMatrix`` / `geneticDistance` — Smouse & Peakall genetic distance; `asMatrix(labels:)` gives a labelled `Matrix`, and ``ProjectStore/addMatrix(_:labels:name:description:)`` stores it in a project file.
- ``AMOVA`` (a thin domain-vocabulary wrapper over `Matrix`'s `DistanceVarianceDecomposition`) — variance decomposition and permutation testing, including `PairwisePhiST` for pairwise Φ_ST between strata.
- `GenotypicRarefaction` / `AllelicRarefaction` — individual-based resampling for diversity rarefaction.
- ``ParentageDesign`` / ``MaternalFamily`` / `paternalGamete` — pollen-pool parentage analysis.
- ``Outcrossing`` — Bayesian MCMC estimation of population mean outcrossing rate and inbreeding coefficient from maternal-family data, both multilocus (`t_m`, via `GenotypeMatrix.runOutcrossing(design:parameters:hasNullModel:)`) and single-locus (`t_s`, via `GenotypeMatrix.runSingleLocusOutcrossing(design:parameters:hasNullModel:)`).
- ``DirectionalConditionalGeneticDistance(data:groups:gamma:)`` — directional conditional genetic distance (dcGD) among strata, built from genotypes via the Population Graph and Graph's genetic-gravity weights (`genetic_distance(mode = "dcGD")`).
- ``LocusSubsampleNull(genotypes:groups:lociPerSubset:subsets:gamma:seed:)`` — rebuilds the Population Graph from random subsets of polymorphic loci and records mean genetic-gravity `|Δ|` with the subset's polymorphism, an information-loss reference for the asymmetry index (`locus_subsample_null()`).
- ``CorrelatedPaternity`` — Ritland's moment estimator for correlated paternity (`r_p`) and the effective number of pollen donors (`1/r_p`), via `GenotypeMatrix.correlatedPaternity(design:)` and `GenotypeMatrix.correlatedPaternityPerFamily(design:)`.
- ``AMOVAAnalysis`` / ``DiversityRarefactionAnalysis`` / ``OutcrossingAnalysis`` / ``CorrelatedPaternityAnalysis`` — these techniques as `Matrix` `Analysis` conformers, adding `AnalysisType.outcrossing` and `.correlatedPaternity`. ``Outcrossing/Result`` and ``CorrelatedPaternity`` conform to `AnalysisOutcome`; diversity rarefaction returns `Matrix`'s `RarefactionOutcome`; ``WeirCockerhamAnalysis`` estimates Weir & Cockerham's θ (tag `.weirCockerhamTheta`), which is not a single-locus AMOVA.
- ``TwoGenerAnalysis`` / ``TwoGenerOutcome`` — two-generation analysis of pollen pool structure (Smouse et al. 2001): paternal gametes recovered from mother–offspring pairs, ambiguous ones weighted by study-wide pollen-pool frequencies (``PollenPoolFrequencyMethod``: expectation–maximization by default, or the original paternal average), missing genotypes imputed from those frequencies and incompatible offspring dropped, then AMOVA among mothers for Φ_FT. Every such decision is recorded as an `AnalysisNote`, and the report gives the effective number of pollen donors, 1 / (2 Φ_FT).
- ``IsolationByDistanceAnalysis`` / ``IsolationByDistanceOutcome`` — Rousset's isolation by distance: pairwise `F / (1 − F)` (Φ_ST or single-locus θ from `PairwisePhiST`) against separation (e.g. `pairwiseGreatCircleDistance`), optionally log-transformed, with a Mantel test and plot-ready points.

- ``HardyWeinbergAnalysis`` — Hardy–Weinberg tests per locus and stratum: exact by default, or chi-square with a
  continuity correction (``HardyWeinbergMethod``; `hwe.test()`).

### Assignment, identity and ancestry

- ``AssignmentAnalysis`` / ``ExclusionAnalysis`` — which stratum each individual most likely came from, and whether its
  own can be excluded by simulated genotypes.
- ``MatchProbabilityAnalysis`` — how likely two individuals of a given ``GeneticRelationship`` share a multilocus
  genotype.
- ``AdmixtureAnalysis`` — ancestry proportions from K clusters, by maximum likelihood or Gibbs sampling
  (``AdmixtureMethod``). The Gibbs sampler agrees with gstudio's in distribution, not draw for draw.

### Population graph design and calibration

- ``PopulationGraphDiagnostics`` — whether the strata, individuals and loci can support a population graph and its
  directional tests (`popgraph_diagnostics()`). ``estimatePopulationGraph(x:groups:alpha:tol:)`` returns a graph with
  its ``PopulationGraphDesign``.
- ``SymmetricNullAnalysis`` / ``SymmetricNullOutcome`` — the directional statistics against graphs simulated under
  symmetric migration with the same sampling design (`popgraph_null()`). ``EffectiveSizeTuning`` finds effective sizes
  that reproduce a gradient in diversity by drift alone (`tune_Ne()`).
- ``EdgeContortionAnalysis`` — each edge's contortion with a bootstrap interval, labelled by ``EdgeStretch``
  (`edge_contortion()`).

### Simulation

- ``WrightFisherSimulation`` — allele frequencies under migration and drift, and Hardy–Weinberg samples from them
  (`wf_frequencies()`, `wf_genotypes()`).
- ``PopulationSimulation`` — individuals forward in time, from a ``GenotypePool``: ``MatingRule``, selfing,
  ``MigrationEvent``s under either ``MigrationModel``, and a ``MutationModel`` (`simulate_pop(engine = "matrix")`).
- `applyMigration(populations:matrix:)` / `randomMate` / `makePopulation` — single steps on `Individual`s in a
  ``PopGenStore``.

### Diversity plots

- ``DiversityPlotSpec`` — a plot's parameters, saved as values so a plot follows its data. ``DiversityPlotOptions`` says what a dataset can offer, and ``DiversityPlotCalculator`` reduces its genotype columns.
- ``DiversityPlotData`` — a spec's current numbers. `plot(spec:)` hands them to PresentationZen as a `DataPlot`, which draws and exports them.
- ``DiversityChart`` / ``DiversityPlotControls`` — the chart and the controls that define it. An app adds its own page around them, and its own file dialogs.
- `StoredFigure.init(id:title:legend:source:spec:data:thumbnail:createdAt:)` / `refreshed(from:)` — a diversity plot as a figure in a project file, with its values kept up to date.
- ``DiversityType`` — names each metric, and reads ``DiversityType/frequencyStatistics`` from ``AlleleFrequencies``.

### Genetic structure

- ``StructureSpec`` — a structure table's parameters: adults or 2Gener paternal gametes, a variance-components or
  by-locus table, its statistic (Φ_ST from genotypes, the default, or from gene copies or gametes, or Weir & Cockerham's θ) or columns
  (θ, F_IS, F_IT, Φ_ST, Gst, G′st, Dest), all loci or one, the stratum level, the permutation test and the
  ``DifferentiationThresholds`` that flag Gst and Dest. ``StructureOptions`` says what a dataset can offer.
- ``StructureAnalysis`` — computes every statistic from allele counts within strata, with no distance matrix: each
  locus uses the units genotyped there, multilocus values are ratios of sums over loci (Gst, G′st and Dest from the mean Hs and Ht), and permutations move whole
  individuals or gametes. It returns a ``StructureResult``: `Source`, `df`, `SS`, `MS`, `sigma2`, the statistic and `P`,
  or ``StructureLocusRow``s with a `Multilocus` row and a `P_` column per tested statistic.
- ``StructureControls`` — the options under the table. PresentationZen's `TabularOutputView` draws the table.

### Outlier loci

- ``OutlierAnalysis`` — looks for biallelic loci whose Fst stands out, by either ``OutlierMethod``: a chi-square fitted
  to the middle of the loci's Fst (after Whitlock & Lotterhos 2015), or neutral loci simulated at the equilibrium of the
  island model (after Beaumont & Nichols 1996). What it finds is a suggestion, not evidence of selection.
- ``OutlierOutcome`` — the ``OutlierLocus`` for each locus tested, with each method's P and false discovery rate.
- ``OutlierCapability`` — the analysis as people and models ask for it.

### Distance matrices

- ``DistanceSpec`` — what a pairwise distance matrix holds: its ``DistanceSpec/Measure`` (great-circle in km, or a
  genetic distance) and whether it is among the adults or among the strata of one level; what a saved distance
  analysis records to name its matrices (<doc:MatrixStorage>).
- ``DistanceOptions`` — the levels and measures a dataset's coordinates and genotypes offer.
- ``DistanceAnalysis`` / ``DistanceResult`` / ``UnitDistanceMatrix`` / ``GreatCircle`` — distances among adults
  (mothers in parent/offspring data) or strata: haversine distances among centroids, matching gstudio's
  `strata_distance()`, or ``GeneticDistances`` (AMOVA and Bray-Curtis among individuals; Nei, Cavalli-Sforza, Dps,
  Euclidean, pairwise Φ_ST, cGD and dcGD among strata), matching gstudio's `genetic_distance()`. dcGD's matrix is
  directed (``DistanceResult/directed``, read from row to column). Computed when needed, never stored.
- ``IBDSpec`` / ``IBDAnalysis`` / ``IBDResult`` — gstudio's `genetic_isolation()`: a genetic matrix against
  great-circle distance, another genetic matrix, or the difference along an ``IBDSpec/Axis`` (latitude, longitude or
  given positions), among the same units by a Mantel test, with Rousset's Φ_ST / (1 − Φ_ST) and
  ln distance as options. cGD against geographic separation is isolation by graph distance (`mode = "IBGD"`), and dcGD
  is directional isolation by graph distance (`mode = "dcGD"`): the Mantel test of cGD, then dcGD regressed on
  separation with forward and reverse slopes, whose ΔR² says whether direction improves the fit, the axis giving
  the direction (Dyer, in review). Both run Graph's `IsolationByGraphDistanceAnalysis` and
  `DirectionalIsolationByGraphDistanceAnalysis` on the population graph. Saved as one `ibd_analysis` scatter figure
  holding its plot, table and spec (<doc:FigureStorage>).
- ``IBDControls`` / ``IBDDisplay`` — the Isolation page's `Genetic ~ Against` options (with the axes, and dcGD's
  forward direction), and its scatter above the Mantel table.
- ``DistanceControls`` / ``DistanceDisplay`` / ``MatrixList`` — a matrix's controls, heatmap above its histogram,
  and the list of matrices other programs stored in the file.

### Maps, families and summaries

- ``PopulationClusters`` — individuals grouped by population for a map, collapsing until they can be told apart. ``GenotypeMapView`` draws them, with ``PopulationMarker`` and ``IndividualMarker``.
- ``PopulationGraphBuilder`` — estimates a population graph from genotypes among the strata of any level, or among
  mothers' pollen pools from their offspring's paternal gametes, and says whether a saved one has gone stale. ``PopGraphMapView`` draws it, with ``NodeMarker``.
- ``StratumReport`` / ``StratumSummaryView`` — one stratum's members, place and per-locus diversity among its
  adults (A, Ae, Ho, He, F), read one stratum at a time like a family.
- ``FamilyReport`` / ``FamilySummaryView`` — one maternal family's paternal alleles, listing each offspring genotype its mother couldn't have contributed to.
- ``GenotypeSummary`` — headline counts for a dataset.

### Genotype editing

- ``AllelePairText`` — splits and joins the two alleles of a genotype.
- ``AllelePairEditor`` — a SwiftUI genotype editor for any platform.
- `AllelePairCellView` — a genotype cell for an AppKit table (macOS only).
- `ImportedDataset.setAlleles(_:at:locus:)`, `setPopulationName(_:at:)`, `setLatitude(_:at:)`, `setLongitude(_:at:)` — single-cell edits to a dataset.

### Persistence & spatial

- ``ProjectStore`` — an actor-based SQLite store for a project's data, safe to hold and `await` from any context. Eight equal, independently optional components via ``StoreComponents`` — genetic data, population graph, results/images, log, named generic matrices (<doc:MatrixStorage>, with a `spec` saying what each holds), raster layers (``ProjectStore/writeRaster(_:description:)``, stored as plain little-endian `Float32` blobs that gstudio reads for `terra`), figures (<doc:FigureStorage>, which R reads and writes), and datasets with the requests made of them (<doc:RequestStorage>) — so a file can hold any subset, not just genetic data. Hold one open across a document's session via `openOrCreate(at:)`; `writeGeneticData`/`writeGraph` replace their component in place, so editing and re-saving never disturbs the others.
- ``ProjectStore/appendLog(report:)`` — appends an analysis report (`Matrix`'s `AnalysisReport` from `perform(options:)`) to a project's log in one transaction: the Methods passage, the notes, then the Results passage.
- ``ProjectFile`` — a whole project as the bytes of a file, for sandboxed apps that can't put journal files beside a user-chosen file.
- ``GraphsFile`` — reads and saves `.graphs` files: one population graph and what was derived from it, with no genotypes, in the same schema as ``ProjectStore``. ``GraphNodeAttributeUpdate`` replaces named node attributes while keeping everything else in the file.
- ``DatasetSummary`` — a cheap `meta`-table classification of a `ProjectStore` file's contents (project identity plus which components are present) without decoding the full dataset.
- ``PopulationGraphDataset`` — a persisted population graph with its per-node strata and node, edge and graph
  values. The graph is held as a `Sendable` `GraphSnapshot`; call ``PopulationGraphDataset/makeGraph()`` for a live
  `Graph`.
- ``PlacardMapView`` / ``MapPlacard`` — MapKit-backed views for a population graph.
- `pairwiseGreatCircleDistance` — spatial distance between sampling locations.

### Capabilities

The analyses as types that describe themselves (`Capability`, PresentationZen), which `DyerlabService` offers to apps
and language models. They run on an ``ImportedDataset``, or on a graph for the last group.

- One for each kind of question: ``DiversityCapability``, ``GeneticStructureCapability``,
  ``GeneticDistanceCapability`` and ``GeneticIsolationCapability``.
- Describing the data: ``PopulationSummaryCapability``, ``LocusSummaryCapability``, ``AlleleFrequencyCapability`` and
  ``PopulationMapCapability``.
- Choosing part of the data: ``FilterLociCapability``, ``FilterPopulationsCapability``, ``SelectLociCapability``,
  ``SelectPopulationsCapability`` and ``SelectGroupsCapability``.
- Other analyses: ``HardyWeinbergCapability``, ``RarefactionCapability``, ``GenotypeComponentsCapability``,
  ``AssignmentCapability``, ``AdmixtureCapability`` and ``OutlierCapability``.
- Population graphs: ``PopulationGraphCapability``, ``PopulationGraphDiagnosticsCapability`` and
  ``EdgeSupportCapability``.
- On a graph: ``GraphIsolationCapability``, ``EdgeContortionCapability`` and ``SourceSinkGradientCapability``.
