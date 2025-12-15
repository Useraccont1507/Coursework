//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//

import Fluent
import Foundation

struct CreateUserTokens: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(UserToken.schema)
            .id()
            .field("token", .string, .required, .sql(.unique))
            .field(
                "user_id",
                .uuid,
                .required,
                .references(
                    "users",
                    "id",
                    onDelete: .cascade
                ),
                .sql(.unique)
            )
            .field("expiration", .datetime)
            .create()
    }
    
    func revert(on database: any Database) async throws {
        try await database.schema(UserToken.schema)
            .delete()
    }
}
