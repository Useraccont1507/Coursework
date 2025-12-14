//
//  Report.swift
//  Coursework
//
//  Created by Illia Verezei on 15.12.2025.
//


import Fluent
import Vapor

final class Report: Model, @unchecked Sendable {
    static let schema = "reports"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "initiator_id")
    var initiator: User
    
    @OptionalParent(key: "post_id")
    var post: Post?
    
    @OptionalParent(key: "comment_id")
    var comment: Comment?
    
    @Field(key: "reason")
    var reason: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() {}
    
    init(initiatorId: UUID, reason: String, postId: UUID? = nil, commentId: UUID? = nil) {
        self.$initiator.id = initiatorId
        self.reason = reason
        self.$post.id = postId
        self.$comment.id = commentId
    }
}

