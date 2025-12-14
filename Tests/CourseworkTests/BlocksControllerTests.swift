//
//  BlocksControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//

@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("BlocksController Tests", .serialized)
struct BlocksControllerTests {
    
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
    
    private func createAuthorizedUser(on app: Application, role: String = "regular") async throws -> (User, String) {
        let user = User(email: "user_\(UUID().uuidString)@test.com", passwordHash: try Bcrypt.hash("password"), nickname: "Nick_\(UUID().uuidString)", role: role)
        try await user.save(on: app.db)
        
        let token = try UserToken.generate(for: user)
        try await token.save(on: app.db)
        
        return (user, token.token)
    }
    
    @Test("Admin Add Hard Block - Token deleted")
    func testAdminAddHardBlock() async throws {
        try await withApp { app in
            let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
            let (victim, _) = try await createAuthorizedUser(on: app)
            let victimId = try victim.requireID()
            
            let dto = BlockInputDTO(
                userId: victimId,
                type: BlockType.hard.rawValue,
                reason: "Bad behavior",
                initiator: "Admin",
                description: "Test",
                dueTo: Int(Date().addingTimeInterval(3600).timeIntervalSince1970)
            )
            
            try await app.testing().test(.POST, "api/blocks", beforeRequest: { req in
                req.headers.add(name: "token", value: adminToken)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let block = try? await Block.query(on: app.db)
                    .filter(\.$user.$id, .equal, victimId)
                    .first()
                #expect(block != nil)
                
                let tokens = try? await UserToken.query(on: app.db)
                    .filter(\.$user.$id, .equal, victimId)
                    .all()
                #expect(tokens?.isEmpty == true)
            })
        }
    }
    
    @Test("Regular User Cannot Add Block")
    func testRegularUserCannotAddBlock() async throws {
        try await withApp { app in
            let (_, token) = try await createAuthorizedUser(on: app)
            
            let dto = BlockInputDTO(userId: UUID(), type: BlockType.soft.rawValue, reason: "", initiator: "", description: "", dueTo: 0)
            
            try await app.testing().test(.POST, "api/blocks", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
            })
        }
    }
    
    @Test("Get Block Info")
    func testGetBlockInfo() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            let block = Block(userId: try user.requireID(), type: BlockType.soft.rawValue, reason: "reason", description: "description", initiator: "initiator", dueTo: Date().addingTimeInterval(1000))
            try await block.save(on: app.db)
            
            try await app.testing().test(.GET, "api/blocks", beforeRequest: { req in
                req.headers.add(name: "userId", value: try user.requireID().uuidString)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let dto = try? res.content.decode(BlockOutputDTO.self)
                #expect(dto?.block != nil)
            })
        }
    }
    @Test("Admin Edit Block - Change to Hard (Deletes Tokens)")
        func testAdminEditBlock() async throws {
            try await withApp { app in
                let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
                let (victim, _) = try await createAuthorizedUser(on: app)
                let victimId = try victim.requireID()
                
                let existingBlock = Block(
                    userId: victimId,
                    type: BlockType.soft.rawValue,
                    reason: "Initial reason",
                    description: "Initial desc",
                    initiator: "Admin",
                    dueTo: Date().addingTimeInterval(3600)
                )
                try await existingBlock.save(on: app.db)
                
                let updateDTO = BlockInputDTO(
                    userId: victimId,
                    type: BlockType.hard.rawValue,
                    reason: "Updated reason",
                    initiator: "Admin",
                    description: "Updated desc",
                    dueTo: Int(Date().addingTimeInterval(7200).timeIntervalSince1970)
                )
                
                try await app.testing().test(.PUT, "api/blocks", beforeRequest: { req in
                    req.headers.add(name: "token", value: adminToken)
                    try req.content.encode(updateDTO)
                }, afterResponse: { res async in
                    #expect(res.status == .ok)
                    
                    let updatedBlock = try? await Block.query(on: app.db)
                        .filter(\.$user.$id, .equal, victimId)
                        .first()
                    
                    #expect(updatedBlock?.reason == "Updated reason")
                    #expect(updatedBlock?.type == BlockType.hard.rawValue)
                    
                    let tokens = try? await UserToken.query(on: app.db)
                        .filter(\.$user.$id, .equal, victimId)
                        .all()
                    #expect(tokens?.isEmpty == true)
                })
            }
        }
        
        @Test("Admin Delete Block - Success")
        func testAdminDeleteBlock() async throws {
            try await withApp { app in
                let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
                let (victim, _) = try await createAuthorizedUser(on: app)
                let victimId = try victim.requireID()
                
                let block = Block(
                    userId: victimId,
                    type: BlockType.soft.rawValue,
                    reason: "To delete",
                    description: "desc",
                    initiator: "Admin",
                    dueTo: Date().addingTimeInterval(3600)
                )
                try await block.save(on: app.db)
                
                let deleteDTO = BlockInputDTO(
                    userId: victimId,
                    type: "soft",
                    reason: "",
                    initiator: "",
                    description: "",
                    dueTo: 0
                )
                
                try await app.testing().test(.DELETE, "api/blocks", beforeRequest: { req in
                    req.headers.add(name: "token", value: adminToken)
                    try req.content.encode(deleteDTO)
                }, afterResponse: { res async in
                    #expect(res.status == .ok)
                    
                    let fetchedBlock = try? await Block.query(on: app.db)
                        .filter(\.$user.$id, .equal, victimId)
                        .first()
                    #expect(fetchedBlock == nil)
                })
            }
        }
        
        @Test("Edit Block - Not Found Error")
        func testEditBlockNotFound() async throws {
            try await withApp { app in
                let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
                
                let (victim, _) = try await createAuthorizedUser(on: app)
                
                let dto = BlockInputDTO(
                    userId: try victim.requireID(),
                    type: "soft",
                    reason: "Update",
                    initiator: "Admin",
                    description: "Desc",
                    dueTo: 123456
                )
                
                try await app.testing().test(.PUT, "api/blocks", beforeRequest: { req in
                    req.headers.add(name: "token", value: adminToken)
                    try req.content.encode(dto)
                }, afterResponse: { res async in
                    #expect(res.status == .notFound)
                })
            }
        }
        
        @Test("Regular User Cannot Delete Block")
        func testRegularUserDeleteBlockFail() async throws {
            try await withApp { app in
                let (_, userToken) = try await createAuthorizedUser(on: app, role: "regular")
                
                let dto = BlockInputDTO(
                    userId: UUID(),
                    type: "soft",
                    reason: "",
                    initiator: "",
                    description: "",
                    dueTo: 0
                )
                
                try await app.testing().test(.DELETE, "api/blocks", beforeRequest: { req in
                    req.headers.add(name: "token", value: userToken)
                    try req.content.encode(dto)
                }, afterResponse: { res async in
                    #expect(res.status == .forbidden)
                })
            }
        }
}
