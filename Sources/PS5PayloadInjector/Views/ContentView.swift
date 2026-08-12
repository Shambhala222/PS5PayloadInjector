import SwiftUI
import UniformTypeIdentifiers

public struct ContentView: View {
    @StateObject private var injector = PayloadInjectorService()
    
    @AppStorage("PS5_IP_ADDRESS") private var ipAddress: String = "192.168.1.100"
    @AppStorage("PS5_PORT") private var portString: String = "9020"
    
    @State private var selectedFileURLs: [URL] = []
    @State private var isTargetedForDrop: Bool = false
    @State private var showFilePicker: Bool = false
    
    public init() {}
    
    public var body: some View {
        VStack(spacing: 0) {
            // Header Bar with macOS (Silicon), Version v1.3.0 & Shambhala222 Branding
            headerBar
            
            Divider().opacity(0.3)
            
            ScrollView {
                VStack(spacing: 18) {
                    // IP & Port Configuration Card
                    connectionCard
                    
                    // Multi-Payload File Selection Card (Drag & Drop Zone)
                    payloadCard
                    
                    // Injection Control & Progress Bar
                    injectionControlCard
                    
                    // Live Console Logs
                    consoleCard
                    
                    // Footer Credits
                    footerView
                }
                .padding(20)
            }
        }
        .frame(minWidth: 700, minHeight: 760)
        .background(
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                RadialGradient(
                    gradient: Gradient(colors: [
                        Color.blue.opacity(0.12),
                        Color.purple.opacity(0.05),
                        Color.clear
                    ]),
                    center: .topLeading,
                    startRadius: 50,
                    endRadius: 600
                )
            }
        )
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.data, UTType(filenameExtension: "bin") ?? .data, UTType(filenameExtension: "elf") ?? .data],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                for url in urls {
                    if !selectedFileURLs.contains(url) {
                        selectedFileURLs.append(url)
                    }
                }
                injector.appendLog("Selected \(urls.count) payload file(s). Total queued: \(selectedFileURLs.count)")
            case .failure(let error):
                injector.appendLog("File selection error: \(error.localizedDescription)", type: .error)
            }
        }
    }
    
    // MARK: - Header
    private var headerBar: some View {
        HStack {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(
                    LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("PS5 Payload Injector")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                    
                    Text("v1.3.0")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.cyan.opacity(0.2))
                        .foregroundColor(.cyan)
                        .cornerRadius(4)
                    
                    Text("for macOS (Silicon) by Shambhala222")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                
                Text("Apple Silicon Native • Multi-Payload Batch Injection • Auto-Saved Network Settings")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Status Pill
            statusBadge
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.8))
    }
    
    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
            Text(injector.status.rawValue)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(statusColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(statusColor.opacity(0.15))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(statusColor.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var statusColor: Color {
        switch injector.status {
        case .idle: return .gray
        case .connecting: return .orange
        case .sending: return .blue
        case .success: return .green
        case .error: return .red
        }
    }
    
    // MARK: - Connection Card
    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "network")
                    .foregroundColor(.blue)
                Text("PS5 Connection Settings")
                    .font(.system(size: 14, weight: .semibold))
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.green)
                    Text("Auto-Saved")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            HStack(spacing: 16) {
                // IP Address Input
                VStack(alignment: .leading, spacing: 6) {
                    Text("PS5 IP Address:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    
                    TextField("e.g. 192.168.1.100", text: $ipAddress)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .font(.system(size: 13, design: .monospaced))
                        .disabled(injector.isBusy)
                }
                .frame(maxWidth: .infinity)
                
                // Port Input
                VStack(alignment: .leading, spacing: 6) {
                    Text("Target Port:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    
                    TextField("9020", text: $portString)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .font(.system(size: 13, design: .monospaced))
                        .frame(width: 100)
                        .disabled(injector.isBusy)
                }
                
                // Test Connection Button
                VStack(alignment: .leading, spacing: 6) {
                    Text(" ")
                        .font(.system(size: 12))
                    
                    Button(action: {
                        injector.testConnection(ip: ipAddress, portString: portString)
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "bolt.horizontal.fill")
                            Text("Test Connection")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue.opacity(0.8))
                    .disabled(injector.isBusy)
                }
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
    
    // MARK: - Multi-Payload Selection Card
    private var payloadCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "doc.stack.fill")
                    .foregroundColor(.cyan)
                Text("Payload Files (.bin / .elf)")
                    .font(.system(size: 14, weight: .semibold))
                
                if !selectedFileURLs.isEmpty {
                    Text("(\(selectedFileURLs.count) queued)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                if !selectedFileURLs.isEmpty {
                    Button("Clear All") {
                        selectedFileURLs.removeAll()
                        injector.appendLog("Cleared payload queue.")
                    }
                    .buttonStyle(.bordered)
                    .font(.system(size: 11))
                    .disabled(injector.isBusy)
                }
                
                Button(action: {
                    showFilePicker = true
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle")
                        Text("Add Files...")
                    }
                    .font(.system(size: 12))
                }
                .buttonStyle(.bordered)
                .disabled(injector.isBusy)
            }
            
            // Drag & Drop Box Area
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(isTargetedForDrop ? Color.blue.opacity(0.15) : Color(nsColor: .windowBackgroundColor).opacity(0.5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(
                                isTargetedForDrop ? Color.blue : Color.secondary.opacity(0.3),
                                style: StrokeStyle(lineWidth: isTargetedForDrop ? 2 : 1, dash: [6])
                            )
                    )
                
                if selectedFileURLs.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "arrow.down.doc.fill")
                            .font(.system(size: 32))
                            .foregroundColor(isTargetedForDrop ? .blue : .secondary.opacity(0.6))
                        
                        Text("Drag & Drop single or multiple payload files here")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.primary.opacity(0.8))
                        
                        Text("Supports .bin, .elf, or raw binary payload files")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .padding(24)
                } else {
                    VStack(spacing: 8) {
                        ForEach(Array(selectedFileURLs.enumerated()), id: \.element) { index, url in
                            HStack(spacing: 12) {
                                Text("\(index + 1).")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(.blue)
                                
                                Image(systemName: "doc.badge.gearshape.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(.cyan)
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(url.lastPathComponent)
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .lineLimit(1)
                                    
                                    Text(getFileMetadata(url: url))
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    selectedFileURLs.remove(at: index)
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 12))
                                        .foregroundColor(.red.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                                .disabled(injector.isBusy)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(nsColor: .controlBackgroundColor).opacity(0.8))
                            .cornerRadius(8)
                        }
                    }
                    .padding(12)
                }
            }
            .frame(minHeight: 110)
            .onDrop(of: [.fileURL], isTargeted: $isTargetedForDrop) { providers in
                var loadedURLs: [URL] = []
                let group = DispatchGroup()
                
                for provider in providers {
                    group.enter()
                    _ = provider.loadObject(ofClass: URL.self) { url, _ in
                        if let url = url {
                            DispatchQueue.main.async {
                                loadedURLs.append(url)
                            }
                        }
                        group.leave()
                    }
                }
                
                group.notify(queue: .main) {
                    for url in loadedURLs {
                        if !selectedFileURLs.contains(url) {
                            selectedFileURLs.append(url)
                        }
                    }
                    injector.appendLog("Added \(loadedURLs.count) payload file(s) via Drag & Drop.")
                }
                return true
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
    
    // MARK: - Injection Control Card
    private var injectionControlCard: some View {
        VStack(spacing: 12) {
            if injector.isBusy || !injector.progressText.isEmpty {
                VStack(spacing: 6) {
                    HStack {
                        Text(injector.progressText)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(statusColor)
                        Spacer()
                    }
                    
                    ProgressView(value: injector.progressFraction)
                        .progressViewStyle(LinearProgressViewStyle(tint: statusColor))
                }
            }
            
            HStack(spacing: 16) {
                if injector.isBusy {
                    Button(action: {
                        injector.cancelInjection()
                    }) {
                        HStack {
                            Image(systemName: "stop.circle.fill")
                            Text("Cancel Injection")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                } else {
                    Button(action: {
                        guard !selectedFileURLs.isEmpty else {
                            injector.appendLog("Please select at least one payload file!", type: .error)
                            return
                        }
                        injector.injectPayloads(ip: ipAddress, portString: portString, fileURLs: selectedFileURLs, interPayloadDelay: 1.5)
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "paperplane.fill")
                            Text(buttonTitle)
                        }
                        .font(.system(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(selectedFileURLs.isEmpty ? Color.gray : Color.blue)
                    .disabled(selectedFileURLs.isEmpty)
                }
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
    
    private var buttonTitle: String {
        let count = selectedFileURLs.count
        if count <= 1 {
            return "Inject Payload to PS5"
        } else {
            return "Inject \(count) Payloads to PS5"
        }
    }
    
    // MARK: - Console Log Card
    private var consoleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "terminal.fill")
                    .foregroundColor(.green)
                Text("Activity Log Console")
                    .font(.system(size: 13, weight: .semibold))
                
                Spacer()
                
                Button("Copy Logs") {
                    let fullLogText = injector.logs.map { "[\($0.timestamp)] \($0.message)" }.joined(separator: "\n")
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(fullLogText, forType: .string)
                    injector.appendLog("Logs copied to clipboard.")
                }
                .buttonStyle(.bordered)
                .font(.system(size: 11))
                
                Button("Clear") {
                    injector.clearLogs()
                }
                .buttonStyle(.bordered)
                .font(.system(size: 11))
            }
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(injector.logs) { entry in
                            HStack(alignment: .top, spacing: 8) {
                                Text("[\(entry.timestamp)]")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                
                                Text(entry.message)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(logColor(type: entry.type))
                            }
                            .id(entry.id)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 150)
                .background(Color.black.opacity(0.85))
                .cornerRadius(8)
                .onChange(of: injector.logs.count) { _ in
                    if let lastLog = injector.logs.last {
                        withAnimation {
                            proxy.scrollTo(lastLog.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
    
    // MARK: - Footer
    private var footerView: some View {
        HStack {
            Text("PS5 Payload Injector v1.3.0 for macOS (Silicon)")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text("by Shambhala222")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.blue)
        }
        .padding(.horizontal, 4)
    }
    
    private func logColor(type: LogEntry.LogType) -> Color {
        switch type {
        case .info: return Color(white: 0.9)
        case .success: return .green
        case .warning: return .yellow
        case .error: return .red
        }
    }
    
    private func getFileMetadata(url: URL) -> String {
        do {
            let attr = try FileManager.default.attributesOfItem(atPath: url.path)
            if let size = attr[.size] as? Int64 {
                let kb = Double(size) / 1024.0
                if kb > 1024 {
                    return String(format: "Size: %.2f MB", kb / 1024.0)
                } else {
                    return String(format: "Size: %.1f KB", kb)
                }
            }
        } catch {}
        return "Payload File"
    }
}
