//
//  BlocksController.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//

import Vapor
import Fluent

struct BlocksController {
    
    func getBlock(req: Request) async throws -> BlockOutputDTO {
        try await req.db.transaction { db in
            guard let userIdString = req.headers.first(name: "userId"),
                  let userId = UUID(uuidString: userIdString) else {
                throw Abort(.notFound, reason: "Can't find query item")
            }
            
            if let block = try await checkBlock(by: userId, db: db) {
                return BlockOutputDTO(block: block.toDTO())
            } else {
                return BlockOutputDTO(block: nil)
            }
        }
    }
    
    func addBlock(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let validToken = try await validateAdminToken(req: req, db: db)
            
            let data = try req.content.decode(BlockInputDTO.self)
            
            guard try await checkBlock(by: data.userId, db: db) == nil else {
                throw Abort(.conflict, reason: "User already has active block")
            }
            
            guard let userToBlock = try await User.find(data.userId, on: db) else {
                throw Abort(.notFound, reason: "Can't find user to block")
            }
            
            let block = data.toModel(user: userToBlock)
            try await block.save(on: db)
            
            // Якщо блок жорсткий — видаляємо токени
            if block.typeRaw == .hard {
                let deletedTokens = try await UserToken.query(on: db)
                    .filter(\.$user.$id, .equal, data.userId)
                    .delete()
                print("Deleted tokens count: \(deletedTokens)")
            }
            
            return Response(status: .ok)
        }
    }
    
    func editBlock(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let validToken = try await validateAdminToken(req: req, db: db)
            let data = try req.content.decode(BlockInputDTO.self)
            
            guard let block = try await checkBlock(by: data.userId, db: db) else {
                throw Abort(.notFound, reason: "User doesn't have active block")
            }
            
            block.type = data.type
            block.description = data.description
            block.reason = data.reason
            block.dueTo = TimestampConvertable.toDate(data.dueTo)
            block.initiator = data.initiator
            try await block.save(on: db)
            
            if block.typeRaw == .hard {
                let _ = try await UserToken.query(on: db)
                    .filter(\.$user.$id, .equal, data.userId)
                    .delete()
            }
            
            return Response(status: .ok)
        }
    }
    
    func deleteBlock(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let validToken = try await validateAdminToken(req: req, db: db)
            let data = try req.content.decode(BlockInputDTO.self)
            
            guard let block = try await checkBlock(by: data.userId, db: db) else {
                throw Abort(.notFound, reason: "User doesn't have active block")
            }
            
            try await block.delete(on: db)
            return Response(status: .ok)
        }
    }
    
    func checkBlock(by userId: UUID, db: any Database) async throws -> Block? {
        try await Block.query(on: db)
            .filter(\.$user.$id, .equal, userId)
            .filter(\.$dueTo, .greaterThan, Date())
            .with(\.$user)
            .first()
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
