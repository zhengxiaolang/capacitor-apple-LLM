import type { PluginListenerHandle } from '@capacitor/core';

export interface AppleLLMPlugin {
  /** Check if Apple Foundation Models are supported (iOS 26+) */
  isSupported(): Promise<{ supported: boolean; reason?: string }>;

  /** Use Apple's API strictly: LanguageModelSession(instructions:).respond(to:) */
  generateText(options: GenerateTextOptions): Promise<GenerateTextResult>;

  /** Cancel current task (no-op for now, always resolves) */
  cancel(): Promise<{ cancelled: boolean }>;

  /** Check Speech and Microphone permissions */
  checkSpeechPermissions(): Promise<{ speech: PermissionState; microphone: PermissionState }>;

  /** Request Speech and Microphone permissions */
  requestSpeechPermissions(): Promise<{ speech: PermissionState; microphone: PermissionState }>;

  /** Transcribe an audio file at a given path (file:// supported) */
  transcribeAudio(options: TranscribeAudioOptions): Promise<TranscribeAudioResult>;

  /** Start real-time speech recognition from microphone */
  startListening(options?: StartListeningOptions): Promise<{ started: boolean }>;

  /** Stop real-time speech recognition */
  stopListening(): Promise<{ stopped: boolean }>;

  /** Add listener for real-time speech recognition results */
  addListener(
    eventName: 'speechResult',
    listenerFunc: (event: { text: string; isFinal: boolean; confidence?: number }) => void,
  ): Promise<PluginListenerHandle>;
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

export type PermissionState = 'prompt' | 'granted' | 'denied';

export interface TranscribeAudioOptions {
  /** Absolute path to audio file; supports file:// prefix */
  audioPath: string;
  /** BCP-47 locale, e.g. 'en-US', 'zh-CN'; defaults to device locale */
  locale?: string;
}

export interface TranscribeAudioResult {
  /** Final recognized text */
  text: string;
  /** Whether recognition result is final */
  isFinal: boolean;
  /** Optional confidence score if available */
  confidence?: number;
}

export interface StartListeningOptions {
  /** BCP-47 locale, e.g. 'en-US', 'zh-CN'; defaults to device locale */
  locale?: string;
  /** Whether to return partial results during recognition */
  partialResults?: boolean;
}


