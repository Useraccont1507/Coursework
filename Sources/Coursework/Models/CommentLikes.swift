//
//  PostLikes.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent

final class CommentLikes: Model, @unchecked Sendable {
    static let schema  = "comment_likes"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "comment_id")
    var comment: Comment
    
    @Parent(key: "user_id")
    var user: User
    
    init() {}
}
