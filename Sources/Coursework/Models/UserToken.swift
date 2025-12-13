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
    var userId: User
    
    @Field(key: "token")
    var token: String
    
    init() {}
}
