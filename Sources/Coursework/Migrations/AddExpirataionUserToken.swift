//
//  CreateUserTokens.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//


import Fluent
import Foundation

struct AddExpirataionUserToken: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(UserToken.schema)
            .field("expires_at", .datetime)
            .update()
    }
    
    func revert(on database: any Database) async throws {
        try await database.schema(UserToken.schema)
            .deleteField("expires_at")
            .delete()
    }
}
