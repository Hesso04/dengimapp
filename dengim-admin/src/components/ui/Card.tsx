'use client';

import { cn } from '@/lib/utils';

interface CardProps {
    children: React.ReactNode;
    className?: string;
    hover?: boolean;
    glass?: boolean;
    padding?: 'none' | 'sm' | 'md' | 'lg';
    onClick?: () => void;
}

export function Card({ children, className, hover = false, glass = false, padding = 'md', onClick }: CardProps) {
    const paddingStyles = {
        none: '',
        sm: 'p-4',
        md: 'p-6',
        lg: 'p-8',
    };

    return (
        <div
            onClick={onClick}
            className={cn(
                'rounded-2xl border',
                glass
                    ? 'glass'
                    : 'bg-surface-dark border-white/[0.08]',
                (hover || onClick) && 'card-hover cursor-pointer',
                paddingStyles[padding],
                className
            )}
        >
            {children}
        </div>
    );
}

interface StatCardProps {
    title: string;
    value: string | number;
    subValue?: string;
    change?: {
        value: number;
        type: 'increase' | 'decrease';
    };
    icon?: React.ReactNode;
    borderColor?: string;
    onClick?: () => void;
}

export function StatCard({ title, value, subValue, change, icon, onClick }: StatCardProps) {
    return (
        <div
            className={cn(
                'bg-surface-dark border border-white/[0.08] p-5 rounded-2xl flex flex-col gap-3 transition-all duration-200',
                onClick && 'cursor-pointer hover:border-white/20 hover:bg-surface-elevated/70 active:scale-[0.99]'
            )}
            onClick={onClick}
        >
            <div className="flex items-center justify-between gap-2">
                <p className="text-zinc-400 text-xs font-medium tracking-wide">{title}</p>
                {icon && (
                    <div className="h-9 w-9 rounded-xl bg-white/[0.04] border border-white/[0.07] flex items-center justify-center text-zinc-200 shrink-0">
                        {icon}
                    </div>
                )}
            </div>
            <div className="flex flex-col">
                <div className="flex items-end justify-between gap-2">
                    <h3 className="text-3xl font-bold text-white tracking-tight tabular-nums">{value}</h3>
                    {change && (
                        <span
                            className={cn(
                                'text-xs font-semibold flex items-center gap-0.5 px-2 py-0.5 rounded-full',
                                change.type === 'increase'
                                    ? 'bg-emerald-500/10 text-emerald-400'
                                    : 'bg-rose-500/10 text-rose-400'
                            )}
                        >
                            <span className="material-symbols-outlined text-sm">
                                {change.type === 'increase' ? 'trending_up' : 'trending_down'}
                            </span>
                            {change.value}%
                        </span>
                    )}
                </div>
                {subValue && (
                    <p className="text-xs text-zinc-500 font-medium mt-1.5">{subValue}</p>
                )}
            </div>
        </div>
    );
}

interface AlertCardProps {
    type: 'success' | 'warning' | 'error' | 'info';
    title: string;
    description?: string;
    time?: string;
    icon?: string;
    onClick?: () => void;
}

export function AlertCard({ type, title, description, time, icon, onClick }: AlertCardProps) {
    const colors = {
        success: 'bg-emerald-500/15 text-emerald-400 border-emerald-500/20',
        warning: 'bg-amber-500/15 text-amber-400 border-amber-500/20',
        error: 'bg-rose-500/15 text-rose-400 border-rose-500/20',
        info: 'bg-white/[0.06] text-zinc-200 border-white/10',
    };

    return (
        <div
            className={cn(
                'flex gap-3.5 p-4 rounded-2xl bg-surface-dark border border-white/[0.08]',
                onClick && 'cursor-pointer hover:border-white/20 hover:bg-surface-elevated/60 transition-colors'
            )}
            onClick={onClick}
        >
            <div className={cn('h-10 w-10 rounded-xl border flex items-center justify-center shrink-0', colors[type])}>
                <span className="material-symbols-outlined text-lg">{icon || 'info'}</span>
            </div>
            <div className="flex-1 overflow-hidden">
                <p className="text-sm font-semibold truncate text-white">{title}</p>
                {description && <p className="text-xs text-zinc-400 mt-0.5 line-clamp-2">{description}</p>}
                {time && <p className="text-[11px] text-zinc-500 font-medium mt-1">{time}</p>}
            </div>
        </div>
    );
}
