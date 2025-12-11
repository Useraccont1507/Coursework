//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 11.12.2025.
//

import Vapor

extension Validator where T == String {
    public static var nicknameValidator: Validator<T> {
        .init { input in
            let regex = #"^[A-Za-z0-9_-]{6,}$"#
            let isValid = input.range(
                of: regex,
                options: [.regularExpression]
            ) != nil
            
            return ValidatorResults.Nickname(isValid: isValid)
        }
    }
}

extension ValidatorResults {
    public struct Nickname: ValidatorResult {
        public var isFailure: Bool {
            !self.isValid
        }
        public let isValid: Bool
        public var successDescription: String? { "Nickname is valid" }
        public var failureDescription: String? { "Nickname must be at least 6 characters and contain only letters, numbers, _ or -" }
    }
}

extension Validator where T == String {
    public static var timestampValidator: Validator<T> {
        .init { input in
            if let value = Int(input), value >= 0 {
                return ValidatorResults.Timestamp(isValid: true)
            } else {
                return ValidatorResults.Timestamp(isValid: false)
            }
        }
    }
}

extension ValidatorResults {
    public struct Timestamp: ValidatorResult {
        public let isValid: Bool
        public var isFailure: Bool { !isValid }
        public var successDescription: String? { "Timestamp is valid" }
        public var failureDescription: String? { "Timestamp must be a non-negative integer" }
    }
}

