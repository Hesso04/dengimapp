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
    const [activeFaq, setActiveFaq] = useState<number | null>(null);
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
            stats: 'Rakamlar',
            faq: 'SSS',
            download: 'Hemen İndir',
            heroBadge: isNewYear
                ? `✨ ${upcomingYear} Özel • Ses Odaklı Eşleşme Uygulaması`
                : "Türkiye'nin İlk Ses Odaklı Eşleşme Uygulaması",
            heroTitle1: 'Ruh Eşini',
            heroTitle2: 'Sesiyle Bul.',
            heroSub:
                'Klasik, yüzeysel eşleşme uygulamalarını unut. DENGİM ile gerçek ses tonlarıyla kendini ifade et, yapay zeka destekli eşleşme ve sesli profillerle samimi bağlar kur.',
            appStoreBtn: "App Store'dan",
            playStoreBtn: "Google Play'den",
            downloadSub: resources.appStoreEnabled && resources.appStoreUrl ? 'İndir' : 'Çok Yakında',
            getItSub: 'Hemen İndir',
            stats1: 'Aktif Üye Topluluğu',
            stats2: 'Sesli Profil Tanıtımı',
            stats3: 'Kullanıcı Puanı',
            stats4: 'Doğrulanmış Güvenlik',
            mockOnline: 'Çevrimiçi',
            mockTitle: 'Ses Profili Tanıtımı',
            mockUser: 'Ceren, 23',
            mockLocation: 'Ankara • 4 km uzakta',
            mockTag1: '🎵 Müzik',
            mockTag2: '✈️ Seyahat',
            featuresSectionBadge: 'Fark Yaratan Özellikler',
            featuresSectionTitle: 'Gerçek Keşif, Ses Odaklı Bağlar',
            featuresSectionSub:
                'Sadece fotoğraflara bakarak değil, gerçek sesleri ve samimiyeti keşfederek eşleşin.',
            feature1Title: 'Sesli Tanışma',
            feature1Desc:
                'Yazıların ve filtrelerin ötesine geçin. Doğal ses profilinizle kendinizi yansıtın, samimi bir ilk izlenim bırakın.',
            feature2Title: 'Güvenli Eşleşme (Mavi Tik)',
            feature2Desc:
                'Selfie doğrulama ve aktif moderasyon sistemimiz sayesinde profiller Mavi Tik ile onaylanır. Sahte ve bot hesaplara geçit yok.',
            feature3Title: 'Yakındaki Profiller & Harita',
            feature3Desc:
                'Yakın çevrenizdeki uyumlu profilleri harita üzerinden veya keşfet akışında görün, ortak ilgi alanlarıyla hemen tanışın.',
            howItWorksBadge: '3 Kolay Adımda',
            howItWorksTitle: 'Nasıl Çalışır?',
            step1Title: 'Ses Profilini Oluştur',
            step1Desc: 'En güzel fotoğraflarının yanına doğal ses tanıtımını ekle, kendini tanımla.',
            step2Title: 'Dengini Keşfet',
            step2Desc: 'İlgi alanları ve konum tercihlerine göre senin için önerilen profilleri keşfet.',
            step3Title: 'Sohbete Başla',
            step3Desc: 'Karşılıklı beğenide anında eşleş, yazılı ve sesli mesajlarla iletişime geç.',
            testimonialBadge: 'Kullanıcı Deneyimi',
            testimonialText:
                '“Mesajlaşırken kaybolan o sıcaklığı DENGİM sayesinde ilk saniyede hissettim. Ses tanıtımını dinleyince karşımdakinin enerjisini hemen anlıyorsun.”',
            testimonialAuthor: 'Melis T.',
            testimonialInfo: 'Ankara, 25',
            faqTitle: 'Sıkça Sorulan Sorular',
            faqList: [
                {
                    q: 'DENGİM uygulamasını kullanmak ücretsiz mi?',
                    a: 'Evet! DENGİM\'i ücretsiz olarak indirip profil oluşturabilir ve keşfetmeye başlayabilirsiniz. Ekstra avantajlar ve sınırsız kullanım için Gold ve Platinum paketlerimizi tercih edebilirsiniz.',
                },
                {
                    q: 'Sesli profil tanıtımı zorunlu mu?',
                    a: 'Zorunlu olmamakla birlikte, sesli tanıtım yükleyen profiller çok daha yüksek eşleşme oranı yakalar. İnsanlar sizin gerçek ses tonunuzu duyduğunda çok daha hızlı bağ kurar.',
                },
                {
                    q: 'Kişisel verilerimin güvenliği nasıl sağlanıyor?',
                    a: 'Verileriniz KVKK ve GDPR standartlarına uygun olarak TLS şifreli bağlantılar ve Firebase güvenlik kurallarıyla korunmaktadır.',
                },
                {
                    q: 'Hangi platformlarda kullanabilirim?',
                    a: resources.appStoreEnabled && resources.appStoreUrl
                        ? 'DENGİM şu an aktif olarak Android (Google Play Store) ve iOS (App Store) cihazlarda kullanılabilmektedir.'
                        : 'DENGİM şu an Android (Google Play Store) üzerinden yayındadır; iOS (App Store) sürümü çok yakında paylaşılacaktır.',
                },
            ],
            ctaTitle: 'Dengini Keşfetmeye Hazır Mısın?',
            ctaSub: 'İlk ses tonuyla başlayan samimi dostluklara ve aşklara adım at. Uygulamayı indir ve hemen eşleşmeye başla.',
            ctaBtn: 'Uygulamayı İndir',
            cookieText:
                'Dengim, tercihlerinizi hatırlamak için zorunlu tarayıcı depolamasını kullanır. Detaylar için gizlilik politikamızı inceleyebilirsiniz.',
            cookieAccept: 'Kabul Et',
            cookieReject: 'Reddet',
            footerDesc: "Türkiye'nin en yenilikçi ses odaklı eşleşme uygulaması. Ruh eşinizi ilk ses tonuyla bulun.",
            footerLegal: 'Yasal',
            footerTerms: 'Kullanım Koşulları',
            footerPrivacy: 'Gizlilik Politikası',
            footerKvkk: 'KVKK Başvurusu',
            footerContact: 'İletişim',
            footerRights: 'Tüm Hakları Saklıdır.',
            modalTitle: 'DENGİM MAĞAZA BAĞLANTILARI',
            modalDesc:
                'DENGİM\'i resmi uygulama mağazalarından güvenle indirebilirsiniz.',
            modalPlayCta: "Google Play'den İndir",
            modalIosSoon: 'App Store Sürümü Yakında',
        },
        en: {
            features: 'Features',
            howItWorks: 'How It Works',
            stats: 'Stats',
            faq: 'FAQ',
            download: 'Download Now',
            heroBadge: isNewYear
                ? `✨ ${upcomingYear} Edition • Voice-Centric Dating App`
                : "Turkey's First Voice-Centric Dating App",
            heroTitle1: 'Find Your',
            heroTitle2: 'Match by Voice.',
            heroSub:
                'Forget classic, superficial dating apps. Express yourself with real voice tones on DENGİM and build genuine connections.',
            appStoreBtn: 'Download on',
            playStoreBtn: 'Get it on',
            downloadSub: resources.appStoreEnabled && resources.appStoreUrl ? 'App Store' : 'Coming Soon',
            getItSub: 'Google Play',
            stats1: 'Active Community',
            stats2: 'Voice Intros',
            stats3: 'App Rating',
            stats4: 'Verified Safety',
            mockOnline: 'Online',
            mockTitle: 'Voice Intro',
            mockUser: 'Ceren, 23',
            mockLocation: 'Ankara • 4 km away',
            mockTag1: '🎵 Music',
            mockTag2: '✈️ Travel',
            featuresSectionBadge: 'Distinguishing Features',
            featuresSectionTitle: 'Real Discovery, Voice-Centric Bonds',
            featuresSectionSub: 'Match not just by looking at photos, but by discovering real voices and sincerity.',
            feature1Title: 'Voice Dating',
            feature1Desc: 'Go beyond text and filters. Reflect your personality with a natural voice profile.',
            feature2Title: 'Safe Match (Blue Tick)',
            feature2Desc: 'Profiles are verified with selfie checks and active moderation so you meet real people.',
            feature3Title: 'Nearby Discovery & Map',
            feature3Desc: 'Discover compatible profiles near you on the map or in the swipe deck.',
            howItWorksBadge: 'In 3 Easy Steps',
            howItWorksTitle: 'How It Works?',
            step1Title: 'Create Voice Profile',
            step1Desc: 'Add a short natural voice recording next to your best photos.',
            step2Title: 'Discover Matches',
            step2Desc: 'Explore profiles matched to your interests, age, and distance preferences.',
            step3Title: 'Start Chatting',
            step3Desc: 'Match mutually and connect instantly with text, image, and voice messages.',
            testimonialBadge: 'User Stories',
            testimonialText:
                '“I felt the warmth that gets lost in plain text immediately on DENGİM. Hearing someone\'s voice intro gives an instant real connection.”',
            testimonialAuthor: 'Melis T.',
            testimonialInfo: 'Ankara, 25',
            faqTitle: 'Frequently Asked Questions',
            faqList: [
                {
                    q: 'Is DENGİM app free to use?',
                    a: 'Yes! You can download and use DENGİM for free. Gold and Platinum memberships are available for extra perks and unlimited swipes.',
                },
                {
                    q: 'Is a voice introduction mandatory?',
                    a: 'While optional, profiles with a voice introduction receive significantly higher match engagement.',
                },
                {
                    q: 'How is my personal data secured?',
                    a: 'Your data is protected under KVKK and GDPR standards using TLS-encrypted transport and Firebase security rules.',
                },
                {
                    q: 'Which platforms can I use it on?',
                    a: resources.appStoreEnabled && resources.appStoreUrl
                        ? 'DENGİM is currently available on both Android (Google Play Store) and iOS (App Store).'
                        : 'DENGİM is currently live on Android (Google Play Store), with iOS (App Store) launching soon.',
                },
            ],
            ctaTitle: 'Ready to Find Your Match?',
            ctaSub: 'Step into genuine friendships and connections starting with a real voice. Download now.',
            ctaBtn: 'Download App',
            cookieText: 'Dengim uses essential browser storage for your preferences. Read our privacy policy for details.',
            cookieAccept: 'Accept',
            cookieReject: 'Decline',
            footerDesc: "Turkey's innovative voice-centric matchmaking app. Find your match with the power of voice.",
            footerLegal: 'Legal',
            footerTerms: 'Terms of Service',
            footerPrivacy: 'Privacy Policy',
            footerKvkk: 'GDPR / KVKK Request',
            footerContact: 'Contact',
            footerRights: 'All Rights Reserved.',
            modalTitle: 'DOWNLOAD DENGİM',
            modalDesc: 'Download the official DENGİM mobile app from the store below.',
            modalPlayCta: 'Get it on Google Play',
            modalIosSoon: 'App Store Coming Soon',
        },
    };

    const t = translations[lang];
    const hasPlayUrl = resources.playStoreEnabled && Boolean(resources.playStoreUrl?.trim());
    const hasAppStoreUrl = resources.appStoreEnabled && Boolean(resources.appStoreUrl?.trim());
    const activeBannerText = isNewYear
        ? `🎉 ${upcomingYear} — ${lang === 'tr' ? resources.newYearBannerText : resources.newYearBannerTextEn}`
        : resources.webAnnouncementEnabled && resources.webAnnouncementText
          ? resources.webAnnouncementText
          : '';

    return (
        <div
            className={`min-h-screen font-display text-white selection:bg-[#FF4B55] selection:text-black overflow-x-hidden ${
                isNewYear ? 'bg-gradient-to-b from-[#070B14] via-[#050507] to-black' : 'bg-black'
            }`}
        >
            {isNewYear && <NewYearEffects snowEnabled={resources.newYearSnowEnabled} />}

            {/* Header */}
            <header className="fixed top-0 left-0 right-0 z-50 bg-black/85 backdrop-blur-xl border-b border-white/5">
                {activeBannerText && (
                    <div
                        className={`w-full px-4 py-1.5 text-center text-xs font-bold tracking-wide ${
                            isNewYear
                                ? 'bg-gradient-to-r from-[#8E1B24] via-[#B47D18] to-[#8E1B24] text-white'
                                : 'bg-[#FF4B55] text-black'
                        }`}
                    >
                        {activeBannerText}
                    </div>
                )}
                <div className="px-6 py-4 max-w-7xl mx-auto flex items-center justify-between">
                    <div className="flex items-center gap-3">
                        <div className="w-10 h-10 relative rounded-xl overflow-hidden shadow-lg shadow-[#FF4B55]/20 border border-white/10 flex items-center justify-center bg-zinc-900">
                            <Image src="/logo.png" alt="Dengim Logo" width={40} height={40} className="object-cover" />
                        </div>
                        <span className="text-2xl font-black tracking-tight bg-gradient-to-r from-white to-zinc-400 bg-clip-text text-transparent">
                            DENGİM
                        </span>
                        {isNewYear && (
                            <span className="hidden sm:inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-extrabold bg-[#ECB613]/15 text-[#ECB613] border border-[#ECB613]/30">
                                {upcomingYear}
                            </span>
                        )}
                    </div>

                    <nav className="hidden md:flex gap-8 font-semibold text-sm">
                        <a href="#features" className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.features}</a>
                        <a href="#how-it-works" className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.howItWorks}</a>
                        <a href="#stats" className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.stats}</a>
                        <a href="#faq" className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.faq}</a>
                    </nav>

                    <div className="hidden md:flex items-center gap-6">
                        <div className="flex bg-zinc-900 rounded-lg p-0.5 border border-white/5 text-xs font-bold">
                            <button
                                onClick={() => setLang('tr')}
                                className={`px-2.5 py-1.5 rounded-md transition-colors ${lang === 'tr' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400 hover:text-white'}`}
                            >
                                TR
                            </button>
                            <button
                                onClick={() => setLang('en')}
                                className={`px-2.5 py-1.5 rounded-md transition-colors ${lang === 'en' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400 hover:text-white'}`}
                            >
                                EN
                            </button>
                        </div>

                        {hasPlayUrl ? (
                            <a
                                href={resources.playStoreUrl}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="px-6 py-2.5 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black font-extrabold text-sm rounded-xl hover:opacity-95 transition-all transform hover:scale-105 active:scale-95 shadow-md shadow-[#FF4B55]/10"
                            >
                                {t.download}
                            </a>
                        ) : (
                            <button
                                onClick={() => setShowDownloadModal(true)}
                                className="px-6 py-2.5 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black font-extrabold text-sm rounded-xl hover:opacity-95 transition-all transform hover:scale-105 active:scale-95 shadow-md shadow-[#FF4B55]/10"
                            >
                                {t.download}
                            </button>
                        )}
                    </div>

                    <div className="flex items-center gap-3 md:hidden">
                        <div className="flex bg-zinc-900 rounded-lg p-0.5 border border-white/5 text-[10px] font-bold">
                            <button onClick={() => setLang('tr')} className={`px-1.5 py-1 rounded-md ${lang === 'tr' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400'}`}>TR</button>
                            <button onClick={() => setLang('en')} className={`px-1.5 py-1 rounded-md ${lang === 'en' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400'}`}>EN</button>
                        </div>
                        <button onClick={() => setMobileMenuOpen(!mobileMenuOpen)} className="text-white hover:text-[#FF4B55] transition-colors">
                            <span className="material-symbols-outlined text-2xl">{mobileMenuOpen ? 'close' : 'menu'}</span>
                        </button>
                    </div>
                </div>

                {mobileMenuOpen && (
                    <div className="md:hidden px-6 pb-4 pt-4 border-t border-white/5 flex flex-col gap-4 font-semibold text-sm animate-fade-in">
                        <a href="#features" onClick={() => setMobileMenuOpen(false)} className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.features}</a>
                        <a href="#how-it-works" onClick={() => setMobileMenuOpen(false)} className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.howItWorks}</a>
                        <a href="#stats" onClick={() => setMobileMenuOpen(false)} className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.stats}</a>
                        <a href="#faq" onClick={() => setMobileMenuOpen(false)} className="text-zinc-400 hover:text-[#FF4B55] transition-colors">{t.faq}</a>
                        <button
                            onClick={() => {
                                setMobileMenuOpen(false);
                                if (hasPlayUrl) window.open(resources.playStoreUrl, '_blank', 'noopener,noreferrer');
                                else setShowDownloadModal(true);
                            }}
                            className="w-full py-2.5 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black font-extrabold text-center rounded-xl"
                        >
                            {t.download}
                        </button>
                    </div>
                )}
            </header>

            {/* Hero Section */}
            <main className="relative pt-40 pb-24 px-6 max-w-7xl mx-auto flex flex-col lg:flex-row items-center gap-16 min-h-[90vh]">
                <div className="absolute top-20 left-1/4 w-[500px] h-[500px] bg-[#FF4B55]/10 blur-[150px] rounded-full pointer-events-none" />
                <div className="absolute bottom-20 right-1/4 w-[500px] h-[500px] bg-[#ECB613]/10 blur-[150px] rounded-full pointer-events-none" />

                <div className="flex-1 space-y-8 text-center lg:text-left relative z-10 animate-slide-up">
                    <div
                        className={`inline-flex items-center gap-2 rounded-full px-5 py-2 text-xs sm:text-sm font-semibold ${
                            isNewYear
                                ? 'bg-[#ECB613]/10 border border-[#ECB613]/30 text-[#FCE588]'
                                : 'bg-white/5 border border-white/10 text-zinc-300'
                        }`}
                    >
                        <span className={`w-2.5 h-2.5 rounded-full animate-pulse ${isNewYear ? 'bg-[#ECB613]' : 'bg-rose-500'}`} />
                        {t.heroBadge}
                    </div>

                    <h1 className="text-5xl sm:text-6xl md:text-7xl lg:text-8xl font-black leading-[0.9] uppercase tracking-tight">
                        <span className="block text-white">{t.heroTitle1}</span>
                        <span className="block bg-gradient-to-r from-[#FF4B55] to-[#ECB613] bg-clip-text text-transparent mt-2">
                            {t.heroTitle2}
                        </span>
                    </h1>

                    <p className="text-base sm:text-lg md:text-xl font-medium text-zinc-400 max-w-xl mx-auto lg:mx-0 leading-relaxed">
                        {t.heroSub}
                    </p>

                    <div className="flex flex-col sm:flex-row gap-4 pt-4 justify-center lg:justify-start">
                        {hasAppStoreUrl ? (
                            <a
                                href={resources.appStoreUrl}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="flex items-center justify-center gap-3 bg-zinc-900/80 backdrop-blur-md text-white px-7 py-4 rounded-2xl font-bold text-base border border-white/10 hover:border-[#FF4B55]/50 hover:bg-zinc-800 transition-all group"
                            >
                                <svg className="w-7 h-7 group-hover:text-[#FF4B55] transition-colors" viewBox="0 0 24 24" fill="currentColor">
                                    <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.8-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z" />
                                </svg>
                                <div className="text-left">
                                    <div className="text-[10px] text-zinc-500 font-medium uppercase tracking-wider">{t.appStoreBtn}</div>
                                    <div className="text-sm">{t.downloadSub}</div>
                                </div>
                            </a>
                        ) : (
                            <button
                                onClick={() => setShowDownloadModal(true)}
                                className="flex items-center justify-center gap-3 bg-zinc-900/80 backdrop-blur-md text-white px-7 py-4 rounded-2xl font-bold text-base border border-white/10 hover:border-[#FF4B55]/50 hover:bg-zinc-800 transition-all group"
                            >
                                <svg className="w-7 h-7 group-hover:text-[#FF4B55] transition-colors" viewBox="0 0 24 24" fill="currentColor">
                                    <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.8-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z" />
                                </svg>
                                <div className="text-left">
                                    <div className="text-[10px] text-zinc-500 font-medium uppercase tracking-wider">{t.appStoreBtn}</div>
                                    <div className="text-sm">{t.downloadSub}</div>
                                </div>
                            </button>
                        )}

                        {hasPlayUrl ? (
                            <a
                                href={resources.playStoreUrl}
                                target="_blank"
                                rel="noopener noreferrer"
                                className="flex items-center justify-center gap-3 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black px-7 py-4 rounded-2xl font-bold text-base hover:opacity-95 hover:scale-[1.02] transition-all shadow-lg shadow-[#FF4B55]/15"
                            >
                                <svg className="w-7 h-7" viewBox="0 0 24 24" fill="currentColor">
                                    <path d="M3,20.5V3.5C3,2.91 3.34,2.39 3.84,2.15L13.69,12L3.84,21.85C3.34,21.61 3,21.09 3,20.5M16.81,15.12L6.05,21.34L14.54,12.85L16.81,15.12M20.16,10.81C20.5,11.08 20.75,11.5 20.75,12C20.75,12.5 20.5,12.92 20.16,13.19L17.89,14.5L15.39,12L17.89,9.5L20.16,10.81M6.05,2.66L16.81,8.88L14.54,11.15L6.05,2.66Z" />
                                </svg>
                                <div className="text-left">
                                    <div className="text-[10px] text-black/60 font-medium uppercase tracking-wider">{t.playStoreBtn}</div>
                                    <div className="text-sm">{t.getItSub}</div>
                                </div>
                            </a>
                        ) : (
                            <button
                                onClick={() => setShowDownloadModal(true)}
                                className="flex items-center justify-center gap-3 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black px-7 py-4 rounded-2xl font-bold text-base hover:opacity-95 hover:scale-[1.02] transition-all shadow-lg shadow-[#FF4B55]/15"
                            >
                                <svg className="w-7 h-7" viewBox="0 0 24 24" fill="currentColor">
                                    <path d="M3,20.5V3.5C3,2.91 3.34,2.39 3.84,2.15L13.69,12L3.84,21.85C3.34,21.61 3,21.09 3,20.5M16.81,15.12L6.05,21.34L14.54,12.85L16.81,15.12M20.16,10.81C20.5,11.08 20.75,11.5 20.75,12C20.75,12.5 20.5,12.92 20.16,13.19L17.89,14.5L15.39,12L17.89,9.5L20.16,10.81M6.05,2.66L16.81,8.88L14.54,11.15L6.05,2.66Z" />
                                </svg>
                                <div className="text-left">
                                    <div className="text-[10px] text-black/60 font-medium uppercase tracking-wider">{t.playStoreBtn}</div>
                                    <div className="text-sm">{t.getItSub}</div>
                                </div>
                            </button>
                        )}
                    </div>
                </div>

                {/* Phone Mockup */}
                <div className="flex-1 relative w-full max-w-sm mx-auto z-10">
                    <div className="absolute inset-0 bg-[#FF4B55]/10 blur-[120px] rounded-full scale-75 pointer-events-none" />
                    <div className={`relative w-[285px] sm:w-[305px] h-[585px] sm:h-[625px] bg-[#141414] rounded-[3rem] border-[6px] p-1.5 mx-auto shadow-2xl ${isNewYear ? 'border-[#ECB613]/40 shadow-[#ECB613]/15' : 'border-[#222] shadow-[#FF4B55]/5'}`}>
                        <div className="absolute top-0 left-1/2 -translate-x-1/2 w-28 h-7 bg-[#222] rounded-b-2xl z-20" />
                        <div className="w-full h-full bg-[#0E0E0E] rounded-[2.5rem] overflow-hidden relative border border-white/5 flex flex-col justify-between">
                            <div className="h-16 flex items-center justify-between px-6 pt-8 z-10">
                                <span className="text-[#FF4B55] font-black tracking-widest text-xs">DENGİM</span>
                                <span className="material-symbols-outlined text-zinc-500 text-xl">notifications</span>
                            </div>

                            <div className="flex-1 mx-4 my-2 bg-gradient-to-b from-zinc-900 to-zinc-950 rounded-[2rem] border border-white/5 relative overflow-hidden flex flex-col justify-end p-5 shadow-2xl">
                                <div className="absolute inset-0">
                                    <div className="absolute inset-0 bg-gradient-to-t from-black via-black/40 to-transparent z-10" />
                                    <img
                                        src="https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=500&auto=format&fit=crop&q=80"
                                        alt="Mock Profile"
                                        className="w-full h-full object-cover"
                                    />
                                </div>

                                <div className="absolute top-4 left-4 z-20 bg-black/60 backdrop-blur-md px-3 py-1 rounded-full border border-white/10 flex items-center gap-1.5">
                                    <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse"></span>
                                    <span className="text-[10px] font-extrabold text-white tracking-wider uppercase">{t.mockOnline}</span>
                                </div>

                                <div className="relative z-20 bg-black/70 backdrop-blur-xl rounded-2xl p-3 border border-white/10 mb-4 flex items-center gap-3">
                                    <div className="w-8 h-8 rounded-full bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] flex items-center justify-center text-black">
                                        <span className="material-symbols-outlined text-sm font-bold" style={{ fontVariationSettings: "'FILL' 1" }}>play_arrow</span>
                                    </div>
                                    <div className="flex-1">
                                        <div className="text-[10px] text-zinc-400 font-extrabold uppercase tracking-wider">{t.mockTitle}</div>
                                        <div className="flex items-center gap-0.5 h-4 mt-1">
                                            {[3, 6, 8, 4, 9, 5, 7, 3, 6, 8, 4, 9, 5, 7, 3].map((height, idx) => (
                                                <span
                                                    key={idx}
                                                    className="w-1 bg-gradient-to-t from-[#FF4B55] to-[#ECB613] rounded-full animate-pulse"
                                                    style={{ height: `${height * 10}%`, animationDelay: `${idx * 0.1}s` }}
                                                />
                                            ))}
                                        </div>
                                    </div>
                                    <span className="text-[9px] text-white font-extrabold bg-[#FF4B55] px-2 py-0.5 rounded-full">0:12</span>
                                </div>

                                <div className="relative z-20 space-y-2">
                                    <div className="flex items-center gap-2">
                                        <h3 className="font-extrabold text-xl text-white">{t.mockUser}</h3>
                                        <span className="material-symbols-outlined text-[#FF4B55] text-lg" style={{ fontVariationSettings: "'FILL' 1" }}>verified</span>
                                    </div>
                                    <div className="flex items-center gap-1 text-zinc-300 text-xs font-semibold">
                                        <span className="material-symbols-outlined text-[12px] text-[#FF4B55]" style={{ fontVariationSettings: "'FILL' 1" }}>location_on</span>
                                        {t.mockLocation}
                                    </div>
                                    <div className="flex gap-1.5 pt-1">
                                        <span className="text-[9px] bg-white/10 px-2.5 py-1 rounded-full text-white font-semibold">{t.mockTag1}</span>
                                        <span className="text-[9px] bg-white/10 px-2.5 py-1 rounded-full text-white font-semibold">{t.mockTag2}</span>
                                    </div>
                                </div>
                            </div>

                            <div className="h-20 pb-4 flex justify-center gap-4 items-center bg-black/40 backdrop-blur-md border-t border-white/5 relative z-20">
                                <button
                                    type="button"
                                    onClick={() => setShowDownloadModal(true)}
                                    aria-label="Geç"
                                    className="w-11 h-11 rounded-full bg-zinc-950 border border-white/10 flex items-center justify-center text-zinc-400 hover:text-[#FF4B55] transition-colors shadow-md"
                                >
                                    <span className="material-symbols-outlined text-lg">close</span>
                                </button>
                                <button
                                    type="button"
                                    onClick={() => setShowDownloadModal(true)}
                                    aria-label="Beğen"
                                    className="w-14 h-14 rounded-full bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] flex items-center justify-center text-black shadow-lg shadow-[#FF4B55]/20 hover:scale-110 active:scale-95 transition-transform"
                                >
                                    <span className="material-symbols-outlined text-2xl font-bold" style={{ fontVariationSettings: "'FILL' 1" }}>favorite</span>
                                </button>
                                <button
                                    type="button"
                                    onClick={() => setShowDownloadModal(true)}
                                    aria-label="Sesli Profil"
                                    className="w-11 h-11 rounded-full bg-zinc-950 border border-white/10 flex items-center justify-center text-zinc-400 hover:text-[#ECB613] transition-colors shadow-md"
                                >
                                    <span className="material-symbols-outlined text-lg">mic</span>
                                </button>
                            </div>
                        </div>
                    </div>
                </div>
            </main>

            {/* Stats section */}
            <section id="stats" className="border-y border-white/5 bg-[#080808]">
                <div className="max-w-7xl mx-auto px-6 py-16">
                    <div className="grid grid-cols-2 md:grid-cols-4 gap-8">
                        {[
                            { value: '50K+', label: t.stats1, icon: 'diversity_1' },
                            { value: '1M+', label: t.stats2, icon: 'mic' },
                            { value: '4.8', label: t.stats3, icon: 'grade' },
                            { value: '%99', label: t.stats4, icon: 'shield_with_heart' },
                        ].map((stat, i) => (
                            <div key={i} className="text-center group">
                                <div className="inline-flex items-center justify-center w-12 h-12 rounded-2xl bg-[#FF4B55]/10 text-[#FF4B55] mb-4 group-hover:scale-110 transition-transform">
                                    <span className="material-symbols-outlined text-2xl" style={{ fontVariationSettings: "'FILL' 1" }}>{stat.icon}</span>
                                </div>
                                <div className="text-3xl md:text-4xl font-black text-white mb-1">{stat.value}</div>
                                <div className="text-sm text-zinc-400 font-semibold">{stat.label}</div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* Features Section */}
            <section id="features" className="bg-[#0A0A0A] py-28 relative overflow-hidden">
                <div className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[800px] h-[500px] bg-[#FF4B55]/5 blur-[200px] rounded-full pointer-events-none" />

                <div className="max-w-7xl mx-auto px-6 relative z-10">
                    <div className="text-center mb-20">
                        <span className="inline-block px-4 py-1.5 bg-[#FF4B55]/10 text-[#FF4B55] text-xs font-bold rounded-full uppercase tracking-wider mb-6">
                            {t.featuresSectionBadge}
                        </span>
                        <h2 className="text-4xl md:text-6xl font-black uppercase text-white mb-6">{t.featuresSectionTitle}</h2>
                        <p className="text-lg text-zinc-400 font-medium max-w-2xl mx-auto">{t.featuresSectionSub}</p>
                    </div>

                    <div className="grid md:grid-cols-3 gap-8">
                        <div className="bg-zinc-950/80 border border-white/5 p-8 rounded-[2.5rem] hover:border-[#FF4B55]/30 hover:bg-zinc-900/40 transition-all duration-500 group flex flex-col justify-between min-h-[360px]">
                            <div className="space-y-6">
                                <div className="w-14 h-14 bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] rounded-2xl flex items-center justify-center text-black font-bold">
                                    <span className="material-symbols-outlined text-3xl">mic</span>
                                </div>
                                <h3 className="text-2xl font-black text-white">{t.feature1Title}</h3>
                                <p className="text-zinc-400 leading-relaxed text-sm">{t.feature1Desc}</p>
                            </div>
                            <div className="pt-6 border-t border-white/5 flex items-center gap-2 text-xs font-bold text-[#FF4B55]">
                                <span>DENGİM Voice</span>
                                <span className="w-1.5 h-1.5 rounded-full bg-[#FF4B55] animate-ping" />
                            </div>
                        </div>

                        <div className="bg-zinc-950/80 border border-white/5 p-8 rounded-[2.5rem] hover:border-[#FF4B55]/30 hover:bg-zinc-900/40 transition-all duration-500 group flex flex-col justify-between min-h-[360px]">
                            <div className="space-y-6">
                                <div className="w-14 h-14 bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] rounded-2xl flex items-center justify-center text-black font-bold">
                                    <span className="material-symbols-outlined text-3xl">verified</span>
                                </div>
                                <h3 className="text-2xl font-black text-white">{t.feature2Title}</h3>
                                <p className="text-zinc-400 leading-relaxed text-sm">{t.feature2Desc}</p>
                            </div>
                            <div className="pt-6 border-t border-white/5 flex items-center gap-2 text-xs font-bold text-[#ECB613]">
                                <span>Safe Match</span>
                                <span className="w-1.5 h-1.5 rounded-full bg-[#ECB613]" />
                            </div>
                        </div>

                        <div className="bg-zinc-950/80 border border-white/5 p-8 rounded-[2.5rem] hover:border-[#FF4B55]/30 hover:bg-zinc-900/40 transition-all duration-500 group flex flex-col justify-between min-h-[360px]">
                            <div className="space-y-6">
                                <div className="w-14 h-14 bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] rounded-2xl flex items-center justify-center text-black font-bold">
                                    <span className="material-symbols-outlined text-3xl">travel_explore</span>
                                </div>
                                <h3 className="text-2xl font-black text-white">{t.feature3Title}</h3>
                                <p className="text-zinc-400 leading-relaxed text-sm">{t.feature3Desc}</p>
                            </div>
                            <div className="pt-6 border-t border-white/5 flex items-center gap-2 text-xs font-bold text-[#FF4B55]">
                                <span>Live Discovery</span>
                                <span className="w-1.5 h-1.5 rounded-full bg-[#FF4B55] animate-ping" />
                            </div>
                        </div>
                    </div>
                </div>
            </section>

            {/* How It Works */}
            <section id="how-it-works" className="bg-[#080808] border-t border-white/5 py-28">
                <div className="max-w-7xl mx-auto px-6">
                    <div className="text-center mb-20">
                        <span className="inline-block px-4 py-1.5 bg-[#FF4B55]/10 text-[#FF4B55] text-xs font-bold rounded-full uppercase tracking-wider mb-6">
                            {t.howItWorksBadge}
                        </span>
                        <h2 className="text-4xl md:text-6xl font-black uppercase text-white mb-6">{t.howItWorks}</h2>
                    </div>

                    <div className="grid md:grid-cols-3 gap-12">
                        {[
                            { step: '01', title: t.step1Title, desc: t.step1Desc, icon: 'record_voice_over' },
                            { step: '02', title: t.step2Title, desc: t.step2Desc, icon: 'explore' },
                            { step: '03', title: t.step3Title, desc: t.step3Desc, icon: 'chat' },
                        ].map((item, i) => (
                            <div key={i} className="relative text-center group">
                                <div className="text-[90px] font-black text-white/[0.02] absolute -top-8 left-1/2 -translate-x-1/2 select-none">
                                    {item.step}
                                </div>
                                <div className="relative pt-8">
                                    <div className="w-20 h-20 bg-white/5 rounded-3xl flex items-center justify-center text-[#FF4B55] mx-auto mb-6 group-hover:bg-[#FF4B55] group-hover:text-black transition-all duration-300">
                                        <span className="material-symbols-outlined text-4xl" style={{ fontVariationSettings: "'FILL' 1" }}>
                                            {item.icon}
                                        </span>
                                    </div>
                                    <h3 className="text-xl font-bold text-white mb-3">{item.title}</h3>
                                    <p className="text-zinc-400 text-sm leading-relaxed max-w-xs mx-auto">{item.desc}</p>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* Testimonials */}
            <section className="bg-[#0A0A0A] border-t border-white/5 py-28">
                <div className="max-w-4xl mx-auto px-6 text-center">
                    <span className="inline-block px-4 py-1.5 bg-[#FF4B55]/10 text-[#FF4B55] text-xs font-bold rounded-full uppercase tracking-wider mb-10">
                        {t.testimonialBadge}
                    </span>
                    <blockquote className="text-2xl md:text-3xl font-extrabold text-white leading-relaxed mb-8">
                        {t.testimonialText}
                    </blockquote>
                    <div className="flex items-center justify-center gap-3">
                        <div className="w-12 h-12 bg-gradient-to-tr from-[#FF4B55] to-[#ECB613] rounded-full flex items-center justify-center text-black font-extrabold">
                            M
                        </div>
                        <div className="text-left">
                            <div className="font-bold text-white text-sm">{t.testimonialAuthor}</div>
                            <div className="text-zinc-500 text-xs">{t.testimonialInfo}</div>
                        </div>
                    </div>
                </div>
            </section>

            {/* FAQ Section */}
            <section id="faq" className="bg-[#080808] border-t border-white/5 py-28">
                <div className="max-w-3xl mx-auto px-6">
                    <div className="text-center mb-16">
                        <span className="inline-block px-4 py-1.5 bg-[#FF4B55]/10 text-[#FF4B55] text-xs font-bold rounded-full uppercase tracking-wider mb-6">
                            {t.faq}
                        </span>
                        <h2 className="text-4xl md:text-5xl font-black uppercase text-white">{t.faqTitle}</h2>
                    </div>

                    <div className="space-y-4">
                        {t.faqList.map((faq, i) => (
                            <div key={i} className="bg-zinc-900/30 border border-white/5 rounded-2xl overflow-hidden">
                                <button
                                    onClick={() => toggleFaq(i)}
                                    className="w-full flex items-center justify-between p-6 text-left font-bold text-white hover:text-[#FF4B55] transition-colors"
                                >
                                    <span>{faq.q}</span>
                                    <span
                                        className={`material-symbols-outlined text-zinc-500 transition-transform duration-300 ${
                                            activeFaq === i ? 'rotate-180' : ''
                                        }`}
                                    >
                                        expand_more
                                    </span>
                                </button>
                                <div
                                    className={`transition-all duration-300 overflow-hidden ${
                                        activeFaq === i ? 'max-h-48 border-t border-white/5 p-6 text-zinc-400' : 'max-h-0'
                                    }`}
                                >
                                    <p className="text-sm leading-relaxed">{faq.a}</p>
                                </div>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* Final CTA */}
            <section className="bg-[#0A0A0A] border-t border-white/5 py-28 relative">
                <div className="max-w-4xl mx-auto px-6 text-center relative z-10">
                    <h2 className="text-4xl md:text-6xl font-black uppercase text-white mb-6">{t.ctaTitle}</h2>
                    <p className="text-lg text-zinc-400 font-medium max-w-xl mx-auto mb-10">{t.ctaSub}</p>
                    {hasPlayUrl ? (
                        <a
                            href={resources.playStoreUrl}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center justify-center gap-3 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black px-10 py-4 rounded-2xl font-extrabold text-lg hover:opacity-95 hover:scale-[1.02] active:scale-95 transition-all shadow-xl shadow-[#FF4B55]/10"
                        >
                            <span className="material-symbols-outlined text-2xl font-bold" style={{ fontVariationSettings: "'FILL' 1" }}>
                                download
                            </span>
                            {t.ctaBtn}
                        </a>
                    ) : (
                        <button
                            onClick={() => setShowDownloadModal(true)}
                            className="inline-flex items-center justify-center gap-3 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black px-10 py-4 rounded-2xl font-extrabold text-lg hover:opacity-95 hover:scale-[1.02] active:scale-95 transition-all shadow-xl shadow-[#FF4B55]/10"
                        >
                            <span className="material-symbols-outlined text-2xl font-bold" style={{ fontVariationSettings: "'FILL' 1" }}>
                                download
                            </span>
                            {t.ctaBtn}
                        </button>
                    )}
                </div>
            </section>

            {/* Footer */}
            <footer className="bg-[#050505] py-16 px-6 border-t border-white/5">
                <div className="max-w-7xl mx-auto">
                    <div className="grid md:grid-cols-4 gap-12 mb-12">
                        <div className="md:col-span-2">
                            <div className="flex items-center gap-3 mb-4">
                                <div className="w-8 h-8 relative rounded-lg overflow-hidden flex items-center justify-center bg-zinc-900">
                                    <Image src="/logo.png" alt="Dengim Logo" width={32} height={32} className="object-cover" />
                                </div>
                                <span className="text-xl font-black text-white">DENGİM</span>
                            </div>
                            <p className="text-zinc-500 text-sm leading-relaxed max-w-sm">{t.footerDesc}</p>
                        </div>
                        <div>
                            <h4 className="font-bold text-white text-sm mb-4 uppercase tracking-wider">{t.footerLegal}</h4>
                            <div className="space-y-3 text-sm">
                                <Link href="/terms" className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">{t.footerTerms}</Link>
                                <Link href="/privacy" className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">{t.footerPrivacy}</Link>
                                <a href={`mailto:${resources.supportEmail || 'support@dengim.app'}`} className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">
                                    {t.footerKvkk}
                                </a>
                            </div>
                        </div>
                        <div>
                            <h4 className="font-bold text-white text-sm mb-4 uppercase tracking-wider">{t.footerContact}</h4>
                            <div className="space-y-3 text-sm">
                                <a href={`mailto:${resources.supportEmail || 'support@dengim.app'}`} className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">
                                    {resources.supportEmail || 'support@dengim.app'}
                                </a>
                                {resources.instagramUrl && (
                                    <a href={resources.instagramUrl} target="_blank" rel="noopener noreferrer" className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">
                                        Instagram
                                    </a>
                                )}
                                {resources.twitterUrl && (
                                    <a href={resources.twitterUrl} target="_blank" rel="noopener noreferrer" className="block text-zinc-500 hover:text-[#FF4B55] transition-colors">
                                        X (Twitter)
                                    </a>
                                )}
                            </div>
                        </div>
                    </div>
                    <div className="border-t border-white/5 pt-8 flex flex-col md:flex-row justify-between items-center gap-4">
                        <div className="text-zinc-600 text-xs font-semibold">
                            © 2026 Dengim. {t.footerRights}
                        </div>
                        <div className="text-zinc-700 text-xs">Made with ❤️ in Türkiye</div>
                    </div>
                </div>
            </footer>

            {/* Cookie Consent Banner */}
            {showCookieBanner && (
                <div className="fixed bottom-6 left-6 right-6 md:left-auto md:max-w-lg z-50 bg-zinc-950/90 backdrop-blur-xl border border-white/10 p-5 rounded-3xl shadow-2xl flex flex-col sm:flex-row items-center gap-4 animate-slide-up">
                    <p className="text-xs text-zinc-400 leading-relaxed text-center sm:text-left">
                        {t.cookieText}{' '}
                        <Link href="/privacy" className="text-[#ECB613] underline">
                            {t.footerPrivacy}
                        </Link>
                    </p>
                    <div className="flex gap-2 w-full sm:w-auto shrink-0">
                        <button
                            onClick={() => handleCookieChoice('rejected')}
                            className="flex-1 sm:flex-initial px-4 py-2.5 bg-white/5 text-zinc-300 font-bold text-xs rounded-xl hover:bg-white/10 transition-colors"
                        >
                            {t.cookieReject}
                        </button>
                        <button
                            onClick={() => handleCookieChoice('accepted')}
                            className="flex-1 sm:flex-initial px-5 py-2.5 bg-white text-black font-extrabold text-xs rounded-xl hover:bg-zinc-200 transition-colors"
                        >
                            {t.cookieAccept}
                        </button>
                    </div>
                </div>
            )}

            {/* Download Modal */}
            {showDownloadModal && (
                <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
                    <div className="absolute inset-0 bg-black/85 backdrop-blur-md" onClick={() => setShowDownloadModal(false)} />

                    <div className="relative bg-[#111] border border-white/10 w-full max-w-md rounded-[2.5rem] p-8 text-center shadow-2xl overflow-hidden">
                        <div className="flex justify-end -mt-4 -mr-4 mb-2">
                            <button
                                onClick={() => setShowDownloadModal(false)}
                                className="w-8 h-8 rounded-full bg-white/5 hover:bg-white/10 flex items-center justify-center text-zinc-400 hover:text-white transition-colors"
                            >
                                <span className="material-symbols-outlined text-lg">close</span>
                            </button>
                        </div>

                        <span className="material-symbols-outlined text-5xl text-[#ECB613] mb-4">apk_install</span>
                        <h3 className="text-2xl font-black text-white mb-2 uppercase">{t.modalTitle}</h3>
                        <p className="text-zinc-400 text-sm mb-6 leading-relaxed">{t.modalDesc}</p>

                        <div className="space-y-3">
                            {hasPlayUrl && (
                                <a
                                    href={resources.playStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="block w-full py-3.5 bg-gradient-to-r from-[#FF4B55] to-[#ECB613] text-black font-extrabold text-sm rounded-xl hover:opacity-95 transition-all"
                                >
                                    {t.modalPlayCta}
                                </a>
                            )}
                            {hasAppStoreUrl ? (
                                <a
                                    href={resources.appStoreUrl}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="block w-full py-3.5 bg-white text-black font-extrabold text-sm rounded-xl hover:bg-zinc-200 transition-all"
                                >
                                    App Store
                                </a>
                            ) : (
                                <div className="w-full py-3.5 bg-white/5 border border-white/10 text-zinc-400 font-bold text-sm rounded-xl">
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
