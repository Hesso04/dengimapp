'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect } from 'react';
import { signOut } from 'firebase/auth';
import { auth } from '@/lib/firebase';
import { cn } from '@/lib/utils';
import { useAdminStore } from '@/store/adminStore';
import { AnalyticsService } from '@/services/analyticsService';

const COUNTS_TTL_MS = 5 * 60 * 1000;

interface MenuItem {
    label: string;
    icon: string;
    href: string;
    badge?: number;
}

interface MenuGroup {
    title: string;
    items: MenuItem[];
}

export function Sidebar() {
    const pathname = usePathname();
    const {
        sidebarOpen,
        currentAdmin,
        systemCounts,
        systemCountsUpdatedAt,
        setSystemCounts,
    } = useAdminStore();

    useEffect(() => {
        const fetchCounts = async () => {
            const state = useAdminStore.getState();
            if (
                state.systemCountsUpdatedAt &&
                Date.now() - state.systemCountsUpdatedAt < COUNTS_TTL_MS
            ) {
                return;
            }
            try {
                const data = await AnalyticsService.getSystemCounts();
                setSystemCounts(data);
            } catch (e) {
                console.error('Sidebar system counts error:', e);
            }
        };
        fetchCounts();

        const interval = setInterval(async () => {
            try {
                const data = await AnalyticsService.getSystemCounts();
                setSystemCounts(data);
            } catch {}
        }, COUNTS_TTL_MS);

        return () => clearInterval(interval);
    }, [setSystemCounts]);

    const menuGroups: MenuGroup[] = [
        {
            title: 'Genel',
            items: [
                { label: 'Dashboard', icon: 'dashboard', href: '/admin' },
                { label: 'Analitik', icon: 'analytics', href: '/admin/analytics' },
            ],
        },
        {
            title: 'Topluluk & Güvenlik',
            items: [
                { label: 'Kullanıcılar', icon: 'group', href: '/admin/users' },
                {
                    label: 'Moderasyon',
                    icon: 'verified_user',
                    href: '/admin/moderation',
                    badge: systemCounts.moderation > 0 ? systemCounts.moderation : undefined,
                },
                {
                    label: 'Raporlar',
                    icon: 'report',
                    href: '/admin/reports',
                    badge: systemCounts.reports > 0 ? systemCounts.reports : undefined,
                },
                { label: 'Medya Tarayıcı', icon: 'perm_media', href: '/admin/media' },
                {
                    label: 'Destek',
                    icon: 'support_agent',
                    href: '/admin/support',
                    badge: systemCounts.support > 0 ? systemCounts.support : undefined,
                },
                { label: 'Silme Talepleri', icon: 'person_remove', href: '/admin/deletion-requests' },
            ],
        },
        {
            title: 'Gelir & Büyüme',
            items: [
                { label: 'Premium', icon: 'diamond', href: '/admin/premium' },
                { label: 'Promosyon Kodları', icon: 'confirmation_number', href: '/admin/promotions' },
                { label: 'Bildirimler', icon: 'notifications', href: '/admin/notifications' },
            ],
        },
        {
            title: 'Vitrin & Sistem',
            items: [
                { label: 'Vitrin & Kaynaklar', icon: 'storefront', href: '/admin/resources' },
                { label: 'Sistem Ayarları', icon: 'settings', href: '/admin/settings' },
            ],
        },
    ];

    const handleLogout = async () => {
        try {
            await signOut(auth);
        } catch (error) {
            console.error('Logout error:', error);
        }
    };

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
            {sidebarOpen && (
                <div
                    className="fixed inset-0 z-40 bg-black/70 backdrop-blur-xs md:hidden"
                    onClick={() => useAdminStore.getState().setSidebarOpen(false)}
                />
            )}

            <aside
                className={cn(
                    'fixed md:sticky top-0 left-0 z-50 h-screen w-64 bg-surface-dark border-r border-white/[0.07] flex flex-col transition-transform duration-300 shrink-0',
                    'md:translate-x-0',
                    sidebarOpen ? 'translate-x-0' : '-translate-x-full'
                )}
            >
                {/* Logo */}
                <div className="h-16 flex items-center justify-between px-5 border-b border-white/[0.07]">
                    <Link href="/admin" className="flex items-center gap-2.5">
                        <img
                            src="/logo.png"
                            alt="Dengim Logo"
                            className="w-8 h-8 rounded-lg object-cover border border-white/15"
                        />
                        <div className="flex flex-col">
                            <span className="text-sm font-extrabold tracking-[0.14em] text-white leading-tight">
                                DENGİM
                            </span>
                            <span className="text-[10px] font-medium text-zinc-500 uppercase tracking-wider leading-none mt-0.5">
                                Yönetim Paneli
                            </span>
                        </div>
                    </Link>
                    <Link
                        href="/"
                        target="_blank"
                        rel="noopener noreferrer"
                        title="Web Sitesini Aç"
                        className="p-1.5 rounded-lg text-zinc-500 hover:text-white hover:bg-white/[0.06] transition-colors"
                    >
                        <span className="material-symbols-outlined text-base block">open_in_new</span>
                    </Link>
                </div>

                {/* Grouped Navigation */}
                <nav className="flex-1 overflow-y-auto custom-scrollbar py-4 px-3 space-y-5">
                    {menuGroups.map((group) => (
                        <div key={group.title}>
                            <p className="px-3 mb-1.5 text-[10px] font-semibold uppercase tracking-[0.1em] text-zinc-500">
                                {group.title}
                            </p>
                            <ul className="space-y-0.5">
                                {group.items.map((item) => {
                                    const isActive =
                                        item.href === '/admin'
                                            ? pathname === '/admin'
                                            : pathname.startsWith(item.href);

                                    return (
                                        <li key={item.href}>
                                            <Link
                                                href={item.href}
                                                className={cn(
                                                    'flex items-center gap-3 px-3 py-2 rounded-xl text-[13px] transition-all duration-150',
                                                    isActive
                                                        ? 'bg-white text-zinc-950 font-semibold shadow-sm'
                                                        : 'text-zinc-400 font-medium hover:bg-white/[0.05] hover:text-white'
                                                )}
                                                onClick={() => {
                                                    if (window.innerWidth < 768) {
                                                        useAdminStore.getState().setSidebarOpen(false);
                                                    }
                                                }}
                                            >
                                                <span
                                                    className={cn(
                                                        'material-symbols-outlined text-[19px]',
                                                        isActive ? 'text-zinc-950' : 'text-zinc-500'
                                                    )}
                                                >
                                                    {item.icon}
                                                </span>
                                                <span className="truncate">{item.label}</span>
                                                {item.badge !== undefined && (
                                                    <span
                                                        className={cn(
                                                            'ml-auto px-1.5 py-0.5 text-[10px] font-bold rounded-full tabular-nums',
                                                            isActive
                                                                ? 'bg-zinc-950 text-white'
                                                                : 'bg-rose-500/15 text-rose-400 border border-rose-500/20'
                                                        )}
                                                    >
                                                        {item.badge}
                                                    </span>
                                                )}
                                            </Link>
                                        </li>
                                    );
                                })}
                            </ul>
                        </div>
                    ))}
                </nav>

                {/* Storefront Shortcut + Admin Card */}
                <div className="p-3 border-t border-white/[0.07] space-y-2.5">
                    <Link
                        href="/"
                        className="flex items-center justify-between px-3 py-2 rounded-xl text-xs font-medium text-zinc-400 hover:text-white bg-white/[0.03] hover:bg-white/[0.06] border border-white/[0.06] transition-colors"
                    >
                        <span className="flex items-center gap-2">
                            <span className="material-symbols-outlined text-base">public</span>
                            dengim.app
                        </span>
                        <span className="material-symbols-outlined text-sm">north_east</span>
                    </Link>

                    <div className="rounded-xl p-2.5 bg-zinc-900/70 border border-white/[0.07]">
                        <div className="flex items-center gap-2.5">
                            <div className="h-9 w-9 rounded-full bg-white text-zinc-950 flex items-center justify-center font-bold text-xs shrink-0">
                                {currentAdmin?.name?.substring(0, 2).toUpperCase() || 'AD'}
                            </div>
                            <div className="flex-1 min-w-0">
                                <p className="text-xs font-semibold text-white truncate">
                                    {currentAdmin?.name || 'Admin'}
                                </p>
                                <p className="text-[10px] text-zinc-400 uppercase tracking-wider truncate">
                                    {roleLabel}
                                </p>
                            </div>
                            <button
                                type="button"
                                onClick={handleLogout}
                                title="Çıkış Yap"
                                className="p-1.5 rounded-lg text-zinc-500 hover:text-white hover:bg-white/[0.08] transition-colors cursor-pointer"
                            >
                                <span className="material-symbols-outlined text-lg block">logout</span>
                            </button>
                        </div>
                    </div>
                </div>
            </aside>
        </>
    );
}
