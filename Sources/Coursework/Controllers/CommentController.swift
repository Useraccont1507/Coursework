//
//  CommentController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//

import Vapor
import Fluent

struct CommentController {
    func getCommentsCount(req: Request) async throws -> CommentCountDTO {
        guard let postIdString = req.parameters.get("postId"),
              let postId = UUID(uuidString: postIdString) else {
            throw Abort(.badRequest, reason: "Invalid Post ID")
        }
        
        let count = try await Comment.query(on: req.db)
            .filter(\.$post.$id == postId)
            .count()
        
        return CommentCountDTO(count: count)
    }
    
    func createComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            let isBlocked = try await Block.query(on: db)
                .filter(\.$user.$id == userId)
                .filter(\.$dueTo > Date())
                .first() != nil
            
            if isBlocked {
                throw Abort(.forbidden, reason: "User is soft blocked")
            }
            
            try CommentInputDTO.validate(content: req)
            let input = try req.content.decode(CommentInputDTO.self)
            
            guard try await Post.find(input.postId, on: db) != nil else {
                throw Abort(.notFound, reason: "Post not found")
            }
            
            let comment = Comment(
                text: input.text,
                postId: input.postId,
                userId: userId,
                parentId: input.parentCommentId
            )
            
            try await comment.save(on: db)
            
            return Response(status: .ok)
        }
    }
    
    func getComments(req: Request) async throws -> PostCommentOutputDTO {
        guard let postIdString = req.parameters.get("postId"),
              let postId = UUID(uuidString: postIdString) else {
            throw Abort(.badRequest, reason: "Invalid Post ID")
        }
        
        let commentsPage = try await Comment.query(on: req.db)
            .filter(\.$post.$id == postId)
            .with(\.$user)
            .sort(\.$createdAt, .descending)
            .paginate(for: req)
        
        let commentDTOs = try commentsPage.items.map { try CommentOutputDTO(from: $0) }
        
        return PostCommentOutputDTO(
            comments: commentDTOs,
            metadata: commentsPage.metadata
        )
    }
    
    func editComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            let isBlocked = try await Block.query(on: db)
                .filter(\.$user.$id == userId)
                .filter(\.$dueTo > Date())
                .first() != nil
            
            if isBlocked { throw Abort(.forbidden, reason: "User is blocked") }
            
            guard let commentIdString = req.parameters.get("commentId"),
                  let commentId = UUID(uuidString: commentIdString) else {
                throw Abort(.badRequest, reason: "Invalid Comment ID")
            }
            
            guard let comment = try await Comment.find(commentId, on: db) else {
                throw Abort(.notFound, reason: "Comment not found")
            }
            
            guard comment.$user.id == userId else {
                throw Abort(.forbidden, reason: "You can only edit your own comments")
            }
            
            let input = try req.content.decode(EditCommentDTO.self)
            
            comment.text = input.text
            try await comment.save(on: db)
            
            return Response(status: .ok)
        }
    }
    
    func deleteComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            guard let commentIdString = req.parameters.get("commentId"),
                  let commentId = UUID(uuidString: commentIdString) else {
                throw Abort(.badRequest, reason: "Invalid Comment ID")
            }
            
            guard let comment = try await Comment.find(commentId, on: db) else {
                throw Abort(.notFound, reason: "Comment not found")
            }
            
            guard comment.$user.id == userId || user.role == "admin" else {
                throw Abort(.forbidden, reason: "Access denied")
            }
            
            try await comment.delete(on: db)
            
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
