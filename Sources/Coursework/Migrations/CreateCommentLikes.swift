//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//

import Fluent
import Vapor
import PostgresNIO

struct CreateCommentLike: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(CommentLikes.schema)
            .id()
            .field("comment_id", .uuid, .required, .references(Comment.schema, "id", onDelete: .cascade))
            .field("user_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .create()
        
        if let db = database as? (any PostgresDatabase) {
            try await db.sql().raw(
                """
                    ALTER TABLE "commentLikes"
                    ADD CONSTRAINT likeCopy
                    CHECK (comment_id <> user_id)
                """
            ).run()
        }
    }
    func revert(on database: any Database) async throws {
        try await database.schema(CommentLikes.schema)
            .delete()
    }
}
