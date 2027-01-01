# DyerlabService: design

Built 2026-12-30: the capability protocols, `DyerlabService`, and the `DyerLabMCP` server. GeneticStudio's
chat workspace (branch `develop`) is a shell on the service. The API is documented in `DyerlabService.docc`; this note says why it is shaped as it is and what is left.

## Purpose

The main use is a language model working with DyerlabFoundation through a generic MCP server, with the researcher choosing
the model:

- **Their own,** such as Qwen on a Mac Studio. The data stays on their machines.
- **A commercial one,** such as Gemini, ChatGPT or Claude, for people content to share results with its provider.
- **None:** GeneticStudio and other apps, with menus and a simple built-in language interface.

Both sit on one middle layer, so an analysis is described once and checked the same way whoever asks.

```
  GeneticStudio and other apps              local Qwen, Gemini, ChatGPT, Claude, ...
  menus + on-device language                              │ MCP
              │                                      dyerlab-mcp
              └──────────────► DyerlabService ◄───────────┘
                     datasets · validation · running
                                   │
                           DyerlabFoundation
                analyses · data types · ProjectStore (SQLite)
```

The two never meet: each program has its own copy of the service, and the apps contain no MCP code.

**Principles**

1. **The library describes itself.** Menus, model tool lists and documentation come from the same descriptions.
2. **Callers name data, never carry it.** A request holds a dataset's id and options, not genotypes, which also keeps big
   data sets practical.
3. **Words in, static output out.** Interpreting language happens above the service, which takes only settled options.
4. **Datasets don't change.** A filter or an estimated graph makes another dataset. A request can also
   carry steps that choose part of the data for that request only (`RequestStep`); the MCP server doesn't offer them yet.
5. **MCP is one adapter.** The protocol's 2026-07-28 revision removed the handshake and sessions, so nothing below the
   adapter should know about it.

## Targets

| Part | Where |
|---|---|
| `Capability`, descriptions, `ResultDocument` | `PresentationZen/Models/{Capability,ResultDocument}/`, which sees both `AnalysisReport` and `FigureColumn` |
| Table, matrix and graph capabilities | `PresentationZen/Capabilities/{Table,Graph}/` |
| Genetic capabilities, and graph ones that need great-circle distance | `PopulationGenetics/Capabilities/` |
| `AnalysisService`, `CapabilityCatalog`, file loading, JSON Schemas | `DyerlabService` |
| The `dyerlab-mcp` program | `~/Coding/DyerLabMCP`, its own package |

`DyerLabMCP` is separate because it depends on the MCP Swift SDK (1.0.0: Swift 6.2.3, macOS 15). This package has no
outside dependencies, and adding one would make every app resolve it.

## How a request runs

1. Find the dataset, by id or by a name only one dataset has.
2. Check its kind and counts against the capability's requirements.
3. Settle every option against its description. Synonyms are accepted, unknown options are refused, and defaults are
   marked as such.
4. Find any other dataset an option names.
5. Run it off the caller's actor, with progress and cancellation.
6. Fill in the request line and provenance, and register the dataset if it made one.

A refusal is a `RequestProblem` that names the option and what is allowed, so the caller can correct itself.

What changed from the first draft: capabilities have no request type of their own, because checked arguments are enough;
the request line is generated rather than written as a formula; and the service has no job ids, because async calls and
MCP tasks already do that.

## From words to settings

The critical step. The model proposes settings; the service decides whether they are usable. Validation can't catch a
valid request that isn't what the user meant, so the descriptions carry the weight: allowed values, defaults, synonyms,
and what each analysis is *not* for.

**Measured (2026-12-30).** Requests scored against the exact settings they should give. The first three rows were measured
on GeneticStudio's prototype, before the MCP server.

| Reader | Requests | Right | Declined | Wrong |
|---|---|---|---|---|
| Known terms matched in code | 34 | 27 | 2 | 5 |
| Apple's on-device model | 34 | 17 | 2 | 15 |
| Code first, Apple's model for the rest | 34 | 23 | 2 | 9 |
| Claude Haiku 5.5 through `dyerlab-mcp`, same requests, two runs | 27 | 26, 24 | 0, 0 | 1, 3 |
| The same, on 16 requests written after the descriptions | 16 | 16, 16 | 0, 0 | 0, 0 |

The other 7 of the 34 ask for something no capability does. Haiku ran a neighbouring analysis for 4 of them, saying each
time that it wasn't what was asked for.

The descriptions were written knowing the first 34 requests, so the last row is the fairer test. The requests and script
are in `DyerLabMCP/Evaluation`. **A change to a description must not lower the score**, and a model should be recommended
on its score. No local model has been scored yet.

## Where data goes

| | Apps | `dyerlab-mcp` with a local model | `dyerlab-mcp` with a commercial LLM |
|---|---|---|---|
| The request | stays on the Mac | goes to the machine running the model | goes to the provider |
| Results, names and coordinates | stay on the Mac | go to that machine | go to the provider |
| Genotypes | stay on the Mac | not sent, unless a genotype CSV is opened as a plain table | the same |

The server can't tell which model is at the other end, so choosing the model is the choice about sharing. It reads only
the folders given with `--allow`. A project can also be marked to stay on this Mac (`local_only` in `project_metadata`),
and the server then refuses to open it. That guards against mistakes only: an AI app that can read the disk could still
open the file itself.

**On-device, in the apps, means `SystemLanguageModel` only.** Apple's Private Cloud Compute runs on Apple's servers, so no
app described as keeping data on the Mac may use it without asking.

## Big data

- `DatasetProfile` answers most checks from `ProjectStore.readSummary()`-style counts, without decoding genotypes.
- Genotypes are already stored as one blob per locus (`genotype_blobs`), but the public API only reads the whole matrix.
  Per-locus analyses (diversity, Hardy–Weinberg, by-locus structure) need a call that reads some loci at a time.
- **Built 2026-12-30:** the data library (`DyerlabService/Models/Library/`) and the `.requests` component (`RequestStorage.md`).
  Decided with the user: `.gstudio` files in `~/Documents/GeneticStudio`, one per import, holding its derived datasets, threads
  and results. An open SQLite connection does **not** stop iCloud syncing, so a session edits a copy in place and replaces
  the library file when it disconnects. Derived genotypes are recipes; graphs, and tables up to 1,000,000 values, are
  stored whole. Results over 500,000 values per part are shortened.
- Still to do: reading some loci at a time, and rebuilding a derived dataset only when it is used. Connecting now loads
  the whole file and reruns its filters.

## Files

- **Apps** own the project they have open, as now.
- **`dyerlab-mcp`** never writes a file. It reads a temporary copy of a project, so it can't conflict with an app that has
  it open, and sees the last saved version. Datasets it makes last as long as the program runs.

## Left to do

1. **The rest of GeneticStudio.** Its chat workspace runs on the service, with its own reader from words to capability
   ids and options. It can't open files, save or undo yet, and the document app on `main` doesn't use the service.
2. **Not offered yet:** pollen-pool Φ_FT (its rules are on hold), outcrossing and correlated paternity, simulations,
   rasters and resistance distances, and anything that saves to a project.
3. **Small local models.** The 45 tools' definitions are about 55 kB of JSON, a lot for a small context window. If that
   hurts a local model's score, offer fewer tools at a time.
4. The items under Big data.

## Sources

- [MCP 2026-07-28: key changes](https://modelcontextprotocol.io/specification/2026-07-28/changelog) and
  [tools](https://modelcontextprotocol.io/specification/2026-07-28/server/tools)
- [MCP Swift SDK](https://github.com/modelcontextprotocol/swift-sdk) and its
  [1.0.0 release](https://github.com/modelcontextprotocol/swift-sdk/releases/tag/1.0.0)
