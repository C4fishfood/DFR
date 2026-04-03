import SwiftUI
import PhotosUI

// Wrapper to trigger the sheet reliably
struct PDFFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var currentReport = FieldReportData()
    
    var body: some View {
        VStack(spacing: 0) {
            // Top Tab Bar
            HStack(spacing: 0) {
                TopTabButton(title: "Entry", icon: "doc.text.fill", isSelected: selectedTab == 0) { selectedTab = 0 }
                TopTabButton(title: "History", icon: "clock.fill", isSelected: selectedTab == 1) { selectedTab = 1 }
                TopTabButton(title: "Projects", icon: "list.bullet.rectangle", isSelected: selectedTab == 2) { selectedTab = 2 }
            }
            .padding(.top, 50)
            .padding(.bottom, 10)
            .background(Color(UIColor.systemGroupedBackground))
            
            Divider()
            
            // Tab Switching Logic
            Group {
                switch selectedTab {
                case 0:
                    ReportGeneratorView(report: $currentReport, selectedTab: $selectedTab)
                case 1:
                    ReportHistoryView(currentReport: $currentReport, selectedTab: $selectedTab)
                case 2:
                    ProjectManagerView()
                default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(.all, edges: .top)
    }
}

struct TopTabButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: isSelected ? .bold : .regular))
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .regular))
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(isSelected ? .blue : .gray)
            .padding(.vertical, 8)
            .background(isSelected ? Color.white : Color.clear)
            .cornerRadius(8)
        }
        .padding(.horizontal, 4)
    }
}

struct ReportGeneratorView: View {
    @Binding var report: FieldReportData
    @Binding var selectedTab: Int
    @State private var projects: [Project] = []
    @State private var selectedProject: Project?
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var showSaveAlert = false
    
    // Controls the PDF Share Sheet
    @State private var pdfFile: PDFFile?
    @State private var isGenerating = false // Simple loading state
    
    var body: some View {
        Form {
            Section(header: Text("Project Details")) {
                Picker("Select Project", selection: $selectedProject) {
                    Text("Select a project...").tag(nil as Project?)
                    ForEach(projects, id: \.self) { project in
                        Text("\(project.number) - \(project.name)").tag(project as Project?)
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: selectedProject) { newProject in
                    if let p = newProject {
                        report.projectNumber = p.number
                        report.projectName = p.name
                        report.projectAddress = p.location
                        report.client = p.client
                    }
                }
                
                if !report.projectName.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(report.projectName).bold()
                        Text(report.projectAddress).font(.caption).foregroundColor(.gray)
                    }
                }
                
                TextField("Weather", text: $report.weather)
                
                DatePicker("Date & Time", selection: $report.date, displayedComponents: [.date, .hourAndMinute])
                    .onChange(of: report.date) { newDate in
                        report.time = newDate
                    }
            }
            
            Section(header: Text("Resources & Narrative")) {
                TextField("Personnel / Equipment", text: $report.personnelAndEquipment, axis: .vertical).lineLimit(3...6)
                TextField("Narrative / Observations", text: $report.narrative, axis: .vertical).lineLimit(5...20)
            }
            
            Section(header: Text("Photos")) {
                PhotosPicker(selection: $selectedItems, matching: .images, photoLibrary: .shared()) {
                    Label("Add Photos", systemImage: "photo")
                }
                .onChange(of: selectedItems) { newItems in
                    loadImages(from: newItems)
                }
                
                ForEach($report.images) { $img in
                    HStack {
                        if let uiImage = img.uiImage {
                            Image(uiImage: uiImage)
                                .resizable().scaledToFit().frame(width: 50, height: 50)
                        }
                        TextField("Annotation", text: $img.annotation)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .onDelete { indexSet in
                    report.images.remove(atOffsets: indexSet)
                }
            }
            
            Section {
                Button(action: saveDraft) {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("Save Draft (JSON)")
                    }
                    .frame(maxWidth: .infinity)
                }
                .foregroundColor(.green)
                
                Button(action: generateReport) {
                    HStack {
                        if isGenerating {
                            ProgressView()
                                .padding(.trailing, 5)
                        } else {
                            Image(systemName: "doc.text.fill")
                        }
                        Text(isGenerating ? "Generating..." : "Generate & Send PDF")
                    }
                    .frame(maxWidth: .infinity)
                }
                .foregroundColor(.blue)
                .disabled(isGenerating) // Prevent double clicking
                
                Button("Clear Form") {
                    report = FieldReportData()
                    selectedProject = nil
                }
                .frame(maxWidth: .infinity)
                .foregroundColor(.red)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    hideKeyboard()
                }
            }
        }
        .onAppear {
            ReportFileManager.shared.setupDirectories()
            projects = ReportFileManager.shared.loadProjects()
            
            if !report.projectNumber.isEmpty {
                selectedProject = projects.first(where: { $0.number == report.projectNumber })
            }
        }
        .sheet(item: $pdfFile) { file in
            ShareSheet(activityItems: [file.url])
        }
        .alert("Draft Saved", isPresented: $showSaveAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    func loadImages(from items: [PhotosPickerItem]) {
        Task {
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let original = UIImage(data: data),
                   let resized = original.resized(toWidth: 800) {
                    let annotated = AnnotatedImage(image: resized, annotation: "", number: report.images.count + 1)
                    report.images.append(annotated)
                }
            }
            selectedItems.removeAll()
        }
    }
    
    func saveDraft() {
        hideKeyboard() // Ensure keyboard is down
        _ = ReportFileManager.shared.saveReport(data: report)
        showSaveAlert = true
    }
    
    func generateReport() {
        // 1. Force keyboard to close to prevent UI conflict
        hideKeyboard()
        isGenerating = true
        
        // 2. Add a tiny delay to allow keyboard to dismiss and UI to settle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            
            // 3. Save Data
            _ = ReportFileManager.shared.saveReport(data: report)
            
            // 4. Create PDF
            let logo = ReportFileManager.shared.loadLogo()
            let creator = PDFCreator(report: report, logo: logo)
            let pdfData = creator.createPDF()
            
            // 5. Filename Logic
            let formatter = DateFormatter()
            formatter.dateFormat = "ddMMyyyy HHmm"
            let dateString = formatter.string(from: report.date)
            let safeProjectNum = report.projectNumber.replacingOccurrences(of: "/", with: "-")
            let fileName = "Geotech Field Report \(safeProjectNum) \(dateString)"
            
            let savedURL = ReportFileManager.shared.savePDF(pdfData: pdfData, fileName: fileName)
            
            // 6. Trigger Sheet
            pdfFile = PDFFile(url: savedURL)
            isGenerating = false
        }
    }
}

struct ReportHistoryView: View {
    @Binding var currentReport: FieldReportData
    @Binding var selectedTab: Int
    @State private var savedReports: [FieldReportData] = []
    
    var body: some View {
        List {
            ForEach(savedReports) { report in
                Button(action: {
                    currentReport = report
                    selectedTab = 0
                }) {
                    VStack(alignment: .leading) {
                        Text(report.title).font(.headline)
                        Text(report.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundColor(.gray)
                    }
                }
            }
            .onDelete(perform: deleteReport)
        }
        .onAppear {
            savedReports = ReportFileManager.shared.loadSavedReports()
        }
    }
    
    func deleteReport(at offsets: IndexSet) {
        for index in offsets {
            let report = savedReports[index]
            ReportFileManager.shared.deleteReport(report: report)
        }
        savedReports.remove(atOffsets: offsets)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

extension UIImage {
    func resized(toWidth width: CGFloat) -> UIImage? {
        let canvas = CGSize(width: width, height: CGFloat(ceil(width/size.width * size.height)))
        UIGraphicsBeginImageContextWithOptions(canvas, false, 1.0)
        draw(in: CGRect(origin: .zero, size: canvas))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage
    }
}
