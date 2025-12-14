//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Vapor

struct CreateComment: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(Comment.schema)
            .id()
            .field("user_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .field("post_id", .uuid, .required, .references(Post.schema, "id", onDelete: .cascade))
            .field("parrentComment_id", .uuid, .references(Comment.schema, "id", onDelete: .cascade))
            .field("text", .string, .required)
            .field("created_at", .datetime, .sql(.default("now()")))
            .create()
    }
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(Comment.schema)
            .delete()
    }
}
