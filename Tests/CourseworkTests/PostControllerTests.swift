//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//

@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent


@Suite("PostController Tests", .serialized)
struct PostControllerTests {
    
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateUser())
            app.migrations.add(CreateBlock())
            app.migrations.add(CreatePost())
            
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
        let user = User(
            email: "user_\(UUID().uuidString)@test.com",
            passwordHash: try Bcrypt.hash("password"),
            nickname: "Nick_\(UUID().uuidString)",
            role: role
        )
        try await user.save(on: app.db)
        
        let token = try UserToken.generate(for: user)
        try await token.save(on: app.db)
        
        return (user, token.token)
    }
    
    @Test("Create Post - Success")
    func testCreatePost() async throws {
        try await withApp { app in
            let (_, token) = try await createAuthorizedUser(on: app)
            
            let dto = PostInputDTO(
                title: "My First Post",
                text: "Hello World",
                imageUrl: "https://example.com/img.jpg",
                tagIds: []
            )
            
            try await app.testing().test(.POST, "api/post", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let post = try? await Post.query(on: app.db).first()
                #expect(post != nil)
                #expect(post?.title == "My First Post")
            })
        }
    }
    
    @Test("Create Post - Hard Blocked User (Forbidden)")
    func testCreatePostBlocked() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let block = Block(
                userId: try user.requireID(),
                type: BlockType.hard.rawValue,
                reason: "Spam",
                description: "Test", initiator: "Admin",
                dueTo: Date().addingTimeInterval(3600)
            )
            try await block.save(on: app.db)
            
            let dto = PostInputDTO(
                title: "Spam Post",
                text: "...",
                imageUrl: "https://valid-url.com/img.jpg",
                tagIds: []
            )
            
            try await app.testing().test(.POST, "api/post", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
            })
        }
    }
    
    @Test("Get Post - Success")
    func testGetPost() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            
            let post = Post(user: user, title: "Get Me", text: "Content", imageUrl: "img", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            try await app.testing().test(.GET, "api/post/\(postId)", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let dto = try? res.content.decode(PostOutputDTO.self)
                #expect(dto?.id == postId)
                #expect(dto?.title == "Get Me")
            })
        }
    }
    
    @Test("Edit Post - Success (Owner)")
    func testEditPostOwner() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = Post(user: user, title: "Old Title", text: "Old Text", imageUrl: "old", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let updateDTO = PostInputDTO(title: "New Title", text: "New Text", imageUrl: "new", tagIds: [])
            
            try await app.testing().test(.PUT, "api/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(updateDTO)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let updatedPost = try? await Post.find(postId, on: app.db)
                #expect(updatedPost?.title == "New Title")
                #expect(updatedPost?.text == "New Text")
            })
        }
    }
    
    @Test("Edit Post - Forbidden (Not Owner)")
    func testEditPostNotOwner() async throws {
        try await withApp { app in
            let (owner, _) = try await createAuthorizedUser(on: app)
            let post = Post(user: owner, title: "Owner Post", text: "...", imageUrl: "...", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let (_, hackerToken) = try await createAuthorizedUser(on: app)
            
            let updateDTO = PostInputDTO(title: "Hacked", text: "...", imageUrl: "...", tagIds: [])
            
            try await app.testing().test(.PUT, "api/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: hackerToken)
                try req.content.encode(updateDTO)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
                
                let dbPost = try? await Post.find(postId, on: app.db)
                #expect(dbPost?.title == "Owner Post")
            })
        }
    }
    
    @Test("Delete Post - Success (Owner)")
    func testDeletePostOwner() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            let post = Post(user: user, title: "Delete Me", text: "...", imageUrl: "...", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            try await app.testing().test(.DELETE, "api/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let deleted = try? await Post.find(postId, on: app.db)
                #expect(deleted == nil)
            })
        }
    }
    
    @Test("Delete Post - Success (Admin)")
    func testDeletePostAdmin() async throws {
        try await withApp { app in
            let (owner, _) = try await createAuthorizedUser(on: app)
            let post = Post(user: owner, title: "Bad Content", text: "...", imageUrl: "...", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
            
            try await app.testing().test(.DELETE, "api/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: adminToken)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let deleted = try? await Post.find(postId, on: app.db)
                #expect(deleted == nil)
            })
        }
    }
}
