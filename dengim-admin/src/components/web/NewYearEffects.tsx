'use client';

import React, { useMemo } from 'react';

export function getUpcomingNewYear(): number {
    const now = new Date();
    return now.getMonth() >= 9 ? now.getFullYear() + 1 : now.getFullYear();
}

interface NewYearEffectsProps {
    snowEnabled: boolean;
}

export function NewYearEffects({ snowEnabled }: NewYearEffectsProps) {
    const flakes = useMemo(
        () =>
            Array.from({ length: 26 }, (_, i) => ({
                id: i,
                left: `${(i * 37 + 11) % 100}%`,
                size: 2.5 + (i % 4) * 1.25,
                duration: 10 + (i % 7) * 2,
                delay: -((i * 1.4) % 12),
                opacity: 0.18 + (i % 5) * 0.08,
                isSilver: i % 5 === 0,
            })),
        []
    );

    if (!snowEnabled) return null;

    return (
        <div
            aria-hidden="true"
            className="pointer-events-none fixed inset-0 z-30 overflow-hidden select-none"
        >
            {flakes.map((flake) => (
                <span
                    key={flake.id}
                    className="dengim-snowflake absolute top-[-24px] rounded-full"
                    style={{
                        left: flake.left,
                        width: `${flake.size}px`,
                        height: `${flake.size}px`,
                        opacity: flake.opacity,
                        backgroundColor: flake.isSilver ? '#D4D4D8' : '#FFFFFF',
                        boxShadow: flake.isSilver
                            ? '0 0 8px rgba(212, 212, 216, 0.35)'
                            : '0 0 6px rgba(255, 255, 255, 0.3)',
                        animationDuration: `${flake.duration}s`,
                        animationDelay: `${flake.delay}s`,
                    }}
                />
            ))}
        </div>
    );
}
