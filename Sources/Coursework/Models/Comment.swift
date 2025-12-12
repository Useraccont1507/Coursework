//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent

final class Comment: Model, @unchecked Sendable {
    static let schema = "comments"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "post_id")
    var post: Post
    
    @Parent(key: "user_id")
    var user: User
    
    @Parent(key: "parrentComment_id")
    var parrentComment: Comment
    
    @Field(key: "text")
    var text: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
}
