//
//  AuthController.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//

import Vapor
import Fluent

struct AuthController {
    func register(req: Request) async throws -> TokenDTO {
        try await req.db.transaction { db in
            try UserRegisterDTO.validate(content: req)
            let data = try req.content.decode(UserRegisterDTO.self)
            
            let userExists = try await User.query(on: db)
                .filter(\.$email, .equal, data.email)
                .first() != nil
            
            if userExists {
                throw Abort(.conflict, reason: "User with this email already exists")
            }
            
            let user = try data.toModel()
            try await user.save(on: db)
            
            return try await createNewToken(for: user, on: db)
        }
    }
    
    func authorize(req: Request) async throws -> TokenDTO {
        try await req.db.transaction { db in
            try UserAuthDTO.validate(content: req)
            let data = try req.content.decode(UserAuthDTO.self)
            
            let existingUser = try await User.query(on: db)
                .filter(\.$email, .equal, data.email)
                .first()
            
            guard let user = existingUser,
                  let userId = user.id,
                  try Bcrypt.verify(data.password, created: user.passwordHash) else {
                throw Abort(.unauthorized, reason: "Invalid email or password")
            }
            
            if let block = try await BlocksController().checkBlock(by: userId, db: db), block.typeRaw == .hard {
                throw Abort(.forbidden, reason: "User is blocked")
            }
            
            let existingToken = try await UserToken.query(on: db)
                .filter(\.$user.$id, .equal, userId)
                .first()
            
            if let token = existingToken,
               let validToken = try await validateOrDelete(token, on: db) {
                return TokenDTO(token: validToken.token)
            }
            
            return try await createNewToken(for: user, on: db)
        }
    }
    
    func authorizeWithToken(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let tokenInput = try req.content.decode(TokenDTO.self)
            
            let existingToken = try await UserToken.query(on: db)
                .filter(\.$token, .equal, tokenInput.token)
                .with(\.$user)
                .first()
            
            guard let token = existingToken else {
                throw Abort(.unauthorized, reason: "Token not found")
            }
            
            if let _ = try await validateOrDelete(token, on: db) {
                return Response(status: .ok)
            }
            
            let newTokenDTO = try await createNewToken(for: token.user, on: db)
            return try await newTokenDTO.encodeResponse(for: req)
        }
    }
    
    func validateOrDelete(_ token: UserToken, on db: any Database) async throws -> UserToken? {
        if let expiration = token.expiration, expiration > Date() {
            return token
        } else {
            try await token.delete(on: db)
            return nil
        }
    }
    
    private func createNewToken(for user: User, on db: any Database) async throws -> TokenDTO {
        let token = try UserToken.generate(for: user)
        try await token.save(on: db)
        return TokenDTO(token: token.token)
    }
}
