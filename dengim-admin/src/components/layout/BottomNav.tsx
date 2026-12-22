'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { cn } from '@/lib/utils';

const navItems = [
    { label: 'Panel', icon: 'dashboard', href: '/admin' },
    { label: 'Üyeler', icon: 'group', href: '/admin/users' },
    { label: 'Moderasyon', icon: 'verified_user', href: '/admin/moderation' },
    { label: 'Raporlar', icon: 'report', href: '/admin/reports' },
    { label: 'Ayarlar', icon: 'settings', href: '/admin/settings' },
];

export function BottomNav() {
    const pathname = usePathname();

    return (
        <nav className="fixed bottom-0 left-0 right-0 z-50 md:hidden bg-background-dark/90 backdrop-blur-xl border-t border-white/[0.08] px-3 py-2">
            <div className="flex justify-around items-center">
                {navItems.map((item) => {
                    const isActive =
                        item.href === '/admin'
                            ? pathname === '/admin'
                            : pathname.startsWith(item.href);

                    return (
                        <Link
                            key={item.href}
                            href={item.href}
                            className={cn(
                                'relative flex flex-col items-center gap-0.5 px-3 py-1 transition-colors',
                                isActive ? 'text-white' : 'text-zinc-500 hover:text-zinc-300'
                            )}
                        >
                            {isActive && (
                                <span className="absolute -top-2 w-6 h-0.5 rounded-full bg-white" />
                            )}
                            <span className="material-symbols-outlined text-[22px]">{item.icon}</span>
                            <span className="text-[10px] font-medium">{item.label}</span>
                        </Link>
                    );
                })}
            </div>
        </nav>
    );
}
