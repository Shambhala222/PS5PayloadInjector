import Foundation
import Network
import Combine

@MainActor
public class PayloadInjectorService: ObservableObject {
    @Published public var status: StatusType = .idle
    @Published public var progressFraction: Double = 0.0
    @Published public var progressText: String = ""
    @Published public var logs: [LogEntry] = []
    @Published public var isBusy: Bool = false
    
    private var connection: NWConnection?
    private var connectionQueue = DispatchQueue(label: "com.ps5injector.network", qos: .userInitiated)
    private var cancelRequested: Bool = false
    
    public init() {
        appendLog("PS5 Payload Injector by Shambhala222 Initialized. Ready for injection.")
    }
    
    public func appendLog(_ message: String, type: LogEntry.LogType = .info) {
        let entry = LogEntry(message: message, type: type)
        logs.append(entry)
    }
    
    public func clearLogs() {
        logs.removeAll()
        appendLog("Logs cleared.")
    }
    
    public func testConnection(ip: String, portString: String) {
        guard validateInputs(ip: ip, portString: portString) else { return }
        let portNum = UInt16(portString)!
        
        isBusy = true
        status = .connecting
        progressFraction = 0.0
        progressText = "Testing connection to \(ip):\(portString)..."
        appendLog("Pinging \(ip):\(portString) via TCP...", type: .info)
        
        let host = NWEndpoint.Host(ip)
        let port = NWEndpoint.Port(rawValue: portNum)!
        let nwConn = NWConnection(host: host, port: port, using: .tcp)
        
        nwConn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                switch state {
                case .ready:
                    self?.status = .success
                    self?.isBusy = false
                    self?.progressText = "Connection test SUCCESSFUL!"
                    self?.appendLog("Successfully connected to \(ip):\(portString)!", type: .success)
                    nwConn.cancel()
                case .failed(let error):
                    self?.status = .error
                    self?.isBusy = false
                    self?.progressText = "Connection test FAILED."
                    self?.appendLog("Failed to reach \(ip):\(portString) - \(error.localizedDescription)", type: .error)
                    nwConn.cancel()
                case .cancelled:
                    break
                case .waiting(let error):
                    self?.appendLog("Waiting for PS5 response... (\(error.localizedDescription))", type: .warning)
                default:
                    break
                }
            }
        }
        
        nwConn.start(queue: connectionQueue)
        
        // Timeout after 5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) { [weak self] in
            guard let self = self, self.isBusy else { return }
            self.status = .error
            self.isBusy = false
            self.progressText = "Connection test timed out."
            self.appendLog("Connection test to \(ip):\(portString) timed out (5s). Check IP & PS5 status.", type: .error)
            nwConn.cancel()
        }
    }
    
    public func injectPayloads(ip: String, portString: String, fileURLs: [URL], interPayloadDelay: Double = 1.5) {
        guard validateInputs(ip: ip, portString: portString) else { return }
        guard !fileURLs.isEmpty else {
            status = .error
            appendLog("Error: No payload files selected.", type: .error)
            return
        }
        
        isBusy = true
        cancelRequested = false
        status = .connecting
        
        let totalCount = fileURLs.count
        appendLog("Starting injection batch (\(totalCount) payload\(totalCount > 1 ? "s" : "")...", type: .info)
        
        Task {
            for (index, fileURL) in fileURLs.enumerated() {
                if cancelRequested { break }
                
                let currentNum = index + 1
                let fileName = fileURL.lastPathComponent
                
                if totalCount > 1 {
                    appendLog(">>> Injecting payload [\(currentNum)/\(totalCount)]: '\(fileName)'...", type: .info)
                }
                
                let success = await sendSingleFile(ip: ip, portString: portString, fileURL: fileURL, fileIndex: currentNum, totalFiles: totalCount)
                
                if !success || cancelRequested {
                    break
                }
                
                // If there are more files in batch, wait 1.5 seconds before sending next file
                if index < totalCount - 1 && !cancelRequested {
                    appendLog("Waiting \(String(format: "%.1f", interPayloadDelay))s delay before sending next payload...", type: .warning)
                    progressText = "Delaying \(String(format: "%.1f", interPayloadDelay))s before next payload..."
                    do {
                        try await Task.sleep(nanoseconds: UInt64(interPayloadDelay * 1_000_000_000))
                    } catch {}
                }
            }
            
            await MainActor.run {
                if self.cancelRequested {
                    self.status = .idle
                    self.isBusy = false
                    self.progressText = "Batch injection cancelled."
                    self.appendLog("Batch injection cancelled by user.", type: .warning)
                } else if self.status != .error {
                    self.status = .success
                    self.isBusy = false
                    self.progressFraction = 1.0
                    if totalCount == 1 {
                        self.progressText = "Payload injected successfully! (100%)"
                        self.appendLog("SUCCESS: Payload injected into PS5!", type: .success)
                    } else {
                        self.progressText = "All \(totalCount) Payloads injected successfully! (100%)"
                        self.appendLog("SUCCESS: All \(totalCount) Payloads injected into PS5!", type: .success)
                    }
                }
            }
        }
    }
    
    private func sendSingleFile(ip: String, portString: String, fileURL: URL, fileIndex: Int, totalFiles: Int) async -> Bool {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            await MainActor.run {
                self.status = .error
                self.isBusy = false
                self.appendLog("Payload file does not exist: \(fileURL.path)", type: .error)
            }
            return false
        }
        
        let fileData: Data
        do {
            fileData = try Data(contentsOf: fileURL)
        } catch {
            await MainActor.run {
                self.status = .error
                self.isBusy = false
                self.appendLog("Failed reading file '\(fileURL.lastPathComponent)': \(error.localizedDescription)", type: .error)
            }
            return false
        }
        
        let fileName = fileURL.lastPathComponent
        let fileSizeKB = Double(fileData.count) / 1024.0
        let fileSizeFormatted = fileSizeKB > 1024 ? String(format: "%.2f MB", fileSizeKB / 1024.0) : String(format: "%.1f KB", fileSizeKB)
        let portNum = UInt16(portString)!
        
        appendLog("Preparing '\(fileName)' (\(fileSizeFormatted))...", type: .info)
        return await withCheckedContinuation { continuation in
            let host = NWEndpoint.Host(ip)
            let port = NWEndpoint.Port(rawValue: portNum)!
            let nwConn = NWConnection(host: host, port: port, using: .tcp)
            self.connection = nwConn
            
            nwConn.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in
                    guard let self = self else { return }
                    switch state {
                    case .ready:
                        self.status = .sending
                        self.streamData(connection: nwConn, data: fileData, fileName: fileName, fileIndex: fileIndex, totalFiles: totalFiles) { success in
                            continuation.resume(returning: success)
                        }
                    case .failed(let error):
                        self.status = .error
                        self.isBusy = false
                        self.progressText = "Injection FAILED."
                        self.appendLog("Connection error for '\(fileName)': \(error.localizedDescription)", type: .error)
                        nwConn.cancel()
                        self.connection = nil
                        continuation.resume(returning: false)
                    case .cancelled:
                        self.connection = nil
                    default:
                        break
                    }
                }
            }
            
            nwConn.start(queue: connectionQueue)
        }
    }
    
    private func streamData(connection: NWConnection, data: Data, fileName: String, fileIndex: Int, totalFiles: Int, completion: @escaping (Bool) -> Void) {
        let chunkSize = 64 * 1024 // 64 KB per chunk
        let totalSize = data.count
        var sentOffset = 0
        
        func sendNextChunk() {
            if cancelRequested {
                connection.cancel()
                completion(false)
                return
            }
            
            if sentOffset >= totalSize {
                connection.cancel()
                completion(true)
                return
            }
            
            let currentChunkSize = min(chunkSize, totalSize - sentOffset)
            let chunk = data.subdata(in: sentOffset..<(sentOffset + currentChunkSize))
            
            connection.send(content: chunk, completion: .contentProcessed({ error in
                Task { @MainActor in
                    if let error = error {
                        self.status = .error
                        self.isBusy = false
                        self.progressText = "Error sending chunk."
                        self.appendLog("Failed sending '\(fileName)' at offset \(sentOffset): \(error.localizedDescription)", type: .error)
                        connection.cancel()
                        self.connection = nil
                        completion(false)
                        return
                    }
                    
                    sentOffset += currentChunkSize
                    let fileFraction = Double(sentOffset) / Double(totalSize)
                    let batchBaseFraction = Double(fileIndex - 1) / Double(totalFiles)
                    let overallFraction = batchBaseFraction + (fileFraction / Double(totalFiles))
                    
                    let sentKB = Double(sentOffset) / 1024.0
                    let totalKB = Double(totalSize) / 1024.0
                    
                    self.progressFraction = overallFraction
                    
                    if totalFiles > 1 {
                        self.progressText = String(format: "[%d/%d] %s: %.1f KB / %.1f KB (%.0f%%)", fileIndex, totalFiles, fileName, sentKB, totalKB, fileFraction * 100)
                    } else {
                        self.progressText = String(format: "Sending: %.1f KB / %.1f KB (%.0f%%)", sentKB, totalKB, fileFraction * 100)
                    }
                    
                    sendNextChunk()
                }
            }))
        }
        
        sendNextChunk()
    }
    
    public func cancelInjection() {
        cancelRequested = true
        if let conn = connection {
            appendLog("User requested cancel...", type: .warning)
            conn.cancel()
            connection = nil
        }
        isBusy = false
        status = .idle
        progressText = "Cancelled."
    }
    
    private func validateInputs(ip: String, portString: String) -> Bool {
        let trimmedIP = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPort = portString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedIP.isEmpty {
            status = .error
            appendLog("Error: PS5 IP Address cannot be empty.", type: .error)
            return false
        }
        
        guard let portNum = UInt16(trimmedPort), portNum > 0 else {
            status = .error
            appendLog("Error: Invalid port number '\(portString)'. Must be between 1 and 65535.", type: .error)
            return false
        }
        
        return true
    }
}
