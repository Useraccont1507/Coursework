//
//  Post.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Fluent
import Foundation

final class Post: Model, @unchecked Sendable {
    static let schema = "posts"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "user_id")
    var user: User
    
    @Field(key: "title")
    var title: String
    
    @Field(key: "text")
    var text: String?
    
    @Field(key: "image_url")
    var imageUrl: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() {}
    
    init(id: UUID? = nil, user: User, title: String, text: String? = nil, imageUrl: String, createdAt: Date? = nil) {
        self.id = id
        self.user = user
        self.title = title
        self.text = text
        self.imageUrl = imageUrl
        self.createdAt = createdAt
    }
}

extension Post {
    func toDTO() -> PostOutputDTO {
        PostOutputDTO(
            id: id ?? UUID(),
            title: title,
            text: text,
            imageUrl: imageUrl,
            createdAt: TimestampConvertable.toTimestamp(createdAt ?? .now)
        )
    }
}
