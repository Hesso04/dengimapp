'use client';

import { useEffect, useState, useCallback } from 'react';
import { Sidebar } from '@/components/layout/Sidebar';
import { Header } from '@/components/layout/Header';
import { BottomNav } from '@/components/layout/BottomNav';
import { StatCard, AlertCard } from '@/components/ui/Card';
import { GrowthChart, DonutChart } from '@/components/dashboard/Charts';
import { AnalyticsService } from '@/services/analyticsService';
import { ResourceService, type AppResources } from '@/services/resourceService';
import { DashboardStats, ChartDataPoint, GenderDistribution, User } from '@/types';
import { UserService } from '@/services/userService';
import { formatRelativeTime } from '@/lib/utils';
import { Avatar } from '@/components/ui/Avatar';
import Link from 'next/link';

export default function Dashboard() {
    const [stats, setStats] = useState<DashboardStats | null>(null);
    const [genderData, setGenderData] = useState<GenderDistribution | null>(null);
    const [growthData, setGrowthData] = useState<ChartDataPoint[]>([]);
    const [growthDays, setGrowthDays] = useState<7 | 30>(7);
    const [recentUsers, setRecentUsers] = useState<User[]>([]);
    const [onlineStats, setOnlineStats] = useState<{ onlineNow: number; recentlyActive: any[] }>({
        onlineNow: 0,
        recentlyActive: [],
    });
    const [resources, setResources] = useState<AppResources | null>(null);
    const [togglingNewYear, setTogglingNewYear] = useState(false);
    const [loading, setLoading] = useState(true);

    const loadDashboardData = useCallback(async (days: 7 | 30 = growthDays) => {
        setLoading(true);
        try {
            const [statsData, genderStats, growthStats, usersData, onlineData, resData] = await Promise.all([
                AnalyticsService.getDashboardStats(),
                AnalyticsService.getGenderDistribution(),
                AnalyticsService.getUserGrowth(days),
                UserService.getUsers(null, 5),
                AnalyticsService.getOnlineUserStats(),
                ResourceService.getResources(),
            ]);

            setStats(statsData);
            setGenderData(genderStats);
            setGrowthData(growthStats);
            setRecentUsers(usersData.users);
            setOnlineStats(onlineData);
            setResources(resData);
        } catch (error) {
            console.error('Dashboard yüklenirken hata:', error);
        } finally {
            setLoading(false);
        }
    }, [growthDays]);

    useEffect(() => {
        loadDashboardData(7);
    }, []);

    const handleGrowthRangeChange = async (days: 7 | 30) => {
        setGrowthDays(days);
        const growth = await AnalyticsService.getUserGrowth(days);
        setGrowthData(growth);
    };

    const handleQuickToggleNewYear = async () => {
        if (!resources || togglingNewYear) return;
        setTogglingNewYear(true);
        const updated = { ...resources, newYearThemeEnabled: !resources.newYearThemeEnabled };
        try {
            await ResourceService.updateResources(updated);
            setResources(updated);
        } catch (err: any) {
            alert(err?.message || 'Yeni yıl teması güncellenemedi.');
        } finally {
            setTogglingNewYear(false);
        }
    };

    const genderChartData = genderData
        ? [
              { name: 'Erkek', value: genderData.male, color: '#3B82F6' },
              { name: 'Kadın', value: genderData.female, color: '#EC4899' },
          ]
        : [];

    return (
        <div className="flex min-h-screen bg-background-dark">
            <Sidebar />
            <div className="flex-1 flex flex-col min-w-0 overflow-hidden">
                <Header />
                <main className="flex-1 overflow-y-auto p-4 md:p-6 pb-24 md:pb-6 custom-scrollbar">
                    <div className="mb-8 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div>
                            <h1 className="text-2xl font-bold text-white mb-1">Genel Bakış</h1>
                            <p className="text-zinc-400 text-sm">
                                Platform istatistikleri, anlık çevrimiçi veriler ve web vitrin kontrolleri.
                            </p>
                        </div>
                        <div className="flex flex-wrap items-center gap-2.5">
                            {resources && (
                                <button
                                    onClick={handleQuickToggleNewYear}
                                    disabled={togglingNewYear}
                                    className={`flex items-center gap-2 px-3.5 py-2 rounded-full border text-xs font-bold transition-all ${
                                        resources.newYearThemeEnabled
                                            ? 'bg-amber-500/15 border-amber-500/40 text-amber-300 hover:bg-amber-500/25'
                                            : 'bg-white/5 border-white/10 text-zinc-300 hover:bg-white/10'
                                    }`}
                                >
                                    <span className="material-symbols-outlined text-base">ac_unit</span>
                                    <span>
                                        Yeni Yıl Teması: {resources.newYearThemeEnabled ? 'AÇIK' : 'KAPALI'}
                                    </span>
                                </button>
                            )}
                            <button
                                onClick={() => loadDashboardData(growthDays)}
                                disabled={loading}
                                className="flex items-center gap-1.5 px-3.5 py-2 bg-white/5 hover:bg-white/10 border border-white/10 rounded-full text-xs font-bold text-white transition-all"
                            >
                                <span className={`material-symbols-outlined text-base ${loading ? 'animate-spin' : ''}`}>
                                    refresh
                                </span>
                                <span>Yenile</span>
                            </button>
                            <div className="flex items-center gap-2 px-3 py-2 bg-emerald-500/10 rounded-full border border-emerald-500/20">
                                <span className="h-2.5 w-2.5 rounded-full bg-emerald-500 animate-pulse" />
                                <span className="text-xs font-bold text-emerald-400">
                                    {onlineStats.onlineNow} Çevrimiçi
                                </span>
                            </div>
                        </div>
                    </div>

                    {loading ? (
                        <div className="flex justify-center py-20">
                            <div className="h-10 w-10 border-4 border-primary border-t-transparent rounded-full animate-spin" />
                        </div>
                    ) : (
                        <>
                            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
                                <StatCard
                                    title="Anlık Çevrimiçi"
                                    value={onlineStats.onlineNow.toString()}
                                    subValue="Son 5 dakikada aktif"
                                    icon={<span className="material-symbols-outlined text-2xl animate-pulse text-emerald-400">sensors</span>}
                                    borderColor="border-l-emerald-500"
                                />
                                <StatCard
                                    title="Toplam Kullanıcı"
                                    value={stats?.totalUsers?.toString() || '0'}
                                    subValue={`${stats?.newUsersToday || 0} bugün kayıt oldu`}
                                    icon={<span className="material-symbols-outlined text-2xl">group</span>}
                                    borderColor="border-l-primary"
                                />
                                <StatCard
                                    title="Premium Üyeler"
                                    value={stats?.premiumUsers?.toString() || '0'}
                                    subValue={`${((stats?.premiumUsers || 0) / Math.max(1, stats?.totalUsers || 1) * 100).toFixed(1)}% dönüşüm`}
                                    icon={<span className="material-symbols-outlined text-2xl">diamond</span>}
                                    borderColor="border-l-amber-500"
                                />
                                <StatCard
                                    title="Eşleşmeler"
                                    value={stats?.totalMatches?.toString() || '0'}
                                    subValue="Tüm zamanlar"
                                    icon={<span className="material-symbols-outlined text-2xl">favorite</span>}
                                    borderColor="border-l-rose-500"
                                />
                            </div>

                            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 mb-6">
                                <div className="lg:col-span-2 bg-surface-dark rounded-2xl p-6 border border-white/5">
                                    <div className="flex items-center justify-between mb-6">
                                        <h3 className="text-lg font-bold text-white">Kullanıcı Büyümesi</h3>
                                        <select
                                            value={growthDays}
                                            onChange={(e) => handleGrowthRangeChange(Number(e.target.value) as 7 | 30)}
                                            className="bg-zinc-900 border border-white/10 rounded-lg px-3 py-1.5 text-sm text-white focus:outline-none"
                                        >
                                            <option value={7}>Son 7 Gün</option>
                                            <option value={30}>Son 30 Gün</option>
                                        </select>
                                    </div>
                                    <div className="h-[300px]">
                                        <GrowthChart data={growthData} />
                                    </div>
                                </div>

                                <div className="bg-surface-dark rounded-2xl p-6 border border-white/5">
                                    <h3 className="text-lg font-bold text-white mb-6">Cinsiyet Dağılımı</h3>
                                    <div className="h-[300px]">
                                        <DonutChart data={genderChartData} />
                                    </div>
                                </div>
                            </div>

                            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
                                <div className="lg:col-span-2 space-y-6">
                                    <div className="bg-surface-dark rounded-2xl border border-white/5 overflow-hidden">
                                        <div className="p-6 border-b border-white/5 flex items-center justify-between">
                                            <h3 className="text-lg font-bold text-white flex items-center gap-2">
                                                <span className="material-symbols-outlined text-emerald-400 text-base">pulse_alert</span>
                                                Son Aktif Olan Kullanıcılar
                                            </h3>
                                            <span className="text-xs text-zinc-400">Canlı Hareketlilik</span>
                                        </div>
                                        <div className="divide-y divide-white/5">
                                            {onlineStats.recentlyActive.length > 0 ? (
                                                onlineStats.recentlyActive.map((user) => (
                                                    <div key={user.id} className="p-4 flex items-center justify-between hover:bg-white/5 transition-colors">
                                                        <div className="flex items-center gap-3">
                                                            <div className="relative">
                                                                <Avatar src={user.photos?.[0] || ''} name={user.name} />
                                                                {user.isOnline && (
                                                                    <span className="absolute bottom-0 right-0 h-3 w-3 rounded-full bg-emerald-500 border-2 border-surface-dark" />
                                                                )}
                                                            </div>
                                                            <div>
                                                                <p className="font-bold text-white text-sm">{user.name}</p>
                                                                <p className="text-slate-400 text-xs">{user.email || 'E-posta yok'}</p>
                                                            </div>
                                                        </div>
                                                        <span className="text-xs text-emerald-400 font-medium bg-emerald-500/10 px-2.5 py-1 rounded-full border border-emerald-500/20">
                                                            {formatRelativeTime(user.lastActive)}
                                                        </span>
                                                    </div>
                                                ))
                                            ) : (
                                                <div className="p-6 text-center text-slate-500">Çevrimiçi hareketlilik yok.</div>
                                            )}
                                        </div>
                                    </div>

                                    <div className="bg-surface-dark rounded-2xl border border-white/5 overflow-hidden">
                                        <div className="p-6 border-b border-white/5 flex items-center justify-between">
                                            <h3 className="text-lg font-bold text-white">Son Kayıt Olanlar</h3>
                                            <Link href="/admin/users" className="text-xs text-primary font-bold hover:underline">
                                                Tümünü Gör →
                                            </Link>
                                        </div>
                                        <div className="divide-y divide-white/5">
                                            {recentUsers.length > 0 ? (
                                                recentUsers.map((user) => (
                                                    <div key={user.id} className="p-4 flex items-center justify-between hover:bg-white/5 transition-colors">
                                                        <div className="flex items-center gap-3">
                                                            <Avatar src={user.photoUrls?.[0] || ''} name={user.name} />
                                                            <div>
                                                                <p className="font-bold text-white text-sm">{user.name}</p>
                                                                <p className="text-slate-400 text-xs">{user.email || 'E-posta yok'}</p>
                                                            </div>
                                                        </div>
                                                        <span className="text-xs text-slate-500">
                                                            {formatRelativeTime(user.createdAt)}
                                                        </span>
                                                    </div>
                                                ))
                                            ) : (
                                                <div className="p-6 text-center text-slate-500">Henüz yeni kullanıcı yok.</div>
                                            )}
                                        </div>
                                    </div>
                                </div>

                                <div className="space-y-4">
                                    <h3 className="text-lg font-bold text-white">Sistem Uyarıları</h3>
                                    {stats?.pendingReports && stats.pendingReports > 0 ? (
                                        <AlertCard
                                            title="Bekleyen Şikayetler"
                                            description={`${stats.pendingReports} yeni şikayet incelenmeyi bekliyor.`}
                                            time="Şimdi"
                                            type="error"
                                        />
                                    ) : (
                                        <AlertCard
                                            title="Her şey yolunda"
                                            description="İncelenmesi gereken acil bir durum yok."
                                            time="Şimdi"
                                            type="info"
                                        />
                                    )}
                                    <Link
                                        href="/admin/resources"
                                        className="block p-4 rounded-2xl bg-surface-dark border border-white/10 hover:border-primary/40 transition-colors"
                                    >
                                        <div className="flex items-center justify-between mb-1">
                                            <span className="text-sm font-bold text-white flex items-center gap-2">
                                                <span className="material-symbols-outlined text-primary text-lg">storefront</span>
                                                Web Vitrin & Mağaza Linkleri
                                            </span>
                                            <span className="material-symbols-outlined text-white/40 text-sm">arrow_forward</span>
                                        </div>
                                        <p className="text-xs text-zinc-400">
                                            Play Store linki, App Store linki ve Yeni Yıl temasını buradan yönetin.
                                        </p>
                                    </Link>
                                </div>
                            </div>
                        </>
                    )}
                </main>
                <BottomNav />
            </div>
        </div>
    );
}
