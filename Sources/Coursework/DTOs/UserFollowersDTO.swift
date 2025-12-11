//
//  UserFollowersDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Vapor

struct UserFollowersDTO: Content {
    let followers: [FollowerDTO]
    let totalFollowers: Int
    let totalPages: Int
}

struct FollowerDTO: Content {
    let userId: UUID
    let nickname: String
    let avatarImageUrl: String
}
