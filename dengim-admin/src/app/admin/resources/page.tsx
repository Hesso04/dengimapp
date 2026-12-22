'use client';

import React, { useState, useEffect } from 'react';
import Link from 'next/link';
import { Sidebar } from '@/components/layout/Sidebar';
import { Header } from '@/components/layout/Header';
import { BottomNav } from '@/components/layout/BottomNav';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import { toast } from '@/components/ui/Toast';
import { cn } from '@/lib/utils';
import { ResourceService, DEFAULT_RESOURCES, type AppResources } from '@/services/resourceService';

export default function ResourcesPage() {
    const [resources, setResources] = useState<AppResources>(DEFAULT_RESOURCES);
    const [isLoading, setIsLoading] = useState(true);
    const [isSaving, setIsSaving] = useState(false);
    const [activeTab, setActiveTab] = useState<'storefront' | 'legal' | 'support' | 'system'>('storefront');

    useEffect(() => {
        const fetchResources = async () => {
            try {
                const data = await ResourceService.getResources();
                setResources(data);
            } catch (error) {
                console.error('Error fetching resources:', error);
            } finally {
                setIsLoading(false);
            }
        };
        fetchResources();
    }, []);

    const handleSave = async () => {
        setIsSaving(true);
        try {
            await ResourceService.updateResources(resources);
            toast.success('Tüm web vitrin ve kaynak ayarları yayınlandı.');
        } catch (error: any) {
            console.error('Error saving resources:', error);
            toast.error(error?.message || 'Kayıt sırasında hata oluştu.');
        } finally {
            setIsSaving(false);
        }
    };

    const updateField = (field: keyof AppResources, value: any) => {
        setResources((prev) => ({ ...prev, [field]: value }));
    };

    if (isLoading) {
        return (
            <div className="flex min-h-screen bg-background-dark">
                <Sidebar />
                <div className="flex-1 flex flex-col items-center justify-center">
                    <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-primary"></div>
                </div>
            </div>
        );
    }

    const tabs = [
        { id: 'storefront', label: 'Web Vitrin & Yeni Yıl', icon: 'storefront' },
        { id: 'legal', label: 'Yasal / Dökümanlar', icon: 'description' },
        { id: 'support', label: 'Destek & İletişim', icon: 'contact_support' },
        { id: 'system', label: 'Sistem & Uygulama', icon: 'phonelink_setup' },
    ] as const;

    return (
        <div className="flex min-h-screen bg-background-dark">
            <Sidebar />
            <div className="flex-1 flex flex-col">
                <Header />
                <main className="flex-1 overflow-y-auto p-4 md:p-6 pb-24 md:pb-6 custom-scrollbar">
                    <div className="max-w-4xl mx-auto">
                        <div className="mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                            <div>
                                <h2 className="text-2xl font-bold tracking-tight text-white">Vitrin & Kaynak Yönetimi</h2>
                                <p className="text-zinc-400 text-sm mt-0.5">
                                    dengim.app mağaza linkleri, Yeni Yıl teması ve uygulama içi kaynaklar.
                                </p>
                            </div>
                            <Link
                                href="/"
                                target="_blank"
                                rel="noopener noreferrer"
                                className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-surface-dark border border-white/10 hover:border-white/25 text-xs font-semibold text-zinc-200 transition-colors shrink-0 self-start sm:self-auto"
                            >
                                <span className="material-symbols-outlined text-base">open_in_new</span>
                                dengim.app Önizle
                            </Link>
                        </div>

                        <div className="flex gap-2 mb-6 overflow-x-auto pb-2 scrollbar-hide">
                            {tabs.map((tab) => (
                                <button
                                    key={tab.id}
                                    onClick={() => setActiveTab(tab.id)}
                                    className={cn(
                                        'flex items-center gap-2 px-4 py-2.5 rounded-xl text-xs font-semibold transition-all shrink-0 cursor-pointer border',
                                        activeTab === tab.id
                                            ? 'bg-white text-zinc-950 border-white'
                                            : 'bg-surface-dark text-zinc-400 border-white/[0.08] hover:text-white hover:border-white/20'
                                    )}
                                >
                                    <span className="material-symbols-outlined text-lg">{tab.icon}</span>
                                    {tab.label}
                                </button>
                            ))}
                        </div>

                        <div className="space-y-6">
                            {activeTab === 'storefront' && (
                                <div className="space-y-6">
                                    {/* Yeni Yıl Konsepti Kontrol Kartı */}
                                    <Card glass className="space-y-5">
                                        <div className="flex items-center justify-between gap-4">
                                            <div className="flex items-center gap-3">
                                                <div className="w-11 h-11 rounded-xl bg-white/[0.05] border border-white/10 flex items-center justify-center text-white">
                                                    <span className="material-symbols-outlined">ac_unit</span>
                                                </div>
                                                <div>
                                                    <h3 className="text-base font-bold text-white">Yeni Yıl Konsepti (dengim.app)</h3>
                                                    <p className="text-xs text-zinc-400">
                                                        Her yıl tek tıkla açıp kapatabilirsiniz. Yıl numarası otomatik güncellenir.
                                                    </p>
                                                </div>
                                            </div>
                                            <button
                                                type="button"
                                                onClick={() => updateField('newYearThemeEnabled', !resources.newYearThemeEnabled)}
                                                className={cn(
                                                    'relative w-12 h-7 rounded-full transition-colors shrink-0 cursor-pointer',
                                                    resources.newYearThemeEnabled ? 'bg-white' : 'bg-zinc-800 border border-white/10'
                                                )}
                                            >
                                                <span
                                                    className={cn(
                                                        'absolute top-1 w-5 h-5 rounded-full transition-all',
                                                        resources.newYearThemeEnabled ? 'left-6 bg-zinc-950' : 'left-1 bg-zinc-400'
                                                    )}
                                                />
                                            </button>
                                        </div>

                                        <div className="flex items-center justify-between p-4 bg-white/[0.03] rounded-xl border border-white/[0.07]">
                                            <div>
                                                <p className="text-sm font-semibold text-white">Kar Yağışı Animasyonu</p>
                                                <p className="text-xs text-zinc-500">Web sitesinde yumuşak, göz yormayan gümüş kar efekti</p>
                                            </div>
                                            <button
                                                type="button"
                                                onClick={() => updateField('newYearSnowEnabled', !resources.newYearSnowEnabled)}
                                                disabled={!resources.newYearThemeEnabled}
                                                className={cn(
                                                    'relative w-11 h-6 rounded-full transition-colors disabled:opacity-40 cursor-pointer',
                                                    resources.newYearSnowEnabled ? 'bg-white' : 'bg-zinc-800'
                                                )}
                                            >
                                                <span
                                                    className={cn(
                                                        'absolute top-1 w-4 h-4 rounded-full transition-all',
                                                        resources.newYearSnowEnabled ? 'left-6 bg-zinc-950' : 'left-1 bg-zinc-400'
                                                    )}
                                                />
                                            </button>
                                        </div>

                                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                                            <Input
                                                label="Yeni Yıl Mesajı (TR)"
                                                value={resources.newYearBannerText}
                                                onChange={(e) => updateField('newYearBannerText', e.target.value)}
                                                placeholder="Mutlu Yıllar! Yeni yılda ruh eşini bul."
                                            />
                                            <Input
                                                label="New Year Message (EN)"
                                                value={resources.newYearBannerTextEn}
                                                onChange={(e) => updateField('newYearBannerTextEn', e.target.value)}
                                                placeholder="Happy New Year! Find your soulmate this year."
                                            />
                                        </div>
                                    </Card>

                                    {/* Mağaza Linkleri (Vitrin) */}
                                    <Card glass className="space-y-5">
                                        <h3 className="text-lg font-bold text-white">Mağaza İndirme Bağlantıları (dengim.app)</h3>

                                        <div className="p-4 bg-white/5 rounded-xl border border-white/10 space-y-3">
                                            <div className="flex items-center justify-between">
                                                <span className="text-sm font-bold text-white">Google Play Store Butonu</span>
                                                <button
                                                    type="button"
                                                    onClick={() => updateField('playStoreEnabled', !resources.playStoreEnabled)}
                                                    className={cn(
                                                        'px-3 py-1 rounded-lg text-xs font-bold',
                                                        resources.playStoreEnabled
                                                            ? 'bg-emerald-500/20 text-emerald-400'
                                                            : 'bg-white/10 text-white/50'
                                                    )}
                                                >
                                                    {resources.playStoreEnabled ? 'Aktif (Linke Gider)' : 'Pasif (Yakında Modalı)'}
                                                </button>
                                            </div>
                                            <Input
                                                label="Google Play Store URL"
                                                value={resources.playStoreUrl}
                                                onChange={(e) => updateField('playStoreUrl', e.target.value)}
                                                placeholder="https://play.google.com/store/apps/details?id=dengim.kim"
                                            />
                                        </div>

                                        <div className="p-4 bg-white/5 rounded-xl border border-white/10 space-y-3">
                                            <div className="flex items-center justify-between">
                                                <span className="text-sm font-bold text-white">Apple App Store Butonu</span>
                                                <button
                                                    type="button"
                                                    onClick={() => updateField('appStoreEnabled', !resources.appStoreEnabled)}
                                                    className={cn(
                                                        'px-3 py-1 rounded-lg text-xs font-bold',
                                                        resources.appStoreEnabled
                                                            ? 'bg-emerald-500/20 text-emerald-400'
                                                            : 'bg-white/10 text-white/50'
                                                    )}
                                                >
                                                    {resources.appStoreEnabled ? 'Aktif (Linke Gider)' : 'Pasif (Yakında Modalı)'}
                                                </button>
                                            </div>
                                            <Input
                                                label="App Store URL"
                                                value={resources.appStoreUrl}
                                                onChange={(e) => updateField('appStoreUrl', e.target.value)}
                                                placeholder="https://apps.apple.com/app/..."
                                            />
                                        </div>
                                    </Card>

                                    {/* İsteğe Bağlı Duyuru Bandı */}
                                    <Card glass className="space-y-4">
                                        <div className="flex items-center justify-between">
                                            <div>
                                                <h3 className="text-base font-bold text-white">Ek Web Duyuru Bandı</h3>
                                                <p className="text-xs text-white/40">Yeni yıl dışında özel duyuru göstermek isterseniz</p>
                                            </div>
                                            <button
                                                type="button"
                                                onClick={() => updateField('webAnnouncementEnabled', !resources.webAnnouncementEnabled)}
                                                className={cn(
                                                    'relative w-11 h-6 rounded-full transition-colors cursor-pointer',
                                                    resources.webAnnouncementEnabled ? 'bg-white' : 'bg-zinc-800'
                                                )}
                                            >
                                                <span
                                                    className={cn(
                                                        'absolute top-1 w-4 h-4 rounded-full transition-all',
                                                        resources.webAnnouncementEnabled ? 'left-6 bg-zinc-950' : 'left-1 bg-zinc-400'
                                                    )}
                                                />
                                            </button>
                                        </div>
                                        <Input
                                            label="Duyuru Metni"
                                            value={resources.webAnnouncementText}
                                            onChange={(e) => updateField('webAnnouncementText', e.target.value)}
                                            placeholder="Örn: DENGİM v1.3.6 yayında!"
                                        />
                                    </Card>
                                </div>
                            )}

                            {activeTab === 'legal' && (
                                <Card glass className="space-y-4">
                                    <h3 className="text-lg font-bold text-white mb-2">Yasal Bağlantılar</h3>
                                    <div className="space-y-4">
                                        <Input
                                            label="Gizlilik Sözleşmesi URL"
                                            value={resources.privacyPolicyUrl}
                                            onChange={(e) => updateField('privacyPolicyUrl', e.target.value)}
                                            placeholder="https://dengim.app/privacy"
                                        />
                                        <Input
                                            label="Kullanım Koşulları (EULA) URL"
                                            value={resources.termsOfServiceUrl}
                                            onChange={(e) => updateField('termsOfServiceUrl', e.target.value)}
                                            placeholder="https://dengim.app/terms"
                                        />
                                    </div>
                                </Card>
                            )}

                            {activeTab === 'support' && (
                                <div className="space-y-6">
                                    <Card glass className="space-y-4">
                                        <h3 className="text-lg font-bold text-white mb-2">İletişim Bilgileri</h3>
                                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                                            <Input
                                                label="Destek E-posta"
                                                value={resources.supportEmail}
                                                onChange={(e) => updateField('supportEmail', e.target.value)}
                                                placeholder="support@dengim.app"
                                            />
                                            <Input
                                                label="WhatsApp Destek"
                                                value={resources.whatsappNumber}
                                                onChange={(e) => updateField('whatsappNumber', e.target.value)}
                                                placeholder="+905..."
                                            />
                                        </div>
                                    </Card>

                                    <Card glass className="space-y-4">
                                        <h3 className="text-lg font-bold text-white mb-2">Sosyal Medya</h3>
                                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                                            <Input
                                                label="Instagram URL"
                                                value={resources.instagramUrl}
                                                onChange={(e) => updateField('instagramUrl', e.target.value)}
                                            />
                                            <Input
                                                label="Twitter/X URL"
                                                value={resources.twitterUrl}
                                                onChange={(e) => updateField('twitterUrl', e.target.value)}
                                            />
                                        </div>
                                    </Card>
                                </div>
                            )}

                            {activeTab === 'system' && (
                                <div className="space-y-6">
                                    <Card glass className="space-y-4">
                                        <h3 className="text-lg font-bold text-white mb-2">Versiyon & Hoş Geldiniz</h3>
                                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                                            <Input
                                                label="Yayındaki Versiyon"
                                                value={resources.appVersion}
                                                onChange={(e) => updateField('appVersion', e.target.value)}
                                            />
                                            <div className="flex flex-col gap-2">
                                                <label className="text-sm font-medium text-white/70">Zorunlu Güncelleme</label>
                                                <button
                                                    type="button"
                                                    onClick={() => updateField('forceUpdate', !resources.forceUpdate)}
                                                    className={cn(
                                                        'h-10 px-4 rounded-xl text-sm font-bold transition-all border',
                                                        resources.forceUpdate
                                                            ? 'bg-rose-500/20 text-rose-500 border-rose-500/30'
                                                            : 'bg-white/5 text-white/50 border-white/10'
                                                    )}
                                                >
                                                    {resources.forceUpdate ? 'AKTİF (Kullanıcı güncellemeye zorlanır)' : 'PASİF'}
                                                </button>
                                            </div>
                                        </div>
                                        <Input
                                            label="Hoş Geldiniz Mesajı"
                                            value={resources.welcomeMessage}
                                            onChange={(e) => updateField('welcomeMessage', e.target.value)}
                                            multiline
                                        />
                                    </Card>

                                    <Card glass className="space-y-4 border-rose-500/20">
                                        <div className="flex items-center justify-between mb-2">
                                            <h3 className="text-lg font-bold text-white">Bakım Modu</h3>
                                            <button
                                                type="button"
                                                onClick={() => updateField('maintenanceMode', !resources.maintenanceMode)}
                                                className={cn(
                                                    'relative w-14 h-8 rounded-full transition-colors',
                                                    resources.maintenanceMode ? 'bg-rose-500' : 'bg-white/20'
                                                )}
                                            >
                                                <span
                                                    className={cn(
                                                        'absolute top-1 w-6 h-6 rounded-full bg-white shadow-lg transition-transform',
                                                        resources.maintenanceMode ? 'left-7' : 'left-1'
                                                    )}
                                                />
                                            </button>
                                        </div>
                                        <p className="text-xs text-white/50 -mt-2 mb-4">
                                            Aktif edildiğinde tüm kullanıcılar uygulama girişinde bakım mesajını görür.
                                        </p>
                                        <Input
                                            label="Bakım Mesajı"
                                            value={resources.maintenanceMessage}
                                            onChange={(e) => updateField('maintenanceMessage', e.target.value)}
                                            multiline
                                            disabled={!resources.maintenanceMode}
                                        />
                                    </Card>
                                </div>
                            )}

                            <div className="pt-4">
                                <Button
                                    className="w-full h-12 text-sm rounded-xl"
                                    onClick={handleSave}
                                    loading={isSaving}
                                >
                                    {!isSaving && <span className="material-symbols-outlined text-lg">save</span>}
                                    {isSaving ? 'Kaydediliyor...' : 'Tüm Değişiklikleri Yayınla'}
                                </Button>
                            </div>
                        </div>
                    </div>
                </main>
                <BottomNav />
            </div>
        </div>
    );
}
