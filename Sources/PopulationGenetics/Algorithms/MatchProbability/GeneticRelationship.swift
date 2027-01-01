//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticRelationship.swift
//  PopulationGenetics
//
//  Relationships between two people as the chances that they share zero, one or two alleles identical by
//  descent, for match probabilities.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// How two individuals are related, as the probabilities that they share alleles identical by descent at a locus.
///
/// Add others with a `static let` extension.
public struct GeneticRelationship: Sendable, Hashable {

    /// The relationship, for running text: "a full sib".
    public let name: String

    /// The probability of sharing one allele, k₁.
    public let sharingOne: Double

    /// The probability of sharing both alleles, k₂.
    public let sharingTwo: Double

    /// The probability of sharing neither allele, k₀.
    public var sharingNone: Double { 1 - sharingOne - sharingTwo }

    /// Creates a relationship.
    ///
    /// - Parameters:
    ///   - name: The relationship, with its article.
    ///   - sharingOne: The probability of sharing one allele.
    ///   - sharingTwo: The probability of sharing both.
    /// - Precondition: The probabilities are non-negative and sum to at most 1.
    public init(_ name: String, sharingOne: Double, sharingTwo: Double) {
        precondition(sharingOne >= 0 && sharingTwo >= 0 && sharingOne + sharingTwo <= 1,
                     "sharing probabilities must be non-negative and sum to at most 1")
        self.name = name
        self.sharingOne = sharingOne
        self.sharingTwo = sharingTwo
    }

    /// No recent common ancestor.
    public static let unrelated = GeneticRelationship("an unrelated individual", sharingOne: 0, sharingTwo: 0)

    /// Both parents in common.
    public static let fullSib = GeneticRelationship("a full sib", sharingOne: 0.5, sharingTwo: 0.25)

    /// One parent in common.
    public static let halfSib = GeneticRelationship("a half sib", sharingOne: 0.5, sharingTwo: 0)

    /// Parent and child.
    public static let parentChild = GeneticRelationship("a parent or child", sharingOne: 1, sharingTwo: 0)

    /// Children of full sibs.
    public static let firstCousin = GeneticRelationship("a first cousin", sharingOne: 0.25, sharingTwo: 0)
}
