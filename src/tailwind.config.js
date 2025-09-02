/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        'sanae-primary': '#761F1C',
        'sanae-primary-light': '#964342',
        'sanae-primary-dark': '#5a1715',
        'sanae-secondary': '#f8f5f4',
        'sanae-accent': '#d4a574',
        'sanae-success': '#22c55e',
        'sanae-warning': '#f59e0b',
        'sanae-error': '#ef4444',
      },
      fontFamily: {
        'thai': ['Sarabun', 'Noto Sans Thai', 'sans-serif'],
      },
    },
  },
  plugins: [],
}