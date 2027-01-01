import js from '@eslint/js';
import reactHooks from 'eslint-plugin-react-hooks';
import { defineConfig, globalIgnores } from 'eslint/config';
import globals from 'globals';
import tseslint from 'typescript-eslint';

export default defineConfig(
  globalIgnores(['**/node_modules/', '**/dist/', '**/.expo/', '**/.turbo/', 'Documents/', '**/expo-env.d.ts']),
  js.configs.recommended,
  { files: ['**/*.{js,mjs}'], languageOptions: { globals: globals.node } },
  {
    files: ['**/*.{ts,tsx}'],
    extends: [tseslint.configs.strictTypeChecked],
    languageOptions: { parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname } },
  },
  {
    files: ['apps/mobile/**/*.{ts,tsx}'],
    extends: [reactHooks.configs.flat.recommended],
  },
  {
    // The shared package ships inside the app too.
    files: ['apps/mobile/**/*.{ts,tsx}', 'packages/shared/**/*.ts'],
    rules: {
      // UAE operators have blocked the shared supabase.co domain, so the phone
      // talks only to our own API.
      'no-restricted-imports': [
        'error',
        { patterns: [{ group: ['@supabase/*'], message: 'The app talks only to our own API.' }] },
      ],
      'no-restricted-syntax': [
        'error',
        { selector: 'Literal[value=/supabase\\.co/]', message: 'Never put a supabase.co address in the app.' },
        {
          selector: 'TemplateElement[value.raw=/supabase\\.co/]',
          message: 'Never put a supabase.co address in the app.',
        },
      ],
    },
  },
);
