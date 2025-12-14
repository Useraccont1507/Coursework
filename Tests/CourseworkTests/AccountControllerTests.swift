//
//  AccountControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//

@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("AccountController Tests", .serialized)
struct AccountControllerTests {
    
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateUser())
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
    
    private func createAuthorizedUser(on app: Application, role: String = "regular") async throws -> (User, String) {
        let user = User(email: "user_\(UUID().uuidString)@test.com", passwordHash: try Bcrypt.hash("password"), nickname: "Nick_\(UUID().uuidString)", role: role)
        try await user.save(on: app.db)
        
        let token = try UserToken.generate(for: user)
        try await token.save(on: app.db)
        
        return (user, token.token)
    }
    
    @Test("Get Account Info")
    func testGetAccount() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            try await app.testing().test(.GET, "api/account", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let dto = try? res.content.decode(UserOutputDTO.self)
                #expect(dto?.email == user.email)
            })
        }
    }
    
    @Test("Reset Nickname - Success")
    func testResetNicknameSuccess() async throws {
        try await withApp { app in
            let (_, token) = try await createAuthorizedUser(on: app)
            let dto = ResetNicknameDTO(nickname: "NewCoolNick")
            
            try await app.testing().test(.PUT, "api/account/resetNickname", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
            })
        }
    }
    
    @Test("Reset Password - Conflict if same as old")
    func testResetPasswordConflict() async throws {
        try await withApp { app in
            let (_, token) = try await createAuthorizedUser(on: app)
            let dto = ResetPasswordDTO(password: "password")
            
            try await app.testing().test(.PUT, "api/account/resetPassword", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .conflict)
            })
        }
    }
    
    @Test("Delete Account")
    func testDeleteAccount() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            let userId = try user.requireID()
            
            try await app.testing().test(.DELETE, "api/account", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let deletedUser = try? await User.find(userId, on: app.db)
                #expect(deletedUser == nil)
            })
        }
    }
}
