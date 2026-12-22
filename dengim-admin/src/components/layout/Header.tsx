'use client';

import { useState, useEffect, useMemo, useRef } from 'react';
import { useAdminStore } from '@/store/adminStore';
import { usePathname, useRouter } from 'next/navigation';
import Link from 'next/link';
import { signOut } from 'firebase/auth';
import { auth } from '@/lib/firebase';
import { AnalyticsService } from '@/services/analyticsService';
import { cn } from '@/lib/utils';

const COUNTS_TTL_MS = 5 * 60 * 1000;

const pageTitles: Record<string, string> = {
    '/admin': 'Dashboard',
    '/admin/users': 'Kullanıcı Yönetimi',
    '/admin/moderation': 'Moderasyon',
    '/admin/media': 'Medya Tarayıcı',
    '/admin/reports': 'Raporlar & Şikayetler',
    '/admin/premium': 'Premium Yönetimi',
    '/admin/analytics': 'Analitik & Raporlama',
    '/admin/promotions': 'Promosyon Kodları',
    '/admin/deletion-requests': 'Hesap Silme Talepleri',
    '/admin/notifications': 'Bildirim Merkezi',
    '/admin/resources': 'Vitrin & Kaynaklar',
    '/admin/support': 'Destek Sistemi',
    '/admin/settings': 'Sistem Ayarları',
};

interface CommandItem {
    id: string;
    label: string;
    section: string;
    icon: string;
    href: string;
    keywords?: string;
    external?: boolean;
}

const COMMAND_ITEMS: CommandItem[] = [
    { id: 'dash', label: 'Dashboard', section: 'Genel', icon: 'dashboard', href: '/admin', keywords: 'ana sayfa özet' },
    { id: 'analytics', label: 'Analitik & Raporlama', section: 'Genel', icon: 'analytics', href: '/admin/analytics', keywords: 'grafik istatistik' },
    { id: 'users', label: 'Kullanıcılar', section: 'Topluluk', icon: 'group', href: '/admin/users', keywords: 'üyeler ara ban kredi' },
    { id: 'moderation', label: 'Moderasyon', section: 'Topluluk', icon: 'verified_user', href: '/admin/moderation', keywords: 'mavi tik selfie doğrulama' },
    { id: 'reports', label: 'Raporlar & Şikayetler', section: 'Topluluk', icon: 'report', href: '/admin/reports', keywords: 'ihlal engel' },
    { id: 'media', label: 'Medya Tarayıcı', section: 'Topluluk', icon: 'perm_media', href: '/admin/media', keywords: 'fotoğraf video ses' },
    { id: 'support', label: 'Destek Talepleri', section: 'Topluluk', icon: 'support_agent', href: '/admin/support', keywords: 'ticket yardım' },
    { id: 'deletion', label: 'Hesap Silme Talepleri', section: 'Topluluk', icon: 'person_remove', href: '/admin/deletion-requests', keywords: 'kvkk gdpr' },
    { id: 'premium', label: 'Premium Yönetimi', section: 'Büyüme', icon: 'diamond', href: '/admin/premium', keywords: 'gold platinum abonelik' },
    { id: 'promotions', label: 'Promosyon Kodları', section: 'Büyüme', icon: 'confirmation_number', href: '/admin/promotions', keywords: 'kupon kampanya' },
    { id: 'notifications', label: 'Bildirim Gönder', section: 'Hızlı İşlem', icon: 'notifications', href: '/admin/notifications', keywords: 'push duyuru' },
    { id: 'resources', label: 'Yeni Yıl Temasını & Vitrini Yönet', section: 'Hızlı İşlem', icon: 'storefront', href: '/admin/resources', keywords: 'vitrin playstore appstore kar yılbaşı' },
    { id: 'settings', label: 'Sistem Ayarları', section: 'Sistem', icon: 'settings', href: '/admin/settings', keywords: 'yapılandırma admin şifre' },
    { id: 'site', label: 'Web Sitesini Aç (dengim.app)', section: 'Hızlı İşlem', icon: 'open_in_new', href: '/', external: true, keywords: 'landing vitrin' },
];

export function Header() {
    const pathname = usePathname();
    const router = useRouter();
    const {
        toggleSidebar,
        currentAdmin,
        systemCounts,
        systemCountsUpdatedAt,
        setSystemCounts,
    } = useAdminStore();

    const [showNotifications, setShowNotifications] = useState(false);
    const [showProfileMenu, setShowProfileMenu] = useState(false);
    const [commandOpen, setCommandOpen] = useState(false);
    const [commandQuery, setCommandQuery] = useState('');
    const [activeCmdIndex, setActiveCmdIndex] = useState(0);
    const searchInputRef = useRef<HTMLInputElement>(null);

    // Fetch counts once if stale
    useEffect(() => {
        const fetchIfStale = async () => {
            const state = useAdminStore.getState();
            if (
                state.systemCountsUpdatedAt &&
                Date.now() - state.systemCountsUpdatedAt < COUNTS_TTL_MS
            ) {
                return;
            }
            try {
                const counts = await AnalyticsService.getSystemCounts();
                setSystemCounts(counts);
            } catch (e) {
                console.error('Header system counts error:', e);
            }
        };
        fetchIfStale();
    }, [setSystemCounts, systemCountsUpdatedAt]);

    // Global ⌘K / Ctrl+K shortcut
    useEffect(() => {
        const onKeyDown = (e: KeyboardEvent) => {
            if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
                e.preventDefault();
                setCommandOpen((prev) => !prev);
                setShowNotifications(false);
                setShowProfileMenu(false);
            } else if (e.key === 'Escape') {
                setCommandOpen(false);
                setShowNotifications(false);
                setShowProfileMenu(false);
            }
        };
        window.addEventListener('keydown', onKeyDown);
        return () => window.removeEventListener('keydown', onKeyDown);
    }, []);

    useEffect(() => {
        if (commandOpen) {
            setCommandQuery('');
            setActiveCmdIndex(0);
            setTimeout(() => searchInputRef.current?.focus(), 20);
        }
    }, [commandOpen]);

    const filteredCommands = useMemo(() => {
        const q = commandQuery.trim().toLowerCase();
        if (!q) return COMMAND_ITEMS;
        return COMMAND_ITEMS.filter(
            (item) =>
                item.label.toLowerCase().includes(q) ||
                item.section.toLowerCase().includes(q) ||
                (item.keywords || '').toLowerCase().includes(q)
        );
    }, [commandQuery]);

    const executeCommand = (item: CommandItem) => {
        setCommandOpen(false);
        if (item.external) {
            window.open(item.href, '_blank', 'noopener,noreferrer');
        } else {
            router.push(item.href);
        }
    };

    const handleCommandKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
        if (filteredCommands.length === 0) return;
        if (e.key === 'ArrowDown') {
            e.preventDefault();
            setActiveCmdIndex((i) => (i + 1) % filteredCommands.length);
        } else if (e.key === 'ArrowUp') {
            e.preventDefault();
            setActiveCmdIndex((i) => (i - 1 + filteredCommands.length) % filteredCommands.length);
        } else if (e.key === 'Enter') {
            e.preventDefault();
            executeCommand(filteredCommands[activeCmdIndex] || filteredCommands[0]);
        }
    };

    const handleLogout = async () => {
        setShowProfileMenu(false);
        try {
            await signOut(auth);
        } catch (error) {
            console.error('Logout error:', error);
        }
    };

    const pageTitle =
        Object.entries(pageTitles).find(
            ([path]) => pathname === path || (path !== '/admin' && pathname.startsWith(path))
        )?.[1] || 'Dashboard';

    const totalAlerts =
        systemCounts.reports + systemCounts.moderation + systemCounts.support;

    const roleLabel =
        currentAdmin?.role === 'super_admin'
            ? 'Super Admin'
            : currentAdmin?.role === 'moderator'
              ? 'Moderatör'
              : currentAdmin?.role === 'support'
                ? 'Destek'
                : 'Yönetici';

    return (
        <>
            <header className="sticky top-0 z-30 h-16 bg-background-dark/85 backdrop-blur-xl border-b border-white/[0.07] px-4 md:px-6 flex items-center justify-between gap-4">
                {/* Left */}
                <div className="flex items-center gap-3 min-w-0">
                    <button
                        type="button"
                        onClick={toggleSidebar}
                        aria-label="Menü"
                        className="p-2 text-zinc-300 hover:text-white hover:bg-white/[0.06] rounded-lg transition-colors md:hidden cursor-pointer"
                    >
                        <span className="material-symbols-outlined block">menu</span>
                    </button>
                    <div className="min-w-0">
                        <h1 className="text-base md:text-lg font-bold text-white tracking-tight truncate">
                            {pageTitle}
                        </h1>
                        <div className="hidden md:flex items-center text-[11px] text-zinc-500 gap-1.5">
                            <Link href="/admin" className="hover:text-zinc-200 transition-colors">
                                Panel
                            </Link>
                            {pathname !== '/admin' && (
                                <>
                                    <span>/</span>
                                    <span className="text-zinc-300">{pageTitle}</span>
                                </>
                            )}
                        </div>
                    </div>
                </div>

                {/* Right */}
                <div className="flex items-center gap-2.5">
                    {/* Command Palette Trigger */}
                    <button
                        type="button"
                        onClick={() => setCommandOpen(true)}
                        className="hidden sm:flex items-center h-9 bg-zinc-900/80 hover:bg-zinc-900 rounded-xl border border-white/[0.08] hover:border-white/20 px-3 gap-2.5 w-52 lg:w-64 transition-colors cursor-pointer"
                    >
                        <span className="material-symbols-outlined text-zinc-500 text-lg">search</span>
                        <span className="flex-1 text-left text-xs text-zinc-500">Hızlı git...</span>
                        <kbd className="px-1.5 py-0.5 text-[10px] font-mono bg-white/[0.06] border border-white/10 rounded text-zinc-400">
                            ⌘K
                        </kbd>
                    </button>

                    <button
                        type="button"
                        onClick={() => setCommandOpen(true)}
                        aria-label="Hızlı Ara"
                        className="sm:hidden p-2 text-zinc-400 hover:text-white hover:bg-white/[0.06] rounded-xl transition-colors cursor-pointer"
                    >
                        <span className="material-symbols-outlined text-xl block">search</span>
                    </button>

                    {/* Live Status Pill */}
                    <div className="hidden lg:flex items-center gap-2 px-3 py-1.5 bg-zinc-900/70 rounded-full border border-white/[0.08]">
                        <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 animate-pulse" />
                        <span className="text-[11px] font-medium text-zinc-300">Canlı</span>
                    </div>

                    {/* Notifications Popover */}
                    <div className="relative">
                        <button
                            type="button"
                            onClick={() => {
                                setShowNotifications((v) => !v);
                                setShowProfileMenu(false);
                            }}
                            aria-label="Bildirimler"
                            className="relative p-2 text-zinc-400 hover:text-white hover:bg-white/[0.06] rounded-xl transition-colors cursor-pointer"
                        >
                            <span className="material-symbols-outlined text-[22px] block">notifications</span>
                            {totalAlerts > 0 && (
                                <span className="absolute top-1 right-1 min-w-[16px] h-4 px-1 rounded-full bg-rose-500 text-[9px] font-bold text-white flex items-center justify-center tabular-nums">
                                    {totalAlerts > 9 ? '9+' : totalAlerts}
                                </span>
                            )}
                        </button>

                        {showNotifications && (
                            <>
                                <div className="fixed inset-0 z-40" onClick={() => setShowNotifications(false)} />
                                <div className="absolute right-0 mt-2 w-80 bg-surface-dark border border-white/10 rounded-2xl shadow-2xl z-50 overflow-hidden animate-slide-up">
                                    <div className="p-4 border-b border-white/[0.07] flex items-center justify-between">
                                        <h3 className="text-xs font-bold text-white uppercase tracking-wider">
                                            Bekleyen İşlemler
                                        </h3>
                                        <span className="text-[11px] px-2 py-0.5 rounded-full bg-white/[0.07] text-zinc-200 font-semibold tabular-nums">
                                            {totalAlerts} Bekleyen
                                        </span>
                                    </div>

                                    <div className="p-2 space-y-1">
                                        <Link
                                            href="/admin/reports"
                                            onClick={() => setShowNotifications(false)}
                                            className="flex items-center justify-between p-2.5 rounded-xl hover:bg-white/[0.05] transition-colors"
                                        >
                                            <div className="flex items-center gap-3">
                                                <div className="w-8 h-8 rounded-lg bg-rose-500/15 text-rose-400 flex items-center justify-center">
                                                    <span className="material-symbols-outlined text-base">report</span>
                                                </div>
                                                <div>
                                                    <p className="text-xs font-semibold text-white">Bekleyen Şikayetler</p>
                                                    <p className="text-[11px] text-zinc-500">Kullanıcı raporları</p>
                                                </div>
                                            </div>
                                            <span className="text-xs font-bold text-zinc-200 tabular-nums">
                                                {systemCounts.reports}
                                            </span>
                                        </Link>

                                        <Link
                                            href="/admin/moderation"
                                            onClick={() => setShowNotifications(false)}
                                            className="flex items-center justify-between p-2.5 rounded-xl hover:bg-white/[0.05] transition-colors"
                                        >
                                            <div className="flex items-center gap-3">
                                                <div className="w-8 h-8 rounded-lg bg-amber-500/15 text-amber-400 flex items-center justify-center">
                                                    <span className="material-symbols-outlined text-base">verified_user</span>
                                                </div>
                                                <div>
                                                    <p className="text-xs font-semibold text-white">Mavi Tik / Moderasyon</p>
                                                    <p className="text-[11px] text-zinc-500">Doğrulama kuyruğu</p>
                                                </div>
                                            </div>
                                            <span className="text-xs font-bold text-zinc-200 tabular-nums">
                                                {systemCounts.moderation}
                                            </span>
                                        </Link>

                                        <Link
                                            href="/admin/support"
                                            onClick={() => setShowNotifications(false)}
                                            className="flex items-center justify-between p-2.5 rounded-xl hover:bg-white/[0.05] transition-colors"
                                        >
                                            <div className="flex items-center gap-3">
                                                <div className="w-8 h-8 rounded-lg bg-white/[0.07] text-zinc-200 flex items-center justify-center">
                                                    <span className="material-symbols-outlined text-base">support_agent</span>
                                                </div>
                                                <div>
                                                    <p className="text-xs font-semibold text-white">Açık Destek Talepleri</p>
                                                    <p className="text-[11px] text-zinc-500">Yanıt bekleyen biletler</p>
                                                </div>
                                            </div>
                                            <span className="text-xs font-bold text-zinc-200 tabular-nums">
                                                {systemCounts.support}
                                            </span>
                                        </Link>
                                    </div>

                                    <div className="p-2.5 border-t border-white/[0.07] bg-zinc-950/60">
                                        <Link
                                            href="/admin/notifications"
                                            onClick={() => setShowNotifications(false)}
                                            className="flex items-center justify-center gap-1.5 py-1.5 text-xs font-semibold text-zinc-200 hover:text-white transition-colors"
                                        >
                                            Toplu Bildirim Gönder
                                            <span className="material-symbols-outlined text-sm">arrow_forward</span>
                                        </Link>
                                    </div>
                                </div>
                            </>
                        )}
                    </div>

                    {/* Profile Dropdown */}
                    <div className="relative">
                        <button
                            type="button"
                            onClick={() => {
                                setShowProfileMenu((v) => !v);
                                setShowNotifications(false);
                            }}
                            className="flex items-center gap-2 p-1 pr-2 hover:bg-white/[0.06] rounded-full transition-colors cursor-pointer"
                        >
                            <div className="h-8 w-8 rounded-full bg-white text-zinc-950 flex items-center justify-center font-bold text-xs">
                                {currentAdmin?.name?.substring(0, 2).toUpperCase() || 'AD'}
                            </div>
                            <span className="material-symbols-outlined text-zinc-500 text-sm hidden md:block">
                                expand_more
                            </span>
                        </button>

                        {showProfileMenu && (
                            <>
                                <div className="fixed inset-0 z-40" onClick={() => setShowProfileMenu(false)} />
                                <div className="absolute right-0 mt-2 w-60 bg-surface-dark border border-white/10 rounded-2xl shadow-2xl z-50 overflow-hidden animate-slide-up">
                                    <div className="p-3.5 border-b border-white/[0.07]">
                                        <p className="text-sm font-semibold text-white truncate">
                                            {currentAdmin?.name || 'Admin'}
                                        </p>
                                        <p className="text-xs text-zinc-500 truncate mt-0.5">
                                            {currentAdmin?.email || ''}
                                        </p>
                                        <span className="inline-flex mt-2 px-2 py-0.5 rounded-full bg-white/[0.07] border border-white/10 text-[10px] font-semibold uppercase tracking-wider text-zinc-200">
                                            {roleLabel}
                                        </span>
                                    </div>
                                    <div className="p-1.5 space-y-0.5">
                                        <Link
                                            href="/admin/settings"
                                            onClick={() => setShowProfileMenu(false)}
                                            className="flex items-center gap-2.5 px-3 py-2 rounded-xl text-xs font-medium text-zinc-300 hover:text-white hover:bg-white/[0.06] transition-colors"
                                        >
                                            <span className="material-symbols-outlined text-base">settings</span>
                                            Sistem Ayarları
                                        </Link>
                                        <Link
                                            href="/"
                                            target="_blank"
                                            rel="noopener noreferrer"
                                            onClick={() => setShowProfileMenu(false)}
                                            className="flex items-center gap-2.5 px-3 py-2 rounded-xl text-xs font-medium text-zinc-300 hover:text-white hover:bg-white/[0.06] transition-colors"
                                        >
                                            <span className="material-symbols-outlined text-base">open_in_new</span>
                                            dengim.app
                                        </Link>
                                        <button
                                            type="button"
                                            onClick={handleLogout}
                                            className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-xs font-medium text-rose-400 hover:bg-rose-500/10 transition-colors cursor-pointer"
                                        >
                                            <span className="material-symbols-outlined text-base">logout</span>
                                            Çıkış Yap
                                        </button>
                                    </div>
                                </div>
                            </>
                        )}
                    </div>
                </div>
            </header>

            {/* Command Palette Modal (⌘K) */}
            {commandOpen && (
                <div className="fixed inset-0 z-[100] flex items-start justify-center pt-[12vh] px-4 animate-fade-in">
                    <div
                        className="absolute inset-0 bg-black/75 backdrop-blur-xs"
                        onClick={() => setCommandOpen(false)}
                    />
                    <div className="relative w-full max-w-lg bg-surface-dark border border-white/15 rounded-2xl shadow-2xl overflow-hidden animate-slide-up">
                        <div className="flex items-center gap-3 px-4 h-12 border-b border-white/[0.08]">
                            <span className="material-symbols-outlined text-zinc-400 text-xl">search</span>
                            <input
                                ref={searchInputRef}
                                type="text"
                                value={commandQuery}
                                onChange={(e) => {
                                    setCommandQuery(e.target.value);
                                    setActiveCmdIndex(0);
                                }}
                                onKeyDown={handleCommandKeyDown}
                                placeholder="Sayfa veya hızlı işlem ara..."
                                className="flex-1 bg-transparent border-none text-sm text-white placeholder:text-zinc-500 focus:outline-none focus:ring-0 focus:shadow-none"
                            />
                            <kbd className="px-1.5 py-0.5 text-[10px] font-mono bg-white/[0.06] border border-white/10 rounded text-zinc-400">
                                ESC
                            </kbd>
                        </div>

                        <div className="max-h-80 overflow-y-auto custom-scrollbar p-2">
                            {filteredCommands.length === 0 ? (
                                <p className="py-10 text-center text-xs text-zinc-500">
                                    Eşleşen sonuç bulunamadı.
                                </p>
                            ) : (
                                filteredCommands.map((item, idx) => {
                                    const active = idx === activeCmdIndex;
                                    return (
                                        <button
                                            key={item.id}
                                            type="button"
                                            onMouseEnter={() => setActiveCmdIndex(idx)}
                                            onClick={() => executeCommand(item)}
                                            className={cn(
                                                'w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-left transition-colors cursor-pointer',
                                                active
                                                    ? 'bg-white text-zinc-950'
                                                    : 'text-zinc-300 hover:bg-white/[0.06]'
                                            )}
                                        >
                                            <span
                                                className={cn(
                                                    'material-symbols-outlined text-lg',
                                                    active ? 'text-zinc-950' : 'text-zinc-500'
                                                )}
                                            >
                                                {item.icon}
                                            </span>
                                            <span className="text-sm font-medium flex-1 truncate">
                                                {item.label}
                                            </span>
                                            <span
                                                className={cn(
                                                    'text-[10px] uppercase tracking-wider font-semibold',
                                                    active ? 'text-zinc-600' : 'text-zinc-500'
                                                )}
                                            >
                                                {item.section}
                                            </span>
                                        </button>
                                    );
                                })
                            )}
                        </div>
                    </div>
                </div>
            )}
        </>
    );
}
