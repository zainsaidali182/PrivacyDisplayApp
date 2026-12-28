import SwiftUI

struct SecureNotesView: View {
    @Bindable var viewModel: PrivacyViewModel
    @State private var showingComposer: Bool = false
    @State private var draftTitle: String = ""
    @State private var draftBody: String = ""

    var body: some View {
        Group {
            if viewModel.config.lockNotesWithBiometrics && !viewModel.isNotesUnlocked {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.indigo)
                    Text("Private Notes Locked")
                        .font(.title3.weight(.semibold))
                    Text("Authenticate with Face ID / Touch ID to view your notes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    Button {
                        Task {
                            let ok = await BiometricAuthManager.authenticate()
                            if ok {
                                withAnimation {
                                    viewModel.isNotesUnlocked = true
                                }
                            }
                        }
                    } label: {
                        Label("Unlock Notes", systemImage: "faceid")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemGroupedBackground))
            } else {
                List {
                    ForEach($viewModel.notes) { $note in
                        NavigationLink {
                            NoteEditorView(note: $note) {
                                viewModel.updateNote(note)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(note.title)
                                    .font(.headline)
                                Text(note.body)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                Text(note.updatedAt, style: .relative)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete(perform: viewModel.deleteNotes)

                    Section {
                        Button {
                            showingComposer = true
                        } label: {
                            Label("New Private Note", systemImage: "plus.circle.fill")
                                .foregroundStyle(.indigo)
                        }
                    }
                }
                .sheet(isPresented: $showingComposer) {
                    NavigationStack {
                        Form {
                            TextField("Note Title", text: $draftTitle)
                            TextEditor(text: $draftBody)
                                .frame(minHeight: 200)
                        }
                        .navigationTitle("New Note")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") {
                                    draftTitle = ""
                                    draftBody = ""
                                    showingComposer = false
                                }
                            }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Save") {
                                    viewModel.addNote(title: draftTitle, body: draftBody)
                                    draftTitle = ""
                                    draftBody = ""
                                    showingComposer = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct NoteEditorView: View {
    @Binding var note: SecureNoteItem
    var onSave: () -> Void

    var body: some View {
        Form {
            TextField("Title", text: $note.title)
                .font(.headline)
            TextEditor(text: $note.body)
                .frame(minHeight: 320)
        }
        .navigationTitle("Edit Note")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            onSave()
        }
    }
}
