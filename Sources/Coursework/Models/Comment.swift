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
    
    @OptionalParent(key: "parrentComment_id")
    var parentComment: Comment?
    
    @Field(key: "text")
    var text: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() {}
    
    init(id: UUID? = nil, text: String, postId: UUID, userId: UUID, parentId: UUID? = nil) {
        self.id = id
        self.text = text
        self.$post.id = postId
        self.$user.id = userId
        self.$parentComment.id = parentId
    }
}
