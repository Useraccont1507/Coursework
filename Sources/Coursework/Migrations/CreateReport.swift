//
//  CreateReport.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//

import Vapor
import Fluent

struct CreateReport: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(Report.schema)
            .id()
            .field("initiator_id", .uuid, .required, .references("users", "id", onDelete: .cascade))
            .field("post_id", .uuid, .references("posts", "id", onDelete: .cascade))
            .field("comment_id", .uuid, .references("comments", "id", onDelete: .cascade))
            .field("reason", .string, .required)
            .field("created_at", .datetime)
            .create()
    }
    func revert(on database: any Database) async throws {
        try await database.schema(Report.schema).delete()
    }
}
