//
//  CommentControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("CommentController Tests", .serialized)
struct CommentControllerTests {
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            
            app.migrations.add(CreateUser())
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateBlock())
            app.migrations.add(CreatePost())
            app.migrations.add(CreateComment())
            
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
    
    // MARK: - Tests
    
    @Test("Create Comment - Success")
    func testCreateComment() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "Topic", text: "Text", imageUrl: "url", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let dto = CommentInputDTO(text: "Nice post!", postId: postId, parentCommentId: nil)
            
            try await app.testing().test(.POST, "api/comment", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                // Перевіряємо, чи записалось у базу
                let comment = try? await Comment.query(on: app.db).first()
                #expect(comment != nil)
                #expect(comment?.text == "Nice post!")
                #expect(comment?.$post.id == postId)
            })
        }
    }
    
    @Test("Create Comment - Hard Blocked (Forbidden)")
    func testCreateCommentBlocked() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let block = Block(
                userId: try user.requireID(),
                type: BlockType.soft.rawValue,
                reason: "Spam",
                description: "Block",
                initiator: "Admin",
                dueTo: Date().addingTimeInterval(3600)
            )
            try await block.save(on: app.db)
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let dto = CommentInputDTO(text: "Spam", postId: try post.requireID(), parentCommentId: nil)
            
            try await app.testing().test(.POST, "api/comment", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
            })
        }
    }
    
    @Test("Get Comments - Pagination")
    func testGetCommentsPagination() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            let post = try Post(user: user, title: "Topic", imageUrl: "url", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            let userId = try user.requireID()
            
            for i in 1...15 {
                let comment = Comment(text: "Comment \(i)", postId: postId, userId: userId)
                try await comment.save(on: app.db)
            }
            
            try await app.testing().test(.GET, "api/comment/\(postId)?page=1&per=10", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let output = try? res.content.decode(PostCommentOutputDTO.self)
                #expect(output?.comments.count == 10)
                #expect(output?.metadata.total == 15)
            })
            
            try await app.testing().test(.GET, "api/comment/\(postId)?page=2&per=10", afterResponse: { res async in
                #expect(res.status == .ok)
                let output = try? res.content.decode(PostCommentOutputDTO.self)
                #expect(output?.comments.count == 5)
            })
        }
    }
    
    @Test("Get Comments Count - Success")
    func testGetCommentsCount() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            let post = try Post(user: user, title: "Count Test", imageUrl: "url", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            let userId = try user.requireID()
            
            try await Comment(text: "1", postId: postId, userId: userId).save(on: app.db)
            try await Comment(text: "2", postId: postId, userId: userId).save(on: app.db)
            try await Comment(text: "3", postId: postId, userId: userId).save(on: app.db)
            
            try await app.testing().test(.GET, "api/comment/\(postId)/count", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let dto = try? res.content.decode(CommentCountDTO.self)
                #expect(dto?.count == 3)
            })
        }
    }
    
    @Test("Edit Comment - Success (Owner)")
    func testEditComment() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "Old Text", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            let updateData = ["text": "New Text"]
            
            try await app.testing().test(.PUT, "api/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(updateData)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let updated = try? await Comment.find(commentId, on: app.db)
                #expect(updated?.text == "New Text")
            })
        }
    }
    
    @Test("Edit Comment - Forbidden (Not Owner)")
    func testEditCommentForbidden() async throws {
        try await withApp { app in
            let (owner, _) = try await createAuthorizedUser(on: app)
            let (hacker, hackerToken) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: owner, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "Original", postId: try post.requireID(), userId: try owner.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            try await app.testing().test(.PUT, "api/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: hackerToken)
                try req.content.encode(["text": "Hacked"])
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
                
                let dbComment = try? await Comment.find(commentId, on: app.db)
                #expect(dbComment?.text == "Original")
            })
        }
    }
    
    @Test("Delete Comment - Success (Owner)")
    func testDeleteCommentOwner() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "Delete me", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            try await app.testing().test(.DELETE, "api/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let deleted = try? await Comment.find(commentId, on: app.db)
                #expect(deleted == nil)
            })
        }
    }
    
    @Test("Delete Comment - Success (Admin)")
    func testDeleteCommentAdmin() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            let (_, adminToken) = try await createAuthorizedUser(on: app, role: "admin")
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "Bad content", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            try await app.testing().test(.DELETE, "api/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: adminToken)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                let deleted = try? await Comment.find(commentId, on: app.db)
                #expect(deleted == nil)
            })
        }
    }
}
