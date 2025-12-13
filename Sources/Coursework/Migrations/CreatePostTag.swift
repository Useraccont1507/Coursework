//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Vapor
import PostgresNIO

struct CreatePostTag: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(PostTag.schema)
            .id()
            .field("post_id", .uuid, .required, .references(Post.schema, "id", onDelete: .cascade))
            .field("tag_id", .uuid, .required, .references(Tag.schema, "id", onDelete: .cascade))
            .create()
        
        if let db = database as? (any PostgresDatabase) {
            try await db.sql().raw(
                """
                    ALTER TABLE "post_tag"
                    ADD CONSTRAINT tagCopy
                    CHECK (post_id <> tag_id)
                """
            ).run()
        }
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(PostTag.schema)
            .delete()
    }
}
