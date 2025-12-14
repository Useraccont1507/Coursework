//
//  UserFollowers.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Foundation
import Fluent

final class UserFollowers: Model, @unchecked Sendable {
    static let schema = "user_followers"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "follower_id")
    var follower: User
    
    @Parent(key: "followed_id")
    var followed: User
    
    init() {}
    
    init(followerId: UUID, followedId: UUID) {
        self.$follower.id = followerId
        self.$followed.id = followedId
    }
}
