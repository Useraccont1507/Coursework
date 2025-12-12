//
//  TagsDTO.swift
//  Coursework
//
//  Created by Illia Verezei on 12.12.2025.
//

import Vapor
import Fluent

struct TagsDTO {
    let tags: [TagDTO]
    let totalSteps: Int
}

struct TagDTO {
    let text: String
    let usage: Int
}
