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
        <div className="min-h-screen bg-[#09090B] bg-grid-subtle font-display text-zinc-100 flex flex-col justify-between p-6">
            <header className="max-w-md mx-auto w-full flex items-center justify-between py-3 border-b border-white/[0.07]">
                <Link href="/" className="flex items-center gap-2.5">
                    <div className="w-8 h-8 rounded-lg overflow-hidden border border-white/15 bg-zinc-900 flex items-center justify-center">
                        <img src="/logo.png" alt="Dengim Logo" className="w-8 h-8 object-cover" />
                    </div>
                    <span className="text-sm font-extrabold tracking-[0.14em] text-white">DENGİM</span>
                </Link>
                <span className="text-[10px] bg-white/[0.06] border border-white/10 text-zinc-300 font-semibold px-2.5 py-1 rounded-full uppercase tracking-wider">
                    Profil Daveti
                </span>
            </header>

            <main className="max-w-md mx-auto w-full my-auto py-8">
                <div className="bg-[#111114] border border-white/[0.08] rounded-3xl p-8 shadow-2xl text-center">
                    <div className="w-24 h-24 mx-auto mb-6 rounded-full p-1 bg-white/[0.08] border border-white/20">
                        <div className="w-full h-full rounded-full overflow-hidden bg-zinc-950 flex items-center justify-center">
                            <img src="/logo.png" alt="Dengim" className="w-full h-full object-cover rounded-full" />
                        </div>
                    </div>

                    <h1 className="text-2xl font-bold tracking-tight text-white mb-2">@{username}</h1>
                    <p className="text-sm text-zinc-400 mb-8 leading-relaxed">
                        Seni Dengim uygulamasında tanışmaya davet ediyor.
                    </p>

                    <button
                        type="button"
                        onClick={handleOpenApp}
                        className="w-full py-3.5 bg-white text-zinc-950 font-semibold text-sm rounded-xl hover:bg-zinc-200 active:scale-[0.98] transition-all mb-4 cursor-pointer"
                    >
                        {isMobile ? 'Uygulamada Aç' : "Google Play'den İndir"}
                    </button>

                    <p className="text-xs text-zinc-500">
                        Dengim uygulamasını indirerek bu profili uygulama içinde görüntüleyebilirsiniz.
                    </p>
                </div>
            </main>

            <footer className="max-w-md mx-auto w-full text-center py-4 border-t border-white/[0.06] text-xs text-zinc-500">
                © {new Date().getFullYear()} Dengim · dengim.app
            </footer>
        </div>
    );
}
