'use client';

import { useEffect, useState, useCallback } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { Sidebar } from '@/components/layout/Sidebar';
import { Header } from '@/components/layout/Header';
import { BottomNav } from '@/components/layout/BottomNav';
import { StatCard, AlertCard } from '@/components/ui/Card';
import { GrowthChart, DonutChart } from '@/components/dashboard/Charts';
import { AnalyticsService } from '@/services/analyticsService';
import { ResourceService, type AppResources } from '@/services/resourceService';
import { DashboardStats, ChartDataPoint, GenderDistribution, User } from '@/types';
import { UserService } from '@/services/userService';
import { formatRelativeTime, cn } from '@/lib/utils';
import { Avatar } from '@/components/ui/Avatar';
import { toast } from '@/components/ui/Toast';

export default function Dashboard() {
    const router = useRouter();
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
            const [statsData, genderStats, growthStats, usersData, onlineData, resData] =
                await Promise.all([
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
            toast.error('Dashboard verileri yüklenemedi.');
        } finally {
            setLoading(false);
        }
    }, [growthDays]);

    useEffect(() => {
        loadDashboardData(7);
    }, []);

    const handleGrowthRangeChange = async (days: 7 | 30) => {
        setGrowthDays(days);
        try {
            const growth = await AnalyticsService.getUserGrowth(days);
            setGrowthData(growth);
        } catch {
            toast.error('Büyüme grafiği güncellenemedi.');
        }
    };

    const handleQuickToggleNewYear = async () => {
        if (!resources || togglingNewYear) return;
        setTogglingNewYear(true);
        const nextEnabled = !resources.newYearThemeEnabled;
        const updated = { ...resources, newYearThemeEnabled: nextEnabled };
        try {
            await ResourceService.updateResources(updated);
            setResources(updated);
            toast.success(
                nextEnabled ? 'Yeni Yıl teması aktif edildi.' : 'Yeni Yıl teması kapatıldı.'
            );
        } catch (err: any) {
            toast.error(err?.message || 'Yeni yıl teması güncellenemedi.');
        } finally {
            setTogglingNewYear(false);
        }
    };

    const genderChartData = genderData
        ? [
              { name: 'Erkek', value: genderData.male, color: '#f4f4f5' },
              { name: 'Kadın', value: genderData.female, color: '#71717a' },
          ]
        : [];

    const conversionRate = (
        ((stats?.premiumUsers || 0) / Math.max(1, stats?.totalUsers || 1)) *
        100
    ).toFixed(1);

    return (
        <div className="flex min-h-screen bg-background-dark">
            <Sidebar />
            <div className="flex-1 flex flex-col min-w-0">
                <Header />
                <main className="flex-1 overflow-y-auto p-4 md:p-6 pb-24 md:pb-8 custom-scrollbar">
                    <div className="max-w-7xl mx-auto">
                        {/* Page Header */}
                        <div className="mb-7 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                            <div>
                                <h2 className="text-2xl font-bold tracking-tight text-white">Genel Bakış</h2>
                                <p className="text-zinc-400 text-sm mt-0.5">
                                    Canlı kullanıcı verileri, büyüme eğilimleri ve vitrin kontrolleri.
                                </p>
                            </div>
                            <div className="flex flex-wrap items-center gap-2">
                                {resources && (
                                    <button
                                        type="button"
                                        onClick={handleQuickToggleNewYear}
                                        disabled={togglingNewYear}
                                        className={cn(
                                            'flex items-center gap-2 px-3.5 py-2 rounded-xl border text-xs font-semibold transition-all cursor-pointer disabled:opacity-50',
                                            resources.newYearThemeEnabled
                                                ? 'bg-white text-zinc-950 border-white'
                                                : 'bg-surface-dark border-white/10 text-zinc-300 hover:border-white/25 hover:text-white'
                                        )}
                                    >
                                        <span className="material-symbols-outlined text-base">ac_unit</span>
                                        <span>
                                            Yeni Yıl: {resources.newYearThemeEnabled ? 'AÇIK' : 'KAPALI'}
                                        </span>
                                    </button>
                                )}
                                <button
                                    type="button"
                                    onClick={() => loadDashboardData(growthDays)}
                                    disabled={loading}
                                    className="flex items-center gap-1.5 px-3.5 py-2 bg-surface-dark hover:bg-surface-elevated border border-white/10 rounded-xl text-xs font-semibold text-zinc-200 transition-colors cursor-pointer disabled:opacity-50"
                                >
                                    <span className={cn('material-symbols-outlined text-base', loading && 'animate-spin')}>
                                        refresh
                                    </span>
                                    <span>Yenile</span>
                                </button>
                                <div className="flex items-center gap-2 px-3 py-2 bg-surface-dark rounded-xl border border-white/10">
                                    <span className="h-2 w-2 rounded-full bg-emerald-400 animate-pulse" />
                                    <span className="text-xs font-semibold text-zinc-200 tabular-nums">
                                        {onlineStats.onlineNow} Çevrimiçi
                                    </span>
                                </div>
                            </div>
                        </div>

                        {loading ? (
                            <div className="space-y-6">
                                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                                    {[0, 1, 2, 3].map((i) => (
                                        <div
                                            key={i}
                                            className="h-32 rounded-2xl bg-surface-dark border border-white/[0.06] animate-pulse"
                                        />
                                    ))}
                                </div>
                                <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
                                    <div className="lg:col-span-2 h-80 rounded-2xl bg-surface-dark border border-white/[0.06] animate-pulse" />
                                    <div className="h-80 rounded-2xl bg-surface-dark border border-white/[0.06] animate-pulse" />
                                </div>
                            </div>
                        ) : (
                            <div className="space-y-6">
                                {/* KPI Row */}
                                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                                    <StatCard
                                        title="Anlık Çevrimiçi"
                                        value={onlineStats.onlineNow.toLocaleString('tr-TR')}
                                        subValue="Son 5 dakikada aktif"
                                        icon={<span className="material-symbols-outlined text-xl text-emerald-400">sensors</span>}
                                        onClick={() => router.push('/admin/users')}
                                    />
                                    <StatCard
                                        title="Toplam Kullanıcı"
                                        value={(stats?.totalUsers || 0).toLocaleString('tr-TR')}
                                        subValue={`+${stats?.newUsersToday || 0} bugün kayıt oldu`}
                                        icon={<span className="material-symbols-outlined text-xl">group</span>}
                                        onClick={() => router.push('/admin/users')}
                                    />
                                    <StatCard
                                        title="Premium Üyeler"
                                        value={(stats?.premiumUsers || 0).toLocaleString('tr-TR')}
                                        subValue={`%${conversionRate} dönüşüm oranı`}
                                        icon={<span className="material-symbols-outlined text-xl">diamond</span>}
                                        onClick={() => router.push('/admin/premium')}
                                    />
                                    <StatCard
                                        title="Toplam Eşleşme"
                                        value={(stats?.totalMatches || 0).toLocaleString('tr-TR')}
                                        subValue={
                                            stats?.pendingReports
                                                ? `${stats.pendingReports} bekleyen şikayet`
                                                : 'Tüm zamanlar'
                                        }
                                        icon={<span className="material-symbols-outlined text-xl">favorite</span>}
                                        onClick={() =>
                                            router.push(
                                                stats?.pendingReports ? '/admin/reports' : '/admin/analytics'
                                            )
                                        }
                                    />
                                </div>

                                {/* Charts Row */}
                                <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
                                    <div className="lg:col-span-2 bg-surface-dark rounded-2xl p-6 border border-white/[0.08]">
                                        <div className="flex items-center justify-between gap-4 mb-6">
                                            <div>
                                                <h3 className="text-base font-bold text-white">Kullanıcı Büyümesi</h3>
                                                <p className="text-xs text-zinc-500 mt-0.5">Günlük yeni kayıt eğilimi</p>
                                            </div>
                                            <div className="flex items-center p-0.5 rounded-xl bg-zinc-900 border border-white/[0.08]">
                                                {([7, 30] as const).map((days) => (
                                                    <button
                                                        key={days}
                                                        type="button"
                                                        onClick={() => handleGrowthRangeChange(days)}
                                                        className={cn(
                                                            'px-3 py-1.5 rounded-lg text-xs font-semibold transition-colors cursor-pointer',
                                                            growthDays === days
                                                                ? 'bg-white text-zinc-950'
                                                                : 'text-zinc-400 hover:text-white'
                                                        )}
                                                    >
                                                        {days} Gün
                                                    </button>
                                                ))}
                                            </div>
                                        </div>
                                        <div className="h-[280px]">
                                            <GrowthChart data={growthData} />
                                        </div>
                                    </div>

                                    <div className="bg-surface-dark rounded-2xl p-6 border border-white/[0.08]">
                                        <div className="mb-4">
                                            <h3 className="text-base font-bold text-white">Cinsiyet Dağılımı</h3>
                                            <p className="text-xs text-zinc-500 mt-0.5">Kayıtlı profillerin oranı</p>
                                        </div>
                                        <DonutChart data={genderChartData} centerLabel="Toplam" />
                                    </div>
                                </div>

                                {/* Activity & Quick Actions */}
                                <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
                                    <div className="lg:col-span-2 space-y-5">
                                        <div className="bg-surface-dark rounded-2xl border border-white/[0.08] overflow-hidden">
                                            <div className="px-5 py-4 border-b border-white/[0.06] flex items-center justify-between">
                                                <h3 className="text-sm font-bold text-white flex items-center gap-2">
                                                    <span className="h-2 w-2 rounded-full bg-emerald-400" />
                                                    Son Aktif Kullanıcılar
                                                </h3>
                                                <span className="text-[11px] text-zinc-500">Canlı akış</span>
                                            </div>
                                            <div className="divide-y divide-white/[0.05]">
                                                {onlineStats.recentlyActive.length > 0 ? (
                                                    onlineStats.recentlyActive.map((user) => (
                                                        <div
                                                            key={user.id}
                                                            className="px-5 py-3.5 flex items-center justify-between hover:bg-white/[0.02] transition-colors"
                                                        >
                                                            <div className="flex items-center gap-3 min-w-0">
                                                                <div className="relative shrink-0">
                                                                    <Avatar src={user.photos?.[0] || ''} name={user.name} />
                                                                    {user.isOnline && (
                                                                        <span className="absolute bottom-0 right-0 h-2.5 w-2.5 rounded-full bg-emerald-400 border-2 border-surface-dark" />
                                                                    )}
                                                                </div>
                                                                <div className="min-w-0">
                                                                    <p className="font-semibold text-white text-sm truncate">
                                                                        {user.name}
                                                                    </p>
                                                                    <p className="text-zinc-500 text-xs truncate">
                                                                        {user.email || 'E-posta yok'}
                                                                    </p>
                                                                </div>
                                                            </div>
                                                            <span className="text-[11px] text-zinc-300 font-medium bg-white/[0.05] px-2.5 py-1 rounded-full border border-white/[0.08] shrink-0">
                                                                {formatRelativeTime(user.lastActive)}
                                                            </span>
                                                        </div>
                                                    ))
                                                ) : (
                                                    <div className="p-8 text-center text-xs text-zinc-500">
                                                        Çevrimiçi hareketlilik yok.
                                                    </div>
                                                )}
                                            </div>
                                        </div>

                                        <div className="bg-surface-dark rounded-2xl border border-white/[0.08] overflow-hidden">
                                            <div className="px-5 py-4 border-b border-white/[0.06] flex items-center justify-between">
                                                <h3 className="text-sm font-bold text-white">Son Kayıt Olanlar</h3>
                                                <Link
                                                    href="/admin/users"
                                                    className="text-xs text-zinc-300 hover:text-white font-medium transition-colors"
                                                >
                                                    Tümünü Gör →
                                                </Link>
                                            </div>
                                            <div className="divide-y divide-white/[0.05]">
                                                {recentUsers.length > 0 ? (
                                                    recentUsers.map((user) => (
                                                        <div
                                                            key={user.id}
                                                            className="px-5 py-3.5 flex items-center justify-between hover:bg-white/[0.02] transition-colors"
                                                        >
                                                            <div className="flex items-center gap-3 min-w-0">
                                                                <Avatar src={user.photoUrls?.[0] || ''} name={user.name} />
                                                                <div className="min-w-0">
                                                                    <p className="font-semibold text-white text-sm truncate">
                                                                        {user.name}
                                                                    </p>
                                                                    <p className="text-zinc-500 text-xs truncate">
                                                                        {user.email || 'E-posta yok'}
                                                                    </p>
                                                                </div>
                                                            </div>
                                                            <span className="text-xs text-zinc-500 shrink-0">
                                                                {formatRelativeTime(user.createdAt)}
                                                            </span>
                                                        </div>
                                                    ))
                                                ) : (
                                                    <div className="p-8 text-center text-xs text-zinc-500">
                                                        Henüz yeni kullanıcı yok.
                                                    </div>
                                                )}
                                            </div>
                                        </div>
                                    </div>

                                    {/* Right Column */}
                                    <div className="space-y-4">
                                        <h3 className="text-sm font-bold text-white">Durum & Hızlı İşlemler</h3>

                                        {stats?.pendingReports && stats.pendingReports > 0 ? (
                                            <AlertCard
                                                title="Bekleyen Şikayetler"
                                                description={`${stats.pendingReports} yeni şikayet incelenmeyi bekliyor.`}
                                                time="Hemen incele"
                                                type="error"
                                                icon="report"
                                                onClick={() => router.push('/admin/reports')}
                                            />
                                        ) : (
                                            <AlertCard
                                                title="Her şey yolunda"
                                                description="İncelenmesi gereken acil şikayet bulunmuyor."
                                                time="Güncel"
                                                type="success"
                                                icon="check_circle"
                                            />
                                        )}

                                        <div className="space-y-2.5 pt-1">
                                            <Link
                                                href="/admin/resources"
                                                className="group flex items-center gap-3.5 p-4 rounded-2xl bg-surface-dark border border-white/[0.08] hover:border-white/20 hover:bg-surface-elevated/60 transition-all"
                                            >
                                                <div className="w-10 h-10 rounded-xl bg-white/[0.05] border border-white/[0.08] flex items-center justify-center text-white shrink-0">
                                                    <span className="material-symbols-outlined text-xl">storefront</span>
                                                </div>
                                                <div className="flex-1 min-w-0">
                                                    <p className="text-sm font-semibold text-white">Vitrin & Yeni Yıl</p>
                                                    <p className="text-xs text-zinc-500 truncate">
                                                        Mağaza linkleri ve yılbaşı teması
                                                    </p>
                                                </div>
                                                <span className="material-symbols-outlined text-zinc-500 group-hover:text-white text-base transition-colors">
                                                    arrow_forward
                                                </span>
                                            </Link>

                                            <Link
                                                href="/admin/notifications"
                                                className="group flex items-center gap-3.5 p-4 rounded-2xl bg-surface-dark border border-white/[0.08] hover:border-white/20 hover:bg-surface-elevated/60 transition-all"
                                            >
                                                <div className="w-10 h-10 rounded-xl bg-white/[0.05] border border-white/[0.08] flex items-center justify-center text-white shrink-0">
                                                    <span className="material-symbols-outlined text-xl">notifications</span>
                                                </div>
                                                <div className="flex-1 min-w-0">
                                                    <p className="text-sm font-semibold text-white">Bildirim Gönder</p>
                                                    <p className="text-xs text-zinc-500 truncate">
                                                        Tüm üyelere duyuru ilet
                                                    </p>
                                                </div>
                                                <span className="material-symbols-outlined text-zinc-500 group-hover:text-white text-base transition-colors">
                                                    arrow_forward
                                                </span>
                                            </Link>

                                            <Link
                                                href="/admin/moderation"
                                                className="group flex items-center gap-3.5 p-4 rounded-2xl bg-surface-dark border border-white/[0.08] hover:border-white/20 hover:bg-surface-elevated/60 transition-all"
                                            >
                                                <div className="w-10 h-10 rounded-xl bg-white/[0.05] border border-white/[0.08] flex items-center justify-center text-white shrink-0">
                                                    <span className="material-symbols-outlined text-xl">verified_user</span>
                                                </div>
                                                <div className="flex-1 min-w-0">
                                                    <p className="text-sm font-semibold text-white">Moderasyon Kuyruğu</p>
                                                    <p className="text-xs text-zinc-500 truncate">
                                                        Mavi tik & profil doğrulama
                                                    </p>
                                                </div>
                                                <span className="material-symbols-outlined text-zinc-500 group-hover:text-white text-base transition-colors">
                                                    arrow_forward
                                                </span>
                                            </Link>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        )}
                    </div>
                </main>
                <BottomNav />
            </div>
        </div>
    );
}
