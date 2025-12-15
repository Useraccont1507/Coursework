//
//  ReportControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("ReportController Tests", .serialized)
struct ReportControllerTests {
    
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            
            app.migrations.add(CreateUser())
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateBlock())
            app.migrations.add(CreatePost())
            app.migrations.add(CreateComment())
            app.migrations.add(CreateReport())
            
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
    
    
    @Test("Report Post - Success")
    func testReportPost() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "Bad content", imageUrl: "url", createdAt: Date())
            try await post.save(on: app.db)
            let postId = try post.requireID()
            
            let dto = ReportInputDTO(reason: "Spam content")
            
            try await app.testing().test(.POST, "api/report/post/\(postId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .created)
                
                // Перевірка в базі
                let report = try? await Report.query(on: app.db).first()
                #expect(report != nil)
                #expect(report?.$post.id == postId)
                #expect(report?.reason == "Spam content")
            })
        }
    }
    
    @Test("Report Comment - Success")
    func testReportComment() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let post = try Post(user: user, title: "T", imageUrl: "U", createdAt: Date())
            try await post.save(on: app.db)
            
            let comment = Comment(text: "Bad words", postId: try post.requireID(), userId: try user.requireID())
            try await comment.save(on: app.db)
            let commentId = try comment.requireID()
            
            let dto = ReportInputDTO(reason: "Insult")
            
            try await app.testing().test(.POST, "api/report/comment/\(commentId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .created)
                
                let report = try? await Report.query(on: app.db).first()
                #expect(report != nil)
                #expect(report?.$comment.id == commentId)
            })
        }
    }
    
    @Test("Report Post - Blocked User (Forbidden)")
    func testReportBlockedUser() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app)
            
            let block = Block(
                userId: try user.requireID(),
                type: BlockType.hard.rawValue,
                reason: "Ban",
                description: "Desc", initiator: "Admin",
                dueTo: Date().addingTimeInterval(3600)
            )
            try await block.save(on: app.db)
            
            let fakePostId = UUID()
            let dto = ReportInputDTO(reason: "Spam")
            
            try await app.testing().test(.POST, "api/report/post/\(fakePostId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .forbidden)
            })
        }
    }
    
    @Test("Report - Not Found")
    func testReportNotFound() async throws {
        try await withApp { app in
            let (_, token) = try await createAuthorizedUser(on: app)
            let fakeId = UUID()
            let dto = ReportInputDTO(reason: "Reason")
            
            try await app.testing().test(.POST, "api/report/post/\(fakeId)", beforeRequest: { req in
                req.headers.add(name: "token", value: token)
                try req.content.encode(dto)
            }, afterResponse: { res async in
                #expect(res.status == .notFound)
            })
        }
    }
    
    @Test("Get Reports - Pagination")
    func testGetReports() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app)
            let userId = try user.requireID()

            let post = try Post(
                user: user,
                title: "Post",
                imageUrl: "url",
                createdAt: Date()
            )
            try await post.save(on: app.db)
            let postId = try post.requireID()

            for i in 1...3 {
                let report = Report(
                    initiatorId: userId,
                    reason: "Reason \(i)",
                    postId: postId
                )
                try await report.save(on: app.db)
            }

            try await app.testing().test(
                .GET,
                "api/report?page=1&per=2",
                afterResponse: { res async in
                    #expect(res.status == .ok)

                    let page = try? res.content.decode(Page<ReportOutputDTO>.self)
                    #expect(page?.items.count == 2)
                    #expect(page?.metadata.total == 3)
                }
            )
        }
    }
}
