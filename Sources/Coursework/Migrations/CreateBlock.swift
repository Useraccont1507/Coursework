//
//  CreateBlock.swift
//  Coursework
//
//  Created by Illia Verezei on 11.12.2025.
//

import Foundation
import Fluent

struct CreateBlock: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(Block.schema)
            .id()
            .field(
                "user_id",
                .uuid,
                .required,
                .references(
                    User.schema,
                    "id",
                    onDelete: .cascade
                ),
                .sql(.unique)
            )
            .field("description", .string)
            .field("type", .string, .required)
            .field("reason", .string, .required)
            .field("initiator", .string, .required)
            .field("due_to", .datetime, .required)
            .field("created_at", .datetime)
            .create()
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(Block.schema)
            .delete()
    }
}
