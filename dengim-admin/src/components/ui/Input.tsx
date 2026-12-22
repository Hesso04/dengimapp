'use client';

import { forwardRef } from 'react';
import { cn } from '@/lib/utils';

interface InputProps extends React.InputHTMLAttributes<HTMLInputElement | HTMLTextAreaElement> {
    label?: string;
    error?: string;
    icon?: React.ReactNode;
    multiline?: boolean;
}

const Input = forwardRef<HTMLInputElement | HTMLTextAreaElement, InputProps>(
    ({ className, label, error, icon, multiline, ...props }, ref) => {
        const inputClasses = cn(
            'w-full bg-zinc-900/70 border border-white/10 rounded-xl px-4 text-zinc-100 text-sm placeholder:text-zinc-500',
            'focus:outline-none focus:border-white/40 focus:ring-2 focus:ring-white/10',
            'transition-all duration-200',
            multiline ? 'py-3 min-h-[120px] resize-none' : 'h-11',
            icon && 'pl-10',
            error && 'border-rose-500/60 focus:border-rose-500 focus:ring-rose-500/20',
            className
        );

        return (
            <div className="space-y-1.5">
                {label && (
                    <label className="text-xs font-medium text-zinc-400 tracking-wide block">
                        {label}
                    </label>
                )}
                <div className="relative">
                    {icon && (
                        <div className="absolute left-3 top-1/2 -translate-y-1/2 text-zinc-500">
                            {icon}
                        </div>
                    )}
                    {multiline ? (
                        <textarea
                            ref={ref as React.Ref<HTMLTextAreaElement>}
                            className={inputClasses}
                            {...(props as React.TextareaHTMLAttributes<HTMLTextAreaElement>)}
                        />
                    ) : (
                        <input
                            ref={ref as React.Ref<HTMLInputElement>}
                            className={inputClasses}
                            {...(props as React.InputHTMLAttributes<HTMLInputElement>)}
                        />
                    )}
                </div>
                {error && (
                    <p className="text-xs text-rose-400">{error}</p>
                )}
            </div>
        );
    }
);

Input.displayName = 'Input';

export { Input };
