import type { Config } from 'tailwindcss';

export default {
  content: ['./src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        // Uygulamanin kendi renkleri (AppColors) — panel ayni kimligi tasisin
        marka: {
          50: '#F1F7F1',
          100: '#DCEADC',
          200: '#B9D5BA',
          300: '#8FBA92',
          400: '#5E9A63',
          500: '#2E7D32',
          600: '#1B5E20',
          700: '#164E1A',
          800: '#113D14',
          900: '#0B2A0E',
        },
        vurgu: { 400: '#FFA726', 500: '#F57F17', 600: '#E65100' },
      },
      fontFamily: {
        sans: ['ui-sans-serif', 'system-ui', '-apple-system', 'Segoe UI', 'Roboto', 'sans-serif'],
      },
      boxShadow: {
        kart: '0 1px 2px rgba(16,24,40,.04), 0 1px 3px rgba(16,24,40,.06)',
        yukari: '0 4px 12px rgba(16,24,40,.08)',
      },
    },
  },
  plugins: [],
} satisfies Config;
