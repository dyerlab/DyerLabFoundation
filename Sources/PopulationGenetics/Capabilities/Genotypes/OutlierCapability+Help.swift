//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierCapability+Help.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension OutlierCapability {

    /// When to use it and what it assumes.
    static let guidance = """
        ## What it finds
        Suggestions. A locus under selection for different alleles in different places, or close to one, has a
        higher Fst than the rest. So can a neutral locus, by chance or because of the populations’ history. Look
        for other evidence before calling it selection.

        ## The two methods
        The chi-square method learns how much neutral loci vary from the loci themselves, leaving out the
        highest and lowest 5%. It needs at least 100 loci and finds only high Fst. The island model simulates
        neutral loci with the same Fst and sample sizes. It works with fewer loci and finds low Fst too, but
        takes every pair of populations to be equally related. With thousands of loci, finding low Fst takes
        more simulations, such as 2,000,000.

        ## When populations are related unequally
        Populations along a coast, or from two regions, make neutral loci vary more than the island model
        expects, so it suggests too many. In simulated populations that exchange migrants only with their
        neighbors, it suggested about 26 of 1,770 neutral loci, and the chi-square method about 2. A note says
        when the data look like this.

        ## Which loci are tested
        Those with two alleles, an expected heterozygosity of at least 0.1, and 5 or more adults genotyped in at
        least 90% of the populations. Each limit can be changed, as in “find outlier loci with 75% of
        populations genotyped”.

        ## The Fst it uses
        It is the variance in allele frequency among populations over p(1 − p), not corrected for sample size,
        so it is higher than θ. It is for comparing loci with one another.
        """
}
