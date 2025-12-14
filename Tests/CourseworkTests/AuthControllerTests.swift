//
//  AuthControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//


@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("AuthController Tests", .serialized)
struct AuthControllerTests {
    
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateUser())
            app.migrations.add(CreateBlock())
            try routes(app)
            try await app.autoMigrate()
            try await test(app)
            try await app.autoRevert()
        } catch {
            try? await app.autoRevert()
            try await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }
    
    @Test("Register - Success")
    func testRegisterSuccess() async throws {
        try await withApp { app in
            let dto = UserRegisterDTO(email: "new@test.com", password: "password123", nickname: "NewUser", avatarImageUrl: nil, role: nil)
            
            try await app.testing().test(.POST, "api/auth/register", beforeRequest: { req in
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let token = try? res.content.decode(TokenDTO.self)
                #expect(token != nil)
            })
        }
    }
    
    @Test("Register - Duplicate Email Conflict")
    func testRegisterDuplicate() async throws {
        try await withApp { app in
            let hash = try Bcrypt.hash("pass")
            let user = User(email: "dup@test.com", passwordHash: hash, nickname: "Original", role: "regular")
            try await user.save(on: app.db)
            
            let dto = UserRegisterDTO(
                email: "dup@test.com",
                password: "12345678",
                nickname: "Copy",
                avatarImageUrl: nil,
                role: nil
            )
            
            try await app.testing().test(.POST, "api/auth/register", beforeRequest: { req in
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .conflict)
            })
        }
    }
    
    @Test("Authorize - Success")
    func testAuthorizeSuccess() async throws {
        try await withApp { app in
            let user = User(email: "login@test.com", passwordHash: try Bcrypt.hash("secret"), nickname: "LoginUser", role: "regular")
            try await user.save(on: app.db)
            
            let dto = UserAuthDTO(email: "login@test.com", password: "secret")
            
            try await app.testing().test(.POST, "api/auth/authorize", beforeRequest: { req in
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let token = try? res.content.decode(TokenDTO.self)
                #expect(token != nil)
            })
        }
    }
    
    @Test("Authorize - Hard Blocked User")
    func testAuthorizeBlocked() async throws {
        try await withApp { app in
            let user = User(email: "blocked@test.com", passwordHash: try Bcrypt.hash("secret"), nickname: "Blocked", role: "regular")
            try await user.save(on: app.db)
            
            let block = Block(userId: try user.requireID(), type: BlockType.hard.rawValue, reason: "Spam", description: "test", initiator: "Admin", dueTo: Date().addingTimeInterval(3600))
            try await block.save(on: app.db)
            
            let dto = UserAuthDTO(email: "blocked@test.com", password: "secret")
            
            try await app.testing().test(.POST, "api/auth/authorize", beforeRequest: { req in
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
            })
        }
    }
}
