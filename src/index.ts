import { registerPlugin } from '@capacitor/core';

import type { AppleLLMPlugin } from './definitions';

export const AppleLLM = registerPlugin<AppleLLMPlugin>('AppleLLM');

export * from './definitions';


