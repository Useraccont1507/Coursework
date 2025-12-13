//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Foundation
import Fluent

final class PostTag: Model, @unchecked Sendable {
    static let schema = "post_tag"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "post_id")
    var post: Post
    
    @Parent(key: "tag_id")
    var tag: Tag
    
    init() {}
}
