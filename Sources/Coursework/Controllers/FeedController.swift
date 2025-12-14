//
//  FeedController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


import Vapor
import Fluent

struct FeedController {
    func getFeed(req: Request) async throws -> Page<PostOutputDTO> {
        try await req.db .transaction { db in
            let user = try await getUserFromToken(req: req, db: req.db)
            let myId = try user.requireID()
            
            let followingIds = try await UserFollowers.query(on: req.db)
                .filter(\.$follower.$id == myId)
                .all()
                .map { $0.$followed.id }
            
            if followingIds.isEmpty {
                return Page(items: [], metadata: .init(page: 1, per: 10, total: 0))
            }
            
            let posts = try await Post.query(on: req.db)
                .filter(\.$user.$id ~~ followingIds)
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
    
    private func getUserFromToken(req: Request, db: Database) async throws -> User {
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
