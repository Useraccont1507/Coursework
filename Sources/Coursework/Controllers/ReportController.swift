//
//  ReportController.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


import Vapor
import Fluent

struct ReportController {
    func getReports(req: Request) async throws -> Page<ReportOutputDTO> {
            let reports = try await Report.query(on: req.db)
                .with(\.$initiator)
                .with(\.$post) { $0.with(\.$user) }
                .with(\.$comment) { $0.with(\.$user) }
                .sort(\.$createdAt, .descending)
                .paginate(for: req)
        

            let items = try reports.items.map { report in
                let authorId = try report.initiator.requireID()

                let suspectId: UUID = {
                    if let post = report.post {
                        return try! post.user.requireID()
                    } else if let comment = report.comment {
                        return try! comment.user.requireID()
                    } else {
                        fatalError("Report has no target")
                    }
                }()

                return ReportOutputDTO(
                    reportId: try report.requireID(),
                    reason: report.reason,
                    authorId: authorId,
                    suspectId: suspectId,
                    createdAt: (Int(report.createdAt?.timeIntervalSince1970 ?? 0) != 0)
                )
            }

            return Page(items: items, metadata: reports.metadata)
        }
    
    func reportPost(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            try await checkHardBlock(userId: userId, db: db)
            
            guard let postIdString = req.parameters.get("postId"),
                  let postId = UUID(uuidString: postIdString) else {
                throw Abort(.badRequest, reason: "Invalid Post ID")
            }
            
            try ReportInputDTO.validate(content: req)
            let input = try req.content.decode(ReportInputDTO.self)
            
            guard try await Post.find(postId, on: db) != nil else {
                throw Abort(.notFound, reason: "Post not found")
            }
            
            let report = Report(initiatorId: userId, reason: input.reason, postId: postId, commentId: nil)
            try await report.save(on: db)
            
            return Response(status: .created)
        }
    }
    
    func reportComment(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let user = try await getUserFromToken(req: req, db: db)
            let userId = try user.requireID()
            
            try await checkHardBlock(userId: userId, db: db)
            
            guard let commentIdString = req.parameters.get("commentId"),
                  let commentId = UUID(uuidString: commentIdString) else {
                throw Abort(.badRequest, reason: "Invalid Comment ID")
            }
            
            try ReportInputDTO.validate(content: req)
            let input = try req.content.decode(ReportInputDTO.self)
            
            guard try await Comment.find(commentId, on: db) != nil else {
                throw Abort(.notFound, reason: "Comment not found")
            }
            
            let report = Report(initiatorId: userId, reason: input.reason, postId: nil, commentId: commentId)
            try await report.save(on: db)
            
            return Response(status: .created)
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
    
    private func checkHardBlock(userId: UUID, db: Database) async throws {
        let isBlocked = try await Block.query(on: db)
            .filter(\.$user.$id == userId)
            .filter(\.$type == BlockType.hard.rawValue)
            .filter(\.$dueTo > Date())
            .first() != nil
        if isBlocked { throw Abort(.forbidden, reason: "User is hard blocked") }
    }
    
    private func validateAdminToken(req: Request, db: Database) async throws -> UserToken {
        guard let tokenString = req.headers.first(name: "token"),
              let existingToken = try await UserToken.query(on: db)
                  .filter(\.$token, .equal, tokenString)
                  .with(\.$user)
                  .first(),
              let validToken = try await AuthController().validateOrDelete(existingToken, on: db)
        else {
            throw Abort(.unauthorized, reason: "Invalid or expired token")
        }
        
        guard validToken.user.role == UserRole.admin.rawValue else {
            throw Abort(.forbidden, reason: "Only admin can perform this action")
        }
        
        return validToken
    }
}
