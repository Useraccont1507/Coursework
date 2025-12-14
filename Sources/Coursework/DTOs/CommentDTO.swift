//
//  CommentDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Vapor

struct EditCommentDTO: Content { let text: String }

struct CommentInputDTO: Content, Validatable {
    let text: String
    let postId: UUID
    let parentCommentId: UUID?
    
    static func validations(_ v: inout Validations) {
        v.add("text", as: String.self, is: .count(1...))
    }
}

struct CommentOutputDTO: Content {
    let id: UUID
    let text: String
    let author: UserOutputDTO
    let parentCommentId: UUID?
    let createdAt: Int
    
    init(from model: Comment) throws {
        self.id = try model.requireID()
        self.text = model.text
        self.author = model.user.toDTO()
        self.parentCommentId = model.$parentComment.id
        self.createdAt = TimestampConvertable.toTimestamp(model.createdAt ?? Date())
    }
}

struct PostCommentOutputDTO: Content {
    let comments: [CommentOutputDTO]
    let metadata: PageMetadata     
}

struct CommentCountDTO: Content {
    let count: Int
}
