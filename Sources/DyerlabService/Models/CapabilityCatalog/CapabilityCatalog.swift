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
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PopulationGenetics
import PresentationZen

/// The capabilities a service offers.
///
/// To add one, write a type that conforms to `Capability` and list it here, or pass it to ``init(_:renamed:renamedChoices:)`` from
/// another module. Nothing else changes: menus, language models and the MCP server read its description.
public struct CapabilityCatalog: Sendable {
    /// The capabilities, in the order menus show them.
    public let capabilities: [AnyCapability]
    /// The names capabilities had before.
    public let renamed: [RenamedCapability]
    /// The names options' values had before.
    public let renamedChoices: [RenamedChoice]

    /// Creates a catalog.
    ///
    /// - Parameters:
    ///   - capabilities: The capabilities, whose ids must differ.
    ///   - renamed: The names they had before (default none).
    ///   - renamedChoices: The names their options' values had before (default none).
    public init(_ capabilities: [AnyCapability], renamed: [RenamedCapability] = [],
                renamedChoices: [RenamedChoice] = []) {
        precondition(Set(capabilities.map(\.description.id)).count == capabilities.count, "Capability ids must differ")
        self.capabilities = capabilities
        self.renamed = renamed
        self.renamedChoices = renamedChoices
    }

    /// Finds a capability.
    ///
    /// - Parameter id: Its id, or one it had before.
    /// - Returns: The capability, or `nil` if there is none.
    public subscript(id id: String) -> AnyCapability? {
        let id = rename(of: id)?.current ?? id
        return capabilities.first { $0.description.id == id }
    }

    /// What became of a capability that had this id, or `nil` if none did.
    private func rename(of id: String) -> RenamedCapability? { renamed.first { $0.id == id } }

    /// Puts a request made under an earlier name in the current terms.
    ///
    /// - Parameters:
    ///   - id: The capability's id, or one it had before.
    ///   - options: The options as given.
    /// - Returns: The current id, and the options that ask it for the same thing.
    public func current(_ id: String, _ options: [String: JSONValue]) -> (id: String, options: [String: JSONValue]) {
        guard let rename = rename(of: id) else { return (id, options) }
        let kept = Dictionary(options.map { (rename.options[$0] ?? $0, $1) }) { first, _ in first }
        return (rename.current, kept.merging(rename.defaults.mapValues(\.json)) { given, _ in given })
    }

    /// Puts the record of a request made under an earlier name in the current terms.
    ///
    /// - Parameter provenance: The record.
    /// - Returns: The record under the current id, with its options as that id has them.
    public func current(_ provenance: Provenance) -> Provenance {
        var updated = underCurrentID(provenance)
        updated.arguments = withCurrentChoices(updated.arguments, of: updated.capability)
        updated.steps = updated.steps.map { step in
            var step = step
            step.arguments = withCurrentChoices(step.arguments, of: step.capability)
            return step
        }
        return updated
    }

    /// Puts the values of saved options in the current terms. Only saved ones: in a new request an earlier value means
    /// whatever now has that name.
    ///
    /// - Parameters:
    ///   - arguments: The options as saved.
    ///   - capability: The capability's current id.
    /// - Returns: The options that ask for the same thing.
    private func withCurrentChoices(_ arguments: CapabilityArguments, of capability: String) -> CapabilityArguments {
        var updated = arguments
        for rename in renamedChoices where rename.capability == capability {
            switch updated.values[rename.option] {
            case .text(rename.value): updated.values[rename.option] = .text(rename.current)
            case .list(let values):
                updated.values[rename.option] = .list(values.map { $0 == rename.value ? rename.current : $0 })
            default: break
            }
        }
        return updated
    }

    /// Puts a saved record under its capability's current id, with its options as that id has them.
    private func underCurrentID(_ provenance: Provenance) -> Provenance {
        guard let rename = rename(of: provenance.capability) else { return provenance }
        let several = Set(self[id: rename.current]?.description.parameters.filter(\.allowsSeveral).map(\.name) ?? [])
        var updated = provenance
        updated.capability = rename.current
        updated.arguments.values = Dictionary(provenance.arguments.values.map { name, value in
            let name = rename.options[name] ?? name
            if case .text(let text) = value, several.contains(name) { return (name, .list([text])) }
            return (name, value)
        }) { first, _ in first }.merging(rename.defaults) { kept, _ in kept }
        updated.arguments.given = Set(provenance.arguments.given.map { rename.options[$0] ?? $0 })
        return updated
    }

    /// Everything DyerlabFoundation offers: genetic, then graph, then numeric.
    public static let standard = CapabilityCatalog([
        AnyCapability(PopulationSummaryCapability.self), AnyCapability(PopulationMapCapability.self),
        AnyCapability(LocusSummaryCapability.self),
        AnyCapability(DiversityCapability.self),
        AnyCapability(AlleleFrequencyCapability.self), AnyCapability(RarefactionCapability.self),
        AnyCapability(HardyWeinbergCapability.self), AnyCapability(GeneticStructureCapability.self),
        AnyCapability(GeneticDistanceCapability.self), AnyCapability(GeneticIsolationCapability.self),
        AnyCapability(OutlierCapability.self),
        AnyCapability(AssignmentCapability.self),
        AnyCapability(AdmixtureCapability.self), AnyCapability(GenotypeComponentsCapability.self),
        AnyCapability(PopulationGraphCapability.self), AnyCapability(PopulationGraphDiagnosticsCapability.self),
        AnyCapability(EdgeSupportCapability.self), AnyCapability(FilterPopulationsCapability.self),
        AnyCapability(SelectPopulationsCapability.self), AnyCapability(SelectGroupsCapability.self),
        AnyCapability(SelectLociCapability.self), AnyCapability(FilterLociCapability.self),

        AnyCapability(GraphSummaryCapability.self), AnyCapability(GraphPlotCapability.self),
        AnyCapability(GraphMapCapability.self), AnyCapability(GraphCentralityCapability.self),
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
    ], renamed: RenamedCapability.standard, renamedChoices: RenamedChoice.standard)
}
