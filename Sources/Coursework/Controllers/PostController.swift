//
//  PostController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//

import Vapor
import Fluent

struct PostController {
    func getPost(req: Request) async throws -> PostOutputDTO {
        try await req.db.transaction { db in
            guard let postIdString = req.parameters.get("postID"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid post ID")
            }
            
            guard let post = try await Post.query(on: db)
                .filter(\.$id, .equal, postId)
                .with(\.$user)
                .first()
            else {
                throw Abort(.notFound, reason: "Post not found")
            }
            

            let totalLikes = try await PostLike.query(on: db)
                .filter(\.$post.$id, .equal, postId)
                .count()

            let totalComments = try await Comment.query(on: db)
                .filter(\.$post.$id, .equal, postId)
                .count()
            
            return PostOutputDTO(
                id: try post.requireID(),
                title: post.title,
                text: post.text,
                imageUrl: post.imageUrl,
                createdAt: TimestampConvertable.toTimestamp(post.createdAt!),
                totalLikes: totalLikes,
                totalComments: totalComments
            )
        }
    }
    
    func createPost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            let hardBlockExists = try await Block.query(on: db)
                .filter(\.$user.$id, .equal, userId)
                .filter(\.$dueTo, .greaterThan, Date())
                .first() != nil
            
            if hardBlockExists {
                throw Abort(.forbidden, reason: "User is hard blocked")
            }
            
            try PostInputDTO.validate(content: req)
            let data = try req.content.decode(PostInputDTO.self)
            
            let post = Post()
            post.$user.id = userId
            post.title = data.title
            post.text = data.text
            post.imageUrl = data.imageUrl
            post.createdAt = Date()
            
            try await post.save(on: db)
            
            return Response(status: .ok)
        }
    }
    
    func editPost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            let hardBlockExists = try await Block.query(on: db)
                .filter(\.$user.$id, .equal, userId)
                .filter(\.$dueTo, .greaterThan, Date())
                .first() != nil
            
            if hardBlockExists {
                throw Abort(.forbidden, reason: "User is hard blocked")
            }
            
            guard let postIdString = req.parameters.get("postID"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid post ID")
            }
            
            guard let post = try await Post.find(postId, on: db) else {
                throw Abort(.notFound, reason: "Post not found")
            }
            
            guard post.$user.id == userId else {
                throw Abort(.forbidden, reason: "You can only edit your own posts")
            }
            
            try PostInputDTO.validate(content: req)
            let data = try req.content.decode(PostInputDTO.self)
            
            post.title = data.title
            post.text = data.text
            post.imageUrl = data.imageUrl
            
            try await post.save(on: db)
            
            return Response(status: .ok)
        }
    }
    
    func deletePost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            guard let postIdString = req.parameters.get("postID"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid post ID")
            }
            
            guard let post = try await Post.find(postId, on: db) else {
                throw Abort(.notFound, reason: "Post not found")
            }
            
            guard post.$user.id == userId || user.role == "admin" else {
                throw Abort(.forbidden, reason: "You don't have permission to delete this post")
            }
            
            try await post.delete(on: db)
            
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
            throw Abort(.unauthorized, reason: "Invalid or expired token")
        }
        return validToken.user
    }
}
