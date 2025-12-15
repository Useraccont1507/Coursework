//
//  ProfileControllerTests.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


@testable import Coursework
import FluentSQLiteDriver
import VaporTesting
import Testing
import Fluent

@Suite("ProfileController Tests", .serialized)
struct ProfileControllerTests {
        private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            app.databases.use(.sqlite(.memory), as: .sqlite)
            
            app.migrations.add(CreateUser())
            app.migrations.add(CreateUserTokens())
            app.migrations.add(CreateBlock())
            app.migrations.add(CreatePost())
            app.migrations.add(CreatePostLike())
            app.migrations.add(CreateComment())
            app.migrations.add(CreateUserFollowers())
            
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
    
    private func createAuthorizedUser(on app: Application, nick: String) async throws -> (User, String) {
        let user = User(
            email: "\(nick)@test.com",
            passwordHash: try Bcrypt.hash("password"),
            nickname: nick,
            role: "regular"
        )
        try await user.save(on: app.db)
        let token = try UserToken.generate(for: user)
        try await token.save(on: app.db)
        return (user, token.token)
    }
        
    @Test("Get User Posts")
    func testGetUserPosts() async throws {
        try await withApp { app in
            let (user, _) = try await createAuthorizedUser(on: app, nick: "Poster")
            let userId = try user.requireID()
            
            for i in 1...3 {
                let post = try Post(user: user, title: "Post \(i)", imageUrl: "url", createdAt: Date())
                try await post.save(on: app.db)
            }
            
            try await app.testing().test(.GET, "api/users/\(userId)/posts", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let page = try? res.content.decode(Page<PostOutputDTO>.self)
                #expect(page?.items.count == 3)
                #expect(page?.items.first?.title != nil)
            })
        }
    }
    
    @Test("Get Followers (Who follows me)")
    func testGetFollowers() async throws {
        try await withApp { app in
            let (target, _) = try await createAuthorizedUser(on: app, nick: "Target")
            let targetId = try target.requireID()
            
            let (follower, _) = try await createAuthorizedUser(on: app, nick: "Fan")
            let followerId = try follower.requireID()
            
            let follow = UserFollowers(followerId: followerId, followedId: targetId)
            try await follow.save(on: app.db)
            
            try await app.testing().test(.GET, "api/users/\(targetId)/followers", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let page = try? res.content.decode(Page<UserOutputDTO>.self)
                #expect(page?.items.count == 1)
                #expect(page?.items.first?.nickname == "Fan")
            })
        }
    }
    
    @Test("Get Following (Who I follow)")
    func testGetFollowing() async throws {
        try await withApp { app in
            let (me, _) = try await createAuthorizedUser(on: app, nick: "Me")
            let myId = try me.requireID()
            
            let (idol, _) = try await createAuthorizedUser(on: app, nick: "Idol")
            let idolId = try idol.requireID()
            
            let follow = UserFollowers(followerId: myId, followedId: idolId)
            try await follow.save(on: app.db)
            
            try await app.testing().test(.GET, "api/users/\(myId)/following", afterResponse: { res async in
                #expect(res.status == .ok)
                
                let page = try? res.content.decode(Page<UserOutputDTO>.self)
                #expect(page?.items.count == 1)
                #expect(page?.items.first?.nickname == "Idol")
            })
        }
    }
    
    @Test("Get Profile - User Not Found")
    func testGetProfileNotFound() async throws {
        try await withApp { app in
            let fakeId = UUID()
            
            try await app.testing().test(.GET, "api/users/\(fakeId)/posts", afterResponse: { res async in
                #expect(res.status == .notFound)
            })
        }
    }
    
    @Test("Subscribe to user - success")
    func testSubscribe() async throws {
        try await withApp { app in
            let (author, authorToken) = try await createAuthorizedUser(on: app, nick: "Author")
            let authorId = try author.requireID()

            let (target, _) = try await createAuthorizedUser(on: app, nick: "Target")
            let targetId = try target.requireID()

            try await app.testing().test(
                .POST,
                "api/users/\(targetId)/subscribe",
                beforeRequest: { req in
                    req.headers.add(name: "token", value: authorToken)
                },
                afterResponse: { res async in
                    #expect(res.status == .ok)

                    let exists = try? await UserFollowers.query(on: app.db)
                        .filter(\.$follower.$id == authorId)
                        .filter(\.$followed.$id == targetId)
                        .first() != nil

                    #expect(exists == true)
                }
            )
        }
    }
    @Test("Subscribe twice - should fail")
    func testSubscribeTwice() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app, nick: "User")
            let userId = try user.requireID()

            let (target, _) = try await createAuthorizedUser(on: app, nick: "Target")
            let targetId = try target.requireID()

            let follow = UserFollowers(followerId: userId, followedId: targetId)
            try await follow.save(on: app.db)

            try await app.testing().test(
                .POST,
                "api/users/\(targetId)/subscribe",
                beforeRequest: { req in
                    req.headers.add(name: "token", value: token)
                },
                afterResponse: { res async in
                    #expect(res.status == .conflict || res.status == .badRequest)
                }
            )
        }
    }
    @Test("Cancel subscription - success")
    func testCancelSubscription() async throws {
        try await withApp { app in
            let (user, token) = try await createAuthorizedUser(on: app, nick: "User")
            let userId = try user.requireID()

            let (target, _) = try await createAuthorizedUser(on: app, nick: "Target")
            let targetId = try target.requireID()

            let follow = UserFollowers(followerId: userId, followedId: targetId)
            try await follow.save(on: app.db)

            try await app.testing().test(
                .POST,
                "api/users/\(targetId)/cancelSubscribtion",
                beforeRequest: { req in
                    req.headers.add(name: "token", value: token)
                },
                afterResponse: { res async in
                    #expect(res.status == .ok)

                    let exists = try? await UserFollowers.query(on: app.db)
                        .filter(\.$follower.$id == userId)
                        .filter(\.$followed.$id == targetId)
                        .first()

                    #expect(exists == nil)
                }
            )
        }
    }

}
