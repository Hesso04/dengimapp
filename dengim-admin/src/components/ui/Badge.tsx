'use client';

import { cn, getStatusColor, getStatusBgColor } from '@/lib/utils';

interface BadgeProps {
    children: React.ReactNode;
    variant?: 'primary' | 'success' | 'warning' | 'danger' | 'info' | 'default';
    size?: 'sm' | 'md';
    className?: string;
}

export function Badge({ children, variant = 'default', size = 'sm', className }: BadgeProps) {
    const variants = {
        primary: 'bg-white/10 text-white border border-white/15',
        success: 'bg-emerald-500/15 text-emerald-400',
        warning: 'bg-amber-500/15 text-amber-400',
        danger: 'bg-rose-500/15 text-rose-400',
        info: 'bg-zinc-800 text-zinc-200 border border-white/10',
        default: 'bg-white/[0.06] text-zinc-300',
    };

    const sizes = {
        sm: 'px-2 py-0.5 text-[10px]',
        md: 'px-3 py-1 text-xs',
    };

    return (
        <span
            className={cn(
                'inline-flex items-center font-semibold uppercase tracking-wider rounded-full',
                variants[variant],
                sizes[size],
                className
            )}
        >
            {children}
        </span>
    );
}

interface StatusBadgeProps {
    status: string;
    size?: 'sm' | 'md';
}

export function StatusBadge({ status, size = 'sm' }: StatusBadgeProps) {
    const statusLabels: Record<string, string> = {
        active: 'Aktif',
        banned: 'Yasaklı',
        deleted: 'Silinmiş',
        pending: 'Beklemede',
        reviewed: 'İncelendi',
        dismissed: 'Reddedildi',
        action_taken: 'İşlem Yapıldı',
        open: 'Açık',
        in_progress: 'İşlemde',
        waiting: 'Bekliyor',
        resolved: 'Çözüldü',
        closed: 'Kapalı',
        cancelled: 'İptal',
        expired: 'Süresi Doldu',
        paused: 'Duraklatıldı',
    };

    return (
        <span
            className={cn(
                'inline-flex items-center font-semibold uppercase tracking-wider rounded-full',
                getStatusBgColor(status),
                getStatusColor(status),
                size === 'sm' ? 'px-2 py-0.5 text-[10px]' : 'px-3 py-1 text-xs'
            )}
        >
            {statusLabels[status] || status}
        </span>
    );
}

interface PriorityBadgeProps {
    priority: 'low' | 'medium' | 'high' | 'critical' | 'urgent';
}

export function PriorityBadge({ priority }: PriorityBadgeProps) {
    const labels: Record<string, string> = {
        low: 'Düşük',
        medium: 'Orta',
        high: 'Yüksek',
        critical: 'Kritik',
        urgent: 'Acil',
    };

    const colors: Record<string, string> = {
        low: 'bg-zinc-800 text-zinc-400',
        medium: 'bg-zinc-800 text-zinc-200',
        high: 'bg-amber-500/15 text-amber-400',
        critical: 'bg-rose-500/15 text-rose-400',
        urgent: 'bg-rose-500/15 text-rose-400',
    };

    return (
        <span
            className={cn(
                'inline-flex items-center px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wider rounded-full',
                colors[priority]
            )}
        >
            <span
                className={cn('w-1.5 h-1.5 rounded-full mr-1.5', {
                    'bg-zinc-500': priority === 'low',
                    'bg-zinc-300': priority === 'medium',
                    'bg-amber-400': priority === 'high',
                    'bg-rose-400 animate-pulse': priority === 'critical' || priority === 'urgent',
                })}
            />
            {labels[priority]}
        </span>
    );
}

interface TierBadgeProps {
    tier: 'basic' | 'gold' | 'platinum';
}

export function TierBadge({ tier }: TierBadgeProps) {
    const colors: Record<string, string> = {
        basic: 'bg-zinc-900 text-zinc-400 border-white/10',
        gold: 'bg-zinc-900 text-zinc-100 border-zinc-400/70',
        platinum: 'bg-white text-zinc-950 border-white',
    };

    const labels: Record<string, string> = {
        basic: 'Free',
        gold: 'Gold',
        platinum: 'Platinum',
    };

    return (
        <span
            className={cn(
                'inline-flex items-center px-2.5 py-0.5 text-[10px] font-bold uppercase tracking-wider rounded-full border',
                colors[tier]
            )}
        >
            {labels[tier]}
        </span>
    );
}
