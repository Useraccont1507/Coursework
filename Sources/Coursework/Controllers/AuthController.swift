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
}
