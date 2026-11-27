//
//  Item.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
