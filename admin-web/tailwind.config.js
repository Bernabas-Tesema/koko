/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{ts,tsx}"],
  darkMode: "class",
  theme: {
    extend: {
      fontFamily: {
        sans: ['"Inter Variable"', '"Inter"', '"Noto Sans Ethiopic"', "system-ui", "sans-serif"],
      },
      colors: {
        brand: { DEFAULT: "#06C167", dark: "#05A357", ink: "#0B7A43", soft: "#E6F9EF" },
        ink: { DEFAULT: "#111113", 2: "#3F3F46", 3: "#71717A", 4: "#A1A1AA" },
        line: "#ECECEE",
        canvas: "#F6F6F7",
      },
      boxShadow: {
        card: "0 1px 2px rgba(16,16,20,.04), 0 1px 1px rgba(16,16,20,.03)",
        pop: "0 12px 32px -8px rgba(16,16,20,.18)",
      },
      borderRadius: { xl2: "18px" },
    },
  },
  plugins: [],
};
