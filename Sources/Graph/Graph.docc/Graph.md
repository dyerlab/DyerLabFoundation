# ``Graph``

Generic graph theory and a full force-directed layout engine, built on `Matrix`.

## Overview

`Graph` provides a generic graph data structure plus everything needed to lay one out spatially — from adjacency
and centrality measures to a real-time force-directed simulation. It has no notion of what a graph's nodes or
edges *mean*; `PopulationGenetics` uses it for population graphs, and any other domain-specific package can use
it the same way.

### Core graph structure

- ``Graph`` — the graph itself: nodes, edges, and their relationships, with adjacency and centrality measures.
- ``Node`` / ``Edge`` — the graph's vertices and connections.
- ``Path`` — a path through the graph.
- ``GraphSnapshot`` — an immutable, `Sendable` copy of a graph's nodes and edges, for carrying a graph across an
  isolation boundary (an actor-backed store, a background task); ``GraphSnapshot/makeGraph()`` rebuilds a live
  ``Graph`` with the same identifiers.

### Population-graph analysis

Ports of gstudio's downstream `popgraph` operations, numerically identical to the R implementations. Domain-neutral weighted-graph operations — `PopulationGenetics` builds the graphs these consume.

- ``AsymmetricWeights(graph:perplexity:tolerance:maxIterations:)`` / ``AsymmetricPopulationGraph(graph:perplexity:tolerance:maxIterations:)`` — a t-SNE-style split of each edge's conditional genetic distance into directional shares (`asymmetric_weights()` / `asymmetric_popgraph()`).
- ``CongruenceTopology(_:_:)`` / ``TestCongruence(_:_:)`` — the shared-edge topology of two graphs and a Pearson test between their distance structures (`congruence_topology()` / `test_congruence()`).
- ``Graph/subtractingEdges(in:)`` — one graph's edges with another's removed (`-.popgraph`).
- ``RandomizeGraph(graph:mode:seed:)`` — a `.full` or degree-preserving (edge-swap) randomisation (`randomize_graph()`). `.full` is bit-identical to R's for the same seed; `.degree` is a functional port of igraph's `rewire(keeping_degseq())`.

### Genetic gravity

Ports of gstudio's genetic-gravity core (≥ 1.15), one sign convention throughout — higher = more of a source. Bandwidth `bᵢ = γ · sᵢ/kᵢ`: `γ = 0.5` (default) is degree-neutral, for inferring direction; `γ = 1` is the local mean, for describing connectivity; `γ = .infinity` is the flat, degree-only kernel.

- ``NeighbourhoodWeights(graph:gamma:)`` — the neighbourhood-weight matrix `W[i, j] = w_{j|i}` (`neighbourhood_weights()`). For sensitivity analyses, ``NeighbourhoodWeights(graph:bandwidth:)``, ``NeighbourhoodWeights(graph:bandwidths:)`` and ``NeighbourhoodWeights(graph:perplexity:)`` give other kernels, and the functions below take any such matrix as `weights`.
- ``GravityEdges(graph:gamma:x:weights:)`` — per-edge weights, the gravity asymmetry `Δ_{i→j} = w_{i|j} − w_{j|i}` and its degree-only term `Δ⁰` (`gravity_edges()`).
- ``SourceSinkScores(graph:gamma:x:weights:)`` — each population's gravity, source-sink balance and least-squares source-sink score `S`, with the degree diagnostics to report alongside any directional analysis (`source_sink_scores()`).
- ``DirectionalConditionalGeneticDistanceGraph(graph:gamma:)`` / ``DirectionalConditionalGeneticDistance(graph:gamma:)`` — each edge's conditional genetic distance split into directed shares, as a directed graph or all-pairs directed distance matrix (`dcgd()`; directional conditional genetic distance, dcGD, from Dyer RJ, Genetic Gravity: Extracting Directional Gene Flow from Population Graphs, *Molecular Ecology*, in review).
- ``SourceSinkTest(graph:x:gamma:permutations:null:interior:edgeMargin:returnNull:weights:seed:)`` — Spearman `r(S, x)` between source-sink scores and a covariate, against a Moran spectral randomization null on the graph (default), a permutation of `S`, or a supplied adjacency (`source_sink_test()`).
- ``IsolationByGraphDistance(graph:separation:permutations:seed:)`` — cGD against separation with a Mantel permutation test (`ibgd(mode = "cGD")`).
- ``DirectionalIsolationByGraphDistance(graph:separation:gamma:)`` — does directed dcGD with forward/reverse slopes fit better than cGD? Reports `ΔR²` and the slope ratio; no p-value (`ibgd(mode = "dcGD")`).
- ``IsolationByGraphDistanceAnalysis`` / ``DirectionalIsolationByGraphDistanceAnalysis`` — the same two tests as `Matrix` `Analysis` conformers (the functions above delegate to them), whose outcomes also carry each pair's points and fitted lines (forward and reverse for dcGD) for plotting. A node with no finite separation to any other is left out of the fits, though paths between the others still pass through it, so a stratum with no known position can stay in the graph.
- ``GravityCongruenceAnalysis`` — whether two graphs of the same populations agree on the direction of gene flow.

- ``EdgeContortions`` / ``EdgeContortion`` — how compressed or extended each edge is in physical space, against the
  isolation-by-graph-distance line or the graph's typical edge (``ContortionReference``; `edge_contortion()`).
  `PopulationGenetics` adds bootstrap intervals.
- ``GraphPaths`` / ``GraphPath`` — the shortest path between every connected pair, with its genetic and physical length
  and contortion (`to_sf(what = "paths")`, without the geometry).
- ``GravitySurface`` — source–sink scores spread over a map as a Matrix `Raster` for ``RasterMapView``, within each
  component and optionally inside a coastline (``SurfaceMask``, ``SurfaceInterpolation``; `gravity_surface()`).

### Layout

- ``LayoutAlgorithm`` — Kamada–Kawai (springs between every pair a path joins; the default) or Fruchterman–Reingold (force-directed), selected via
  ``LayoutConfiguration/algorithm`` or switched live with ``LayoutOrchestrator/setAlgorithm(_:)``.
- ``KamadaKawaiSolver`` / ``KamadaKawaiWeighting`` — the Kamada–Kawai layout, one node at a time, with each component
  laid out beside the others. ``KamadaKawaiError`` is for non-positive edge lengths.
- ``LayoutConfiguration`` — selects the algorithm and configures the force-directed simulation.
- ``LayoutOrchestrator`` / ``LayoutState`` — drives the simulation loop and holds its running state.
- ``SettleDetector`` — detects when a layout has stopped visibly moving (largest per-node move per frame below
  ``LayoutConfiguration/settleThreshold``).
- ``SettleOutcome`` / ``MotionTrend`` — whether a run came to rest or was cut off by its budget
  (``LayoutOrchestrator/iterationBudget``) while still moving. In the second case it suggests a larger budget,
  estimated from how fast motion was decaying on that graph; ``LayoutOrchestrator/continueRun(toBudget:)`` follows it.
- ``EdgeState`` / ``EdgeStateManager`` — per-edge animation/visual state during layout.
- ``Camera2D`` — a 2D viewport/camera for rendering a laid-out graph.

### Views

`Graph` owns its own SwiftUI views rather than relying on `PresentationZen` — a graph's rendering is
inseparable from the layout engine that drives it.

- ``GraphLayoutView`` — a thin composition root: renders a graph using the force-directed layout engine, with pan/zoom, node dragging, and controls.
- ``GraphCanvasView`` — the `Canvas`-based rendering + pan/zoom/drag-gesture surface, independently previewable.
- ``GraphControlPanel`` / ``GraphInspectorPanel`` — the stats/play/pause/reset/reheat bar and the rendering/physics-slider sidebar, also independently previewable.
- ``GraphLayoutOptions`` — the display/chrome options (labels, inspector/controls visibility, edge width, node size) shared across the three views above.
- ``MapView`` — a MapKit-backed spatial view for graphs whose nodes carry geographic coordinates.
- ``RasterMapView`` — a satellite map with a Matrix `Raster` drawn over it (resampled to Web Mercator, missing cells transparent, with a legend) and an optional graph on top. Crop the raster to ``Graph/studyArea(buffer:minimum:)`` on import.
- ``RasterOpacitySlider`` — a compact opacity slider to float over a ``RasterMapView``. `Raster.bajaElevation` is bundled WorldClim elevation over the lopho study area, for pairing with `Graph.lophoGraph` in examples.
- ``RealityGraphView`` — a RealityKit-based 3D visualization, on iOS/macOS as a windowed scene and on visionOS as
  a volumetric one; the intended long-term replacement for ``GraphCanvasView`` across all three platforms (see the
  `realitykit_unification_decision` design note). Uses a headless `LayoutOrchestrator` precompute pass, then hands
  live rendering/interaction to RealityKit's own physics via `RealityGraphEntityBuilder`, configured by
  ``RealityGraphOptions``.

### File import

- ``Graph/importPGraph(text:)`` / ``Graph/importPGraph(contentsOf:)`` — parses the `.pgraph` population-graph text format.
- ``Graph/importGeoJSON(data:)`` / ``Graph/importGeoJSON(contentsOf:)`` — parses a GeoJSON `FeatureCollection` (`Point` nodes, `LineString` edges).
- ``GraphImportError`` — errors thrown by both importers.
- ``GraphExampleData`` — locates this package's bundled example graph files (see `Data/`).
