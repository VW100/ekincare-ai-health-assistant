/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{ts,tsx}"],
  theme: {
    extend: {
      colors: {
        brand: {
          50:  "#eff6ff",
          100: "#dbeafe",
          500: "#3b82f6",
          600: "#2563eb",
          700: "#1d4ed8"
        },
        ek: {
          bg:      "#f5f6f8",
          card:    "#ffffff",
          ink:     "#0f172a",
          muted:   "#64748b",
          border:  "#e5e7eb",
          green:   "#15803d",
          greenBg: "#dcfce7",
          peach:   "#fed7aa",
          peachBg: "#fff7ed",
          purple:  "#7c3aed",
          purpleBg:"#ede9fe",
          rose:    "#fb7185",
          roseBg:  "#ffe4e6",
          mint:    "#5eead4",
          mintBg:  "#ccfbf1"
        }
      },
      fontFamily: {
        sans: ['system-ui', '-apple-system', 'BlinkMacSystemFont', '"Segoe UI"', 'Roboto', 'sans-serif'],
        serif: ['Georgia', 'Cambria', '"Times New Roman"', 'serif']
      },
      boxShadow: {
        card: "0 1px 2px rgba(15,23,42,0.04), 0 1px 1px rgba(15,23,42,0.03)"
      }
    },
  },
  plugins: [],
};
