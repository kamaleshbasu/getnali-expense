import type { Metadata, Viewport } from "next";
import { DM_Mono, Hanken_Grotesk, Outfit } from "next/font/google";
import "./globals.css";

const outfit = Outfit({ subsets: ["latin"], weight: ["300", "400", "500"], variable: "--font-display" });
const hanken = Hanken_Grotesk({ subsets: ["latin"], variable: "--font-body" });
const dmMono = DM_Mono({ subsets: ["latin"], weight: ["400", "500"], variable: "--font-mono" });

export const metadata: Metadata = {
  metadataBase: new URL("https://expenses.getnali.com"),
  title: "nali expenses: snap a receipt, see where the money went",
  description:
    "nali expenses reads your receipts with AI, keeps them on your phone, and shows spending by month, category and currency. Install the app to accept your invite.",
  openGraph: {
    title: "nali expenses",
    description: "Snap a receipt, see where the money went.",
    url: "https://expenses.getnali.com",
    siteName: "nali expenses",
    type: "website",
  },
};

export const viewport: Viewport = { themeColor: "#F5F8F6" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${outfit.variable} ${hanken.variable} ${dmMono.variable}`}>
      <body>{children}</body>
    </html>
  );
}
