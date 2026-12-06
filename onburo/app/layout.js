import { Inter } from 'next/font/google';
import './globals.css';

// Turkish needs latin-ext (ş ğ İ ı); self-hosted by Next so every device renders the same typeface
const inter = Inter({ subsets: ['latin', 'latin-ext'], display: 'swap', variable: '--font-inter' });

export const metadata = { title: 'Önbüro Görevler' };
export default function RootLayout({ children }) {
  return (<html lang="tr" className={inter.variable}><body>{children}</body></html>);
}
