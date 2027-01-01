# ``DyerlabService``

The one way in to DyerlabFoundation's analyses for apps, language models and the MCP server.

## Overview

An analysis describes itself by conforming to `Capability` (PresentationZen): what question it answers, what data it
needs, and each option with its allowed values, default and synonyms. ``CapabilityCatalog`` lists them, and
``AnalysisService`` holds the open datasets and carries out requests:

```swift
let service = AnalysisService()
let data = try await service.open(example: .arapat)
let reply = try await service.run("genetic_diversity", on: data.id,
                                  options: ["statistics": .string("He"), "by": .string("locus")])
print(reply.result.markdown())
```

Every request takes the same steps, whoever makes it. The service finds the dataset, checks that the capability can
use it, settles the options against the description, runs the analysis off the caller's actor, and returns a
`ResultDocument` whose request line states every setting used. A refused request throws a `RequestProblem` whose
message says what is allowed, so a person or a model can correct it.

Datasets never change. A capability that filters or derives data gives a new dataset with its own id, and
``DatasetRecord/provenance`` says what made it.

### Adding a capability

Write a type that conforms to `Capability`, beside the data it works on, and list it in
``CapabilityCatalog/standard``. Its menu entry, JSON Schema, MCP tool and validation all come from its description.
`EveryCapabilityTests` runs everything in the catalog, so give it any options the new capability needs there.

### What isn't offered

``UnavailableAnalysis`` lists analyses people often ask for that no capability does. An app can refuse them by their
words, and the MCP server offers them to a model as a tool, since a model otherwise tends to run something related. When
a capability is added for one, take it off ``UnavailableAnalysis/standard``.

### Help

``HelpLibrary`` answers questions about the analyses rather than the data. Each capability's topic is written from its
description, so it can't fall behind; what a description doesn't say, such as when to use an analysis and what a
statistic means, is written by hand in `Models/Help/`. A data file keeps only which topic was asked for.

### Files

``DatasetLoader`` reads `.gstudio`, `.graphs`, `.pgraph`, `.geojson` and `.csv` files. It opens projects from a
temporary copy, so the original is never written to. ``FileAccess`` says which folders may be read and whether projects
marked to stay on this Mac may be opened. A project is marked by setting its `local_only` metadata key to `"true"`.

### The data library

``DataLibrary`` is a folder of `.gstudio` files, one for each set of data imported. Connecting to one gives a
``DataSession``, whose ``DataSession/service`` runs requests on its datasets. The session works on a copy outside the
folder, so iCloud never syncs a file that is being written; ``DataSession/publish()`` and ``DataSession/close()`` put the
finished file back in one step. If something else changed the file meanwhile, both are kept.

## Topics

### Running analyses

- ``AnalysisService``
- ``ServiceReply``
- ``RequestStep``
- ``CapabilityCatalog``
- ``RenamedCapability``
- ``UnavailableAnalysis``
- ``AnyCapability``

### Help

- ``HelpLibrary``
- ``HelpTopic``
- ``HelpOption``

### Datasets

- ``DatasetRecord``
- ``DatasetLoader``
- ``LoadedDataset``
- ``FileAccess``
- ``ExampleSource``
- ``TextFormat``
- ``GenotypeColumns``

### Keeping data and results

- ``DataLibrary``
- ``LibraryFile``
- ``DataSession``
- ``PublishOutcome``
