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
            .field("follower", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .field("followed", .uuid, .required, .references(User.schema, "id", onDelete: .cascade))
            .unique(on: "follower", "followed")
            .constraint(.custom("""
                            CHECK (follower <> followed)
                        """)
            )
            .create()
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(UserFollowers.schema)
            .delete()
    }
}
