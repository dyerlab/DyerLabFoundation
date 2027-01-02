# ``DyerlabFoundation``

The umbrella product — re-exports `Matrix`, `Graph`, `PresentationZen` (with `PresentationZenCore`,
`DyerlabContract` and `DyerlabCore`),
`PopulationGenetics`, `DyerlabService`, `DyerlabLanguage` and `Documentation` from a single import.

## Overview

Depend on `DyerlabFoundation` when you want the whole stack — GeneticStudio, a new app being built directly
against this foundation, does exactly that. Consumers that only want the horizontal, domain-agnostic layer
without pulling in `PopulationGenetics` should depend on `Matrix`/`Graph`/`PresentationZen` directly instead;
`Linguistics` does exactly that. An app that only shows its data, without `Matrix` or `Graph`, can depend on
`PresentationZenCore` alone, as MyDeck's charts do. A program that only runs analyses on request, such as the
DyerLabMCP server, can depend on `DyerlabService`.

See each product's own documentation for what it provides:

- `DyerlabCore` — the values a plot is made of, and UI-free statistics, date and natural-language extensions.
- `Matrix` — linear algebra and general-purpose numeric foundations.
- `Graph` — generic graph theory and force-directed layout.
- `DyerlabContract` — what every analysis declares about itself, and what a result can hold.
- `PresentationZenCore` — charts, data tables, figures and exports on Swift Charts and TabularData alone.
- `PresentationZen` — the SwiftUI presentation layer for `Matrix` and `Graph`, re-exporting `PresentationZenCore`.
- `PopulationGenetics` — diploid genetic-marker storage, import, and analysis.
- `DyerlabService` — the one way in to the analyses for apps, language models and the MCP server: the capability
  catalog, request checking and running, file loading and the data library.
- `DyerlabLanguage` — reads what a person types as requests for the service.
- `Documentation` — an app's help browser, window, menu item and help button.
