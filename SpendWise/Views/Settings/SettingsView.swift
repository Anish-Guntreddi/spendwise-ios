import SwiftUI
import SwiftData
import WidgetKit

// MARK: - Export file wrapper

private struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - SettingsView

struct SettingsView: View {
    @Query private var transactions: [Transaction]
    @Environment(AppLockController.self) private var appLock
    @Environment(\.modelContext) private var modelContext

    @State private var exportFile: ExportFile?
    @State private var showingImporter = false
    @State private var importRows: [[String]] = []
    @State private var showingImportSheet = false
    @State private var importErrorMessage: String?
    @State private var showingImportError = false

    var body: some View {
        @Bindable var lock = appLock

        NavigationStack {
            Form {
                Section("Security") {
                    Toggle("Require Face ID", isOn: $lock.isEnabled)
                }

                Section("Data") {
                    Button("Export CSV…") {
                        exportCSV()
                    }

                    Button("Import CSV…") {
                        showingImporter = true
                    }

                    NavigationLink("Categories") {
                        CategoryManagerView()
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    Text("All data is stored locally on this device and never leaves it.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .sheet(item: $exportFile) { file in
                VStack(spacing: 16) {
                    Text("Export Ready")
                        .font(.headline)
                    ShareLink(
                        item: file.url,
                        subject: Text("SpendWise Export"),
                        message: Text("Your transaction data exported from SpendWise.")
                    ) {
                        Label("Share SpendWise-Export.csv", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                .presentationDetents([.medium])
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.commaSeparatedText, .plainText]
            ) { result in
                handleImport(result: result)
            }
            .sheet(isPresented: $showingImportSheet) {
                CSVImportView(rows: importRows)
            }
            .alert("Import Error", isPresented: $showingImportError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importErrorMessage ?? "An unknown error occurred.")
            }
        }
    }

    private func exportCSV() {
        let parsed = transactions.map { tx in
            ParsedTransaction(
                amount: tx.amount,
                date: tx.date,
                note: tx.note,
                category: tx.category?.name
            )
        }
        let csvString = TransactionCSV.export(parsed)
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpendWise-Export.csv")
        do {
            try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
            exportFile = ExportFile(url: tempURL)
        } catch {
            importErrorMessage = error.localizedDescription
            showingImportError = true
        }
    }

    private func handleImport(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let content = try String(contentsOf: url, encoding: .utf8)
                let rows = CSV.parse(content)
                guard !rows.isEmpty else {
                    importErrorMessage = "The file appears to be empty."
                    showingImportError = true
                    return
                }
                importRows = rows
                showingImportSheet = true
            } catch {
                importErrorMessage = error.localizedDescription
                showingImportError = true
            }
        case .failure(let error):
            importErrorMessage = error.localizedDescription
            showingImportError = true
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppLockController())
        .modelContainer(SharedStore.makeInMemoryContainer())
}
