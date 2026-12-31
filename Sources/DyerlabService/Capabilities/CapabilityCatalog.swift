//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityCatalog.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PopulationGenetics
import PresentationZen

/// The capabilities a service offers.
///
/// To add one, write a type that conforms to `Capability` and list it here, or pass it to ``init(_:)`` from another
/// module. Nothing else changes: menus, language models and the MCP server read its description.
public struct CapabilityCatalog: Sendable {
    /// The capabilities, in the order menus show them.
    public let capabilities: [AnyCapability]

    /// Creates a catalog.
    ///
    /// - Parameter capabilities: The capabilities, whose ids must differ.
    public init(_ capabilities: [AnyCapability]) {
        precondition(Set(capabilities.map(\.description.id)).count == capabilities.count, "Capability ids must differ")
        self.capabilities = capabilities
    }

    /// Finds a capability.
    ///
    /// - Parameter id: Its id.
    /// - Returns: The capability, or `nil` if there is none.
    public subscript(id id: String) -> AnyCapability? { capabilities.first { $0.description.id == id } }

    /// Everything DyerlabFoundation offers: genetic, then graph, then numeric.
    public static let standard = CapabilityCatalog([
        AnyCapability(PopulationSummaryCapability.self), AnyCapability(PopulationMapCapability.self),
        AnyCapability(LocusSummaryCapability.self),
        AnyCapability(DiversityCapability.self),
        AnyCapability(AlleleFrequencyCapability.self), AnyCapability(RarefactionCapability.self),
        AnyCapability(HardyWeinbergCapability.self), AnyCapability(AMOVACapability.self),
        AnyCapability(LocusDifferentiationCapability.self), AnyCapability(GeneticDistanceCapability.self),
        AnyCapability(IsolationByDistanceCapability.self), AnyCapability(AssignmentCapability.self),
        AnyCapability(AdmixtureCapability.self), AnyCapability(GenotypeComponentsCapability.self),
        AnyCapability(PopulationGraphCapability.self), AnyCapability(PopulationGraphDiagnosticsCapability.self),
        AnyCapability(EdgeSupportCapability.self), AnyCapability(FilterPopulationsCapability.self),
        AnyCapability(SelectPopulationsCapability.self), AnyCapability(SelectGroupsCapability.self),
        AnyCapability(SelectLociCapability.self),

        AnyCapability(GraphSummaryCapability.self), AnyCapability(GraphMapCapability.self),
        AnyCapability(GraphCentralityCapability.self),
        AnyCapability(GraphEdgesCapability.self), AnyCapability(GraphDistancesCapability.self),
        AnyCapability(ShortestPathCapability.self), AnyCapability(GraphIsolationCapability.self),
        AnyCapability(EdgeContortionCapability.self), AnyCapability(GraphSourceSinkCapability.self),
        AnyCapability(SourceSinkGradientCapability.self), AnyCapability(GraphCongruenceCapability.self),
        AnyCapability(RandomizeGraphCapability.self),

        AnyCapability(TableRowsCapability.self), AnyCapability(ColumnSummaryCapability.self),
        AnyCapability(CorrelationCapability.self), AnyCapability(LinearRegressionCapability.self),
        AnyCapability(PrincipalComponentsCapability.self), AnyCapability(RowDistanceCapability.self),
        AnyCapability(MantelCapability.self), AnyCapability(PlotColumnsCapability.self),
        AnyCapability(EigenCapability.self),
    ])
}
