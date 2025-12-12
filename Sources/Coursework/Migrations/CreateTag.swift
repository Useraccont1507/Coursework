//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Foundation

struct CreateTag: AsyncMigration {
    func prepare(on database: any FluentKit.Database) async throws {
        try await database.schema(Tag.schema)
            .id()
            .field("text", .string, .required)
            .create()
    }
    
    func revert(on database: any FluentKit.Database) async throws {
        try await database.schema(Tag.schema)
            .delete()
    }
}
