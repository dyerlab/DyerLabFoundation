# DyerLabFoundation Swift Analytics & Data Presentation Package
A foundation-tier Swift package providing matrix algebra, graph theory, SwiftUI data-presentation tools, and population-genetics analyses shared across Dyer Lab projects. It consolidates the former `MatrixStuff` and `PresentationZen` repositories, and now the `PopulationGenetics` package, into a single, dependency-ordered package.

## Products
| Product | Depends on | Purpose |
|---|---|---|
| `DyerlabCore` | — | UI-free array statistics, dates, CSV quoting and NaturalLanguage text measures; builds on every platform, watchOS included |
| `Matrix` | — | Linear algebra on Accelerate, distance matrices and AMOVA-style decomposition, R-exact random numbers and resampling, the shared `Analysis` interface, rasters and GeoTIFF import, resistance distances |
| `Graph` | `Matrix` | Generic graph theory, gstudio's popgraph and genetic-gravity operations, force-directed and Kamada–Kawai layout, and its own SwiftUI, MapKit and RealityKit views |
| `PresentationZenCore` | `DyerlabCore` | Data tables, Swift Charts plots, figures and exports for apps that need neither `Matrix` nor `Graph` |
| `PresentationZen` | `PresentationZenCore`, `Matrix`, `Graph` | `DataPlot`, analysis charts, stored figures, log entries, `Matrix` views, and the `Capability` protocol analyses describe themselves with |
| `PopulationGenetics` | `Matrix`, `Graph`, `PresentationZen` | Diploid genotype storage and import, diversity, structure, distances, AMOVA, parentage, assignment, population graphs, simulation, and the `ProjectStore` file |
| `DyerlabService` | `PopulationGenetics` and the layers below | The one way in for apps, language models and the MCP server: capability catalog, request checking and running, file loading, data library |
| `Documentation` | — | An app's help: a DocC-style browser, help window, menu item and (?) button |
| `DyerLabFoundation` | all of the above | Umbrella target that re-exports everything via `@_exported import` |

`PresentationZen` (with `PresentationZenCore`) is the UI layer for `Matrix` and `Vector` and for charts and tables. `Graph` is the exception: its views live beside its layout engine, which drives them. `PopulationGenetics` holds the views specific to genetic data.
This is a horizontal foundation: `Matrix`, `Graph`, and `PresentationZen` stay domain-agnostic, with domain-specific logic isolated in `PopulationGenetics`. Generic types with no actual genetics content (AMOVA's underlying variance-decomposition machinery, distance-matrix storage, permutation-test engines, etc.) were promoted out of `PopulationGenetics` into `Matrix`/`PresentationZen` as part of the move — see the changelog below.
## Requirements
- Swift 6 (strict concurrency, `swiftLanguageModes: [.v6]`)
- iOS 18+ / macOS 15+ / visionOS 2+ / watchOS 11+
- Xcode's toolchain for building/testing (Command Line Tools lacks Swift Testing and SwiftData macro support):

```bash
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

## Changelog
### 2026-07-25 — Added logging 
- Added some logging functionality to saved files for all apps to use.
### 2026-07-15 — DocC landing pages for every target
- Added a hand-written landing page to each target's `.docc` catalog (`Matrix.docc`, `Graph.docc`, `PresentationZen.docc`, `PopulationGenetics.docc`, `DyerlabFoundation.docc`) — a one-line abstract plus an overview grouping each target's key public types, verified with a real `docc convert` pass against each target's own symbol graph (zero diagnostics on the new content).
- `PopulationGenetics.docc` is no longer excluded from the build — its prior deferral is resolved now that the target has been folded in and builds cleanly. Its old placeholder landing comment (`PopulationGenetics.swift`, which had no attached declaration and was never actually rendered by DocC) was removed in favor of the real landing page.
- Discovered in passing (pre-existing, not touched): six broken DocC symbol links in `PresentationZen/Analyses/{anovaTable,RegressionResult,DateRegression,hypergeometricScenarios}.swift` doc comments, referencing `LinearModelFit`/`PermutationTestResult`/`hypergeometricProbability` without resolving — invisible before since none of these targets had DocC resources wired up to actually build.

### 2026-07-14 — Bundled example datasets for PopulationGenetics
- Added `ExampleDataset` (`Sources/PopulationGenetics/Genetic/Columnar/ExampleDataset.swift`): typed loaders (`.arapatPopulations`, `.cornusFamilies`, `.phylogSNPPanel`) that import bundled sample data through the real `importPopulationTable`/`importMicrosatTable`/`importVCFTools012` paths, so bundling can never drift from real import behavior.
- The sample files (`arapat.csv`, `cornus.csv`, the `phylog.012` triplet) are now a declared SPM resource at `Sources/PopulationGenetics/ExampleData/`, reachable via `Bundle.module` — downstream apps (e.g. GeneticStudio) can draw on real data without shipping their own copy.
- `PopulationGeneticsPreviewData` and the import regression tests were migrated onto this same mechanism, replacing ad hoc repo-relative file paths.
- This superseded the standalone `github.com/dyerlab/PopulationGenetics` repo, which is now legacy; the same change was applied there first (tagged `1.1.0`) before the decision to make this repo's copy canonical.

### 2026-07-14 — PopulationGenetics promoted into the package
- `PopulationGenetics` is now a target/product here (depends on `Matrix`/`Graph`/`PresentationZen`, re-exported from the umbrella), replacing the previous separate SPM package resolved via branch dependency.
- Ahead of the move, generic types with no actual genetics content were promoted from `PopulationGenetics` into `Matrix`/`PresentationZen`: `AMOVA`/`AMOVAResult`/`AMOVAPermutationProgress` (renamed `DistanceVarianceDecomposition`/`...Result`/`...Progress`), `DistanceMatrix<Kind>`/`PairwiseMeasure`/`PairwiseMatrix`, `SplitMix64`, `NullDistributionResult`, the open `AnalysisTag` type, generic `Resampling.permutationTest`/`subsampleTest` engines, `SymmetricUpperTriangle<Double>`, `String+NaturalSort`/`Array+Hashable.valueCounts()`, and a CoreLocation/MapKit utility set (`ConvexHull`, `DistanceBetween`, `MKCoordinateRegion`/`MKMapRect` helpers, coordinate array bounds/center).
- Domain-specific genetics logic (`Genetic/*`, `PopGenStore*`, genetic distance measures, simulation, population graphs) stays in `PopulationGenetics`.
- `.docc` resource processing for `PopulationGenetics` is deferred until the target builds cleanly in its new home.

### 2026-07-04 — AMOVA standardization & permutation testing
- Added `permutationTest.swift` and `PermutationTestResult` for significance   testing via permutation, applied to both AMOVA and regression.
- Added `fitLinearModel.swift` / `LinearModelFit` for standardized linear   model fitting.
- Added `anovaTable.swift` for standardized ANOVA output.
- Renamed `KeyValueTable` to `DataTableView`.

### 2026-07-04 — Hypergeometric probability
- Added `hypergeometricProbability.swift` (Matrix) and  `hypergeometricScenarios.swift` (PresentationZen) for hypergeometric  probability calculations and scenario-based analyses.

### 2026-06-25 — Documentation & cleanup pass
- Documented the full library in preparation for production integration.
- Removed the consolidation design brief now that the merge is complete.

### 2026-06-23 — Foundation conversion
- Converted the combined codebase into the `Matrix` / `Graph` /   `PresentationZen` / `DyerLabFoundation` product structure.

### 2026-06-22 — Initial consolidation
- Brought together `MatrixStuff` and `PresentationZen` into this repository.
