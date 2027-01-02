# ``DyerlabLanguage``

Reads what a person types as requests for the analysis service.

## Overview

``RequestReader`` takes words such as "plot He by latitude where population is not Pop01" and says which analyses they ask
for, with which options. It doesn't run anything: an app, a command line or a web page shows or submits what it read.

```swift
let service = AnalysisService()
let dataset = try await service.open(example: .arapat)
let reader = RequestReader(dataset: dataset, catalog: service.catalog)

switch reader.read("Ae by latitude") {
case .requests(let requests):    // genetic_diversity, with statistics = Ae and by = latitude
case .refusal(let reason):       // understood, but not possible, with what to do instead
case .unrecognized:              // nothing here knows these words
}
```

Each ``AnalysisRequest`` names a capability in the service's catalog and holds only the options the person gave. The
service checks it, fills in the defaults and reports them. A condition, such as "where latitude > 30", comes back as the
request's ``AnalysisRequest/steps``.

The words that ask for an analysis are declared by the analysis itself, in the contract's `cues` and `options(from:)`,
so a new one is read without a change here.

The reader refuses what it can't use rather than guess, since a request that ignores some of the words answers a
different question. It reads names from the dataset, so "He at LTRS" works where a locus has that name, and
``RequestReader/others`` lets words name a second dataset to compare with. Given the last request, it also reads
follow-ups such as "now by locus".

A leading question mark asks how something works instead, as in R, and ``HelpRequest`` recognizes it.

Only English is read. A language model can read other languages, through the DyerLabMCP server.

## Topics

### Reading words

- ``RequestReader``
- ``RequestReading``
- ``HelpRequest``

### What was asked

- ``AnalysisRequest``
- ``OtherDataset``
