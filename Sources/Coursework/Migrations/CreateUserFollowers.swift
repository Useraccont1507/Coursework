//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Foundation
import PostgresNIO

struct CreateUserFollowers: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(UserFollowers.schema)
            .id()
            .field("follower_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .field("followed_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .unique(on: "follower_id", "followed_id")
            .create()
        
        
        if let db = database as? (any PostgresDatabase) {
            try await db.sql().raw(
                """
                    ALTER TABLE "UserFollowers"
                    ADD CONSTRAINT check_not_self_follow
                    CHECK (follower_id <> followed_id)
                """
            ).run()
        }
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(UserFollowers.schema)
            .delete()
    }
}
