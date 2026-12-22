'use client';

import { create } from 'zustand';
import { cn } from '@/lib/utils';

type ToastType = 'success' | 'error' | 'info';

interface ToastItem {
    id: string;
    message: string;
    type: ToastType;
}

interface ToastState {
    toasts: ToastItem[];
    addToast: (message: string, type?: ToastType) => void;
    removeToast: (id: string) => void;
}

export const useToastStore = create<ToastState>((set) => ({
    toasts: [],
    addToast: (message, type = 'info') => {
        const id = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
        set((state) => ({
            toasts: [...state.toasts.slice(-4), { id, message, type }],
        }));
        setTimeout(() => {
            set((state) => ({
                toasts: state.toasts.filter((t) => t.id !== id),
            }));
        }, 3500);
    },
    removeToast: (id) =>
        set((state) => ({
            toasts: state.toasts.filter((t) => t.id !== id),
        })),
}));

export const toast = {
    success: (message: string) => useToastStore.getState().addToast(message, 'success'),
    error: (message: string) => useToastStore.getState().addToast(message, 'error'),
    info: (message: string) => useToastStore.getState().addToast(message, 'info'),
};

export function ToastContainer() {
    const { toasts, removeToast } = useToastStore();

    if (toasts.length === 0) return null;

    return (
        <div
            aria-live="polite"
            className="fixed bottom-5 right-5 z-[120] flex flex-col gap-2.5 max-w-sm w-[calc(100vw-2.5rem)] pointer-events-none"
        >
            {toasts.map((item) => (
                <div
                    key={item.id}
                    className={cn(
                        'pointer-events-auto flex items-center gap-3 px-4 py-3 rounded-xl glass shadow-2xl border animate-slide-up',
                        item.type === 'success' && 'border-emerald-500/30',
                        item.type === 'error' && 'border-rose-500/30',
                        item.type === 'info' && 'border-white/15'
                    )}
                >
                    <span
                        className={cn(
                            'material-symbols-outlined text-lg shrink-0',
                            item.type === 'success' && 'text-emerald-400',
                            item.type === 'error' && 'text-rose-400',
                            item.type === 'info' && 'text-zinc-200'
                        )}
                    >
                        {item.type === 'success' ? 'check_circle' : item.type === 'error' ? 'error' : 'info'}
                    </span>
                    <p className="text-sm font-medium text-zinc-100 flex-1 leading-snug">{item.message}</p>
                    <button
                        type="button"
                        onClick={() => removeToast(item.id)}
                        aria-label="Kapat"
                        className="text-zinc-500 hover:text-white transition-colors p-0.5 shrink-0"
                    >
                        <span className="material-symbols-outlined text-base">close</span>
                    </button>
                </div>
            ))}
        </div>
    );
}
