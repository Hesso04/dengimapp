'use client';

import { useState } from 'react';
import Link from 'next/link';
import Image from 'next/image';

export default function PrivacyPage() {
    const [lang, setLang] = useState<'tr' | 'en'>('tr');

    const texts = {
        tr: {
            title: 'Gizlilik Politikası',
            subtitle: 'Dengim v1.3.7 ve Sonrası İçin Geçerlidir',
            back: 'Ana Sayfaya Dön',
            lastUpdated: 'Son Güncelleme',
            lastUpdatedDate: '21 Aralık 2026',
            sections: [
                {
                    title: '1. Toplanan Kişisel Veriler',
                    content:
                        'Dengim (Veri Sorumlusu: Dengim Ekibi — İletişim: destek@dengim.app), hizmeti sunabilmek adına kullanıcıların şu bilgilerini işler: Ad/takma ad, e-posta/telefon bilgisi, profil fotoğrafları, opsiyonel ses/video tanıtım kayıtları, konum verisi (yakındaki kullanıcıları eşleştirebilmek amacıyla), yaş, cinsiyet, ilgi alanları ve uygulama içi etkileşim verileri.',
                },
                {
                    title: '2. Ses, Medya ve Konum Verilerinin İşlenmesi',
                    content:
                        'Ses ve görsel medyalarınız TLS şifreli bağlantılar üzerinden bulut sunucularımızda (Google Firebase ve Cloudinary) saklanır. Konum verileriniz yalnızca yakındaki profilleri sıralamak ve harita özelliğini çalıştırmak için işlenir; üçüncü taraflara satılmaz.',
                },
                {
                    title: '3. Üçüncü Taraf Altyapı Sağlayıcıları',
                    content:
                        'Hizmet kalitesi ve güvenliği için Google Firebase (Kimlik Doğrulama, Firestore, Crashlytics, Analytics), Google AdMob (Ödüllü/Banner Reklamlar), Google Play Billing (Abonelik ödemeleri), OpenStreetMap (Harita) ve LiveKit (Gerçek zamanlı ses/iletişim altyapısı) kullanılmaktadır. Kimlik doğrulama selfie\'leri ve mesajlar yalnızca yetkili sunucu kuralları kapsamında işlenir.',
                },
                {
                    title: '4. Kullanıcı Hakları ve Veri Silme (GDPR / KVKK)',
                    content:
                        '6698 sayılı KVKK ve GDPR kapsamında verilerinize erişme, düzeltme ve silme hakkına sahipsiniz. Dilediğiniz zaman uygulama içi Ayarlar menüsünden veya destek@dengim.app adresine yazarak hesabınızı ve tüm ilişkili verilerinizi (fotoğraflar, ses kayıtları, sohbetler, eşleşmeler) kalıcı olarak sildirebilirsiniz.',
                },
            ],
        },
        en: {
            title: 'Privacy Policy',
            subtitle: 'Effective for Dengim v1.3.7 and above',
            back: 'Back to Home',
            lastUpdated: 'Last Updated',
            lastUpdatedDate: 'December 21, 2026',
            sections: [
                {
                    title: '1. Collected Personal Data',
                    content:
                        'Dengim (Data Controller: Dengim Team — Contact: destek@dengim.app) processes user data necessary to provide matching services: Name, email/phone, profile photos, optional voice/video introductions, location data (for nearby discovery), age, gender, interests, and in-app activity.',
                },
                {
                    title: '2. Processing Voice, Media and Location Data',
                    content:
                        'Voice and media files are transmitted over TLS-encrypted connections and stored securely on Google Firebase and Cloudinary. Location data is processed solely for nearby matching and map discovery and is never sold to third parties.',
                },
                {
                    title: '3. Third-Party Processors',
                    content:
                        'We rely on Google Firebase (Authentication, Firestore, Crashlytics, Analytics), Google AdMob, Google Play Billing, OpenStreetMap, and LiveKit under strict security rules.',
                },
                {
                    title: '4. User Rights and Data Erasure (GDPR / KVKK)',
                    content:
                        'You may permanently delete your account and all associated data (photos, voice records, chats, matches) at any time via in-app Settings or by emailing destek@dengim.app.',
                },
            ],
        },
    };

    const currentText = texts[lang];

    return (
        <div className="min-h-screen bg-[#09090B] font-display text-zinc-100">
            <header className="fixed top-0 left-0 right-0 z-50 bg-[#09090B]/85 backdrop-blur-xl border-b border-white/[0.07]">
                <div className="max-w-4xl mx-auto px-5 sm:px-6 h-16 flex items-center justify-between">
                    <Link href="/" className="flex items-center gap-2.5">
                        <div className="w-7 h-7 rounded-lg overflow-hidden border border-white/15 bg-zinc-900">
                            <Image src="/logo.png" alt="Dengim" width={28} height={28} className="object-cover" />
                        </div>
                        <span className="text-sm font-extrabold tracking-[0.14em] text-white">DENGİM</span>
                    </Link>

                    <div className="flex items-center gap-4">
                        <div className="flex bg-zinc-900 rounded-lg p-0.5 border border-white/10 text-[11px] font-semibold">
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

                        <Link href="/" className="text-xs font-medium text-zinc-400 hover:text-white transition-colors">
                            {currentText.back}
                        </Link>
                    </div>
                </div>
            </header>

            <main className="pt-28 pb-20 px-5 sm:px-6 max-w-4xl mx-auto">
                <div className="bg-[#111114] border border-white/[0.08] p-7 sm:p-11 rounded-3xl">
                    <h1 className="text-3xl sm:text-4xl font-bold tracking-tight text-white mb-2">
                        {currentText.title}
                    </h1>
                    <p className="text-zinc-500 text-sm font-medium mb-10">{currentText.subtitle}</p>

                    <div className="space-y-8">
                        {currentText.sections.map((section, index) => (
                            <section key={index} className="space-y-2.5">
                                <h2 className="text-base sm:text-lg font-semibold text-white border-l-2 border-white/30 pl-3.5">
                                    {section.title}
                                </h2>
                                <p className="text-zinc-400 leading-relaxed text-sm pl-4">{section.content}</p>
                            </section>
                        ))}
                    </div>

                    <div className="border-t border-white/[0.07] mt-10 pt-6 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs text-zinc-500">
                        <span>
                            {currentText.lastUpdated}: {currentText.lastUpdatedDate}
                        </span>
                        <a href="mailto:destek@dengim.app" className="hover:text-white transition-colors">
                            destek@dengim.app
                        </a>
                    </div>
                </div>
            </main>
        </div>
    );
}
