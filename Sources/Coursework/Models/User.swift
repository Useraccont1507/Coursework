//
//  User.swift
//  Coursework
//
//  Created by Illia Verezei on 10.12.2025.
//

import Fluent
import Foundation

final class User: Model, @unchecked Sendable {
    static let schema = "users"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "email")
    var email: String
    
    @Field(key: "password_Hash")
    var passwordHash: String
    
    @Field(key: "nickname")
    var nickname: String
    
    @Field(key: "avatar_image_url")
    var avatarImageUrl: String?
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Field(key: "role")
    var role: String
    
    var roleRaw: UserRole {
        get { UserRole(rawValue: role) ?? .regular }
        set { role = newValue.rawValue }
    }
    
    init() { }
    
    init(
        id: UUID? = nil,
        email: String,
        passwordHash: String,
        nickname: String,
        avatarImageUrl: String? = nil,
        role: UserRole = .regular
    ) {
        self.id = id
        self.email = email
        self.passwordHash = passwordHash
        self.nickname = nickname
        self.avatarImageUrl = avatarImageUrl
        self.role = role.rawValue
    }
}

enum UserRole: String, Codable {
    case regular, admin
}

extension User {
    func toDTO() -> UserOutputDTO {
        UserOutputDTO (
            id: id ?? UUID(),
            email: email,
            nickname: nickname,
            avatarImageUrl: avatarImageUrl,
            role: role
        )
    }
}
