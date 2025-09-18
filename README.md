# capacitor-apple-LLM

## Apple LLM (iOS Only)

Capacitor 7 plugin for iOS to call Apple Foundation Models (requires iOS 26+).

### Install

In your app project:

```bash
npm i file:./MobileApp/capacitorplugins/capacitor-apple-LLM
npx cap sync ios
```

### Usage

```ts
import { AppleLLM } from 'capacitor-apple-llm';

const supported = await AppleLLM.isSupported(); // iOS 26+ returns supported=true
if (!supported.supported) {
  console.warn(supported.reason);
}

const result = await AppleLLM.generateText({
  instructions: 'You are a helpful assistant. Answer concisely.',
  prompt: 'Introduce San Francisco in one sentence',
});

console.log(result.text);
```

### API

- `isSupported(): Promise<{ supported: boolean; reason?: string }>`
- `generateText(options: { instructions: string; prompt: string; }): Promise<{ text: string }>`
- `cancel(): Promise<{ cancelled: boolean }>`


> Note: Implementation follows Apple's API shape. If Apple exposes additional options in future SDKs, this plugin can be extended accordingly.
