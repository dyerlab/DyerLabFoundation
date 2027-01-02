// swift-tools-version: 6.1
//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Copyright (c) 2021-2027 RJ Dyer.  All Rights Reserved.

import PackageDescription

let package = Package(
    name: "DyerLabFoundation",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .visionOS(.v2),
        .watchOS(.v11),
    ],
    products: [
        .library(name: "DyerlabCore",        targets: ["DyerlabCore"]),
        .library(name: "Matrix",             targets: ["Matrix"]),
        .library(name: "Graph",              targets: ["Graph"]),
        .library(name: "DyerlabContract",    targets: ["DyerlabContract"]),
        .library(name: "PresentationZenCore", targets: ["PresentationZenCore"]),
        .library(name: "PresentationZen",    targets: ["PresentationZen"]),
        .library(name: "PopulationGenetics", targets: ["PopulationGenetics"]),
        .library(name: "DyerlabService",     targets: ["DyerlabService"]),
        .library(name: "DyerlabLanguage",    targets: ["DyerlabLanguage"]),
        .library(name: "Documentation",      targets: ["Documentation"]),
        .library(name: "DyerLabFoundation", targets: ["DyerlabFoundation"]),
        .executable(name: "GraphDemoApp", targets: ["GraphDemoApp"]),
    ],
    targets: [
        // MARK: - Library targets

        // UI-free extensions (array statistics, dates, natural language) that
        // build on every platform, including watchOS.
        .target(
            name: "DyerlabCore",
            resources: [ .process("DyerlabCore.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .target(
            name: "Matrix",
            resources: [ .process("Matrix.docc") ],
            cxxSettings: [
                .define("ACCELERATE_NEW_LAPACK", to: "1"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
            linkerSettings: [
                .linkedFramework("Accelerate"),
            ]
        ),

        .target(
            name: "Graph",
            dependencies: ["Matrix"],
            resources: [ .process("Graph.docc"), .copy("Data") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // What every analysis declares about itself and what a result can hold,
        // without any interface. PresentationZen re-exports it.
        .target(
            name: "DyerlabContract",
            dependencies: ["DyerlabCore", "Matrix"],
            resources: [ .process("DyerlabContract.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // Charts, data tables and exports built only on Swift Charts and
        // TabularData: what an app needs to show its data, without Matrix
        // or Graph. PresentationZen re-exports it.
        .target(
            name: "PresentationZenCore",
            dependencies: ["DyerlabCore"],
            resources: [ .process("PresentationZenCore.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .target(
            name: "PresentationZen",
            dependencies: ["DyerlabCore", "DyerlabContract", "PresentationZenCore", "Matrix", "Graph"],
            resources: [ .process("PresentationZen.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .target(
            name: "PopulationGenetics",
            dependencies: ["Matrix", "Graph", "PresentationZen"],
            resources: [ .process("PopulationGenetics.docc"), .copy("ExampleData") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // The one way in for apps, language models and the MCP server: open
        // datasets, check requests against what each capability says it needs,
        // run them, and return results that say what was run.
        .target(
            name: "DyerlabService",
            dependencies: ["Matrix", "Graph", "PresentationZen", "PopulationGenetics"],
            resources: [ .process("DyerlabService.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // Reads what a person types as requests for the service. An app, a
        // command line or a web page then submits them.
        .target(
            name: "DyerlabLanguage",
            dependencies: ["DyerlabContract", "PresentationZen", "PopulationGenetics", "DyerlabService"],
            resources: [ .process("DyerlabLanguage.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // An app's help: a DocC-style browser over bundled HTML pages, with no
        // other dependencies so any app can use it.
        .target(
            name: "Documentation",
            resources: [ .process("Documentation.docc"), .copy("SampleHelp") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .target(
            name: "DyerlabFoundation",
            dependencies: [
                "Matrix", "Graph", "PresentationZen", "PopulationGenetics", "DyerlabService",
                "DyerlabLanguage", "Documentation",
            ],
            resources: [ .process("DyerlabFoundation.docc") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // MARK: - Demo app target

        .executableTarget(
            name: "GraphDemoApp",
            dependencies: ["Graph", "Matrix"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        // MARK: - Test targets

        .testTarget(
            name: "DyerlabCoreTests",
            dependencies: ["DyerlabCore"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "MatrixTests",
            dependencies: ["Matrix"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "GraphTests",
            dependencies: ["Graph"],
            resources: [ .copy("Fixtures") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "DyerlabContractTests",
            dependencies: ["DyerlabContract", "DyerlabCore", "Matrix"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "PresentationZenTests",
            dependencies: ["PresentationZen", "PresentationZenCore", "DyerlabContract"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "PopulationGeneticsTests",
            dependencies: ["PopulationGenetics", "Matrix", "Graph", "PresentationZen"],
            resources: [ .copy("Fixtures") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "DyerlabServiceTests",
            dependencies: ["DyerlabService", "PopulationGenetics", "Matrix", "Graph", "PresentationZen"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "DyerlabLanguageTests",
            dependencies: [
                "DyerlabLanguage", "DyerlabContract", "DyerlabService", "PopulationGenetics", "Matrix", "Graph",
                "PresentationZen",
            ],
            resources: [ .copy("Fixtures") ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "DocumentationTests",
            dependencies: ["Documentation"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),

        .testTarget(
            name: "DyerlabFoundationTests",
            dependencies: ["DyerlabFoundation"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
