//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 11.12.2025.
//

import Fluent
import Foundation

final class Block: Model, @unchecked Sendable {
    static let schema = "blocks"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "user_id")
    var user: User
    
    @Field(key: "type")
    var type: String
    
    var typeRaw: BlockType {
        get {
            BlockType(rawValue: type) ?? .soft
        }
        set {
            type = newValue.rawValue
        }
    }
    
    @Field(key: "reason")
    var reason: String
    
    @Field(key: "Description")
    var description: String
    
    @Field(key: "Initiator")
    var initiator: String
    
    @Timestamp(key: "due_to", on: .none)
    var dueTo: Date?
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() {}
    
    init(
        user: User,
        type: String,
        typeRaw: String,
        reason: String,
        description: String,
        initiator: String,
        dueTo: Date
    ) {
        self.user = user
        self.type = typeRaw
        self.type = typeRaw
        self.reason = reason
        self.description = description
        self.initiator = initiator
        self.dueTo = dueTo
    }
}

enum BlockType: String, Codable {
    case soft, hard
}

extension Block {
    func toDTO() -> BlockOutputDTO {
        BlockOutputDTO(
            id: id ?? UUID(),
            blockedUserId: user.id ?? UUID(),
            type: type,
            reason: reason,
            initiator: reason,
            description: description,
            dueTo: TimestampConvertable.toTimestamp(dueTo ?? .now),
            createdAt: TimestampConvertable.toTimestamp(createdAt ?? .now)
        )
    }
}
