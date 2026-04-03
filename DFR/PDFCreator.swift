import UIKit
import PDFKit

class PDFCreator {
    let report: FieldReportData
    let logo: UIImage?
    
    // Layout Constants
    let pageWidth: Double = 595.2
    let pageHeight: Double = 841.8
    let margin: Double = 40.0
    
    init(report: FieldReportData, logo: UIImage?) {
        self.report = report
        self.logo = logo
    }
    
    func createPDF() -> Data {
        let format = UIGraphicsPDFRendererFormat()
        let metaData = [kCGPDFContextCreator: "Field Report App", kCGPDFContextAuthor: "User"]
        format.documentInfo = metaData as [String: Any]
        
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { (context) in
            context.beginPage()
            drawFooter()
            
            var cursorY = margin
            cursorY = drawHeader(cursorY: cursorY)
            cursorY = drawProjectTable(cursorY: cursorY)
            cursorY = drawSection(title: "Plant/Equipment/Crew", body: report.personnelAndEquipment, cursorY: cursorY)
            cursorY = drawSection(title: "Description of Work in Progress/Observations", body: report.narrative, cursorY: cursorY)
            
            if !report.images.isEmpty {
                drawPhotos(context: context, startY: cursorY)
            }
        }
        return data
    }
    
    // MARK: - Drawing Helpers
    
    func drawHeader(cursorY: Double) -> Double {
        if let logo = logo {
            let logoAspectRatio = logo.size.height / logo.size.width
            let logoWidth = 105.0
            let logoHeight = logoWidth * logoAspectRatio
            let logoRect = CGRect(x: margin, y: cursorY, width: logoWidth, height: logoHeight)
            logo.draw(in: logoRect)
        }
        
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 18),
            .foregroundColor: UIColor.darkGray
        ]
        
        // CHANGE 1: Moved Y from +10 to +30 (Adds blank line above title)
        let title = "GEOTECHNICAL SITE REPORT"
        title.draw(at: CGPoint(x: margin + 115, y: cursorY + 30), withAttributes: titleAttributes)
        
        // CHANGE 2: Reduced return value (Removes the gap below the title)
        // Previously +70, now +65. Even though text moved down, we keep the bottom tight.
        return cursorY + 65
    }
    
    func drawProjectTable(cursorY: Double) -> Double {
        let startY = cursorY
        let col1X = margin
        let col2X = pageWidth / 2 + 10
        
        // CHANGE 3: Reduced from 20.0 to 15.0 (25% reduction)
        let rowHeight = 15.0
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd/MM/yyyy"
        let timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short
        
        drawRow(key: "Project:", value: report.projectName, x: col1X, y: startY)
        drawRow(key: "Address:", value: report.projectAddress, x: col1X, y: startY + rowHeight)
        drawRow(key: "Proj No:", value: report.projectNumber, x: col1X, y: startY + rowHeight * 2)
        drawRow(key: "Client:", value: report.client, x: col1X, y: startY + rowHeight * 3)
        
        drawRow(key: "Date:", value: dateFormatter.string(from: report.date), x: col2X, y: startY)
        drawRow(key: "Time:", value: timeFormatter.string(from: report.time), x: col2X, y: startY + rowHeight)
        drawRow(key: "Weather:", value: report.weather, x: col2X, y: startY + rowHeight * 2)
        
        // Update return calculation based on new rowHeight
        return startY + (rowHeight * 5)
    }
    
    func drawRow(key: String, value: String, x: Double, y: Double) {
        let keyAttr: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 10)]
        let valAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10)]
        key.draw(at: CGPoint(x: x, y: y), withAttributes: keyAttr)
        value.draw(at: CGPoint(x: x + 60, y: y), withAttributes: valAttr)
    }
    
    func drawSection(title: String, body: String, cursorY: Double) -> Double {
        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 12),
            .backgroundColor: UIColor.lightGray.withAlphaComponent(0.3)
        ]
        title.draw(in: CGRect(x: margin, y: cursorY, width: pageWidth - (margin*2), height: 20), withAttributes: titleAttr)
        
        let bodyAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10)]
        let bodyWidth = pageWidth - (margin * 2)
        let textHeight = body.boundingRect(with: CGSize(width: bodyWidth, height: 1000), options: .usesLineFragmentOrigin, attributes: bodyAttr, context: nil).height
        
        let bodyRect = CGRect(x: margin, y: cursorY + 25, width: bodyWidth, height: textHeight + 10)
        body.draw(in: bodyRect, withAttributes: bodyAttr)
        
        return cursorY + 25 + textHeight + 20
    }
    
    func drawFooter() {
        let footerY = pageHeight - margin
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "dd/MM/yyyy"
        let attr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.gray]
        
        let leftText = "Project No: \(report.projectNumber)"
        leftText.draw(at: CGPoint(x: margin, y: footerY), withAttributes: attr)
        
        let rightText = dateFormatter.string(from: report.date)
        let rightSize = rightText.size(withAttributes: attr)
        rightText.draw(at: CGPoint(x: pageWidth - margin - rightSize.width, y: footerY), withAttributes: attr)
    }
    
    func drawPhotos(context: UIGraphicsPDFRendererContext, startY: Double) {
        let photoWidth = (pageWidth - (margin * 2) - 20) / 2
        let photoHeight = 150.0
        let rowHeight = photoHeight + 30.0
        var currentY = startY
        
        for (index, item) in report.images.enumerated() {
            guard let uiImage = item.uiImage else { continue }
            
            let isRightColumn = index % 2 != 0
            
            if !isRightColumn {
                if currentY + rowHeight > (pageHeight - margin - 20) {
                    context.beginPage()
                    drawFooter()
                    currentY = margin
                }
            }
            
            let xPos = isRightColumn ? margin + photoWidth + 20 : margin
            let targetRect = CGRect(x: xPos, y: currentY, width: photoWidth, height: photoHeight)
            
            context.cgContext.saveGState()
            let path = UIBezierPath(rect: targetRect)
            path.addClip()
            
            let widthRatio = targetRect.width / uiImage.size.width
            let heightRatio = targetRect.height / uiImage.size.height
            let scaleFactor = max(widthRatio, heightRatio)
            
            let scaledWidth = uiImage.size.width * scaleFactor
            let scaledHeight = uiImage.size.height * scaleFactor
            let imageX = targetRect.minX + (targetRect.width - scaledWidth) / 2
            let imageY = targetRect.minY + (targetRect.height - scaledHeight) / 2
            
            uiImage.draw(in: CGRect(x: imageX, y: imageY, width: scaledWidth, height: scaledHeight))
            context.cgContext.restoreGState()
            
            let textRect = CGRect(x: xPos + 5, y: currentY + photoHeight - 20, width: photoWidth - 10, height: 15)
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            let attr: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 9),
                .foregroundColor: UIColor.white,
                .backgroundColor: UIColor.black.withAlphaComponent(0.6),
                .paragraphStyle: style
            ]
            let label = "Fig \(item.number): \(item.annotation)"
            label.draw(in: textRect, withAttributes: attr)
            
            if isRightColumn || index == report.images.count - 1 {
                currentY += rowHeight
            }
        }
    }
}
