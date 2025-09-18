import Foundation
import Capacitor
import FoundationModels

@MainActor
@objc(AppleLLMPlugin)
public class AppleLLMPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AppleLLMPlugin"
    public let jsName = "AppleLLM"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "isSupported", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "generateText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancel", returnType: CAPPluginReturnPromise)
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
}


