//
//  Tag.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Foundation
import Fluent

final class Tag: Model, @unchecked Sendable {
    static let schema = "tag"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "text")
    var text: String
    
    init() {}
}
