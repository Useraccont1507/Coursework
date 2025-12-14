//
//  LikeController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//

import Vapor
import Fluent

struct LikeController {
     func likePost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
                       
            guard let postIdString = req.parameters.get("postID"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid Post ID")
            }
            
            guard try await Post.find(postId, on: db) != nil else {
                throw Abort(.notFound, reason: "Post not found")
            }
            
            let existingLike = try await PostLike.query(on: db)
                .filter(\.$post.$id == postId)
                .filter(\.$user.$id == userId)
                .first()
            
            if existingLike != nil {
                return Response(status: .ok)
            }
            
            let like = PostLike()
            like.$post.id = postId
            like.$user.id = userId
            try await like.save(on: db)
            
            return Response(status: .created)
        }
    }
    
    func unlikePost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
                        
            guard let postIdString = req.parameters.get("postID"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid Post ID")
            }
            
            if let like = try await PostLike.query(on: db)
                .filter(\.$post.$id == postId)
                .filter(\.$user.$id == userId)
                .first() {
                try await like.delete(on: db)
            }
            
            return Response(status: .ok)
        }
    }
    
    func likeComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
                        
            guard let commentIdString = req.parameters.get("commentID"),
                  let commentId = UUID(uuidString: commentIdString) else {
                throw Abort(.badRequest, reason: "Invalid Comment ID")
            }
            
            guard try await Comment.find(commentId, on: db) != nil else {
                throw Abort(.notFound, reason: "Comment not found")
            }
            
            let existingLike = try await CommentLikes.query(on: db)
                .filter(\.$comment.$id == commentId)
                .filter(\.$user.$id == userId)
                .first()
            
            if existingLike != nil {
                return Response(status: .ok)
            }
            
            let like = CommentLikes()
            like.$comment.id = commentId
            like.$user.id = userId
            try await like.save(on: db)
            
            return Response(status: .created)
        }
    }
    
    func unlikeComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
                        
            guard let commentIdString = req.parameters.get("commentID"),
                  let commentId = UUID(uuidString: commentIdString) else {
                throw Abort(.badRequest, reason: "Invalid Comment ID")
            }
            
            if let like = try await CommentLikes.query(on: db)
                .filter(\.$comment.$id == commentId)
                .filter(\.$user.$id == userId)
                .first() {
                try await like.delete(on: db)
            }
            
            return Response(status: .ok)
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
            throw Abort(.unauthorized, reason: "Invalid or expired token")
        }
        return validToken.user
    }
}
