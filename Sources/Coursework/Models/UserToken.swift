//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 13.12.2025.
//

import Fluent
import Foundation

final class UserToken: Model, @unchecked Sendable {
    static let schema: String = "user_token"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "user_id")
    var user: User
    
    @Field(key: "token")
    var token: String
    
    @Timestamp(key: "expiration", on: .none)
    var expiration: Date?
    
    init() {}
    
    init(token: String) {
        self.token = token
    }
}

extension UserToken {
    static func generate(for user: User) throws -> UserToken {
        let random = [UInt8].random(count: 32)
        let token = UserToken(token: random.base64)
        token.$user.id = try user.requireID()
        token.expiration = .now.addingTimeInterval(604800)
        return token
    }
}
