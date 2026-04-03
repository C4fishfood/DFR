import Foundation
import UIKit
import SwiftUI

// 1. Project Structure (Hashable for Dropdown)
struct Project: Identifiable, Hashable, Codable {
    var id = UUID()
    var number: String
    var name: String
    var location: String
    var client: String
}

// 2. Image Structure
// We need a separate struct for JSON saving because UIImage isn't naturally Codable
struct AnnotatedImage: Identifiable, Codable {
    var id = UUID()
    var imageData: Data? // Raw data for saving
    var annotation: String
    var number: Int
    
    // Helper to get UI Image from raw data
    var uiImage: UIImage? {
        if let data = imageData {
            return UIImage(data: data)
        }
        return nil
    }
    
    // Init for creating from UI
    init(image: UIImage, annotation: String, number: Int) {
        self.imageData = image.jpegData(compressionQuality: 0.7) // Compress for saving
        self.annotation = annotation
        self.number = number
    }
    
    // Init for decoding
    init(id: UUID, imageData: Data?, annotation: String, number: Int) {
        self.id = id
        self.imageData = imageData
        self.annotation = annotation
        self.number = number
    }
}

// 3. Main Report Data
struct FieldReportData: Codable, Identifiable {
    var id = UUID() // Unique ID to track specific reports
    var projectNumber: String = ""
    var projectName: String = ""
    var projectAddress: String = ""
    var client: String = ""
    var date: Date = Date()
    var time: Date = Date()
    var weather: String = ""
    
    var personnelAndEquipment: String = ""
    var narrative: String = ""
    
    var images: [AnnotatedImage] = []
    
    // Helper title for the list view
    var title: String {
        return projectNumber.isEmpty ? "New Report" : "Report: \(projectNumber)"
    }
}
