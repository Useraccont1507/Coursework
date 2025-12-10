//
//  CreateUser.swift
//  Coursework
//
//  Created by Illia Verezei on 10.12.2025.
//

import Fluent
import Foundation

struct CreateUser: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(User.schema)
            .id()
            .field("email", .string, .required, .sql(.unique))
            .field("password_hash", .string, .required)
            .field("nickname", .string, .required, .sql(.unique))
            .field("avatar_image_url", .string, .required)
            .field("created_at", .date, .required, .sql(.default("now()")))
            .field("role", .string, .required, .sql(.default("regular")))
            .create()
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(User.schema)
            .delete()
    }
}
