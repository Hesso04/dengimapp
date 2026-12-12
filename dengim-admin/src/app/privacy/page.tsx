'use client';

import { useState } from 'react';
import Link from 'next/link';

export default function PrivacyPage() {
    const [lang, setLang] = useState<'tr' | 'en'>('tr');

    const texts = {
        tr: {
            title: "Gizlilik Politikası",
            subtitle: "Dengim v1.3.5 ve Sonrası İçin Geçerlidir",
            back: "Ana Sayfaya Dön",
            lastUpdated: "Son Güncelleme",
            lastUpdatedDate: "12 Aralık 2026",
            sections: [
                {
                    title: "1. Toplanan Kişisel Veriler",
                    content: "Dengim (Veri Sorumlusu: Dengim Ekibi — İletişim: support@dengim.app), hizmeti sunabilmek adına kullanıcıların şu bilgilerini işler: Ad/takma ad, e-posta/telefon bilgisi, profil fotoğrafları, opsiyonel ses/video tanıtım kayıtları, konum verisi (yakındaki kullanıcıları eşleştirebilmek amacıyla), yaş, cinsiyet, ilgi alanları ve uygulama içi etkileşim verileri."
                },
                {
                    title: "2. Ses, Medya ve Konum Verilerinin İşlenmesi",
                    content: "Ses ve görsel medyalarınız TLS şifreli bağlantılar üzerinden bulut sunucularımızda (Google Firebase ve Cloudinary) saklanır. Konum verileriniz yalnızca yakındaki profilleri sıralamak ve harita özelliğini çalıştırmak için işlenir; üçüncü taraflara satılmaz."
                },
                {
                    title: "3. Üçüncü Taraf Altyapı Sağlayıcıları",
                    content: "Hizmet kalitesi ve güvenliği için Google Firebase (Kimlik Doğrulama, Firestore, Crashlytics, Analytics), Google AdMob (Ödüllü/Banner Reklamlar), Google Play Billing (Abonelik ödemeleri), OpenStreetMap (Harita) ve LiveKit (Gerçek zamanlı ses/iletişim altyapısı) kullanılmaktadır. Kimlik doğrulama selfie'leri ve mesajlar yalnızca yetkili sunucu kuralları kapsamında işlenir."
                },
                {
                    title: "4. Kullanıcı Hakları ve Veri Silme (GDPR / KVKK)",
                    content: "6698 sayılı KVKK ve GDPR kapsamında verilerinize erişme, düzeltme ve silme hakkına sahipsiniz. Dilediğiniz zaman uygulama içi Ayarlar menüsünden veya support@dengim.app adresine yazarak hesabınızı ve tüm ilişkili verilerinizi (fotoğraflar, ses kayıtları, sohbetler, eşleşmeler) kalıcı olarak sildirebilirsiniz."
                }
            ]
        },
        en: {
            title: "Privacy Policy",
            subtitle: "Effective for Dengim v1.3.5 and above",
            back: "Back to Home",
            lastUpdated: "Last Updated",
            lastUpdatedDate: "December 12, 2026",
            sections: [
                {
                    title: "1. Collected Personal Data",
                    content: "Dengim (Data Controller: Dengim Team — Contact: support@dengim.app) processes user data necessary to provide matching services: Name, email/phone, profile photos, optional voice/video introductions, location data (for nearby discovery), age, gender, interests, and in-app activity."
                },
                {
                    title: "2. Processing Voice, Media and Location Data",
                    content: "Voice and media files are transmitted over TLS-encrypted connections and stored securely on Google Firebase and Cloudinary. Location data is processed solely for nearby matching and map discovery and is never sold to third parties."
                },
                {
                    title: "3. Third-Party Processors",
                    content: "We rely on Google Firebase (Authentication, Firestore, Crashlytics, Analytics), Google AdMob, Google Play Billing, OpenStreetMap, and LiveKit under strict security rules."
                },
                {
                    title: "4. User Rights and Data Erasure (GDPR / KVKK)",
                    content: "You may permanently delete your account and all associated data (photos, voice records, chats, matches) at any time via in-app Settings or by emailing support@dengim.app."
                }
            ]
        }
    };

    const currentText = texts[lang];

    return (
        <div className="min-h-screen bg-black font-display text-zinc-100">
            <header className="fixed top-0 left-0 right-0 z-50 bg-black/90 backdrop-blur-xl border-b border-white/5 px-6 py-4 flex items-center justify-between">
                <div className="flex items-center gap-3">
                    <span className="text-2xl font-black bg-gradient-to-r from-[#FF4B55] to-[#ECB613] bg-clip-text text-transparent">DENGİM</span>
                </div>

                <div className="flex items-center gap-6">
                    <div className="flex bg-zinc-900 rounded-lg p-0.5 border border-white/5 text-xs font-bold">
                        <button
                            onClick={() => setLang('tr')}
                            className={`px-3 py-1.5 rounded-md transition-colors ${lang === 'tr' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400 hover:text-white'}`}
                        >
                            TR
                        </button>
                        <button
                            onClick={() => setLang('en')}
                            className={`px-3 py-1.5 rounded-md transition-colors ${lang === 'en' ? 'bg-[#FF4B55] text-black' : 'text-zinc-400 hover:text-white'}`}
                        >
                            EN
                        </button>
                    </div>

                    <Link href="/" className="font-bold text-sm text-zinc-400 hover:text-[#FF4B55] transition-colors">{currentText.back}</Link>
                </div>
            </header>

            <main className="pt-32 pb-20 px-6 max-w-4xl mx-auto">
                <div className="bg-zinc-950 border border-white/10 p-8 md:p-12 rounded-[2rem] shadow-2xl relative overflow-hidden">
                    <div className="absolute top-0 right-0 w-80 h-80 bg-[#FF4B55]/5 blur-3xl rounded-full" />

                    <h1 className="text-4xl font-black uppercase text-white mb-2 relative z-10">{currentText.title}</h1>
                    <p className="text-zinc-500 text-sm font-semibold mb-8 relative z-10">{currentText.subtitle}</p>

                    <div className="space-y-8 relative z-10">
                        {currentText.sections.map((section, index) => (
                            <div key={index} className="space-y-3">
                                <h2 className="text-xl font-bold text-white border-l-2 border-[#FF4B55] pl-3">{section.title}</h2>
                                <p className="text-zinc-400 leading-relaxed text-sm">{section.content}</p>
                            </div>
                        ))}
                    </div>

                    <div className="border-t border-white/5 mt-12 pt-6 text-xs text-zinc-500 font-semibold relative z-10">
                        {currentText.lastUpdated}: {currentText.lastUpdatedDate}
                    </div>
                </div>
            </main>
        </div>
    );
}
