//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FilterLociCapability+Help.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

public extension FilterLociCapability {

    /// When to use it and what it assumes.
    static let guidance = """
        ## Keep or remove
        “Filter loci by MAF > 0.05” keeps the loci that meet the condition, as in R. “Remove loci where theta is
        between 0.499 and 0.501” takes them out.

        ## MAF or Ae
        MAF is the usual filter, and with two alleles Ae says the same: a MAF of 0.01 is an Ae of 1.020, 0.05 is
        1.105 and 0.1 is 1.220. With more alleles, MAF looks only at the second most common, and Ae at all of
        them, so Ae is the better filter there.

        ## What it makes
        A new notebook in a file of its own. The one you started from doesn’t change.

        ## Filtering before looking for outliers
        Removing loci by θ removes the evidence that outliers are found from, so filter by MAF or sample size
        for that instead.
        """
}
