//
//  File.swift
//  Coursework
//
//  Created by Illia Verezei on 11.12.2025.
//

import Foundation

struct TimestampConvertable {
    static func toTimestamp(_ date: Date) -> Int {
        Int(date.timeIntervalSince1970)
    }
    static func toDate(_ timestamp: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp))
    }
}
