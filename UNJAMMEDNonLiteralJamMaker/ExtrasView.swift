import SwiftUI
import UniformTypeIdentifiers

struct ExtrasView: View {

    // MARK: Note Model & Presets
    struct Note: Identifiable, Codable, Equatable {
        let id: UUID
        var title: String
        var body: String
        var created: Date
    }

    struct Preset: Identifiable, Codable {
        let id = UUID()
        var name: String
        var density: Double
        var tone: Double
        var textureScore: Double
    }

    // MARK: State
    @State private var notes: [Note] = [
        Note(id: UUID(), title: "First Jar Idea", body: "Use Bloom + Whisper for a faint summer jam.", created: Date())
    ]
    @State private var selectedNoteID: UUID?
    @State private var editingTitle: String = ""
    @State private var editingBody: String = ""
    @State private var showExporter: Bool = false
    @State private var showImporter: Bool = false

    @State private var presets: [Preset] = [
        Preset(name: "Velvet", density: 0.78, tone: 0.34, textureScore: 0.86),
        Preset(name: "Glass", density: 0.42, tone: 0.66, textureScore: 0.48)
    ]

    // undo/redo stacks for note edits
    @State private var undoStack: [[Note]] = []
    @State private var redoStack: [[Note]] = []

    // preview pulse hook
    @State private var previewPulse = false

    var body: some View {
        VStack(spacing: 18) {
            ScrollView(.horizontal) {
                HStack {
                    Text("Extras")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    HStack(spacing: 10) {
                        Button(action: undo) {
                            Image(systemName: "arrow.uturn.left").foregroundColor(.white)
                        }
                        Button(action: redo) {
                            Image(systemName: "arrow.uturn.right").foregroundColor(.white)
                        }
                    }
                }
                
                HStack(spacing: 16) {
                    // Left column: note list + import/export
                    VStack(spacing: 12) {
                        HStack {
                            Text("Notes").foregroundColor(.white).bold()
                            Spacer()
                            Button(action: newNote) {
                                Image(systemName: "plus.circle.fill").font(.title2).foregroundColor(.white)
                            }
                        }
                        
                        ScrollView {
                            VStack(spacing: 10) {
                                ForEach(notes) { note in
                                    Button(action: { select(note) }) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(note.title).foregroundColor(.white)
                                                Text(note.created, style: .date).foregroundColor(.white.opacity(0.45)).font(.caption)
                                            }
                                            Spacer()
                                            if selectedNoteID == note.id {
                                                Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
                                            }
                                        }
                                        .padding(12)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(selectedNoteID == note.id ? 0.06 : 0.03)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .frame(maxHeight: 260)
                        
                        HStack(spacing: 12) {
                            Button(action: { showExporter = true }) {
                                Label("Export Notes", systemImage: "square.and.arrow.up")
                                    .padding(8)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.03)))
                            }
                            Button(action: { showImporter = true }) {
                                Label("Import", systemImage: "tray.and.arrow.down")
                                    .padding(8)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.03)))
                            }
                        }
                        
                        Divider().background(Color.white.opacity(0.08))
                        
                        // Presets
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Presets").foregroundColor(.white).bold()
                            ForEach(presets) { p in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(p.name).foregroundColor(.white)
                                        Text("Density \(Int(p.density * 100))% • Tone \(Int(p.tone * 100))%")
                                            .font(.caption).foregroundColor(.white.opacity(0.65))
                                    }
                                    Spacer()
                                    Button(action: { applyPreset(p) }) {
                                        Text("Apply").font(.caption).padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                                    }
                                }
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.02)))
                            }
                        }
                    }
                    .frame(minWidth: 320)
                    .padding()
                    
                    // Right column: editor + utilities
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Editor").foregroundColor(.white).bold()
                            Spacer()
                            if selectedNoteID != nil {
                                Button(action: saveNote) { Text("Save").foregroundColor(.white).padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03))) }
                            }
                        }
                        
                        TextField("Title", text: $editingTitle)
                            .textFieldStyle(.roundedBorder)
                        
                        TextEditor(text: $editingBody)
                            .frame(minHeight: 180)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.02)))
                        
                        HStack {
                            Button(action: duplicateNote) {
                                Label("Duplicate", systemImage: "plus.square.on.square")
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                            }
                            Button(action: deleteSelected) {
                                Label("Delete", systemImage: "trash")
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                            }
                            Spacer()
                            // preview trigger
                            Button(action: togglePreviewPulse) {
                                Label(previewPulse ? "Preview On" : "Preview", systemImage: "eye")
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                            }
                        }
                        
                        Divider().background(Color.white.opacity(0.08))
                        
                        // Utility: JSON backup/restore quick actions (internal)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Utilities").foregroundColor(.white).bold()
                            HStack {
                                Button("Backup JSON") { quickBackup() }
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                                Button("Restore Defaults") { restoreDefaults() }
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.03)))
                            }
                        }
                        
                        Spacer()
                    }
                    .padding()
                }
                .onAppear(perform: loadInitial)
                .onReceive(NotificationCenter.default.publisher(for: .jamInfuse)) { _ in handleJamInfuse() }
                .onReceive(NotificationCenter.default.publisher(for: .soundlessPreview)) { _ in togglePreviewPulse() }
                .onReceive(NotificationCenter.default.publisher(for: .colorRebalance)) { _ in autoTidyNotes() }
                .fileExporter(isPresented: $showExporter,
                              document: NotesDocument(notes: notes),
                              contentType: UTType.json) { result in
                    /* handle export result if needed */
                }
                              .fileImporter(isPresented: $showImporter, allowedContentTypes: [UTType.json]) { result in
                                  switch result {
                                  case .success(let url):
                                      if let data = try? Data(contentsOf: url),
                                         let imported = try? JSONDecoder().decode([Note].self, from: data) {
                                          pushUndo()
                                          notes.append(contentsOf: imported)
                                      }
                                  case .failure:
                                      break
                                  }
                              }
            }
        }
    }

    // MARK: - Note CRUD

    func loadInitial() {
        // load from UserDefaults quick cache (simple)
        if let data = UserDefaults.standard.data(forKey: "unjammed.notes"),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            notes = decoded
        }
    }

    func saveToCache() {
        if let data = try? JSONEncoder().encode(notes) {
            UserDefaults.standard.set(data, forKey: "unjammed.notes")
        }
    }

    func newNote() {
        pushUndo()
        let note = Note(id: UUID(), title: "Untitled", body: "", created: Date())
        notes.insert(note, at: 0)
        select(note)
        saveToCache()
    }

    func select(_ note: Note) {
        selectedNoteID = note.id
        editingTitle = note.title
        editingBody = note.body
    }

    func saveNote() {
        guard let id = selectedNoteID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        pushUndo()
        notes[idx].title = editingTitle
        notes[idx].body = editingBody
        saveToCache()
    }

    func duplicateNote() {
        guard let id = selectedNoteID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        pushUndo()
        let original = notes[idx]
        let copy = Note(id: UUID(), title: original.title + " copy", body: original.body, created: Date())
        notes.insert(copy, at: 0)
        select(copy)
        saveToCache()
    }

    func deleteSelected() {
        guard let id = selectedNoteID else { return }
        pushUndo()
        notes.removeAll { $0.id == id }
        selectedNoteID = nil
        editingTitle = ""
        editingBody = ""
        saveToCache()
    }

    // MARK: - Undo / Redo

    func pushUndo() {
        undoStack.append(notes)
        redoStack.removeAll()
        if undoStack.count > 50 { undoStack.removeFirst() }
    }

    func undo() {
        guard let last = undoStack.popLast() else { return }
        redoStack.append(notes)
        notes = last
        saveToCache()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(notes)
        notes = next
        saveToCache()
    }

    // MARK: - Preset utilities

    func applyPreset(_ preset: Preset) {
        // Broadcast simple preset usage (other views may listen)
        NotificationCenter.default.post(name: Notification.Name("unjammed.applyPreset"), object: preset)
    }

    // MARK: - Quick utilities

    func quickBackup() {
        // copy JSON to clipboard
        if let data = try? JSONEncoder().encode(notes),
           let str = String(data: data, encoding: .utf8) {
            UIPasteboard.general.string = str
        }
    }

    func restoreDefaults() {
        pushUndo()
        notes = [
            Note(id: UUID(), title: "First Jar Idea", body: "Use Bloom + Whisper for a faint summer jam.", created: Date())
        ]
        saveToCache()
    }

    // MARK: - Global Action Handlers

    func handleJamInfuse() {
        // Add a quick idea note when infusing
        pushUndo()
        let sample = Note(id: UUID(), title: "Infuse Idea", body: "Auto-suggested mix — tweak density and tone.", created: Date())
        notes.insert(sample, at: 0)
        saveToCache()
        Haptics.soft()
    }

    func togglePreviewPulse() {
        previewPulse.toggle()
        // visually pulse the selected note border
        if let id = selectedNoteID, let idx = notes.firstIndex(where: { $0.id == id }) {
            // quick visual hint: append & remove small timestamp
            let old = notes[idx]
            pushUndo()
            notes[idx].body = old.body + "\n\n(Previewed \(Date()))"
            saveToCache()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                // revert that tiny timestamp edit to keep notes clean
                if let refreshedIdx = notes.firstIndex(where: { $0.id == id }) {
                    notes[refreshedIdx].body = old.body
                    saveToCache()
                }
            }
        }
    }

    func autoTidyNotes() {
        // color rebalance triggers a lightweight tidy: trim long notes and highlight
        pushUndo()
        for i in notes.indices {
            if notes[i].body.count > 700 {
                notes[i].body = String(notes[i].body.prefix(700)) + "…"
            }
        }
        saveToCache()
    }
}

// MARK: - File Document for Export
struct NotesDocument: FileDocument {
    static var readableContentTypes: [UTType] { [UTType.json] }
    var notes: [ExtrasView.Note]

    init(notes: [ExtrasView.Note]) {
        self.notes = notes
    }

    init(configuration: ReadConfiguration) throws {
        let data = configuration.file.regularFileContents ?? Data()
        notes = (try? JSONDecoder().decode([ExtrasView.Note].self, from: data)) ?? []
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(notes)
        return .init(regularFileWithContents: data)
    }
}


#Preview {
    ExtrasView()
}
