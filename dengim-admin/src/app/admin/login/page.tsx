'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import {
    signInWithEmailAndPassword,
    sendPasswordResetEmail,
    GoogleAuthProvider,
    signInWithPopup,
    signOut,
} from 'firebase/auth';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { useAdminStore } from '@/store/adminStore';
import { Input } from '@/components/ui/Input';
import { Button } from '@/components/ui/Button';

const BOOTSTRAP_SUPER_ADMINS = ['omerbedirhano@gmail.com', 'crypthor@gmail.com'];

const checkAdminAccess = async (
    email: string
): Promise<{ isAdmin: boolean; role: string; name: string; reason?: string }> => {
    try {
        const adminDoc = await getDoc(doc(db, 'admins', email));
        if (adminDoc.exists()) {
            const data = adminDoc.data();
            if (data.status === 'inactive') {
                return { isAdmin: false, role: '', name: '', reason: 'Bu yönetici hesabı devre dışı bırakılmış.' };
            }
            return { isAdmin: true, role: data.role || 'admin', name: data.name || email.split('@')[0] };
        }

        if (BOOTSTRAP_SUPER_ADMINS.includes(email)) {
            await setDoc(doc(db, 'admins', email), {
                email,
                name: 'Süper Yönetici',
                role: 'super_admin',
                status: 'active',
                createdAt: new Date(),
                lastLogin: new Date(),
            });
            return { isAdmin: true, role: 'super_admin', name: 'Süper Yönetici' };
        }

        return { isAdmin: false, role: '', name: '', reason: 'Bu hesap admin yetkisine sahip değil.' };
    } catch (error) {
        console.error('Admin check error:', error);
        return { isAdmin: false, role: '', name: '', reason: 'Yetki kontrolü sırasında bir hata oluştu.' };
    }
};

export default function LoginPage() {
    const [email, setEmail] = useState('');
    const [password, setPassword] = useState('');
    const [loading, setLoading] = useState(false);
    const [resetSent, setResetSent] = useState(false);
    const [error, setError] = useState('');
    const router = useRouter();
    const { setCurrentAdmin } = useAdminStore();

    const completeAdminSession = async (
        uid: string,
        userEmail: string,
        emailVerified: boolean,
        fallbackName?: string | null
    ) => {
        if (!emailVerified) {
            await signOut(auth);
            setError('Güvenlik gereği yönetici e-posta adresinizin doğrulanmış olması gerekir.');
            return false;
        }

        const adminCheck = await checkAdminAccess(userEmail);
        if (!adminCheck.isAdmin) {
            await signOut(auth);
            setError(adminCheck.reason || 'Bu hesap admin yetkisine sahip değil.');
            return false;
        }

        await setDoc(doc(db, 'admins', userEmail), { lastLogin: new Date() }, { merge: true });

        const validRoles = ['super_admin', 'admin', 'moderator', 'support'] as const;
        type Role = (typeof validRoles)[number];
        const role: Role = validRoles.includes(adminCheck.role as Role) ? (adminCheck.role as Role) : 'admin';

        setCurrentAdmin({
            id: uid,
            name: adminCheck.name || fallbackName || 'Admin',
            email: userEmail,
            role,
        });
        router.replace('/admin');
        return true;
    };

    const handleLogin = async (e: React.FormEvent) => {
        e.preventDefault();
        setLoading(true);
        setError('');

        try {
            const userCredential = await signInWithEmailAndPassword(auth, email.trim(), password);
            await completeAdminSession(
                userCredential.user.uid,
                userCredential.user.email || '',
                userCredential.user.emailVerified,
                userCredential.user.displayName
            );
        } catch (err: any) {
            console.error('Login Error:', err.code);
            if (
                err.code === 'auth/wrong-password' ||
                err.code === 'auth/user-not-found' ||
                err.code === 'auth/invalid-credential' ||
                err.code === 'auth/invalid-login-credentials'
            ) {
                setError('E-posta veya şifre hatalı. Lütfen kontrol edin.');
            } else if (err.code === 'auth/too-many-requests') {
                setError('Çok fazla başarısız deneme. Lütfen biraz sonra tekrar deneyin.');
            } else {
                setError('Giriş yapılırken bir hata oluştu.');
            }
        } finally {
            setLoading(false);
        }
    };

    const handleGoogleLogin = async () => {
        setLoading(true);
        setError('');
        const provider = new GoogleAuthProvider();
        try {
            const result = await signInWithPopup(auth, provider);
            await completeAdminSession(
                result.user.uid,
                result.user.email || '',
                result.user.emailVerified,
                result.user.displayName
            );
        } catch (err: any) {
            console.error('Google Login Error:', err);
            if (err.code === 'auth/popup-closed-by-user') {
                setError('Giriş penceresi kapatıldı.');
            } else if (err.code === 'auth/operation-not-allowed') {
                setError('Google ile giriş Firebase konsolunda aktif değil.');
            } else {
                setError('Google ile giriş yapılamadı.');
            }
        } finally {
            setLoading(false);
        }
    };

    const handleForgotPassword = async () => {
        if (!email.trim()) {
            setError('Lütfen e-posta adresinizi girin.');
            return;
        }
        try {
            await sendPasswordResetEmail(auth, email.trim());
            setResetSent(true);
            setError('');
        } catch {
            setError('Sıfırlama e-postası gönderilemedi.');
        }
    };

    return (
        <div className="min-h-screen flex flex-col items-center justify-center bg-background-dark bg-grid-subtle p-4 relative">
            <div className="pointer-events-none absolute inset-x-0 top-0 h-72 bg-gradient-to-b from-white/[0.03] to-transparent" />

            <div className="w-full max-w-[400px] relative z-10">
                <div className="bg-surface-dark border border-white/10 rounded-3xl p-8 shadow-2xl space-y-7">
                    <div className="text-center flex flex-col items-center">
                        <img
                            src="/logo.png"
                            alt="Dengim Logo"
                            className="w-12 h-12 rounded-2xl object-cover mb-4 border border-white/15"
                        />
                        <h1 className="text-xl font-extrabold tracking-[0.14em] text-white">DENGİM</h1>
                        <p className="text-zinc-400 text-xs font-medium mt-1">
                            Yönetim Paneli · Yetkili Girişi
                        </p>
                    </div>

                    <form onSubmit={handleLogin} className="space-y-4">
                        <Input
                            label="E-posta"
                            type="email"
                            placeholder="destek@dengim.app"
                            value={email}
                            onChange={(e) => setEmail(e.target.value)}
                            required
                        />

                        <div>
                            <Input
                                label="Şifre"
                                type="password"
                                placeholder="••••••••"
                                value={password}
                                onChange={(e) => setPassword(e.target.value)}
                                required
                            />
                            <div className="flex justify-end mt-1.5">
                                <button
                                    type="button"
                                    onClick={handleForgotPassword}
                                    className="text-xs text-zinc-400 hover:text-white transition-colors cursor-pointer"
                                >
                                    Şifremi Unuttum
                                </button>
                            </div>
                        </div>

                        <Button type="submit" className="w-full h-11 text-sm" loading={loading}>
                            Giriş Yap
                        </Button>
                    </form>

                    <div className="relative">
                        <div className="absolute inset-0 flex items-center">
                            <div className="w-full border-t border-white/[0.08]" />
                        </div>
                        <div className="relative flex justify-center text-[11px] uppercase tracking-wider">
                            <span className="bg-surface-dark px-3 text-zinc-500">veya</span>
                        </div>
                    </div>

                    <button
                        type="button"
                        onClick={handleGoogleLogin}
                        disabled={loading}
                        className="w-full h-11 flex items-center justify-center gap-2.5 bg-zinc-900 hover:bg-zinc-800 border border-white/10 text-zinc-100 text-sm font-semibold rounded-xl transition-all disabled:opacity-50 cursor-pointer"
                    >
                        <img
                            src="https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg"
                            alt="Google"
                            className="w-4 h-4"
                        />
                        Google ile Devam Et
                    </button>

                    {error && (
                        <div className="p-3 rounded-xl bg-rose-500/10 border border-rose-500/20 text-rose-400 text-xs font-medium text-center">
                            {error}
                        </div>
                    )}

                    {resetSent && (
                        <div className="p-3 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs font-medium text-center">
                            Şifre sıfırlama bağlantısı e-posta adresinize gönderildi.
                        </div>
                    )}
                </div>

                <div className="mt-5 text-center">
                    <Link
                        href="/"
                        className="inline-flex items-center gap-1.5 text-xs text-zinc-500 hover:text-white transition-colors"
                    >
                        <span className="material-symbols-outlined text-sm">arrow_back</span>
                        dengim.app ana sayfasına dön
                    </Link>
                </div>
            </div>
        </div>
    );
}
