/** @type {import('tailwindcss').Config} */
export default {
  content: {
    relative: true,
    files: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  },
  theme: { extend: { colors: { brand: "#2563EB", violet: "#7C3AED" } } },
  plugins: [],
};
