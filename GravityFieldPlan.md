# Plan: Gravity-field visualisation (`plot(gravity_field(graph))` in Swift)

Status as of 2026-12-30: **surface done, the rest not started.** Rewritten against gstudio 1.17.0; the first version
(2026-10-07) described 1.15. The user does all commits.

## Goal

Swift version of gstudio's `gravity_field()` and `plot.gravity_field()`.
- **R sources:** `~/Coding/gstudio/R/gravity_field.R`, `R/plot_gravity_field.R`, `R/gravity_surface.R`, and
  `.graph_layout()` in `R/plot_popgraph.R`.
- **The figure:** a surface of the source-sink score S (blue = sink, white = 0, red = source) with contours; a line where
  two components' surfaces meet; the graph's edges; an arrow from source to sink at each edge's midpoint, with length
  proportional to |Δ|; and the nodes. Several panels are drawn side by side on **common** colour and arrow scales.

## Already in the package

| Piece | Where |
|---|---|
| Scores, edge asymmetries, diagnostics | `SourceSinkScores`, `GravityEdges` (`Graph/Models/Graph/Gravity/`) |
| Layout graph (dcGD) | `DirectionalConditionalGeneticDistanceGraph` |
| Surface: grid, hull/nodes mask, per-component interpolation or Voronoi, clip polygons, component of each cell | `GravitySurface` (one graph, node coordinates only), cell-by-cell R parity |
| Kamada–Kawai, R's default layout | `Graph.kamadaKawaiLayout(...)` |
| A raster and graph on a map | `RasterMapView` |

## Decisions

- **Renderer: still to be confirmed by the user before step 3.** Recommended: a 2D `Canvas` first (it reproduces the
  published figure, handles panels and exports cleanly), then a RealityKit height map from the same grid.
- Contours and boundaries stay within components, because S isn't comparable between them.

---

## Step 1: the `GravityField` data model

New files in `Sources/Graph/Models/Graph/Gravity/`, one type each, no UI:
- **`GravityFieldNode`:** stratum, degree, size, S, gravity, component. R uses the degree when a graph has no sizes, but
  reports them as missing when plotting; every Swift `Node` has a size, so decide how to tell the two apart.
- **`GravityFieldEdge`:** from, to, weight, Δ, source, sink. The source is `from` when Δ ≥ 0.
- **`GravityFieldDiagnostics`:** γ, degree share, cor(S, degree), cor(S, S⁰), gradient share.
- **`GravityFieldPanel`:** a name, a `GraphSnapshot`, and the three above.
- **`GravityField`:** the panels.
  - `init(graph:gamma:)`: one panel named `""`. Several γ give one each, named `"gamma = %g"`.
  - `init(graphs:gamma:)`: γ recycled over the panels; blank names become `"Graph i"`; duplicates made unique as R's
    `make.unique(sep = " ")`.
  - Combining fields (R's `c()`): a name replaces a single panel's and prefixes several (`"name: panel"`); duplicates
    give `nil`.
  - A text summary (R's `print()`): γ, diagnostics and the strongest sources and sinks.

R also carries over other node and edge attributes. Swift's equivalent is the panel's graph; don't copy them.

**Tests:** 1e-10 against R, added to `Tests/GraphTests/Fixtures/generate_gravity_fixtures.R`: one panel, one graph at
γ = c(1, 0.5), and combined fields.

## Step 2: the remaining geometry

Pure functions, each with an R fixture at a fixed layout. Use the 12-node example in `plot.gravity_field`'s help
(`set.seed(4)`) and a two-component graph.

1. **`GravitySurface` for panels and any layout.** Factor the grid out so that it takes positions, not coordinates.
   With several panels the grid spans every panel's nodes, while the median nearest-neighbour distance comes from the
   **first** panel only. Only geographic layouts give a `Raster`.
2. **Layout** (`.field_layouts()`, `.graph_layout()`): given positions, else node coordinates, else Kamada–Kawai on the
   dcGD graph. When all panels have the same nodes, the first panel's layout serves them all. Check `.graph_layout()`
   for the current defaults first.
3. **Contour levels** (`.contour_levels()`): `w = range / 9`, levels at the multiples of w from `floor(min / w)` to
   `ceiling(max / w)`; if that gives fewer than 11, use `w = range / 10`. Common to all panels and components; skip a
   component that crosses no level. Now explicit in R, so exact parity is possible.
4. **`MarchingSquares`** in `Matrix/Algorithms`: contour lines from a grid with missing cells. Test the lines by
   behaviour (each separates higher from lower), not vertex by vertex.
5. **Component boundaries** (`.surface_boundaries()`): for each pair of touching components, a 1/0 grid smoothed by four
   3 × 3 means over non-missing cells, contoured at 0.5.
6. **Arrows:** drop |Δ| ≤ 1e-6 and, with `minDelta`, those below that quantile of all |Δ|. Length is
   `arrowScale · |Δ| / max|Δ| · median edge length`, with the maximum and median over **all** panels before filtering.
   Centred on the edge's midpoint, pointing from source to sink.
7. **Colour limit:** ±max|S| over all panels, or 1 if that is 0 or not finite.

## Step 3: the view (confirm the renderer first)

`Sources/Graph/Views/GravityFieldView.swift`, a SwiftUI `Canvas`; 20,000 cells per panel are too many for Swift Charts.
- **Order:** surface (as an interpolated `CGImage`), contours (grey35, thin), component boundaries (grey35, thicker),
  edges, arrows (black, closed heads), nodes, labels.
- **Colours:** add a diverging `RasterColorRamp` (`#2166ac`, `#f7f7f7`, `#b2182b`), used with a range symmetric about 0.
- **Options:** node size (size, degree, constant), labels (name, degree, size, none) and fill; edges and edge width;
  surface (interpolate, voronoi, none) and its opacity; mask and mask distance; boundary; arrows, arrow scale and
  minimum Δ; palette; diagnostics in the panel labels; grid size; and the opacity of nodes, edges, arrows and labels
  separately, 0 hiding them (R's `show_graph` and `graph_alpha`).
- **Panel label:** the name, then `"degree share %.2f, cor(S, k) %.2f"`.
- **Legend:** one colour bar, "Source–sink score S (red = source, blue = sink)".
- **Export:** PresentationZenCore has `pngData(_:)`, but Graph can't import it, so export from the app or a higher target.
- Keep bodies shallow, with previews of the 12-node example and `Graph.lophoGraph`.

## Step 4: on a map

`RasterMapView` can already show a `GravitySurface` under the graph; a check with the diverging ramp is worth doing
early. Still needed: arrows, and optionally contours and boundaries, as `MKOverlay`s from step 2's geometry.

## Step 5: 3D (later)

A RealityKit height map from the same grid: height and colour from S, missing cells left out, and the graph and arrows
lifted above the surface. Build on `RealityGraphEntityBuilder`. gstudio's `docs/media/gravity-rayshader.R` is the
visual reference (relief 0.14 and lift 0.04 of the grid's width).

## When done

- `Graph.docc/Graph.md` and `Matrix.docc/Matrix.md`; the "gravity_field()/plotting are R-only" note in `CLAUDE.md`; and
  "Not yet ported" in `~/Coding/gstudio/SWIFT_PARITY.md`.
- Fixtures: write NA with `na = "null"` and omit NULL elements.
- Full suite, DocC with no diagnostics, and an iOS build. Commands are in `CLAUDE.md`.
