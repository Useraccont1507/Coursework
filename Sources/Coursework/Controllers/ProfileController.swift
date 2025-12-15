//
//  ProfileController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


import Vapor
import Fluent

struct ProfileController {
    func getUserPosts(req: Request) async throws -> Page<PostOutputDTO> {
        try await req.db.transaction { db in
            guard let targetUserIdString = req.parameters.get("userId"),
                  let targetUserId = UUID(uuidString: targetUserIdString) else {
                throw Abort(.badRequest, reason: "Invalid User ID")
            }
            
            guard try await User.find(targetUserId, on: db) != nil else {
                throw Abort(.notFound, reason: "User not found")
            }
            
            let posts = try await Post.query(on: db)
                .filter(\.$user.$id, .equal, targetUserId)
                .with(\.$user)
                .sort(\.$createdAt, .descending)
                .paginate(for: req)
            
            var output: [PostOutputDTO] = []
            
            for post in posts.items {
                let postId = try post.requireID()

                let totalLikes = try await PostLike.query(on: db)
                    .filter(\.$post.$id, .equal, postId)
                    .count()

                let totalComments = try await Comment.query(on: db)
                    .filter(\.$post.$id, .equal, postId)
                    .count()

                output.append(
                    PostOutputDTO(
                        id: postId,
                        title: post.title,
                        text: post.text,
                        imageUrl: post.imageUrl,
                        createdAt: TimestampConvertable.toTimestamp(post.createdAt!),
                        totalLikes: totalLikes,
                        totalComments: totalComments
                    )
                )
            }
            return Page(items: output, metadata: posts.metadata)
        }
    }
    
    func getFollowers(req: Request) async throws -> Page<UserOutputDTO> {
        guard let targetUserId = req.parameters.get("userId", as: UUID.self) else {
            throw Abort(.badRequest)
        }

        let followers = try await UserFollowers.query(on: req.db)
            .filter(\.$followed.$id == targetUserId)
            .with(\.$follower)
            .paginate(for: req)

        return Page(
            items: followers.items.map { $0.follower.toDTO() },
            metadata: followers.metadata
        )
    }

    
    func getFollowing(req: Request) async throws -> Page<UserOutputDTO> {
        guard let targetUserId = req.parameters.get("userId", as: UUID.self) else {
            throw Abort(.badRequest)
        }

        let following = try await UserFollowers.query(on: req.db)
            .filter(\.$follower.$id == targetUserId)
            .with(\.$followed)
            .paginate(for: req)

        return Page(
            items: following.items.map { $0.followed.toDTO() },
            metadata: following.metadata
        )
    }
    
    func subscribe(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            guard let targetUserId = req.parameters.get("userId", as: UUID.self) else {
                throw Abort(.badRequest)
            }
            guard userId != targetUserId else {
                throw Abort(.badRequest, reason: "Cannot follow yourself")
            }
            let exists = try await UserFollowers.query(on: db)
                .filter(\.$follower.$id == userId)
                .filter(\.$followed.$id == targetUserId)
                .first()

            guard exists == nil else {
                throw Abort(.conflict)
            }
            
            try await UserFollowers(followerId: userId, followedId: targetUserId).save(on: db)
            return Response(status: .ok)
        }
    }
    
    func cancelSubscribtion(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            guard let targetUserId = req.parameters.get("userId", as: UUID.self) else {
                throw Abort(.badRequest)
            }
            
            let subscription = try await UserFollowers.query(on: db)
                .filter(\.$follower.$id, .equal, userId)
                .filter(\.$followed.$id, .equal, targetUserId)
                .first()
            
            try await subscription?.delete(on: db)
            return Response(status: .ok)
        }
    }
    
    private func getUserFromToken(req: Request, db: any Database) async throws -> User {
        guard let tokenString = req.headers.first(name: "token"),
              let existingToken = try await UserToken.query(on: db)
                  .filter(\.$token, .equal, tokenString)
                  .with(\.$user)
                  .first(),
              let validToken = try await AuthController().validateOrDelete(existingToken, on: db)
        else {
            throw Abort(.unauthorized)
        }
        return validToken.user
    }
}
