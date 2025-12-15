//
//  ReportInputDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//

import Fluent
import Vapor

struct ReportInputDTO: Content, Validatable {
    let reason: String
    
    static func validations(_ v: inout Validations) {
        v.add("reason", as: String.self, is: .count(3...))
    }
}

struct ReportOutputDTO: Content {
    let reportId: UUID
    let reason: String
    let authorId: UUID
    let suspectId: UUID
    let createdAt: Bool
}
