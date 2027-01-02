//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ConformanceTests.swift
//  DyerlabLanguageTests
//
//  What every analysis must do to be offered: say what it is, be asked for in words,
//  run, draw, survive saving, refuse what it can't do and explain itself.
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabLanguage
import DyerlabService
import Foundation
import Graph
import Matrix
import PopulationGenetics
import PresentationZen
import Testing

/// Holds each capability in a catalog to its declarations. To check another catalog, change ``catalog``.
struct ConformanceTests {

    /// The catalog checked.
    static let catalog = CapabilityCatalog.standard
    /// The ids of its capabilities.
    static let ids = catalog.capabilities.map(\.description.id)

    /// Capabilities whose false positive rate has tests of its own, as it takes hundreds of loci.
    static let measuredElsewhere: Set = ["outlier_loci"]

    private func capability(_ id: String) throws -> AnyCapability { try #require(Self.catalog[id: id]) }

    private func reader(for capability: AnyCapability, in service: AnalysisService) async throws -> RequestReader {
        let other = try await service.dataset(Self.otherName(for: capability.description))
        return RequestReader(dataset: try await service.dataset(Self.datasetName(for: capability.description)),
                             others: [OtherDataset(id: other.id, name: other.name, kind: other.profile.kind,
                                                   isNearby: true)], catalog: Self.catalog)
    }

    // MARK: - Declarations

    @Test(arguments: ids)
    func descriptionsAreComplete(_ id: String) throws {
        let capability = try capability(id), description = capability.description
        #expect(id.wholeMatch(of: /[a-z]+(_[a-z]+)*/) != nil)
        #expect(!description.title.isEmpty && description.summary.hasSuffix("."))
        #expect(Set(description.parameters.map(\.name)).count == description.parameters.count)
        for parameter in description.parameters {
            #expect(!parameter.summary.isEmpty, "\(parameter.name)")
            switch parameter.values {
            case .choice(let choices), .choiceOrName(let choices, _):
                // A word that stands for two values would be refused.
                let names = choices.flatMap { Set(([$0.value, $0.title] + $0.synonyms).map { $0.lowercased() }) }
                #expect(Set(names).count == names.count, "\(parameter.name)")
            default: break
            }
        }
        #expect(capability.type.examples.first?.words == description.example)
        for example in capability.type.examples {
            let unknown = Set(example.options.keys).subtracting(description.parameters.map(\.name))
            #expect(unknown.isEmpty, "\(example.words)")
        }
        for name in capability.type.numberPatterns.keys {
            #expect(description.parameters.contains { $0.name == name }, "\(name) is not an option")
        }
        for cue in capability.type.cues {
            #expect(cue.yieldsTo.subtracting(Self.ids).isEmpty)
            #expect((cue.patterns + [cue.unless].compactMap(\.self)).allSatisfy {
                (try? NSRegularExpression(pattern: $0)) != nil
            })
        }
    }

    // MARK: - Words

    @Test(arguments: ids)
    func examplesAreReadAsDeclared(_ id: String) async throws {
        let capability = try capability(id), reader = try await reader(for: capability, in: try await Self.service())
        let datasets = Set(capability.description.parameters.filter { parameter in
            if case .dataset = parameter.values { true } else { false }
        }.map(\.name))
        for example in capability.type.examples {
            guard case .requests(let requests) = reader.read(example.words) else {
                Issue.record("“\(example.words)” was read as \(reader.read(example.words))")
                continue
            }
            #expect(requests.map(\.capability) == [id], "“\(example.words)”")
            #expect(requests.first?.options.filter { !datasets.contains($0.key) } == example.options,
                    "“\(example.words)”")
        }
    }

    /// Help mustn't suggest something that can't be asked.
    @Test(arguments: ids.filter { catalog[id: $0]?.type.explains.isEmpty == false })
    func examplesOfStatisticsAreRead(_ id: String) async throws {
        let capability = try capability(id), reader = try await reader(for: capability, in: try await Self.service())
        for words in capability.type.explains.flatMap(\.examples) {
            if case .requests = reader.read(words) { continue }
            Issue.record("“\(words)” was read as \(reader.read(words))")
        }
    }

    @Test(arguments: ids)
    func counterexamplesAreSomethingElse(_ id: String) async throws {
        let capability = try capability(id), reader = try await reader(for: capability, in: try await Self.service())
        for words in capability.type.counterexamples {
            guard case .requests(let requests) = reader.read(words) else {
                Issue.record("“\(words)” was read as \(reader.read(words))")
                continue
            }
            #expect(requests.last?.capability != id, "“\(words)”")
        }
    }

    // MARK: - Running

    @Test(arguments: ids)
    func examplesRun(_ id: String) async throws {
        let service = try await Self.service(), capability = try capability(id)
        let description = capability.description, name = Self.datasetName(for: description)
        let reader = try await reader(for: capability, in: service)
        let ran = try await withThrowingTaskGroup(of: Bool.self) { group in
            for example in capability.type.examples {
                group.addTask {
                    guard case .requests(let requests) = reader.read(example.words),
                          let request = requests.first else {
                        return false
                    }
                    var options = Self.quick.filter { quick in
                        description.parameters.contains { $0.name == quick.key }
                    }
                    options.merge(request.options) { $1 }
                    let reply: ServiceReply
                    do {
                        reply = try await service.run(id, on: name, options: options)
                    } catch let problem as RequestProblem where problem.message.contains("would be left") {
                        // These genotypes may have nothing to leave out.
                        return false
                    }
                    let result = reply.result, markdown = result.markdown()
                    #expect(!result.blocks.isEmpty && result.request.hasPrefix(description.title), "“\(example.words)”")
                    // A {key} left in a report means a value was missing.
                    #expect(markdown.firstMatch(of: /\{[A-Za-z0-9]+\}/) == nil, "\(markdown)")
                    #expect(reply.dataset?.profile.kind == description.makes, "“\(example.words)”")
                    if Self.givesP(result) {
                        #expect(result.answer != nil && !result.methods.isEmpty, 
                                "“\(example.words)” gives P without saying how")
                        #expect(Self.measuredElsewhere.contains(id) 
                                || FalsePositiveTests.cases.contains { $0.id == id },
                                "\(id) gives P, so FalsePositiveTests must measure it")
                    }
                    for block in result.blocks {
                        switch block {
                        case .text, .table: continue
                        default: break
                        }
                        let picture = await block.pngData()
                        #expect(picture?.starts(with: [0x89, 0x50, 0x4E, 0x47]) == true, "“\(example.words)”")
                    }
                    // It says the same once saved and read, and when asked again.
                    let saved = try JSONDecoder().decode(ResultDocument.self, from: JSONEncoder().encode(result))
                    #expect(saved.markdown() == markdown, "“\(example.words)”")
                    #expect(try await service.run(id, on: name, options: options).result.markdown() == markdown)
                    return true
                }
            }
            return try await group.reduce(0) { $0 + ($1 ? 1 : 0) }
        }
        #expect(ran > 0)
    }

    @Test(arguments: ids)
    func aValueThatIsNotAllowedIsRefusedWithThoseThatAre(_ id: String) async throws {
        let service = try await Self.service(), description = try capability(id).description
        for parameter in description.parameters {
            guard case .choice(let choices) = parameter.values else { continue }
            await #expect { try await service.run(id, on: Self.datasetName(for: description),
                                                  options: [parameter.name: .string("zebra")]) } throws: { error in
                guard let problem = error as? RequestProblem else { return false }
                return problem.parameter != parameter.name || choices.allSatisfy { problem.message.contains($0.value) }
            }
        }
    }

    // MARK: - Help

    @Test(arguments: ids)
    func helpExplainsItAndItsStatistics(_ id: String) throws {
        let help = HelpLibrary(Self.catalog), topic = try #require(help[id: id])
        #expect(!topic.summary.isEmpty && !topic.examples.isEmpty)
        for topic in try capability(id).type.explains {
            #expect(help[id: topic.id]?.related.contains(id) == true, "\(topic.id)")
            #expect(!topic.passages.isEmpty && topic.passages.allSatisfy { !$0.title.isEmpty && !$0.text.isEmpty })
        }
        for option in topic.options where option.name == "statistics" {
            for choice in option.choices { #expect(choice.topic != nil, "\(choice.value)") }
        }
    }
}
