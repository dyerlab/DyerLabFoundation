//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GenotypeMatrix+Subset.swift
//  PopulationGenetics
//
//  A genotype matrix's individuals in part, such as the strata of one component of a population graph.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

extension GenotypeMatrix {

    /// The genotypes of some individuals, keeping every locus and its alleles' coding.
    ///
    /// - Parameter rows: Positions in ``individuals``, in the order wanted; one may be repeated.
    /// - Returns: The genotypes.
    public func subset(individuals rows: [Int]) -> GenotypeMatrix {
        GenotypeMatrix(individuals: rows.map { individuals[$0] }, loci: loci,
                       columns: columns.map { column -> any GenotypeColumn in
            if let biallelic = column as? BiallelicColumn {
                return BiallelicColumn(codebook: column.codebook, codes: rows.map { biallelic.code(at: $0) })
            }
            let pairs = rows.map { column.alleles(at: $0) ?? (0, 0) }
            return MultiallelicColumn(codebook: column.codebook, left: pairs.map(\.0), right: pairs.map(\.1))
        })
    }
}
