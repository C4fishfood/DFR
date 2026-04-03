import SwiftUI

struct ProjectManagerView: View {
    @State private var projects: [Project] = []
    @State private var projectToEdit: Project? // Holds the project we want to edit
    @State private var showingAddSheet = false
    
    var body: some View {
        VStack {
            List {
                ForEach(projects) { project in
                    // Button Wrapper to make row tappable for editing
                    Button(action: {
                        projectToEdit = project
                    }) {
                        VStack(alignment: .leading) {
                            Text(project.number).font(.headline).foregroundColor(.blue)
                            Text(project.name).font(.body).foregroundColor(.primary)
                            Text(project.location).font(.caption).foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: deleteProject)
            }
            
            // Helper Text
            Text("Tap a project to edit • Swipe left to delete")
                .font(.caption)
                .foregroundColor(.gray)
                .padding(.top, 5)
            
            // Floating Add Button
            Button(action: { showingAddSheet = true }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add New Project")
                }
                .font(.headline)
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                .padding()
            }
        }
        .onAppear(perform: loadData)
        // Sheet for Adding NEW
        .sheet(isPresented: $showingAddSheet) {
            AddEditProjectView(projects: $projects, projectToEdit: nil)
        }
        // Sheet for EDITING existing (Triggered when projectToEdit is not nil)
        .sheet(item: $projectToEdit) { project in
            AddEditProjectView(projects: $projects, projectToEdit: project)
        }
    }
    
    func loadData() {
        projects = ReportFileManager.shared.loadProjects()
    }
    
    func deleteProject(at offsets: IndexSet) {
        projects.remove(atOffsets: offsets)
        ReportFileManager.shared.saveProjects(projects)
    }
}

// Shared View for Adding AND Editing
struct AddEditProjectView: View {
    @Binding var projects: [Project]
    var projectToEdit: Project? // If this is nil, we are Adding. If exists, we are Editing.
    
    @Environment(\.dismiss) var dismiss
    
    @State private var number = ""
    @State private var name = ""
    @State private var location = ""
    @State private var client = ""
    
    // Check if we are in "Edit Mode"
    var isEditing: Bool { projectToEdit != nil }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Project Details")) {
                    TextField("Project Number (ID)", text: $number)
                        // Disable editing ID if we are in edit mode (to prevent duplicates issues)
                        .disabled(isEditing)
                        .foregroundColor(isEditing ? .gray : .primary)
                    
                    TextField("Project Name", text: $name)
                    TextField("Location", text: $location)
                    TextField("Client", text: $client)
                }
                
                Button(isEditing ? "Update Project" : "Save Project") {
                    saveAndDismiss()
                }
                .disabled(number.isEmpty || name.isEmpty)
            }
            .navigationTitle(isEditing ? "Edit Project" : "New Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                // Pre-fill data if editing
                if let p = projectToEdit {
                    number = p.number
                    name = p.name
                    location = p.location
                    client = p.client
                }
            }
        }
    }
    
    func saveAndDismiss() {
        let newProject = Project(number: number, name: name, location: location, client: client)
        
        if let index = projects.firstIndex(where: { $0.number == newProject.number }) {
            // Update existing
            projects[index] = newProject
        } else {
            // Append new
            projects.append(newProject)
        }
        
        ReportFileManager.shared.saveProjects(projects)
        dismiss()
    }
}
