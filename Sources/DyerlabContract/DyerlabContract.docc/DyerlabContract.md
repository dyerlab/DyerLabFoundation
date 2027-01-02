# ``DyerlabContract``

What every analysis declares about itself, and what a result can hold, with no interface.

## Overview

An analysis that conforms to ``Capability`` can be offered by any client: an app, a command line, a web page or a
language model. The client submits a request and shows a ``ResultDocument``. Neither side needs to know anything else
about the other. This target depends only on `Matrix` and `DyerlabCore`, and never draws. `PresentationZen` re-exports it
and holds the drawing code.

### What an analysis declares

``CapabilityDescription`` says what question it answers, what data it needs (``DataRequirement``) and its options.
``ParameterDescription`` gives each option's values, default and synonyms.
``CapabilityDescription/settle(_:for:)`` checks a request against them, and throws a ``RequestProblem`` that says what is
allowed.

``Capability/cues`` are the words that ask for it, and ``Capability/options(from:)`` reads its own options from a
request. ``Capability/examples`` say how requests should be read, ``Capability/counterexamples`` are requests that are
for something else, and ``Capability/guidance`` and ``Capability/explains`` are its help. Help, suggestions and the
conformance tests all come from these.

### What a result holds

Every ``ResultDocument`` has the same parts, and clients show them in this order:

1. The title, and the request with every setting used.
2. The ``ResultDocument/exhibits``: its figures and tables, each with its legend or caption, in the order the analysis lists
   them. The analysis decides, since it knows which one answers the question.
3. The ``ResultDocument/warnings``, which change how to read the figures and tables and so stay in view.
4. The Methods (``ResultDocument/methodsParagraphs``).
5. The Results (``ResultDocument/resultsParagraphs``). The first sentence is the ``ResultDocument/answer``, which shows even
   when the section is closed.

Results and Methods may be empty, as for a plot that speaks for itself, and an empty section isn't shown. An analysis that
gives a P-value must have both. Legends and captions say what is shown; how it was computed belongs in the Methods. Each
``ResultNote`` says which of the sections it belongs to.

### Values, not appearance

A result carries values, their roles, the form that suits them and their labels. Colors, scales and layout belong to
whoever draws it. Anything that is estimated travels with the values, so that every client draws the same thing: the
curves and quartiles of a density or violins (``PlotShape``), and the lines fitted to a scatter plot (`PlotLine`, in
`DyerlabCore`).

A plot is a ``ResultTable`` whose columns have roles. A ``ResultGrid`` is for what has to stay a matrix, such as a heatmap or
a map layer. A client that doesn't know a form shows its table instead, never nothing.

Numbers in sentences are written the same way whatever the region (`reportText`, in `Matrix`). Tables have no thousands
separators, so that they can be pasted into R.

## Topics

### Declaring an analysis

- ``Capability``
- ``CapabilityDescription``
- ``ParameterDescription``
- ``ParameterChoice``
- ``ParameterValue``
- ``DataRequirement``

### Reading requests

- ``RequestWords``
- ``RequestCue``
- ``RequestExample``
- ``RequestTerms``
- ``PlotSupport``

### Running it

- ``CapabilityArguments``
- ``CapabilityContext``
- ``CapabilityOutput``
- ``CapabilityUpdate``
- ``RequestProblem``

### Data

- ``CapabilityDataset``
- ``DatasetProfile``
- ``DatasetKind``
- ``DatasetFact``
- ``DerivedDataset``
- ``Provenance``

### Results

- ``ResultDocument``
- ``ResultNote``
- ``ResultTable``
- ``ResultPlot``
- ``PlotShape``
- ``ResultGrid``
- ``ResultMap``
- ``ResultNetwork``
- ``PermutationNull``
- ``JSONValue``

### Help

- ``HelpTopic``
- ``HelpOption``
