'use client';

import { useState, useEffect } from 'react';
import Link from 'next/link';
import { ResourceService, DEFAULT_RESOURCES } from '@/services/resourceService';

interface Props {
    username: string;
}

export function UserPublicProfileClient({ username }: Props) {
    const [isMobile, setIsMobile] = useState(false);
    const [playStoreUrl, setPlayStoreUrl] = useState(DEFAULT_RESOURCES.playStoreUrl);

    useEffect(() => {
        setIsMobile(/iPhone|iPad|iPod|Android/i.test(navigator.userAgent));
        ResourceService.getResources()
            .then((res) => {
                if (res.playStoreUrl) setPlayStoreUrl(res.playStoreUrl);
            })
            .catch(() => {});
    }, []);

    const handleOpenApp = () => {
        const encoded = encodeURIComponent(username);
        window.location.href = `dengim://user/${encoded}`;
        setTimeout(() => {
            window.location.href = playStoreUrl || 'https://dengim.app';
        }, 1500);
    };

    return (
        <div className="min-h-screen bg-black font-display text-white selection:bg-[#FF4B55] selection:text-black flex flex-col justify-between p-6">
            <header className="max-w-md mx-auto w-full flex items-center justify-between py-4 border-b border-white/5">
                <Link href="/" className="flex items-center gap-2">
                    <div className="w-8 h-8 relative rounded-lg overflow-hidden flex items-center justify-center bg-zinc-900">
                        <img src="/logo.png" alt="Dengim Logo" className="w-8 h-8 object-cover" />
                    </div>
                    <span className="text-xl font-black bg-gradient-to-r from-white to-zinc-400 bg-clip-text text-transparent">DENGİM</span>
                </Link>
                <span className="text-xs bg-[#FF4B55]/10 text-[#FF4B55] font-extrabold px-3 py-1 rounded-full uppercase tracking-wider">Profil Daveti</span>
            </header>

            <main className="max-w-md mx-auto w-full my-auto py-8">
                <div className="bg-zinc-950 border border-white/10 rounded-[2.5rem] p-6 shadow-2xl relative overflow-hidden text-center">
                    <div className="absolute top-0 right-0 w-64 h-64 bg-[#FF4B55]/10 blur-3xl rounded-full" />

                    <div className="relative w-28 h-28 mx-auto mb-6 rounded-full p-1 bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] shadow-xl">
                        <div className="w-full h-full rounded-full overflow-hidden relative bg-zinc-900 flex items-center justify-center">
                            <img src="/logo.png" alt="Dengim" className="w-16 h-16 object-contain" />
                        </div>
                    </div>

                    <h1 className="text-2xl font-black text-white mb-2">@{username}</h1>
                    <p className="text-sm font-semibold text-zinc-400 mb-8">Seni DENGİM uygulamasında tanışmaya davet ediyor!</p>

                    <button
                        onClick={handleOpenApp}
                        className="w-full py-4 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black font-extrabold text-base rounded-2xl shadow-xl shadow-[#FF4B55]/20 hover:scale-[1.02] active:scale-95 transition-all mb-4"
                    >
                        {isMobile ? 'Uygulamada Aç' : 'Google Play\'den İndir'}
                    </button>

                    <p className="text-xs text-zinc-500 font-medium">
                        Dengim uygulamasını indirerek bu profili uygulama içinde görüntüleyebilirsiniz.
                    </p>
                </div>
            </main>

            <footer className="max-w-md mx-auto w-full text-center py-4 border-t border-white/5 text-xs text-zinc-600 font-semibold">
                © 2026 Dengim. Tüm Hakları Saklıdır.
            </footer>
        </div>
    );
}
