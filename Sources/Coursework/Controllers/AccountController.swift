//
//  AccountController.swift
//  Coursework
//
//  Created by Illia Verezei on 14.12.2025.
//

import Vapor
import Fluent

struct AccountController {
    
    func getAccount(req: Request) async throws -> UserOutputDTO {
        try await req.db.transaction { db in
            guard let tokenString = req.headers.first(name: "token"),
                  let existingToken = try await UserToken.query(on: db)
                      .filter(\.$token, .equal, tokenString)
                      .with(\.$user)
                      .first(),
                  let token = try await AuthController().validateOrDelete(existingToken, on: db)
             else {
                throw Abort(.unauthorized, reason: "Missing Authorization token")
            }
            
            return token.user.toDTO()
        }
    }
    
    func resetPassword(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            guard let tokenString = req.headers.first(name: "token"),
                  let existingToken = try await UserToken.query(on: db)
                      .filter(\.$token, .equal, tokenString)
                      .with(\.$user)
                      .first(),
                  let token = try await AuthController().validateOrDelete(existingToken, on: db)
             else {
                throw Abort(.unauthorized, reason: "Missing Authorization token")
            }
            
            let data = try req.content.decode(ResetPasswordDTO.self)
            
            if try Bcrypt.verify(data.password, created: token.user.passwordHash) {
                throw Abort(.conflict, reason: "New password is the same as the old one")
            }
            
            // Хеш нового пароля
            token.user.passwordHash = try Bcrypt.hash(data.password)
            try await token.user.save(on: db)
            
            // Видаляємо всі токени користувача після зміни пароля
            try await UserToken.query(on: db)
                .filter(\.$user.$id, .equal, token.user.requireID())
                .delete()
            
            return Response(status: .ok)
        }
    }
    
    func resetNickname(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            let input = try req.content.decode(ResetNicknameDTO.self)
            
            guard let tokenString = req.headers.first(name: "token"),
                  let existingToken = try await UserToken.query(on: db)
                      .filter(\.$token, .equal, tokenString)
                      .with(\.$user)
                      .first(),
                  let validToken = try await AuthController().validateOrDelete(existingToken, on: db)
            else {
                throw Abort(.unauthorized, reason: "Invalid or expired token")
            }
            
            let userId = try validToken.user.requireID()
            let nicknameTaken = try await User.query(on: db)
                .filter(\.$nickname, .equal, input.nickname)
                .filter(\.$id, .notEqual, userId)
                .first() != nil
            
            if nicknameTaken {
                throw Abort(.conflict, reason: "Nickname '\(input.nickname)' is already taken")
            }
            
            validToken.user.nickname = input.nickname
            try await validToken.user.save(on: db)
            
            return Response(status: .ok)
        }
    }
    
    func deleteAccount(req: Request) async throws -> Response {
        try await req.db.transaction { db in
            guard let tokenString = req.headers.first(name: "token"),
                  let existingToken = try await UserToken.query(on: db)
                      .filter(\.$token, .equal, tokenString)
                      .with(\.$user)
                      .first(),
                  let validToken = try await AuthController().validateOrDelete(existingToken, on: db)
            else {
                throw Abort(.unauthorized, reason: "Invalid or expired token")
            }
            
            guard let userId = validToken.user.id else {
                throw Abort(.unauthorized)
            }
            
            try await User.query(on: db)
                .filter(\.$id, .equal, userId)
                .delete()
            
            return Response(status: .ok)
        }
    }
}
