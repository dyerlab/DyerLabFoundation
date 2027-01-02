//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestTerms.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Patterns for words that mean the same whatever the analysis, for cues and options to share.
public enum RequestTerms {

    /// A table rather than a plot.
    public static let table = #"\btable\b|\btabulate"#

    /// Latitude, or north and south.
    public static let latitude = #"\blatitud|\bnorth|\bsouth"#

    /// Longitude, or east and west.
    public static let longitude = #"\blongitud|\beast|\bwest"#

    /// A plot rather than a table.
    public static let plot = #"\bplot|\bchart|\bgraph\b|\bbars?\b|\bfigure\b|\bscatter|\bviolins?\b"#

    /// Places on a map, but not a map of a genome.
    public static let map = #"(?<!genetic )(?<!linkage )\bmap(?:s|ped|ping)?\b(?! (?:positions?|locations?)\b)|"#
        + #"\bwhere (?:are|were) .*\b(?:pop|site)"#

    /// What a map's circles show, such as "sized by He".
    public static let sizing = #"(?<!sample )(?<!population )\b(?:siz(?:e[ds]?|ing)|scal(?:e[ds]?|ing))\b"#
        + #"(?!\s*\d).*\b(?:by|to|as|with|for)\b(?!\s*\d)"#

    /// The number of individuals.
    public static let individuals = #"\b(?:sample|population|pop) sizes?\b|\bn\b|"#
        + #"\bhow many (?:individual|sample|adult)|"#
        + #"\b(?:numbers? of|by) (?:the )?(?:individual|sample|adult|genotype)s?\b"#

    /// N, the number of individuals or of genotypes.
    public static let count = individuals + #"|\bhow many genotype|\bgenotypes? (?:assayed|scored|called|typed)\b"#

    /// N as the x-axis, as in "He against N".
    public static let byCount = #"\b(?:by|vs\.?|versus|against|on|function of) (?:the )?"#
        + #"(?:n|(?:sample|population|pop) sizes?|(?:total )?numbers? of (?:the )?"#
        + #"(?:individual|sample|adult|genotype)s?)\b"#

    /// The spread of a statistic over the loci.
    public static let distribution = #"\bdensit|\bdistribution|"#
        + #"\b(?:across|over|among) (?:all )?(?:the )?(?:\d+ )?(?:loci|markers)\b"#

    /// What loci lie along, by any of its names.
    public static let contig = "(?:contig|chromosome|scaffold|linkage group)"

    /// Loci by where they are on their contigs.
    public static let position = #"\bpositions?\b|\b(?:map|loc(?:us|i)) locations?\b|\bmanhattan\b|\bgenome[- ]scan|"#
        + #"\balong (?:the |each |its |a |all )*"# + contig + #"s?\b|\b(?:across|on|over) (?:the |its |a )?"# + contig
        + #"\b|\b(?:along|across|by|vs\.?|versus|against|on|over) (?:the )?genome\b"#

    /// Loci grouped by the contig they are on, unless their positions are asked for.
    public static let byContig = #"\b(?:by|per|each|every|among|between|across|within|vs\.?|versus|against) "#
        + #"(?:all |the |each )*"#
        + contig + #"s?\b"#

    /// Means drawn as bars rather than the spread around them.
    public static let means = #"\bmeans?\b|\baveraged?\b|\baverages\b|\bbars?\b"#

    /// The spread of the values in each group.
    public static let spread = #"\bdensit|\bdistribution|\bviolins?\b"#

    /// Each locus on its own.
    public static let perLocus = #"\b(?:by|per|each|every|across|at each) (?:loc(?:us|i)|markers?)\b|\blocus\b"#

    /// Words for geographic space.
    public static let space = #"geograph|\bspace\b|\bspatial|\bkm\b|kilomet|farther apart|further apart|"#
        + #"great[- ]circle|\bdistances?\b.*\bdistances?\b|"# + latitude + "|" + longitude

    /// Words that remove what they name.
    public static let exclusion = #"\b(?:exclud\w*|remov\w*|drop\w*|without|except|omit\w*|delet\w*|discard\w*|"#
        + #"(?:get|getting) rid of|(?:leav|tak|throw|cut|toss|filter)\w* (?:\w+ )?out|"#
        + #"eliminat\w*|ignor\w*|skip\w*|lose)\b"#

    /// A description of the data.
    public static let summary = #"\bsummar|\boverview\b|\bdescribe\b|\bhow many\b|\bsample sizes?\b|"#
        + #"\blist (?:the |all )?populations\b"#

    /// N only as what something is plotted against, as in "now against N", which changes the last request.
    public static let onlyAxis = #"(?s)^(?!.*(?:\bsummar|\boverview\b|\bdescribe\b|\bhow many\b)).*(?:"# + byCount + ")"

    /// Each population on its own, as in "by population".
    public static let perPopulation = #"\b(?:by|per|each|every) (?:the )?(?:pop|site)"#

    /// The numbers options take, by the option's name, for options that several analyses have. The last group is the
    /// number.
    public static let numbers: [String: [String]] = [
        "permutations": [#"(\d[\d,]*)\s*(?:random\s+)?perm\w*"#,
                         #"\bperm\w*(?: test)?\s*(?:of|=|:|with)?\s*(\d[\d,]*)"#],
        "seed": [#"\bseed\s*(?:of|=|:)?\s*(\d+)"#],
    ]
}
