'use client';

import { useState, useEffect } from 'react';
import Link from 'next/link';
import Image from 'next/image';
import { ResourceService, DEFAULT_RESOURCES, type AppResources } from '@/services/resourceService';
import { NewYearEffects, getUpcomingNewYear } from '@/components/web/NewYearEffects';

export default function LandingPage() {
    const [lang, setLang] = useState<'tr' | 'en'>('tr');
    const [resources, setResources] = useState<AppResources>(DEFAULT_RESOURCES);
    const [showDownloadModal, setShowDownloadModal] = useState(false);
    const [activeFaq, setActiveFaq] = useState<number | null>(0);
    const [showCookieBanner, setShowCookieBanner] = useState(false);
    const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
    const [upcomingYear, setUpcomingYear] = useState<number>(2027);

    useEffect(() => {
        setUpcomingYear(getUpcomingNewYear());
        const consent = localStorage.getItem('dengim_cookie_consent');
        if (!consent) {
            setShowCookieBanner(true);
        }
        ResourceService.getResources().then(setResources).catch(() => {});
    }, []);

    const handleCookieChoice = (choice: 'accepted' | 'rejected') => {
        localStorage.setItem('dengim_cookie_consent', choice);
        setShowCookieBanner(false);
    };

    const toggleFaq = (index: number) => {
        setActiveFaq(activeFaq === index ? null : index);
    };

    const isNewYear = Boolean(resources.newYearThemeEnabled);

    const translations = {
        tr: {
            features: 'Özellikler',
            howItWorks: 'Nasıl Çalışır',
            safety: 'Güvenlik',
            faq: 'SSS',
            download: 'Hemen İndir',
            heroBadge: isNewYear
                ? `${upcomingYear} Özel • Sade & Ses Odaklı`
                : 'Dengim v1.3.7 yayında',
            heroTitle1: 'Gerçek bağlar,',
            heroTitle2: 'sade bir başlangıç.',
            heroSub:
                'Göz yormayan modern arayüz, gerçek ses profilleri, Mavi Tik doğrulama ve anlık profil aramasıyla karmaşadan uzak bir tanışma deneyimi.',
            appStoreSub: 'App Store',
            appStoreLabel: resources.appStoreEnabled && resources.appStoreUrl ? 'İndir' : 'Çok Yakında',
            playStoreSub: 'Google Play',
            playStoreLabel: 'Hemen İndir',
            heroFootnote: 'Android\'de ücretsiz · Gold & Platinum seçenekleriyle',
            mockOnline: 'Aktif',
            mockTitle: 'Ses Profili',
            mockUser: 'Ceren, 24',
            mockRole: 'Mimar',
            mockLocation: 'İstanbul • 4 km',
            mockGoal: 'Ciddi İlişki',
            pillars: [
                { icon: 'mic', title: 'Sesli Profiller', desc: 'Fotoğrafların ötesinde gerçek enerji.' },
                { icon: 'verified', title: 'Mavi Tik Doğrulama', desc: 'Selfie onayı ve aktif moderasyon.' },
                { icon: 'shield', title: 'KVKK & TLS Güvenlik', desc: 'Şifreli iletişim, tek tıkla silme.' },
                { icon: 'bolt', title: 'Ücretsiz Başlangıç', desc: 'Hemen indir, keşfetmeye başla.' },
            ],
            featuresBadge: 'Öne Çıkanlar',
            featuresTitle: 'Gereksiz gürültü yok. Sadece anlamlı eşleşmeler.',
            featuresSub: 'Her detayı sade, hızlı ve güvenilir bir tanışma deneyimi için yeniden tasarlandı.',
            featureCards: [
                {
                    icon: 'mic',
                    title: 'Sesli Profiller',
                    desc: 'Doğal ses tanıtımını profiline ekle; mesajlaşmadan önce karşı tarafın enerjisini hisset.',
                },
                {
                    icon: 'verified',
                    title: 'Mavi Tik Doğrulama',
                    desc: 'Selfie doğrulama ve sürekli moderasyonla sahte hesapları uzak tutan güvenli topluluk.',
                },
                {
                    icon: 'search',
                    title: 'Anlık Profil Arama & Filtreler',
                    desc: 'İsim, şehir veya meslekle Türkçe karakter duyarsız arama ve gelişmiş tercih filtreleri.',
                },
                {
                    icon: 'contrast',
                    title: 'Koyu & Açık Monokrom Tema',
                    desc: 'Göz yormayan siyah-beyaz-gri palet ve 60fps akıcı geçişlerle her ortamda rahat kullanım.',
                },
                {
                    icon: 'workspace_premium',
                    title: 'Gold & Platinum Ayrıcalıkları',
                    desc: 'Özel profil rozetleri, reklamsız deneyim, sınırsız beğeni ve seni beğenenleri görme imkânı.',
                },
                {
                    icon: 'chat_bubble',
                    title: 'Hızlı Eşleşme & Sohbet',
                    desc: 'Bildirimden doğrudan sohbete geçiş, Süper Beğeni uyarıları ve kesintisiz anlık mesajlaşma.',
                },
            ],
            howBadge: '3 Adım',
            howTitle: 'Nasıl Çalışır?',
            steps: [
                {
                    num: '01',
                    title: 'Profilini Oluştur',
                    desc: 'Fotoğraflarını, ilgi alanlarını ve istersen kısa ses tanıtımını ekleyerek profilini tamamla.',
                },
                {
                    num: '02',
                    title: 'Dengini Keşfet',
                    desc: 'Akıllı filtreler veya profil aramasıyla sana en uygun profilleri sade akışta incele.',
                },
                {
                    num: '03',
                    title: 'Sohbete Başla',
                    desc: 'Karşılıklı beğeni veya Süper Beğeni ile anında eşleş, yazılı ve sesli mesajlarla bağ kur.',
                },
            ],
            safetyBadge: 'Güvenlik & Gizlilik',
            safetyTitle: 'Kontrol her zaman sende.',
            safetySub:
                'Dengim\'de verileriniz ve deneyiminiz şeffaf güvenlik kurallarıyla korunur.',
            safetyItems: [
                {
                    icon: 'photo_camera_front',
                    title: 'Selfie Doğrulama',
                    desc: 'Gerçek kullanıcıları Mavi Tik rozetiyle ayırt ederek güvenle sohbet başlatın.',
                },
                {
                    icon: 'block',
                    title: 'Engelleme & Şikayet',
                    desc: 'İstenmeyen hesapları tek dokunuşla engelleyin veya moderasyon ekibimize bildirin.',
                },
                {
                    icon: 'delete_outline',
                    title: 'Kalıcı Veri Silme',
                    desc: 'KVKK ve GDPR kapsamında hesabınızı ve tüm verilerinizi dilediğiniz an silin.',
                },
            ],
            faqBadge: 'SSS',
            faqTitle: 'Sıkça Sorulan Sorular',
            faqList: [
                {
                    q: 'Dengim\'i kullanmak ücretsiz mi?',
                    a: 'Evet. Dengim\'i ücretsiz indirip profil oluşturabilir, keşfedebilir ve eşleşmelerinizle mesajlaşabilirsiniz. Reklamsız kullanım, özel rozetler ve sınırsız haklar için Gold veya Platinum üyelikleri tercih edebilirsiniz.',
                },
                {
                    q: 'Sesli profil tanıtımı zorunlu mu?',
                    a: 'Hayır, tamamen isteğe bağlıdır. Ancak sesli tanıtım ekleyen profiller karşı tarafta daha samimi bir ilk izlenim bırakarak çok daha yüksek etkileşim alır.',
                },
                {
                    q: 'Verilerim nasıl korunuyor?',
                    a: 'Tüm verileriniz TLS şifreli bağlantılar ve katı Firebase güvenlik kurallarıyla korunur; konum bilginiz yalnızca keşif sıralaması için kullanılır ve üçüncü taraflara satılmaz.',
                },
                {
                    q: 'Hangi platformlarda kullanabilirim?',
                    a: resources.appStoreEnabled && resources.appStoreUrl
                        ? 'Dengim şu an hem Android (Google Play Store) hem de iOS (App Store) cihazlarda aktiftir.'
                        : 'Dengim şu an Android (Google Play Store) üzerinden yayındadır. iOS (App Store) sürümü ilerleyen dönemde duyurulacaktır.',
                },
            ],
            ctaTitle: 'Sade ve gerçek bir başlangıca hazır mısın?',
            ctaSub: 'Dengim\'i ücretsiz indir, profilini oluştur ve seninle aynı frekanstaki insanlarla tanış.',
            ctaBtn: 'Google Play\'den İndir',
            cookieText:
                'Tercihlerinizi hatırlamak için zorunlu tarayıcı depolamasını kullanıyoruz.',
            cookieAccept: 'Kabul Et',
            cookieReject: 'Reddet',
            footerDesc: 'Sade tasarım, sesli profiller ve güvenli eşleşme deneyimi.',
            footerProduct: 'Ürün',
            footerLegal: 'Yasal',
            footerContact: 'İletişim',
            footerTerms: 'Kullanım Koşulları',
            footerPrivacy: 'Gizlilik Politikası',
            footerKvkk: 'KVKK / Veri Talebi',
            footerRights: 'Tüm hakları saklıdır.',
            modalTitle: 'Dengim\'i İndir',
            modalDesc: 'Resmi uygulama mağazalarından güvenle indirebilirsiniz.',
            modalPlayCta: 'Google Play\'den İndir',
            modalIosSoon: 'App Store sürümü yakında',
        },
        en: {
            features: 'Features',
            howItWorks: 'How It Works',
            safety: 'Safety',
            faq: 'FAQ',
            download: 'Download',
            heroBadge: isNewYear
                ? `${upcomingYear} Edition • Minimal & Voice-First`
                : 'Dengim v1.3.7 is live',
            heroTitle1: 'Real connections,',
            heroTitle2: 'effortlessly simple.',
            heroSub:
                'A calm, clutter-free dating experience featuring voice introductions, verified Blue Tick profiles, and instant search.',
            appStoreSub: 'App Store',
            appStoreLabel: resources.appStoreEnabled && resources.appStoreUrl ? 'Download' : 'Coming Soon',
            playStoreSub: 'Google Play',
            playStoreLabel: 'Get it now',
            heroFootnote: 'Free on Android · Optional Gold & Platinum plans',
            mockOnline: 'Active',
            mockTitle: 'Voice Intro',
            mockUser: 'Ceren, 24',
            mockRole: 'Architect',
            mockLocation: 'Istanbul • 4 km',
            mockGoal: 'Serious',
            pillars: [
                { icon: 'mic', title: 'Voice Intros', desc: 'Hear real warmth before messaging.' },
                { icon: 'verified', title: 'Blue Tick Verified', desc: 'Selfie checks and active moderation.' },
                { icon: 'shield', title: 'GDPR & TLS Security', desc: 'Encrypted data, instant deletion.' },
                { icon: 'bolt', title: 'Free to Start', desc: 'Download and discover right away.' },
            ],
            featuresBadge: 'Highlights',
            featuresTitle: 'No unnecessary noise. Just meaningful matches.',
            featuresSub: 'Every screen is crafted for clarity, speed, and genuine conversation.',
            featureCards: [
                {
                    icon: 'mic',
                    title: 'Voice Profiles',
                    desc: 'Add a short natural voice intro so matches connect with your real personality.',
                },
                {
                    icon: 'verified',
                    title: 'Blue Tick Verification',
                    desc: 'Selfie verification and active moderation keep the community authentic.',
                },
                {
                    icon: 'search',
                    title: 'Instant Search & Filters',
                    desc: 'Find profiles instantly by name, city, or job alongside tailored filters.',
                },
                {
                    icon: 'contrast',
                    title: 'Dark & Light Monochrome',
                    desc: 'An eye-friendly black, white, and grey palette with smooth 60fps transitions.',
                },
                {
                    icon: 'workspace_premium',
                    title: 'Gold & Platinum Badges',
                    desc: 'Subtle member badges, ad-free browsing, unlimited likes, and Likes You access.',
                },
                {
                    icon: 'chat_bubble',
                    title: 'Direct Chat & Alerts',
                    desc: 'Jump straight into chats from notifications, plus instant Super Like alerts.',
                },
            ],
            howBadge: '3 Steps',
            howTitle: 'How It Works',
            steps: [
                {
                    num: '01',
                    title: 'Build Your Profile',
                    desc: 'Add photos, interests, and an optional voice intro that reflects you.',
                },
                {
                    num: '02',
                    title: 'Discover Matches',
                    desc: 'Use smart filters or instant search to browse profiles in a calm feed.',
                },
                {
                    num: '03',
                    title: 'Start Talking',
                    desc: 'Match mutually or send a Super Like to chat via text and voice.',
                },
            ],
            safetyBadge: 'Safety & Privacy',
            safetyTitle: 'You stay in control.',
            safetySub: 'Your data and interactions are protected by transparent security controls.',
            safetyItems: [
                {
                    icon: 'photo_camera_front',
                    title: 'Selfie Verification',
                    desc: 'Recognize verified people with the Blue Tick badge and connect confidently.',
                },
                {
                    icon: 'block',
                    title: 'Block & Report',
                    desc: 'Block unwanted accounts in one tap or escalate directly to moderation.',
                },
                {
                    icon: 'delete_outline',
                    title: 'Permanent Data Erasure',
                    desc: 'Delete your account and all associated data anytime under GDPR / KVKK.',
                },
            ],
            faqBadge: 'FAQ',
            faqTitle: 'Frequently Asked Questions',
            faqList: [
                {
                    q: 'Is Dengim free to use?',
                    a: 'Yes. You can download Dengim, create a profile, discover, and chat for free. Optional Gold and Platinum plans unlock ad-free usage, badges, and unlimited limits.',
                },
                {
                    q: 'Is a voice intro required?',
                    a: 'No, it is optional. Profiles with a voice intro tend to receive noticeably stronger engagement.',
                },
                {
                    q: 'How is my data protected?',
                    a: 'Data is secured over TLS with strict Firebase security rules. Location is used only for discovery sorting and never sold.',
                },
                {
                    q: 'Which platforms are supported?',
                    a: resources.appStoreEnabled && resources.appStoreUrl
                        ? 'Dengim is currently live on both Android (Google Play Store) and iOS (App Store).'
                        : 'Dengim is currently live on Android (Google Play Store). iOS (App Store) availability will be announced later.',
                },
            ],
            ctaTitle: 'Ready for a simpler, more genuine start?',
            ctaSub: 'Download Dengim for free, set up your profile, and meet people who match your energy.',
            ctaBtn: 'Get it on Google Play',
            cookieText: 'We use essential browser storage to remember your preferences.',
            cookieAccept: 'Accept',
            cookieReject: 'Decline',
            footerDesc: 'Minimal design, voice profiles, and safe matchmaking.',
            footerProduct: 'Product',
            footerLegal: 'Legal',
            footerContact: 'Contact',
            footerTerms: 'Terms of Service',
            footerPrivacy: 'Privacy Policy',
            footerKvkk: 'GDPR / KVKK Request',
            footerRights: 'All rights reserved.',
            modalTitle: 'Download Dengim',
            modalDesc: 'Install the official app securely from the store below.',
            modalPlayCta: 'Get it on Google Play',
            modalIosSoon: 'App Store coming soon',
        },
    };

    const t = translations[lang];
    const hasPlayUrl = resources.playStoreEnabled && Boolean(resources.playStoreUrl?.trim());
    const hasAppStoreUrl = resources.appStoreEnabled && Boolean(resources.appStoreUrl?.trim());
    const activeBannerText = isNewYear
        ? `${upcomingYear} · ${lang === 'tr' ? resources.newYearBannerText : resources.newYearBannerTextEn}`
        : resources.webAnnouncementEnabled && resources.webAnnouncementText
          ? resources.webAnnouncementText
          : '';
    const supportEmail = resources.supportEmail || 'destek@dengim.app';

    return (
        <div className="min-h-screen bg-[#09090B] text-zinc-100 font-display selection:bg-white selection:text-zinc-950 overflow-x-hidden">
            {isNewYear && <NewYearEffects snowEnabled={resources.newYearSnowEnabled} />}

            {/* Header */}
            <header className="fixed top-0 left-0 right-0 z-50 bg-[#09090B]/80 backdrop-blur-xl border-b border-white/[0.07]">
                {activeBannerText && (
                    <div className="w-full px-4 py-1.5 text-center text-xs font-medium tracking-wide border-b border-white/10 bg-zinc-900/95 text-zinc-200 flex items-center justify-center gap-2">
                        {isNewYear && (
                            <span className="inline-flex items-center px-1.5 py-0.5 rounded bg-white text-zinc-950 text-[10px] font-bold uppercase tracking-wider">
                                {upcomingYear}
                            </span>
                        )}
                        <span>{activeBannerText}</span>
                    </div>
                )}
                <div className="px-5 sm:px-6 h-16 max-w-6xl mx-auto flex items-center justify-between gap-4">
                    <Link href="/" className="flex items-center gap-2.5 shrink-0">
                        <div className="w-8 h-8 relative rounded-lg overflow-hidden border border-white/15 bg-zinc-900 flex items-center justify-center">
                            <Image src="/logo.png" alt="Dengim" width={32} height={32} className="object-cover" />
                        </div>
                        <span className="text-base font-extrabold tracking-[0.14em] text-white">DENGİM</span>
                    </Link>

                    <nav className="hidden md:flex items-center gap-7 text-[13px] font-medium text-zinc-400">
                        <a href="#features" className="hover:text-white transition-colors">{t.features}</a>
                        <a href="#how-it-works" className="hover:text-white transition-colors">{t.howItWorks}</a>
                        <a href="#safety" className="hover:text-white transition-colors">{t.safety}</a>
                        <a href="#faq" className="hover:text-white transition-colors">{t.faq}</a>
                    </nav>

                    <div className="hidden md:flex items-center gap-3">
                        <div className="flex items-center bg-zinc-900/90 border border-white/[0.08] rounded-lg p-0.5 text-[11px] font-semibold">
                            <button
                                type="button"
                                onClick={() => setLang('tr')}
                                className={`px-2.5 py-1 rounded-md transition-colors cursor-pointer ${
                                    lang === 'tr' ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                                }`}
                            >
                                TR
                            </button>
                            <button
                                type="button"
                                onClick={() => setLang('en')}
                                className={`px-2.5 py-1 rounded-md transition-colors cursor-pointer ${
                                    lang === 'en' ? 'bg-white text-zinc-950' : 'text-zinc-400 hover:text-white'
                                }`}
                            >
                                EN
                            </button>
                        </div>

                        {hasPlayUrl ? (
                            <a
                                href={resources.playStoreUrl}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="px-4 py-2 bg-white text-zinc-950 font-semibold text-[13px] rounded-xl hover:bg-zinc-200 transition-colors"
                            >
                                {t.download}
                            </a>
                        ) : (
                            <button
                                type="button"
                                onClick={() => setShowDownloadModal(true)}
                                className="px-4 py-2 bg-white text-zinc-950 font-semibold text-[13px] rounded-xl hover:bg-zinc-200 transition-colors cursor-pointer"
                            >
                                {t.download}
                            </button>
                        )}
                    </div>

                    <div className="flex items-center gap-2.5 md:hidden">
                        <div className="flex items-center bg-zinc-900 border border-white/10 rounded-lg p-0.5 text-[10px] font-semibold">
                            <button
                                type="button"
                                onClick={() => setLang('tr')}
                                className={`px-2 py-1 rounded-md ${lang === 'tr' ? 'bg-white text-zinc-950' : 'text-zinc-400'}`}
                            >
                                TR
                            </button>
                            <button
                                type="button"
                                onClick={() => setLang('en')}
                                className={`px-2 py-1 rounded-md ${lang === 'en' ? 'bg-white text-zinc-950' : 'text-zinc-400'}`}
                            >
                                EN
                            </button>
                        </div>
                        <button
                            type="button"
                            onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
                            aria-label="Menü"
                            className="p-2 rounded-lg border border-white/10 text-zinc-200 hover:bg-white/5"
                        >
                            <span className="material-symbols-outlined text-xl block">{mobileMenuOpen ? 'close' : 'menu'}</span>
                        </button>
                    </div>
                </div>

                {mobileMenuOpen && (
                    <div className="md:hidden px-5 pb-5 pt-3 border-t border-white/[0.06] bg-[#09090B]/95 flex flex-col gap-3 text-sm font-medium animate-fade-in">
                        <a href="#features" onClick={() => setMobileMenuOpen(false)} className="py-1.5 text-zinc-300 hover:text-white">{t.features}</a>
                        <a href="#how-it-works" onClick={() => setMobileMenuOpen(false)} className="py-1.5 text-zinc-300 hover:text-white">{t.howItWorks}</a>
                        <a href="#safety" onClick={() => setMobileMenuOpen(false)} className="py-1.5 text-zinc-300 hover:text-white">{t.safety}</a>
                        <a href="#faq" onClick={() => setMobileMenuOpen(false)} className="py-1.5 text-zinc-300 hover:text-white">{t.faq}</a>
                        <button
                            type="button"
                            onClick={() => {
                                setMobileMenuOpen(false);
                                if (hasPlayUrl) window.open(resources.playStoreUrl, '_blank', 'noopener,noreferrer');
                                else setShowDownloadModal(true);
                            }}
                            className="mt-1 w-full py-2.5 bg-white text-zinc-950 font-semibold text-center rounded-xl"
                        >
                            {t.download}
                        </button>
                    </div>
                )}
            </header>

            {/* Hero */}
            <section className={`relative ${activeBannerText ? 'pt-36 md:pt-40' : 'pt-28 md:pt-36'} pb-20 md:pb-28 bg-grid-subtle`}>
                <div className="pointer-events-none absolute inset-x-0 top-0 h-[420px] bg-gradient-to-b from-white/[0.045] via-transparent to-transparent" />
                <div className="pointer-events-none absolute inset-x-0 bottom-0 h-32 bg-gradient-to-t from-[#09090B] to-transparent" />

                <div className="max-w-6xl mx-auto px-5 sm:px-6 grid lg:grid-cols-12 gap-12 lg:gap-8 items-center relative z-10">
                    {/* Left Copy */}
                    <div className="lg:col-span-7 text-center lg:text-left space-y-6 animate-slide-up">
                        <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-white/[0.04] border border-white/10 text-xs font-medium text-zinc-300">
                            <span className="h-1.5 w-1.5 rounded-full bg-emerald-400" />
                            <span>{t.heroBadge}</span>
                        </div>

                        <h1 className="text-4xl sm:text-5xl md:text-6xl font-extrabold tracking-[-0.035em] leading-[1.06] text-white">
                            {t.heroTitle1}
                            <br />
                            <span className="text-zinc-400">{t.heroTitle2}</span>
                        </h1>

                        <p className="text-base sm:text-lg text-zinc-400 max-w-xl mx-auto lg:mx-0 leading-relaxed">
                            {t.heroSub}
                        </p>

                        <div className="flex flex-col sm:flex-row gap-3 pt-2 justify-center lg:justify-start">
                            {hasPlayUrl ? (
                                <a
                                    href={resources.playStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="inline-flex items-center justify-center gap-3 px-6 py-3.5 rounded-2xl bg-white text-zinc-950 hover:bg-zinc-200 transition-all active:scale-[0.98]"
                                >
                                    <svg className="w-6 h-6 shrink-0" viewBox="0 0 24 24" fill="currentColor">
                                        <path d="M3,20.5V3.5C3,2.91 3.34,2.39 3.84,2.15L13.69,12L3.84,21.85C3.34,21.61 3,21.09 3,20.5M16.81,15.12L6.05,21.34L14.54,12.85L16.81,15.12M20.16,10.81C20.5,11.08 20.75,11.5 20.75,12C20.75,12.5 20.5,12.92 20.16,13.19L17.89,14.5L15.39,12L17.89,9.5L20.16,10.81M6.05,2.66L16.81,8.88L14.54,11.15L6.05,2.66Z" />
                                    </svg>
                                    <div className="text-left leading-tight">
                                        <div className="text-[10px] font-medium text-zinc-600 uppercase tracking-wider">{t.playStoreSub}</div>
                                        <div className="text-sm font-bold">{t.playStoreLabel}</div>
                                    </div>
                                </a>
                            ) : (
                                <button
                                    type="button"
                                    onClick={() => setShowDownloadModal(true)}
                                    className="inline-flex items-center justify-center gap-3 px-6 py-3.5 rounded-2xl bg-white text-zinc-950 hover:bg-zinc-200 transition-all cursor-pointer"
                                >
                                    <span className="material-symbols-outlined text-2xl">download</span>
                                    <div className="text-left leading-tight">
                                        <div className="text-[10px] font-medium text-zinc-600 uppercase tracking-wider">{t.playStoreSub}</div>
                                        <div className="text-sm font-bold">{t.playStoreLabel}</div>
                                    </div>
                                </button>
                            )}

                            {hasAppStoreUrl ? (
                                <a
                                    href={resources.appStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="inline-flex items-center justify-center gap-3 px-6 py-3.5 rounded-2xl bg-zinc-900/80 border border-white/12 text-zinc-100 hover:bg-zinc-800 hover:border-white/25 transition-all"
                                >
                                    <svg className="w-6 h-6 shrink-0" viewBox="0 0 24 24" fill="currentColor">
                                        <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.8-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z" />
                                    </svg>
                                    <div className="text-left leading-tight">
                                        <div className="text-[10px] font-medium text-zinc-500 uppercase tracking-wider">{t.appStoreSub}</div>
                                        <div className="text-sm font-semibold">{t.appStoreLabel}</div>
                                    </div>
                                </a>
                            ) : (
                                <button
                                    type="button"
                                    onClick={() => setShowDownloadModal(true)}
                                    className="inline-flex items-center justify-center gap-3 px-6 py-3.5 rounded-2xl bg-zinc-900/70 border border-white/10 text-zinc-300 hover:bg-zinc-900 hover:border-white/20 transition-all cursor-pointer"
                                >
                                    <svg className="w-6 h-6 shrink-0 text-zinc-400" viewBox="0 0 24 24" fill="currentColor">
                                        <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.8-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z" />
                                    </svg>
                                    <div className="text-left leading-tight">
                                        <div className="text-[10px] font-medium text-zinc-500 uppercase tracking-wider">{t.appStoreSub}</div>
                                        <div className="text-sm font-semibold">{t.appStoreLabel}</div>
                                    </div>
                                </button>
                            )}
                        </div>

                        <p className="text-xs text-zinc-500 font-medium">{t.heroFootnote}</p>
                    </div>

                    {/* Right Phone Mockup — faithful to Dengim v1.3.7 */}
                    <div className="lg:col-span-5 flex justify-center lg:justify-end">
                        <div className="relative w-[290px] sm:w-[312px]">
                            <div className="absolute -inset-6 rounded-[3.5rem] bg-white/[0.03] blur-2xl pointer-events-none" />
                            <div className="relative rounded-[2.8rem] bg-[#141417] border border-white/15 p-2 shadow-[0_32px_90px_rgba(0,0,0,0.75)]">
                                <div className="rounded-[2.3rem] bg-[#0B0B0D] overflow-hidden border border-white/[0.06] flex flex-col">
                                    {/* Status notch */}
                                    <div className="pt-2.5 pb-1 flex justify-center">
                                        <div className="w-20 h-4 rounded-full bg-zinc-900 border border-white/[0.06]" />
                                    </div>

                                    {/* App Header */}
                                    <div className="px-3.5 py-2.5 flex items-center justify-between border-b border-white/[0.06]">
                                        <div className="flex items-center gap-1.5">
                                            <div className="w-7 h-7 rounded-full bg-zinc-800 border border-white/10 flex items-center justify-center text-[10px] font-bold text-white">
                                                D
                                            </div>
                                            <div className="w-7 h-7 rounded-lg bg-zinc-900 border border-white/10 flex items-center justify-center text-zinc-300">
                                                <span className="material-symbols-outlined text-[15px]">search</span>
                                            </div>
                                        </div>
                                        <span className="text-xs font-extrabold tracking-[0.16em] text-white">DENGİM</span>
                                        <div className="flex items-center gap-1.5">
                                            <div className="w-7 h-7 rounded-lg bg-zinc-900 border border-white/10 flex items-center justify-center text-zinc-300">
                                                <span className="material-symbols-outlined text-[15px]">notifications</span>
                                            </div>
                                            <div className="w-7 h-7 rounded-lg bg-white flex items-center justify-center text-zinc-950">
                                                <span className="material-symbols-outlined text-[15px]">tune</span>
                                            </div>
                                        </div>
                                    </div>

                                    {/* Profile Card */}
                                    <div className="p-3">
                                        <div className="relative h-[405px] rounded-2xl overflow-hidden border border-white/15 bg-zinc-900 flex flex-col justify-end">
                                            <img
                                                src="https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=600&auto=format&fit=crop&q=80"
                                                alt="Dengim Profil Önizleme"
                                                className="absolute inset-0 w-full h-full object-cover"
                                            />
                                            {/* Photo indicator bars */}
                                            <div className="absolute top-2.5 inset-x-3 flex gap-1 z-20">
                                                <span className="h-0.5 flex-1 rounded-full bg-white" />
                                                <span className="h-0.5 flex-1 rounded-full bg-white/35" />
                                                <span className="h-0.5 flex-1 rounded-full bg-white/35" />
                                            </div>
                                            {/* Online badge */}
                                            <div className="absolute top-5 right-3 z-20 px-2.5 py-1 rounded-full bg-black/60 backdrop-blur-md border border-white/15 flex items-center gap-1.5">
                                                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400" />
                                                <span className="text-[10px] font-semibold text-white">{t.mockOnline}</span>
                                            </div>
                                            {/* Soft bottom scrim */}
                                            <div className="absolute inset-x-0 bottom-0 h-60 bg-gradient-to-t from-black/90 via-black/55 to-transparent z-10" />

                                            <div className="relative z-20 p-3.5 space-y-2.5">
                                                {/* Voice intro strip */}
                                                <div className="flex items-center gap-2.5 px-2.5 py-2 rounded-xl bg-black/60 backdrop-blur-md border border-white/15">
                                                    <div className="w-7 h-7 rounded-full bg-white text-zinc-950 flex items-center justify-center shrink-0">
                                                        <span className="material-symbols-outlined text-sm" style={{ fontVariationSettings: "'FILL' 1" }}>play_arrow</span>
                                                    </div>
                                                    <div className="flex-1 min-w-0">
                                                        <div className="text-[9px] uppercase tracking-wider text-zinc-400 font-semibold">{t.mockTitle}</div>
                                                        <div className="flex items-center gap-0.5 h-3 mt-0.5">
                                                            {[35, 65, 90, 45, 80, 55, 75, 40, 85, 60, 50, 70].map((h, i) => (
                                                                <span
                                                                    key={i}
                                                                    className="w-0.5 rounded-full bg-white/85"
                                                                    style={{ height: `${h}%` }}
                                                                />
                                                            ))}
                                                        </div>
                                                    </div>
                                                    <span className="text-[9px] font-semibold text-zinc-300 tabular-nums">0:12</span>
                                                </div>

                                                {/* Name + badges */}
                                                <div>
                                                    <div className="flex items-center gap-1.5 flex-wrap">
                                                        <span className="text-lg font-bold text-white tracking-tight">{t.mockUser}</span>
                                                        <span className="material-symbols-outlined text-[15px] text-white" style={{ fontVariationSettings: "'FILL' 1" }}>verified</span>
                                                        <span className="inline-flex items-center gap-0.5 px-1.5 py-0.5 rounded-full bg-white text-zinc-950 text-[8px] font-extrabold tracking-wider uppercase">
                                                            PLATINUM
                                                        </span>
                                                    </div>
                                                    <div className="flex items-center gap-1.5 mt-1">
                                                        <span className="px-2 py-0.5 rounded-full bg-white/15 border border-white/15 text-[9px] font-semibold text-white">
                                                            {t.mockGoal}
                                                        </span>
                                                        <span className="text-[11px] text-zinc-200 font-medium">{t.mockRole}</span>
                                                    </div>
                                                    <div className="flex items-center gap-1 mt-1 text-[10px] text-zinc-300">
                                                        <span className="material-symbols-outlined text-[12px]">location_on</span>
                                                        <span>{t.mockLocation}</span>
                                                    </div>
                                                </div>

                                                {/* Monochrome action circles */}
                                                <div className="pt-1 flex items-center justify-center gap-3.5">
                                                    <button
                                                        type="button"
                                                        onClick={() => setShowDownloadModal(true)}
                                                        aria-label="Geç"
                                                        className="w-10 h-10 rounded-full bg-black/55 border border-white/25 text-white flex items-center justify-center hover:bg-black/80 transition-colors cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined text-[18px]">close</span>
                                                    </button>
                                                    <button
                                                        type="button"
                                                        onClick={() => setShowDownloadModal(true)}
                                                        aria-label="Süper Beğeni"
                                                        className="w-9 h-9 rounded-full bg-black/55 border border-white/30 text-white flex items-center justify-center hover:bg-black/80 transition-colors cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined text-[16px]" style={{ fontVariationSettings: "'FILL' 1" }}>star</span>
                                                    </button>
                                                    <button
                                                        type="button"
                                                        onClick={() => setShowDownloadModal(true)}
                                                        aria-label="Beğen"
                                                        className="w-11 h-11 rounded-full bg-white text-zinc-950 flex items-center justify-center hover:bg-zinc-200 transition-colors cursor-pointer"
                                                    >
                                                        <span className="material-symbols-outlined text-[20px]" style={{ fontVariationSettings: "'FILL' 1" }}>favorite</span>
                                                    </button>
                                                </div>
                                            </div>
                                        </div>
                                    </div>

                                    {/* Bottom nav bar preview */}
                                    <div className="px-4 py-2.5 border-t border-white/[0.06] flex items-center justify-around text-zinc-500">
                                        <span className="material-symbols-outlined text-[18px] text-white" style={{ fontVariationSettings: "'FILL' 1" }}>explore</span>
                                        <span className="material-symbols-outlined text-[18px]">favorite</span>
                                        <span className="material-symbols-outlined text-[18px]">chat_bubble</span>
                                        <span className="material-symbols-outlined text-[18px]">person</span>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </section>

            {/* Authenticity Pillars */}
            <section className="border-y border-white/[0.07] bg-[#0C0C0F]">
                <div className="max-w-6xl mx-auto px-5 sm:px-6 py-12">
                    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-8">
                        {t.pillars.map((pillar, i) => (
                            <div key={i} className="flex items-start gap-3.5">
                                <div className="w-10 h-10 rounded-xl bg-white/[0.04] border border-white/[0.08] flex items-center justify-center text-white shrink-0">
                                    <span className="material-symbols-outlined text-[20px]">{pillar.icon}</span>
                                </div>
                                <div>
                                    <h3 className="text-sm font-semibold text-white">{pillar.title}</h3>
                                    <p className="text-xs text-zinc-400 mt-1 leading-relaxed">{pillar.desc}</p>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* Features Grid */}
            <section id="features" className="py-24 md:py-28">
                <div className="max-w-6xl mx-auto px-5 sm:px-6">
                    <div className="max-w-2xl mb-14">
                        <span className="inline-flex items-center px-3 py-1 rounded-full bg-white/[0.04] border border-white/10 text-[11px] font-semibold uppercase tracking-wider text-zinc-300 mb-5">
                            {t.featuresBadge}
                        </span>
                        <h2 className="text-3xl sm:text-4xl font-bold tracking-[-0.025em] text-white leading-tight">
                            {t.featuresTitle}
                        </h2>
                        <p className="text-zinc-400 text-base mt-4 leading-relaxed">{t.featuresSub}</p>
                    </div>

                    <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-5">
                        {t.featureCards.map((card, i) => (
                            <div
                                key={i}
                                className="group p-6 rounded-2xl bg-[#111114] border border-white/[0.08] hover:border-white/20 transition-all duration-200 flex flex-col gap-4"
                            >
                                <div className="w-11 h-11 rounded-xl bg-white/[0.05] border border-white/[0.08] flex items-center justify-center text-white group-hover:bg-white group-hover:text-zinc-950 transition-colors">
                                    <span className="material-symbols-outlined text-[22px]">{card.icon}</span>
                                </div>
                                <div>
                                    <h3 className="text-base font-semibold text-white">{card.title}</h3>
                                    <p className="text-sm text-zinc-400 mt-2 leading-relaxed">{card.desc}</p>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* How It Works */}
            <section id="how-it-works" className="py-24 md:py-28 border-t border-white/[0.07] bg-[#0C0C0F]">
                <div className="max-w-6xl mx-auto px-5 sm:px-6">
                    <div className="max-w-xl mb-14">
                        <span className="inline-flex items-center px-3 py-1 rounded-full bg-white/[0.04] border border-white/10 text-[11px] font-semibold uppercase tracking-wider text-zinc-300 mb-5">
                            {t.howBadge}
                        </span>
                        <h2 className="text-3xl sm:text-4xl font-bold tracking-[-0.025em] text-white">{t.howTitle}</h2>
                    </div>

                    <div className="grid md:grid-cols-3 gap-5">
                        {t.steps.map((step) => (
                            <div
                                key={step.num}
                                className="p-7 rounded-2xl bg-[#111114] border border-white/[0.08] flex flex-col justify-between gap-8"
                            >
                                <span className="text-3xl font-bold text-zinc-600 tabular-nums tracking-tight">{step.num}</span>
                                <div>
                                    <h3 className="text-lg font-semibold text-white">{step.title}</h3>
                                    <p className="text-sm text-zinc-400 mt-2 leading-relaxed">{step.desc}</p>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* Safety & Privacy */}
            <section id="safety" className="py-24 md:py-28 border-t border-white/[0.07]">
                <div className="max-w-6xl mx-auto px-5 sm:px-6">
                    <div className="rounded-3xl bg-[#111114] border border-white/[0.08] p-8 md:p-12">
                        <div className="max-w-xl mb-10">
                            <span className="inline-flex items-center px-3 py-1 rounded-full bg-white/[0.05] border border-white/10 text-[11px] font-semibold uppercase tracking-wider text-zinc-300 mb-5">
                                {t.safetyBadge}
                            </span>
                            <h2 className="text-3xl sm:text-4xl font-bold tracking-[-0.025em] text-white">{t.safetyTitle}</h2>
                            <p className="text-zinc-400 mt-3 leading-relaxed">{t.safetySub}</p>
                        </div>

                        <div className="grid md:grid-cols-3 gap-6">
                            {t.safetyItems.map((item, i) => (
                                <div key={i} className="p-5 rounded-2xl bg-white/[0.025] border border-white/[0.06] space-y-3">
                                    <span className="material-symbols-outlined text-2xl text-white">{item.icon}</span>
                                    <h3 className="text-sm font-semibold text-white">{item.title}</h3>
                                    <p className="text-xs text-zinc-400 leading-relaxed">{item.desc}</p>
                                </div>
                            ))}
                        </div>
                    </div>
                </div>
            </section>

            {/* FAQ */}
            <section id="faq" className="py-24 md:py-28 border-t border-white/[0.07] bg-[#0C0C0F]">
                <div className="max-w-3xl mx-auto px-5 sm:px-6">
                    <div className="text-center mb-12">
                        <span className="inline-flex items-center px-3 py-1 rounded-full bg-white/[0.04] border border-white/10 text-[11px] font-semibold uppercase tracking-wider text-zinc-300 mb-5">
                            {t.faqBadge}
                        </span>
                        <h2 className="text-3xl sm:text-4xl font-bold tracking-[-0.025em] text-white">{t.faqTitle}</h2>
                    </div>

                    <div className="divide-y divide-white/[0.08] border border-white/[0.08] rounded-2xl bg-[#111114] overflow-hidden">
                        {t.faqList.map((faq, i) => {
                            const open = activeFaq === i;
                            return (
                                <div key={i}>
                                    <button
                                        type="button"
                                        onClick={() => toggleFaq(i)}
                                        className="w-full px-6 py-5 flex items-center justify-between gap-4 text-left text-sm sm:text-base font-semibold text-white hover:bg-white/[0.02] transition-colors cursor-pointer"
                                    >
                                        <span>{faq.q}</span>
                                        <span
                                            className={`material-symbols-outlined text-zinc-400 transition-transform duration-200 shrink-0 ${
                                                open ? 'rotate-180 text-white' : ''
                                            }`}
                                        >
                                            expand_more
                                        </span>
                                    </button>
                                    {open && (
                                        <div className="px-6 pb-5 text-sm text-zinc-400 leading-relaxed animate-fade-in">
                                            {faq.a}
                                        </div>
                                    )}
                                </div>
                            );
                        })}
                    </div>
                </div>
            </section>

            {/* Final CTA */}
            <section className="py-24 md:py-28 border-t border-white/[0.07] bg-grid-subtle relative">
                <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-[#09090B] via-transparent to-[#09090B]" />
                <div className="max-w-2xl mx-auto px-5 sm:px-6 text-center relative z-10 space-y-6">
                    <h2 className="text-3xl sm:text-4xl md:text-5xl font-bold tracking-[-0.03em] text-white leading-tight">
                        {t.ctaTitle}
                    </h2>
                    <p className="text-zinc-400 text-base sm:text-lg leading-relaxed">{t.ctaSub}</p>
                    <div className="pt-2">
                        {hasPlayUrl ? (
                            <a
                                href={resources.playStoreUrl}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="inline-flex items-center justify-center gap-2.5 px-8 py-4 rounded-2xl bg-white text-zinc-950 font-bold text-sm hover:bg-zinc-200 transition-all active:scale-[0.98]"
                            >
                                <span className="material-symbols-outlined text-xl">download</span>
                                {t.ctaBtn}
                            </a>
                        ) : (
                            <button
                                type="button"
                                onClick={() => setShowDownloadModal(true)}
                                className="inline-flex items-center justify-center gap-2.5 px-8 py-4 rounded-2xl bg-white text-zinc-950 font-bold text-sm hover:bg-zinc-200 transition-all cursor-pointer"
                            >
                                <span className="material-symbols-outlined text-xl">download</span>
                                {t.ctaBtn}
                            </button>
                        )}
                    </div>
                </div>
            </section>

            {/* Footer */}
            <footer className="border-t border-white/[0.07] bg-[#09090B] py-14 px-5 sm:px-6">
                <div className="max-w-6xl mx-auto">
                    <div className="grid sm:grid-cols-2 md:grid-cols-4 gap-10 pb-12">
                        <div className="space-y-3">
                            <Link href="/" className="flex items-center gap-2.5">
                                <div className="w-7 h-7 rounded-lg overflow-hidden border border-white/15 bg-zinc-900">
                                    <Image src="/logo.png" alt="Dengim" width={28} height={28} className="object-cover" />
                                </div>
                                <span className="text-sm font-extrabold tracking-[0.14em] text-white">DENGİM</span>
                            </Link>
                            <p className="text-xs text-zinc-500 leading-relaxed max-w-[220px]">{t.footerDesc}</p>
                        </div>

                        <div>
                            <h4 className="text-xs font-semibold text-zinc-300 uppercase tracking-wider mb-3.5">{t.footerProduct}</h4>
                            <div className="space-y-2.5 text-xs text-zinc-500">
                                <a href="#features" className="block hover:text-white transition-colors">{t.features}</a>
                                <a href="#how-it-works" className="block hover:text-white transition-colors">{t.howItWorks}</a>
                                <a href="#safety" className="block hover:text-white transition-colors">{t.safety}</a>
                                <a href="#faq" className="block hover:text-white transition-colors">{t.faq}</a>
                            </div>
                        </div>

                        <div>
                            <h4 className="text-xs font-semibold text-zinc-300 uppercase tracking-wider mb-3.5">{t.footerLegal}</h4>
                            <div className="space-y-2.5 text-xs text-zinc-500">
                                <Link href="/terms" className="block hover:text-white transition-colors">{t.footerTerms}</Link>
                                <Link href="/privacy" className="block hover:text-white transition-colors">{t.footerPrivacy}</Link>
                                <a href={`mailto:${supportEmail}`} className="block hover:text-white transition-colors">{t.footerKvkk}</a>
                            </div>
                        </div>

                        <div>
                            <h4 className="text-xs font-semibold text-zinc-300 uppercase tracking-wider mb-3.5">{t.footerContact}</h4>
                            <div className="space-y-2.5 text-xs text-zinc-500">
                                <a href={`mailto:${supportEmail}`} className="block hover:text-white transition-colors">{supportEmail}</a>
                                {resources.instagramUrl && (
                                    <a href={resources.instagramUrl} target="_blank" rel="noopener noreferrer" className="block hover:text-white transition-colors">
                                        Instagram
                                    </a>
                                )}
                                {resources.twitterUrl && (
                                    <a href={resources.twitterUrl} target="_blank" rel="noopener noreferrer" className="block hover:text-white transition-colors">
                                        X (Twitter)
                                    </a>
                                )}
                            </div>
                        </div>
                    </div>

                    <div className="pt-8 border-t border-white/[0.06] flex flex-col sm:flex-row justify-between items-center gap-3 text-xs text-zinc-500">
                        <span>© {new Date().getFullYear()} Dengim. {t.footerRights}</span>
                        <span className="text-zinc-600">dengim.app</span>
                    </div>
                </div>
            </footer>

            {/* Cookie Consent Banner */}
            {showCookieBanner && (
                <div className="fixed bottom-5 left-5 right-5 md:left-auto md:max-w-md z-50 glass rounded-2xl p-4 shadow-2xl flex flex-col sm:flex-row items-center gap-3.5 animate-slide-up">
                    <p className="text-xs text-zinc-400 leading-relaxed text-center sm:text-left">
                        {t.cookieText}{' '}
                        <Link href="/privacy" className="text-white underline underline-offset-2">
                            {t.footerPrivacy}
                        </Link>
                    </p>
                    <div className="flex gap-2 w-full sm:w-auto shrink-0">
                        <button
                            type="button"
                            onClick={() => handleCookieChoice('rejected')}
                            className="flex-1 sm:flex-initial px-3.5 py-2 bg-white/[0.05] text-zinc-300 font-medium text-xs rounded-xl hover:bg-white/10 transition-colors cursor-pointer"
                        >
                            {t.cookieReject}
                        </button>
                        <button
                            type="button"
                            onClick={() => handleCookieChoice('accepted')}
                            className="flex-1 sm:flex-initial px-4 py-2 bg-white text-zinc-950 font-semibold text-xs rounded-xl hover:bg-zinc-200 transition-colors cursor-pointer"
                        >
                            {t.cookieAccept}
                        </button>
                    </div>
                </div>
            )}

            {/* Download Modal */}
            {showDownloadModal && (
                <div className="fixed inset-0 z-50 flex items-center justify-center p-4 animate-fade-in">
                    <div className="absolute inset-0 bg-black/80 backdrop-blur-sm" onClick={() => setShowDownloadModal(false)} />
                    <div className="relative bg-[#111114] border border-white/12 w-full max-w-sm rounded-3xl p-7 text-center shadow-2xl">
                        <button
                            type="button"
                            onClick={() => setShowDownloadModal(false)}
                            aria-label="Kapat"
                            className="absolute top-4 right-4 w-8 h-8 rounded-full bg-white/[0.05] hover:bg-white/10 flex items-center justify-center text-zinc-400 hover:text-white transition-colors cursor-pointer"
                        >
                            <span className="material-symbols-outlined text-lg">close</span>
                        </button>

                        <div className="w-12 h-12 rounded-2xl bg-white/[0.06] border border-white/10 flex items-center justify-center mx-auto mb-4 text-white">
                            <span className="material-symbols-outlined text-2xl">download</span>
                        </div>
                        <h3 className="text-xl font-bold text-white">{t.modalTitle}</h3>
                        <p className="text-zinc-400 text-sm mt-2 mb-6 leading-relaxed">{t.modalDesc}</p>

                        <div className="space-y-2.5">
                            {hasPlayUrl && (
                                <a
                                    href={resources.playStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="block w-full py-3 bg-white text-zinc-950 font-semibold text-sm rounded-xl hover:bg-zinc-200 transition-colors"
                                >
                                    {t.modalPlayCta}
                                </a>
                            )}
                            {hasAppStoreUrl ? (
                                <a
                                    href={resources.appStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="block w-full py-3 bg-zinc-900 border border-white/15 text-white font-semibold text-sm rounded-xl hover:bg-zinc-800 transition-colors"
                                >
                                    App Store
                                </a>
                            ) : (
                                <div className="w-full py-3 bg-white/[0.04] border border-white/[0.08] text-zinc-400 font-medium text-sm rounded-xl">
                                    {t.modalIosSoon}
                                </div>
                            )}
                        </div>
                    </div>
                </div>
            )}
        </div>
    );
}
