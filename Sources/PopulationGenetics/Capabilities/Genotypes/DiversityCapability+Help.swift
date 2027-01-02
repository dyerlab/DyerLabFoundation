//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityCapability+Help.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension DiversityCapability {

    /// Its statistics. Each id is `statistic.` and the value an option has for it.
    static let explains = [
        HelpTopic(
            id: "statistic.A", title: "A, the number of alleles",
            synonyms: ["number of alleles", "allelic richness", "allele count"],
            summary: "The number of different alleles seen at a locus.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It grows with the number of individuals genotyped, because more individuals show more of the
                rare alleles. To compare populations sampled unequally, ask for allelic richness at equal sample
                sizes, which is rarefaction.
                """),
            examples: ["Plot allelic richness by population", "Number of alleles by locus"],
            related: ["rarefaction", "statistic.Ae"]),
        HelpTopic(
            id: "statistic.A95", title: "A95, the number of common alleles",
            synonyms: ["common alleles"],
            summary: "The number of alleles at a locus with a frequency of at least 5%.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                Leaving out the rare alleles makes it depend less on sample size than the number of alleles
                does.
                """),
            examples: ["A95 by population"],
            related: ["statistic.A", "statistic.Ae"]),
        HelpTopic(
            id: "statistic.Ae", title: "Ae, the effective number of alleles",
            synonyms: ["Ae", "effective number of alleles", "effective alleles", "effective allele number"],
            summary: "The number of equally common alleles that would give the diversity seen: Ae = 1 / Σp², "
                + "where p are the frequencies of the alleles at a locus.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It runs from 1, when there is one allele, to the number of alleles, when all are equally common.
                Rare alleles add little to it, so it depends less on sample size than the number of alleles
                does.

                ## As a filter
                It does what a MAF filter does, using every allele: with two alleles, a MAF of 0.05 is an Ae of
                1.105.

                ## Not to be confused
                Ae isn’t Ne, the effective population size.
                """),
            examples: ["Estimate Ae", "Ae by population", "Plot Ae against latitude"]),
        HelpTopic(
            id: "statistic.Ho", title: "Ho, observed heterozygosity",
            synonyms: ["Ho", "observed heterozygosity"],
            summary: "The share of the individuals genotyped at a locus that have two different alleles there.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                Compare it with He, what random mating would give. F_IS is how far short it falls.
                """),
            examples: ["Ho by population", "Ho and He by locus"],
            related: ["statistic.He", "statistic.f_is"]),
        HelpTopic(
            id: "statistic.He", title: "He, expected heterozygosity",
            synonyms: ["He", "expected heterozygosity", "gene diversity"],
            summary: "The chance that two alleles drawn at random from a locus differ: He = 1 − Σp², where p "
                + "are the frequencies of the alleles.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It runs from 0, when there is one allele, toward 1 with many equally common ones. Two alleles
                give at most 0.5, so don’t compare SNPs with microsatellites. It isn’t corrected for sample
                size.
                """),
            examples: ["Plot He by population", "Plot He against latitude"],
            related: ["statistic.Ho", "statistic.Ae"]),
        HelpTopic(
            id: "statistic.Pe", title: "Pe, the polymorphic index",
            synonyms: ["Pe", "polymorphic index", "locus polymorphic index"],
            summary: "The sum over the alleles at a locus of p(1 − p), where p is the frequency of each.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                Since the frequencies add to 1, it is the same number as He.
                """),
            examples: ["Estimate Pe"],
            related: ["statistic.He"]),
        HelpTopic(
            id: "statistic.Sh", title: "Sh, Shannon’s index",
            synonyms: ["Shannon", "Shannon index", "Shannon diversity"],
            summary: "Shannon’s information index at a locus: −Σ p ln p, where p are the frequencies of the "
                + "alleles.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It is 0 with one allele and ln A with A equally common ones. Rare alleles count for more in it
                than they do in He.
                """),
            examples: ["Shannon diversity by population"],
            related: ["statistic.He"]),
        HelpTopic(
            id: "statistic.Pex", title: "Pex, the probability of exclusion",
            synonyms: ["Pex", "exclusion probability", "paternity exclusion"],
            summary: "The chance that a locus rules out a male who isn’t the father, when the mother’s "
                + "genotype is known (Jamieson & Taylor 1997).",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It rises with the number of alleles and how even their frequencies are. Loci with a high Pex are
                the ones to genotype for paternity.
                """),
            examples: ["Pex by locus"]),
        HelpTopic(
            id: "statistic.MAF", title: "MAF, the minor allele frequency",
            synonyms: ["MAF", "minor allele frequency", "minor allele"],
            summary: "The frequency of the second most common allele at a locus, from all adults.",
            passages: HelpTopic.Passage.list("""
                ## Reading it
                It runs from 0, when there is one allele, to 0.5. A rare allele says little about populations,
                and one adult can decide what it says, so loci with a MAF under 0.05 or 0.01 are often left out
                first.

                ## Ae instead
                With two alleles, Ae = 1 / (MAF² + (1 − MAF)²), so a MAF of 0.01 is an Ae of 1.020, 0.05 is
                1.105 and 0.1 is 1.220. With more alleles, MAF ignores all but two of them and Ae uses them all,
                so filter by Ae.
                """),
            examples: ["Plot MAF by locus", "Filter loci by MAF > 0.05", "MAF ~ Ae"],
            related: ["statistic.Ae"]),
    ]
}
