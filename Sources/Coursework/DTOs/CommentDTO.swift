//
//  CommentDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Vapor

struct CommentOutputDTO: Content {
    let user: User
    let text: String
    let createdAt: Int
    let parent: [CommentOutputDTO]
}
