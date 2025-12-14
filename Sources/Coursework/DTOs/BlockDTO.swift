//
//  BlockDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 11.12.2025.
//

import Fluent
import Vapor
import Foundation

struct BlockInputDTO: Content, Validatable {
    let userId: UUID
    let type: String
    let reason: String
    let initiator: String
    let description: String
    let dueTo: Int
    
    static func validations(_ v: inout Validations) {
        v.add("userId", as: UUID.self, is: .valid)
        v.add("type", as: String.self, is: .in(["soft", "hard"]))
        v.add("reason", as: String.self, is: .count(1...))
        v.add("initiator", as: String.self, is: .count(1...))
        v.add("dueTo", as: String.self, is: .timestampValidator)
    }
}

extension BlockInputDTO {
    func toModel(user: User) -> Block {
        Block(
            userId: try! user.requireID(),
            type: self.type,
            reason: self.reason,
            description: self.description,
            initiator: self.initiator,
            dueTo: .now
        )
    }
}

struct BlockOutputDTO: Content {
    let block: BlockDTO?
}

struct BlockDTO: Content {
    let id: UUID
    let blockedUserId: UUID
    let type: String
    let reason: String
    let initiator: String
    let description: String
    let dueTo: Int
    let createdAt: Int
}
