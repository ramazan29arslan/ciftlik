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
        vurgu: { 300: '#FFCC80', 400: '#FFA726', 500: '#F57F17', 600: '#E65100' },
        // Liquid glass zemini
        zemin: '#070B10',
      },
      fontFamily: {
        sans: ['ui-sans-serif', 'system-ui', '-apple-system', 'Segoe UI', 'Roboto', 'sans-serif'],
      },
      boxShadow: {
        kart: '0 1px 2px rgba(16,24,40,.04), 0 1px 3px rgba(16,24,40,.06)',
        yukari: '0 4px 12px rgba(16,24,40,.08)',
        // Cam: disarida yumusak golge, iceride ustten gelen isik
        cam: '0 8px 32px -8px rgba(0,0,0,.55), inset 0 1px 0 rgba(255,255,255,.06)',
        'cam-yukari': '0 16px 48px -12px rgba(0,0,0,.65), inset 0 1px 0 rgba(255,255,255,.10)',
      },
    },
  },
  plugins: [],
} satisfies Config;
