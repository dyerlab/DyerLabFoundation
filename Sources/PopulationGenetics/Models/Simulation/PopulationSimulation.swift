//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationSimulation.swift
//  PopulationGenetics
//
//  Forward simulation of migration, mating, segregation and mutation, a port of the matrix engine of
//  gstudio's simulate_pop() that matches it draw for draw. Fixture:
//  Tests/PopulationGeneticsTests/Fixtures/generate_simulation_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Simulates populations forward in time, individual by individual.
///
/// Each generation, adults migrate (or parents are drawn across populations), mate and are replaced by their
/// offspring, whose alleles then mutate. Populations keep their starting sizes. Loci are unlinked.
///
/// ```swift
/// let simulation = PopulationSimulation(mating: .wrightFisher, migration: [event],
///                                       mutation: MutationModel(rate: 1e-4, process: .stepwise))
/// var rng = RMersenneTwister(seed: 1)
/// let run = simulation?.run(start, generations: 200, censusEvery: 50, using: &rng) { pool, generation in
///     record(pool, generation)
///     return true
/// }
/// ```
///
/// For random mating without mutation, ``WrightFisherSimulation`` is far faster.
public struct PopulationSimulation: Sendable {

    /// How parents are drawn.
    public let mating: MatingRule

    /// The chance that a mating is a selfing.
    public let selfingRate: Double

    /// Migration by generation. The first event covering a generation applies; one covered by none has no migration.
    public let migration: [MigrationEvent]

    /// What migrates.
    public let migrationModel: MigrationModel

    /// How alleles mutate, or `nil` if they don't.
    public let mutation: MutationModel?

    /// Creates a simulation.
    ///
    /// - Parameters:
    ///   - mating: How parents are drawn.
    ///   - selfingRate: The chance that a mating is a selfing (default 0).
    ///   - migration: Migration by generation (default none).
    ///   - migrationModel: What migrates (default ``MigrationModel/individual``).
    ///   - mutation: How alleles mutate (default they don't).
    /// - Returns: `nil` if the selfing rate isn't between 0 and 1.
    public init?(mating: MatingRule, selfingRate: Double = 0, migration: [MigrationEvent] = [],
                 migrationModel: MigrationModel = .individual, mutation: MutationModel? = nil) {
        guard selfingRate >= 0, selfingRate <= 1 else { return nil }
        self.mating = mating
        self.selfingRate = selfingRate
        self.migration = migration
        self.migrationModel = migrationModel
        self.mutation = mutation
    }

    /// Runs the simulation.
    ///
    /// - Parameters:
    ///   - start: The starting generation.
    ///   - generations: The generations to simulate.
    ///   - interval: How often to call `onCensus`, or `nil` (the default) for the last generation only.
    ///   - rng: The generator.
    ///   - onCensus: Called with a generation and its number every `interval` generations and with the last one.
    ///     Returning `false` at an interval stops the run there.
    /// - Returns: The last generation; `nil` if there are no generations to run, a migration matrix lacks a
    ///   population, every population goes extinct or the task is cancelled.
    public func run(_ start: GenotypePool, generations: Int, censusEvery interval: Int? = nil,
                    using rng: inout RMersenneTwister,
                    onCensus: (GenotypePool, Int) -> Bool = { _, _ in true }) -> SimulationRun? {
        guard generations >= 1, interval ?? 1 >= 1,
              migration.allSatisfy({ $0.rates(among: start.strata) != nil }) else { return nil }
        var pool = start
        var sizes = [Int](repeating: 0, count: pool.strata.count)
        for k in pool.memberships { sizes[k] += 1 }
        var extinctions: [SimulationRun.Extinction] = []
        for generation in 1...generations {
            if Task.isCancelled { return nil }
            let rates = migration.first { $0.generations.contains(generation) }?.rates(among: pool.strata)
            let broods = migrationModel == .parental && rates != nil
                ? parentalBroods(pool, sizes: sizes, rates: rates ?? [], using: &rng)
                : individualBroods(pool, sizes: sizes, rates: rates, using: &rng)
            guard !broods.isEmpty else { return nil }
            let destinations = reproduce(&pool, broods, using: &rng)
            let kept = Set(destinations).sorted()
            if kept.count < pool.strata.count {
                extinctions += pool.strata.indices.filter { !kept.contains($0) }
                    .map { SimulationRun.Extinction(stratum: pool.strata[$0], generation: generation) }
                let position = Dictionary(uniqueKeysWithValues: kept.enumerated().map { ($1, $0) })
                pool.memberships = destinations.compactMap { position[$0] }
                pool.strata = kept.map { pool.strata[$0] }
                sizes = kept.map { sizes[$0] }
            } else {
                pool.memberships = destinations
            }
            if let mutation { pool.mutate(mutation, using: &rng) }

            let isCensus = interval.map { generation.isMultiple(of: $0) } ?? false
            if isCensus || generation == generations {
                let goesOn = onCensus(pool, generation)
                if isCensus, !goesOn {
                    return SimulationRun(pool: pool, generations: generation, extinctions: extinctions)
                }
            }
        }
        return SimulationRun(pool: pool, generations: generations, extinctions: extinctions)
    }

    // MARK: - One generation

    /// Adults that produce offspring together, and the population each offspring joins.
    private struct Brood {
        /// The adults, by their position in the pool.
        let adults: [Int]
        /// The population each offspring joins.
        let destinations: [Int]
    }

    /// Moves adults, then lets each population replace itself.
    private func individualBroods(_ pool: GenotypePool, sizes: [Int], rates: [[Double]]?,
                                  using rng: inout RMersenneTwister) -> [Brood] {
        var adults = members(of: pool, count: sizes.count)
        if let rates {
            var membership = pool.memberships
            for (i, residents) in adults.enumerated() where !residents.isEmpty {
                // Those bound for a population that has died out are shared among the others.
                guard rates[i].reduce(0, +) > 0 else { continue }
                let counts = rng.multinomial(size: residents.count, probabilities: rates[i])
                let targets = counts.enumerated().flatMap { Array(repeating: $0, count: $1) }
                for (row, target) in zip(rng.sampleIndicesNoReplacement(n: residents.count), targets) {
                    membership[residents[row]] = target
                }
            }
            adults = [[Int]](repeating: [], count: sizes.count)
            for (row, k) in membership.enumerated() { adults[k].append(row) }
        }
        return adults.indices.filter { !adults[$0].isEmpty }.map {
            Brood(adults: adults[$0], destinations: Array(repeating: $0, count: sizes[$0]))
        }
    }

    /// Draws the population each offspring's parents come from.
    private func parentalBroods(_ pool: GenotypePool, sizes: [Int], rates: [[Double]],
                                using rng: inout RMersenneTwister) -> [Brood] {
        let adults = members(of: pool, count: sizes.count)
        var destinations = [[Int]](repeating: [], count: sizes.count)
        for d in sizes.indices {
            let weights = sizes.indices.map { rates[$0][d] * Double(sizes[$0]) }
            guard weights.reduce(0, +) > 0 else {
                destinations[d] += Array(repeating: d, count: sizes[d])
                continue
            }
            for source in rng.sampleIndices(size: sizes[d], probabilities: weights) { destinations[source].append(d) }
        }
        return sizes.indices.filter { !destinations[$0].isEmpty }.map {
            Brood(adults: adults[$0], destinations: destinations[$0])
        }
    }

    /// Each population's individuals, in order.
    private func members(of pool: GenotypePool, count: Int) -> [[Int]] {
        var members = [[Int]](repeating: [], count: count)
        for (row, k) in pool.memberships.enumerated() { members[k].append(row) }
        return members
    }

    /// Replaces the genotypes with those of the offspring.
    ///
    /// - Returns: The population each offspring joins, in order.
    private func reproduce(_ pool: inout GenotypePool, _ broods: [Brood], using rng: inout RMersenneTwister) -> [Int] {
        var mothers: [Int] = [], fathers: [Int] = [], destinations: [Int] = []
        for brood in broods {
            let (moms, dads) = parents(adults: brood.adults.count, offspring: brood.destinations.count, using: &rng)
            mothers += moms.map { brood.adults[$0] }
            fathers += dads.map { brood.adults[$0] }
            destinations += brood.destinations
        }
        if selfingRate > 0 {
            for i in mothers.indices where rng.unifRand() < selfingRate { fathers[i] = mothers[i] }
        }
        let order = destinations.indices.sorted { (destinations[$0], $0) < (destinations[$1], $1) }
        mothers = order.map { mothers[$0] }
        fathers = order.map { fathers[$0] }

        // One random allele from each parent, every maternal gamete before any paternal one.
        func gametes(from parents: [Int], _ locus: GenotypePool.Locus) -> [Int32] {
            parents.map { rng.unifRand() < 0.5 ? locus.second[$0] : locus.first[$0] }
        }
        let maternal = pool.loci.map { gametes(from: mothers, $0) }
        let paternal = pool.loci.map { gametes(from: fathers, $0) }
        for l in pool.loci.indices {
            pool.loci[l].first = maternal[l]
            pool.loci[l].second = paternal[l]
        }
        return order.map { destinations[$0] }
    }

    /// The parents of some offspring (gstudio's `.draw_parents()`).
    ///
    /// - Parameters:
    ///   - n: The number of adults.
    ///   - count: The number of offspring.
    ///   - rng: The generator.
    /// - Returns: Each offspring's mother and father, as positions among the adults. A lone adult selfs.
    private func parents(adults n: Int, offspring count: Int, using rng: inout RMersenneTwister)
        -> (mothers: [Int], fathers: [Int]) {
        switch mating {
        case .wrightFisher:
            let mothers = (0..<count).map { _ in rng.unifIndex(n) }
            guard n > 1 else { return (mothers, mothers) }
            return (mothers, mothers.map { mother in
                let other = rng.unifIndex(n - 1)
                return other < mother ? other : other + 1
            })
        case .equalFamily:
            let mothers = (0..<(count / n)).flatMap { _ in Array(0..<n) }
                + rng.sampleIndicesNoReplacement(n: n, size: count % n)
            return (mothers, matePermutation(mothers, using: &rng).map { mothers[$0] })
        }
    }

    /// A shuffle that pairs each mother with another wherever that is possible (gstudio's `.mate_permutation()`).
    private func matePermutation(_ ids: [Int], using rng: inout RMersenneTwister) -> [Int] {
        var p = rng.sampleIndicesNoReplacement(n: ids.count)
        guard ids.count > 1 else { return p }
        for i in ids.indices.filter({ ids[p[$0]] == ids[$0] }) where ids[p[i]] == ids[i] {
            let swaps = ids.indices.filter { ids[p[$0]] != ids[i] && ids[p[i]] != ids[$0] }
            if !swaps.isEmpty { p.swapAt(i, swaps[rng.unifIndex(swaps.count)]) }
        }
        return p
    }
}
