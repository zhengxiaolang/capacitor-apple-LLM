export interface AppleLLMPlugin {
    /** Check if Apple Foundation Models are supported (iOS 26+) */
    isSupported(): Promise<{
        supported: boolean;
        reason?: string;
    }>;
    /** Use Apple's API strictly: LanguageModelSession(instructions:).respond(to:) */
    generateText(options: GenerateTextOptions): Promise<GenerateTextResult>;
    /** Cancel current task (no-op for now, always resolves) */
    cancel(): Promise<{
        cancelled: boolean;
    }>;
}
export interface GenerateTextOptions {
    /** System instructions for LanguageModelSession(instructions:) */
    instructions: string;
    /** User prompt for session.respond(to:) */
    prompt: string;
}
export interface GenerateTextResult {
    /** response.content */
    text: string;
}
