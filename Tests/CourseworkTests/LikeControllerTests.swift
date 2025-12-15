//
//  LikeControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("LikeController Tests", .serialized)
struct LikeControllerTests {
 
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            
            app.migrations.add(CreateUser())
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateBlock())
            app.migrations.add(CreatePost())
            app.migrations.add(CreateComment())
            app.migrations.add(CreatePostLike())
            app.migrations.add(CreateCommentLike())
            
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
    
    private func createAuthorizedUser(on app: Application) async throws -> (User, String) {
        let user = User(
            email: "user_\(UUID().uuidString)@test.com",
            passwordHash: try Bcrypt.hash("password"),
            nickname: "Nick_\(UUID().uuidString)",
            role: "regular"
        )
        try await user.save(on: app.db)
        let token = try UserToken.generate(for: user)
        try await token.save(on: app.db)
        return (user, token.token)
    }
        
    @Test("Like Post - Success")
    func testLikePost() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            try await app.testing().test(.POST, "api/likes/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .created)
                
                let like = try? await PostLike.query(on: app.db).first()
                #expect(like != nil)
                #expect(like?.$post.id == postId)
            })
        }
    }
    
    @Test("Unlike Post - Success")
    func testUnlikePost() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let like = PostLike()
            like.$post.id = postId
            like.$user.id = try user.requireID()
            try await like.save(on: app.db)
            
            try await app.testing().test(.DELETE, "api/likes/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let count = try? await PostLike.query(on: app.db).count()
                #expect(count == 0)
            })
        }
    }
    
    @Test("Like Comment - Success")
    func testLikeComment() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "C", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            try await app.testing().test(.POST, "api/likes/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .created)
                
                let like = try? await CommentLikes.query(on: app.db).first()
                #expect(like != nil)
            })
        }
    }
    
    @Test("Unlike Comment - Success")
    func testUnlikeComment() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "C", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            let like = CommentLikes()
            like.$comment.id = commentId
            like.$user.id = try user.requireID()
            try await like.save(on: app.db)
            
            try await app.testing().test(.DELETE, "api/likes/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
            }, afterResponse: { res async in
                #expect(res.status == .ok)
                
                let count = try? await CommentLikes.query(on: app.db).count()
                #expect(count == 0)
            })
        }
    }
}
