//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Genotype.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2025.05.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftUI

/// Represents diploid genetic information for an individual at a specific locus.
///
/// A `Genotype` stores two alleles (left and right) representing the diploid state,
/// along with lineage tracking to determine parental origin of each allele.
/// Supports haploid, diploid, and empty states.
public struct Genotype: Codable, Hashable, Sendable, Identifiable {
    /// Unique identifier for this genotype.
    public var id: UUID

    /// The first allele in the diploid pair (lexicographically sorted when created via mating).
    public var leftAllele: String

    /// The second allele in the diploid pair (lexicographically sorted when created via mating).
    public var rightAllele: String

    /// Lineage tracking for the left allele. See `MaternalLineage`, `PaternalLineage`, etc.
    public var leftLineage: Int

    /// Lineage tracking for the right allele. See `MaternalLineage`, `PaternalLineage`, etc.
    public var rightLineage: Int

    /// Whether the genotype was inferred rather than scored, e.g. a missing maternal genotype reconstructed from
    /// her offspring (``MaternalInference``). Not part of a genotype's identity: an estimated genotype equals a
    /// scored one with the same alleles.
    public var isEstimated: Bool

    /// Initializes a new genotype with the specified alleles and lineage.
    ///
    /// - Parameters:
    ///   - leftAllele: The first allele string.
    ///   - rightAllele: The second allele string.
    ///   - leftLineage: Lineage tracking for the left allele (defaults to `UnknownLineage`).
    ///   - rightLineage: Lineage tracking for the right allele (defaults to `UnknownLineage`).
    ///   - isEstimated: Whether the genotype was inferred rather than scored (defaults to `false`).
    public init(leftAllele: String,
                rightAllele: String,
                leftLineage: Int = Genotype.UnknownLineage,
                rightLineage: Int = Genotype.UnknownLineage,
                isEstimated: Bool = false) {
        self.id = UUID()
        self.leftAllele = leftAllele
        self.rightAllele = rightAllele
        self.leftLineage = leftLineage
        self.rightLineage = rightLineage
        self.isEstimated = isEstimated
    }

    /// The keys a genotype is encoded under.
    private enum CodingKeys: String, CodingKey {
        /// Each part is stored under its own name.
        case id, leftAllele, rightAllele, leftLineage, rightLineage, isEstimated
    }

    /// Decodes a genotype; one encoded before ``isEstimated`` existed reads as scored.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` if a required key is missing or mistyped.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        leftAllele = try container.decode(String.self, forKey: .leftAllele)
        rightAllele = try container.decode(String.self, forKey: .rightAllele)
        leftLineage = try container.decode(Int.self, forKey: .leftLineage)
        rightLineage = try container.decode(Int.self, forKey: .rightLineage)
        isEstimated = try container.decodeIfPresent(Bool.self, forKey: .isEstimated) ?? false
    }

    /// Returns the ploidy level of this genotype.
    ///
    /// - Returns: `Empty` (0) if both alleles are empty, `Haploid` (1) if one allele is empty,
    ///   or `Diploid` (2) if both alleles are present.
    public var ploidy: Int {
        if isEmpty { return Genotype.Empty }
        else if leftAllele.isEmpty || rightAllele.isEmpty { return Genotype.Haploid }
        else { return Genotype.Diploid }
    }

    /// Indicates whether this genotype has no alleles.
    public var isEmpty: Bool {
        leftAllele.isEmpty && rightAllele.isEmpty
    }

    /// Indicates whether this genotype is heterozygous (two different alleles).
    public var isHeterozygote: Bool {
        !isEmpty && leftAllele != rightAllele
    }

}

extension Genotype: Equatable {

    /// Determines if two genotypes have equivalent alleles.
    ///
    /// Two genotypes are equal if they have matching left and right alleles;
    /// lineage is not considered part of identity.
    ///
    /// - Parameters:
    ///   - lhs: The left-hand genotype.
    ///   - rhs: The right-hand genotype.
    /// - Returns: `true` if alleles match, `false` otherwise.
    static public func == (lhs: Genotype, rhs: Genotype) -> Bool {
        lhs.leftAllele == rhs.leftAllele && lhs.rightAllele == rhs.rightAllele
    }

}

extension Genotype: CustomStringConvertible {

    /// Returns a string representation of the genotype in the format "leftAllele:rightAllele".
    public var description: String {
        "\(leftAllele):\(rightAllele)"
    }

}

public extension Genotype {

    // MARK: - Lineage Constants

    /// Indicates the allele originated from the maternal parent (value: -1).
    static var MaternalLineage: Int { -1 }

    /// Indicates the allele's parental origin has not been determined (value: 0).
    static var UnknownLineage: Int { 0 }

    /// Indicates the allele originated from the paternal parent (value: 1).
    static var PaternalLineage: Int { 1 }

    /// Indicates the allele cannot be distinguished between parents (e.g., parent and offspring are both the same
    /// heterozygote) (value: 2).
    static var AmbiguousLineage: Int { 2 }

    /// Indicates the allele does not match either parent, suggesting misassignment (value: 3).
    static var ImpossibleLineage: Int { 3 }

    /// Returns a color associated with the given lineage value for visualization purposes.
    ///
    /// - Maternal: Pink
    /// - Paternal: Blue
    /// - Ambiguous: Orange
    /// - Impossible: Red
    /// - Unknown/default: Primary
    ///
    /// - Parameter lineage: The lineage value to map to a color.
    /// - Returns: A `Color` representing the lineage.
    static func colorForLineage(lineage: Int) -> Color {
        switch lineage {
        case Genotype.MaternalLineage:
            return .pink
        case Genotype.PaternalLineage:
            return .blue
        case Genotype.AmbiguousLineage:
            return .orange
        case Genotype.ImpossibleLineage:
            return .red
        default:
            return .primary

        }
    }

    // MARK: - Ploidy Constants

    /// Indicates the genotype has no alleles (value: 0).
    static var Empty: Int { 0 }

    /// Indicates the genotype has one allele (haploid) (value: 1).
    static var Haploid: Int { 1 }

    /// Indicates the genotype has two alleles (diploid) (value: 2).
    static var Diploid: Int { 2 }

}
