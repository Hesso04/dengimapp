'use client';

import React, { useMemo } from 'react';

export function getUpcomingNewYear(): number {
    const now = new Date();
    // October (month index 9) through December -> upcoming year is next year; January+ -> current year
    return now.getMonth() >= 9 ? now.getFullYear() + 1 : now.getFullYear();
}

interface NewYearEffectsProps {
    snowEnabled: boolean;
}

export function NewYearEffects({ snowEnabled }: NewYearEffectsProps) {
    const flakes = useMemo(
        () =>
            Array.from({ length: 28 }, (_, i) => ({
                id: i,
                left: `${(i * 37 + 11) % 100}%`,
                size: 3 + (i % 4) * 1.5,
                duration: 9 + (i % 7) * 1.8,
                delay: -((i * 1.3) % 12),
                opacity: 0.25 + (i % 5) * 0.12,
                isGold: i % 6 === 0,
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
                        backgroundColor: flake.isGold ? '#ECB613' : '#FFFFFF',
                        boxShadow: flake.isGold
                            ? '0 0 10px rgba(236, 182, 19, 0.55)'
                            : '0 0 6px rgba(255, 255, 255, 0.45)',
                        animationDuration: `${flake.duration}s`,
                        animationDelay: `${flake.delay}s`,
                    }}
                />
            ))}
        </div>
    );
}
