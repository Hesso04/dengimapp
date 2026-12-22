import type { Metadata } from "next";
import "./globals.css";
import { AuthProvider } from "@/components/layout/AuthProvider";
import { ToastContainer } from "@/components/ui/Toast";

export const metadata: Metadata = {
    title: "Dengim — Sade, Güvenli ve Ses Odaklı Tanışma Uygulaması",
    description:
        "Göz yormayan sade arayüz, sesli profil tanıtımları, Mavi Tik doğrulama ve anlık profil aramasıyla Dengim'de gerçek bağlar kurun.",
    openGraph: {
        title: "Dengim — Gerçek Bağlar, Sade Bir Başlangıç",
        description:
            "Sesli profil tanıtımları, Mavi Tik doğrulama ve sade modern tasarımıyla yeni nesil tanışma uygulaması.",
        type: "website",
        locale: "tr_TR",
        siteName: "Dengim",
    },
    icons: {
        icon: "/favicon.ico",
        shortcut: "/favicon.ico",
        apple: "/logo.png",
    },
    verification: {
        google: "U59EEGyEqCWisGgtZmELsFMI3OiYiVx9eDyzy4U-yBk",
    },
};

export default function RootLayout({
    children,
}: Readonly<{
    children: React.ReactNode;
}>) {
    return (
        <html lang="tr" className="dark">
            <head>
                <link rel="icon" href="/favicon.ico" sizes="any" />
                <link rel="apple-touch-icon" href="/logo.png" />
                <link rel="manifest" href="/manifest.json" />
                <link rel="preconnect" href="https://fonts.googleapis.com" />
                <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
                <link
                    href="https://fonts.googleapis.com/css2?family=Manrope:wght@300;400;500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap"
                    rel="stylesheet"
                />
                <link
                    href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap"
                    rel="stylesheet"
                />
            </head>
            <body className="font-display antialiased bg-background-dark text-zinc-100">
                <AuthProvider>
                    {children}
                    <ToastContainer />
                </AuthProvider>
            </body>
        </html>
    );
}
