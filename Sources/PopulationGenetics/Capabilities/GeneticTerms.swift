//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GeneticTerms.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Patterns for the words of population genetics, for cues, options and conditions to share.
package enum GeneticTerms {

    /// Weir & Cockerham's θ, the usual estimator of Fst.
    package static let theta = #"\bf[_ -]?st\b|\btheta\b|\bweir\b"#

    /// Φ_ST.
    package static let phi = #"\bphi\b|\bphi[_ -]?[sp]t\b"#

    /// Hedrick's G′st.
    package static let gstPrime = #"\bg'[_ -]?st\b|\bg[_ -]?st'|\bg[_ -]?st prime|\bhedrick"#

    /// Nei's Gst, or G′st.
    package static let gst = #"\bg'?[_ -]?st\b|\bhedrick"#

    /// Jost's D.
    package static let dest = #"\bjost|\bdest\b"#

    /// One value for each population, seen together, as in "the distribution of Fis across populations".
    package static let amongPopulations = #"\b(?:densit\w*|distributions?)\b.*\b(?:across|among|over|between) "#
        + #"(?:(?:all|the|my|\d+) )*(?:pop|site)"#

    /// A diversity statistic by any of its names.
    package static let diversityTerm = #"(?:(?:the )?(?:mean )?(?:effective(?: number of)? alleles?|ae|"#
        + #"(?:observed|expected)(?: heterozygosity)?|heterozygosity|h[oe]|gene diversity|f[_ -]?is|inbreeding|"#
        + #"shannon|maf|minor allele frequency|(?:allelic )?richness|(?:number of )?alleles)\b|a\s*$)"#

    /// The statistic on the x-axis, as in "Fis against Ho".
    package static let againstDiversity = #"\b(?:by|vs\.?|versus|against|on|function of)\s+("# + diversityTerm + ")"

    /// Two statistics to be related without either being called the x-axis; the second is.
    package static let relation = #"\b(?:relation(?:ship)?|correlat\w*|association|scatter ?-?(?:plot)?)\b.*"#
        + diversityTerm + #"\s*(?:and|with|to)\s+"# + diversityTerm

    /// The second of two related statistics.
    package static let relatedDiversity = #"\b(?:and|with|to)\s+("# + diversityTerm + ")"

    /// Words for a genetic distance.
    package static let distanceMeasure = #"\bnei\b|cavalli|\bcgd\b|conditional genetic|\bdps\b|euclidean|"#
        + #"genetic (?:distance|differentiation|difference)s?|genetically different|\bdifferentiation\b|"# + theta
        + "|" + phi

    /// Words for isolation by distance.
    package static let isolation = #"\bibd\b|\bibgd\b|isolation by|isolated by|\bmantel\b"#

    /// A genetic distance the words name.
    package static let measures: KeyValuePairs<String, String> = [
        "nei": #"\bnei\b"#, "cavalli": "cavalli", "cgd": #"\bcgd\b|conditional genetic"#, "dps": #"\bdps\b"#,
        "euclidean": "euclidean", "phi_st": phi,
    ]
}
