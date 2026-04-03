import Foundation
import UIKit

class ReportFileManager {
    static let shared = ReportFileManager()
    let fileManager = FileManager.default
    let csvFileName = "projects.csv"
    
    func getDocumentsDirectory() -> URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    func setupDirectories() {
        let settingsUrl = getDocumentsDirectory().appendingPathComponent("Settings")
        let reportsUrl = getDocumentsDirectory().appendingPathComponent("Reports")
        let savedDataUrl = getDocumentsDirectory().appendingPathComponent("SavedData")
        
        try? fileManager.createDirectory(at: settingsUrl, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: reportsUrl, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: savedDataUrl, withIntermediateDirectories: true)
    }
    
    func loadLogo() -> UIImage? {
        let settingsUrl = getDocumentsDirectory().appendingPathComponent("Settings")
        let extensions = ["png", "jpg", "jpeg", "PNG", "JPG"]
        for ext in extensions {
            let fileUrl = settingsUrl.appendingPathComponent("logo").appendingPathExtension(ext)
            if fileManager.fileExists(atPath: fileUrl.path) { return UIImage(contentsOfFile: fileUrl.path) }
        }
        return nil
    }
    
    // MARK: - CSV Project Management
    func loadProjects() -> [Project] {
        let url = getDocumentsDirectory().appendingPathComponent("Settings/\(csvFileName)")
        guard let content = try? String(contentsOf: url) else { return [] }
        
        var projects: [Project] = []
        let rows = content.components(separatedBy: "\n")
        for row in rows {
            let col = row.components(separatedBy: ",")
            if col.count >= 4 {
                let p = Project(number: col[0], name: col[1], location: col[2], client: col[3])
                if !p.number.isEmpty { projects.append(p) }
            }
        }
        return projects
    }
    
    func saveProjects(_ projects: [Project]) {
        var csvString = ""
        for p in projects {
            let line = "\(clean(p.number)),\(clean(p.name)),\(clean(p.location)),\(clean(p.client))\n"
            csvString.append(line)
        }
        let url = getDocumentsDirectory().appendingPathComponent("Settings/\(csvFileName)")
        try? csvString.write(to: url, atomically: true, encoding: .utf8)
    }
    
    private func clean(_ text: String) -> String {
        return text.replacingOccurrences(of: ",", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // MARK: - Report Management
    
    func saveReport(data: FieldReportData) -> URL? {
        let jsonFileName = "Data_\(data.id.uuidString).json"
        let jsonUrl = getDocumentsDirectory().appendingPathComponent("SavedData/\(jsonFileName)")
        
        do {
            let encoded = try JSONEncoder().encode(data)
            try encoded.write(to: jsonUrl)
            print("Saved JSON to: \(jsonUrl.path)")
        } catch {
            print("Failed to save JSON: \(error.localizedDescription)")
        }
        
        return jsonUrl
    }
    
    // UPDATED: Now uses the exact fileName you provide
    func savePDF(pdfData: Data, fileName: String) -> URL {
        let url = getDocumentsDirectory().appendingPathComponent("Reports/\(fileName).pdf")
        try? pdfData.write(to: url)
        return url
    }
    
    func loadSavedReports() -> [FieldReportData] {
        let url = getDocumentsDirectory().appendingPathComponent("SavedData")
        guard let files = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) else { return [] }
        
        var reports: [FieldReportData] = []
        
        for file in files {
            if file.pathExtension == "json", let data = try? Data(contentsOf: file) {
                if let decoded = try? JSONDecoder().decode(FieldReportData.self, from: data) {
                    reports.append(decoded)
                }
            }
        }
        return reports.sorted(by: { $0.date > $1.date })
    }
    
    func deleteReport(report: FieldReportData) {
        let jsonUrl = getDocumentsDirectory().appendingPathComponent("SavedData/Data_\(report.id.uuidString).json")
        try? fileManager.removeItem(at: jsonUrl)
    }
}
