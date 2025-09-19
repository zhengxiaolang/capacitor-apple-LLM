import Foundation
import Capacitor
import FoundationModels
import Speech
import AVFoundation

@MainActor
@objc(AppleLLMPlugin)
public class AppleLLMPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AppleLLMPlugin"
    public let jsName = "AppleLLM"
    
    private var audioEngine: AVAudioEngine?
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "isSupported", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "generateText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancel", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkSpeechPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestSpeechPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "transcribeAudio", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "startListening", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stopListening", returnType: CAPPluginReturnPromise)
    ]

    @objc public func isSupported(_ call: CAPPluginCall) {
        if #available(iOS 26.0, *) {
            call.resolve(["supported": true])
        } else {
            call.resolve(["supported": false, "reason": "Apple Foundation Models require iOS 26+"])
        }
    }

    @objc public func generateText(_ call: CAPPluginCall) {
        guard #available(iOS 26.0, *) else {
            call.reject("Apple Foundation Models require iOS 26+")
            return
        }

        let instructions = call.getString("instructions") ?? ""
        let prompt = call.getString("prompt") ?? ""
        if instructions.isEmpty {
            call.reject("instructions must not be empty")
            return
        }
        if prompt.isEmpty {
            call.reject("prompt must not be empty")
            return
        }

        Task { @MainActor in
            do {
                let session = LanguageModelSession(instructions: instructions)
                let response = try await session.respond(to: prompt)
                call.resolve(["text": response.content])
            } catch {
                call.reject("Generation failed: \(error.localizedDescription)")
            }
        }
    }

    @objc public func cancel(_ call: CAPPluginCall) {
        // No streaming task; return success
        call.resolve(["cancelled": true])
    }

    // No internal placeholder needed

    // MARK: - Speech to Text

    @objc public func checkSpeechPermissions(_ call: CAPPluginCall) {
        let speechAuth = SFSpeechRecognizer.authorizationStatus()
        let micAuth = AVAudioSession.sharedInstance().recordPermission
        call.resolve([
            "speech": mapSpeechAuth(speechAuth),
            "microphone": mapMicAuth(micAuth)
        ])
    }

    @objc public func requestSpeechPermissions(_ call: CAPPluginCall) {
        let group = DispatchGroup()
        var speech: SFSpeechRecognizerAuthorizationStatus = .notDetermined
        var mic: AVAudioSession.RecordPermission = .undetermined

        group.enter()
        SFSpeechRecognizer.requestAuthorization { status in
            speech = status
            group.leave()
        }

        group.enter()
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            mic = granted ? .granted : .denied
            group.leave()
        }

        group.notify(queue: .main) {
            call.resolve([
                "speech": self.mapSpeechAuth(speech),
                "microphone": self.mapMicAuth(mic)
            ])
        }
    }

    @objc public func transcribeAudio(_ call: CAPPluginCall) {
        guard let inPath = call.getString("audioPath"), !inPath.isEmpty else {
            call.reject("audioPath must not be empty")
            return
        }
        let localeId = call.getString("locale")
        let path = inPath.hasPrefix("file://") ? String(inPath.dropFirst(7)) : inPath
        let url = URL(fileURLWithPath: path)
        if !FileManager.default.fileExists(atPath: path) {
            call.reject("File not found at path: \(path)")
            return
        }

        let recognizer: SFSpeechRecognizer?
        if let localeId = localeId {
            recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId))
        } else {
            recognizer = SFSpeechRecognizer()
        }
        guard let speechRecognizer = recognizer, speechRecognizer.isAvailable else {
            call.reject("Speech recognizer is not available")
            return
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        speechRecognizer.recognitionTask(with: request) { result, error in
            if let error = error {
                call.reject("Transcription failed: \(error.localizedDescription)")
                return
            }
            guard let result = result else { return }
            if result.isFinal {
                let best = result.bestTranscription
                let segments = best.segments
                let confidence = segments.last?.duration == 0 ? nil : result.transcriptions.first?.segments.last?.confidence
                call.resolve([
                    "text": best.formattedString,
                    "isFinal": true,
                    "confidence": confidence ?? 0
                ])
            }
        }
    }

    private func mapSpeechAuth(_ status: SFSpeechRecognizerAuthorizationStatus) -> String {
        switch status {
        case .authorized: return "granted"
        case .denied: return "denied"
        case .restricted: return "denied"
        case .notDetermined: return "prompt"
        @unknown default: return "prompt"
        }
    }

    private func mapMicAuth(_ status: AVAudioSession.RecordPermission) -> String {
        switch status {
        case .granted: return "granted"
        case .denied: return "denied"
        case .undetermined: return "prompt"
        @unknown default: return "prompt"
        }
    }
    
    // MARK: - Real-time Speech Recognition
    
    @objc public func startListening(_ call: CAPPluginCall) {
        let localeId = call.getString("locale")
        let partialResults = call.getBool("partialResults") ?? true
        
        // Check permissions first
        let speechAuth = SFSpeechRecognizer.authorizationStatus()
        let micAuth = AVAudioSession.sharedInstance().recordPermission
        
        guard speechAuth == .authorized else {
            call.reject("Speech recognition not authorized")
            return
        }
        
        guard micAuth == .granted else {
            call.reject("Microphone not authorized")
            return
        }
        
        // Stop any existing recognition
        stopCurrentRecognition()
        
        // Setup speech recognizer
        if let localeId = localeId {
            speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId))
        } else {
            speechRecognizer = SFSpeechRecognizer()
        }
        
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            call.reject("Speech recognizer not available")
            return
        }
        
        // Setup audio engine
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            call.reject("Audio engine not available")
            return
        }
        
        // Setup recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            call.reject("Recognition request not available")
            return
        }
        
        recognitionRequest.shouldReportPartialResults = partialResults
        
        // Setup audio session
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            call.reject("Failed to setup audio session: \(error.localizedDescription)")
            return
        }
        
        // Setup input node
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }
        
        // Start audio engine
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            call.reject("Failed to start audio engine: \(error.localizedDescription)")
            return
        }
        
        // Start recognition task
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            if let error = error {
                self?.notifyListeners("speechResult", data: [
                    "text": "",
                    "isFinal": true,
                    "error": error.localizedDescription
                ])
                return
            }
            
            guard let result = result else { return }
            
            let text = result.bestTranscription.formattedString
            let isFinal = result.isFinal
            let confidence = result.bestTranscription.segments.last?.confidence ?? 0
            
            self?.notifyListeners("speechResult", data: [
                "text": text,
                "isFinal": isFinal,
                "confidence": confidence
            ])
        }
        
        call.resolve(["started": true])
    }
    
    @objc public func stopListening(_ call: CAPPluginCall) {
        stopCurrentRecognition()
        call.resolve(["stopped": true])
    }
    
    private func stopCurrentRecognition() {
        recognitionTask?.cancel()
        recognitionTask = nil
        
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine = nil
        
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        speechRecognizer = nil
        
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            print("Failed to deactivate audio session: \(error)")
        }
    }
}


