//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HelpRequestTests.swift
//  DyerlabLanguageTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabLanguage
import Testing

/// Telling a question about how something works from a request.
struct HelpRequestTests {

    /// Only a leading mark, or "help" alone, asks for help.
    @Test func aLeadingMarkAsksForHelp() {
        for (prompt, words) in [("?", ""), ("?help", "help"), ("? What is Ae", "What is Ae"), ("??Ae", "Ae"),
                                ("help", ""), ("Help!", "")] {
            #expect(HelpRequest(prompt)?.words == words, "\(prompt)")
        }
        for prompt in ["What is Ae?", "Are the populations different?", "help me plot He"] {
            #expect(HelpRequest(prompt) == nil, "\(prompt)")
        }
    }

    @Test func definitionsAreRecognized() {
        #expect(HelpRequest.isDefinition("What is a population graph?"))
        #expect(HelpRequest.isDefinition("how does a Mantel test work"))
        #expect(!HelpRequest.isDefinition("plot He by population"))
    }
}
