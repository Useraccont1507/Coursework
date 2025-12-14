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
        let dto = try req.content.decode(UserRegisterDTO.self)
        if try await User.query(on: req.db)
            .filter(\.$email, .equal, dto.email)
            .first() != nil {
            throw Abort(.conflict, reason: "Email already exists")
        }
        try UserRegisterDTO.validate(content: req)
        
        let passwordHash = try Bcrypt.hash(dto.password)
        let user = User(
            email: dto.email,
            passwordHash: passwordHash,
            nickname: dto.nickname,
            role: dto.role ?? UserRole.regular.rawValue
        )
        
        try await user.save(on: req.db)
        
        let token = try UserToken.generate(for: user)
        try await token.save(on: req.db)
        
        return TokenDTO(token: token.token)
    }
    
    
    func authorize(req: Request) async throws -> TokenDTO {
        let dto = try req.content.decode(UserAuthDTO.self)
        guard let user = try await User.query(on: req.db)
            .filter(\.$email, .equal, dto.email)
            .first()
        else {
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }
        guard try Bcrypt.verify(dto.password, created: user.passwordHash) else {
            throw Abort(.unauthorized, reason: "Invalid credentials")
        }
        let hardBlockExists = try await Block.query(on: req.db)
            .filter(\.$user.$id, .equal, try user.requireID())
            .filter(\.$type, .equal, BlockType.hard.rawValue)
            .filter(\.$dueTo, .greaterThan, Date())
            .first() != nil
        
        if hardBlockExists {
            throw Abort(.forbidden, reason: "User is hard blocked")
        }
        
        let token = try UserToken.generate(for: user)
        try await token.save(on: req.db)
        
        return TokenDTO(token: token.token)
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
