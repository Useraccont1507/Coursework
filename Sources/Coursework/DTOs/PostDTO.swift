//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent

struct PostInputDTO: Content {
    let title: String
    let text: String?
    let imageUrl: String
    let tags: [String]
    
    static func validations(_ v: inout Validations) {
        v.add("title", as: String.self, is: .count(1...))
        v.add("text", as: String.self, is: .count(1...))
        v.add("imageUrl", as: String.self, is: .url)
    }
}

struct PostOutputDTO: Content {
    let id: UUID
    let title: String
    let text: String?
    let imageUrl: String
    let createdAt: Int
    let totalLikes: Int
    let totalComments: Int
}

struct PostLikesOutputDTO: Content {
    let users: [UserOutputDTO]
    let totalPages: Int
}


struct PostCommentOutputDTO: Content {
    let comments: [PostOutputDTO]
    let totalPages: Int
}
