//
//  CreatePost.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Foundation

struct CreatePost: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(Post.schema)
            .id()
            .field("user_id", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .field("title", .string, .required)
            .field("text", .string)
            .field("image_url", .string)
            .field("created_at", .date, .required, .sql(.default("now()")))
            .create()
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(Post.schema)
            .delete()
    }
}
