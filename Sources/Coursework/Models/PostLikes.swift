//
//  PostLikes.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent

final class PostLike: Model, @unchecked Sendable {
    static let schema  = "post_likes"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "post_id")
    var post: Post
    
    @Parent(key: "user_id")
    var user: User
    
    init() {}
}
