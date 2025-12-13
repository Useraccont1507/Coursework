//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent
import PostgresNIO

struct CreatePostLike: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(PostLike.schema)
            .id()
            .field("post_id", .uuid, .required, .references(Post.schema, "id", onDelete: .cascade))
            .field("user_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .create()
        
        if let db = database as? (any PostgresDatabase) {
            try await db.sql().raw(
                """
                    ALTER TABLE "postLikes"
                    ADD CONSTRAINT likeCopy
                    CHECK (post_id <> user_id)
                """
            ).run()
        }
    }
    func revert(on database: any Database) async throws {
        try await database.schema(PostLike.schema)
            .delete()
    }
}
