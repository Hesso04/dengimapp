'use client';

import { useEffect, useState } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { useAdminStore } from '@/store/adminStore';

const BOOTSTRAP_SUPER_ADMINS = ['omerbedirhano@gmail.com', 'crypthor@gmail.com'];

export function AuthProvider({ children }: { children: React.ReactNode }) {
    const router = useRouter();
    const pathname = usePathname();
    const { setCurrentAdmin, currentAdmin } = useAdminStore();
    const [loading, setLoading] = useState(true);

    // 1. Auth listener (runs once on mount — no infinite dependency loop!)
    useEffect(() => {
        const unsubscribe = onAuthStateChanged(auth, async (user) => {
            if (!user || !user.email) {
                setCurrentAdmin(null);
                setLoading(false);
                return;
            }

            if (!user.emailVerified) {
                await signOut(auth);
                setCurrentAdmin(null);
                setLoading(false);
                return;
            }

            try {
                const adminDoc = await getDoc(doc(db, 'admins', user.email));
                if (adminDoc.exists()) {
                    const data = adminDoc.data();
                    if (data.status === 'inactive') {
                        await signOut(auth);
                        setCurrentAdmin(null);
                        setLoading(false);
                        return;
                    }

                    const validRoles = ['super_admin', 'admin', 'moderator', 'support'] as const;
                    type Role = (typeof validRoles)[number];
                    const role: Role = validRoles.includes(data.role as Role) ? (data.role as Role) : 'admin';

                    setCurrentAdmin({
                        id: user.uid,
                        name: data.name || user.displayName || user.email.split('@')[0] || 'Admin',
                        email: user.email,
                        role,
                    });
                } else if (BOOTSTRAP_SUPER_ADMINS.includes(user.email)) {
                    const newAdminData = {
                        email: user.email,
                        name: user.displayName || 'Süper Yönetici',
                        role: 'super_admin',
                        status: 'active',
                        createdAt: new Date(),
                        lastLogin: new Date(),
                    };
                    await setDoc(doc(db, 'admins', user.email), newAdminData);
                    setCurrentAdmin({
                        id: user.uid,
                        name: newAdminData.name,
                        email: user.email,
                        role: 'super_admin',
                    });
                } else {
                    await signOut(auth);
                    setCurrentAdmin(null);
                }
            } catch (e) {
                console.error('Auth provider check error:', e);
                await signOut(auth);
                setCurrentAdmin(null);
            } finally {
                setLoading(false);
            }
        });

        return () => unsubscribe();
    }, [setCurrentAdmin]);

    // 2. Route protection guard
    useEffect(() => {
        if (loading) return;
        const isAdminRoute = pathname?.startsWith('/admin');
        if (!isAdminRoute) return;

        if (!currentAdmin && pathname !== '/admin/login') {
            router.replace('/admin/login');
        } else if (currentAdmin && pathname === '/admin/login') {
            router.replace('/admin');
        }
    }, [loading, currentAdmin, pathname, router]);

    const isAdminRoute = pathname?.startsWith('/admin');
    const isLoginRoute = pathname === '/admin/login';

    if (isAdminRoute && (loading || (!currentAdmin && !isLoginRoute))) {
        return (
            <div className="flex min-h-screen items-center justify-center bg-background-dark">
                <div className="flex flex-col items-center gap-4">
                    <div className="h-12 w-12 rounded-full border-4 border-primary border-t-transparent animate-spin" />
                    <p className="text-white/50 text-sm">Yetki kontrol ediliyor...</p>
                </div>
            </div>
        );
    }

    return <>{children}</>;
}
