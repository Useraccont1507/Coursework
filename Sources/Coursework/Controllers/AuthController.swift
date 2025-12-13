//
//  AuthController.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//

import Vapor

struct AuthController {
    func register(req: Request) async throws -> TokenDTO {
        try await req.db.transaction { db in
            try UserRegisterDTO.validate(content: req)
            
            let data = try req.content.decode(UserRegisterDTO.self)
            
            let user = try data.toModel()
            
            try await user.save(on: db)
            
            let token = try UserToken.generate(for: user)
            
            try await token.save(on: db)
            
            return TokenDTO(token: token.token)
        }
    }
    
    func authorize(req: Request) async throws -> TokenDTO {
        try await req.db.transaction { db in
            try UserAuthDTO.validate(content: req)
            
            let data = try req.content.decode(UserAuthDTO.self)
            
            let existing = try await User.query(on: db)
                .filter(\.$email, .equal, data.email)
                .first()
            
            guard let existing, let existingId = existing.id, try Bcrypt.verify(data.password, created: existing.passwordHash) else {
                throw Abort(
                    .unauthorized,
                    reason: "Invalid email or password"
                )
            }
            
            let existingToken = try? await UserToken.query(on: db)
                .filter(\.$user.$id, .equal, existingId)
                .first()
            
            if let existingToken, let expiration = existingToken.expiration,
               expiration > .now {
                return TokenDTO(token: existingToken.token)
            } else {
                let token = try UserToken.generate(for: existing)
                try await token.save(on: db)
                return TokenDTO(token: token.token)
            }
        }
    }
}
