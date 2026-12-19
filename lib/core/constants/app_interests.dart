import 'package:flutter/material.dart';

/// Uygulama genelinde tek kaynak olarak kullanılan ilgi alanları listesi
/// (Kayıt, Profil Düzenleme ve Keşfet Filtreleme ekranları birebir eşleşir)
class AppInterests {
  AppInterests._();

  static const List<Map<String, dynamic>> items = [
    {'name': 'Seyahat', 'icon': Icons.flight_takeoff_rounded},
    {'name': 'Müzik', 'icon': Icons.music_note_rounded},
    {'name': 'Spor', 'icon': Icons.fitness_center_rounded},
    {'name': 'Yemek', 'icon': Icons.restaurant_rounded},
    {'name': 'Sinema', 'icon': Icons.movie_creation_rounded},
    {'name': 'Kitap', 'icon': Icons.menu_book_rounded},
    {'name': 'Kahve', 'icon': Icons.coffee_rounded},
    {'name': 'Fotoğrafçılık', 'icon': Icons.camera_alt_rounded},
    {'name': 'Doğa', 'icon': Icons.park_rounded},
    {'name': 'Sanat', 'icon': Icons.palette_rounded},
    {'name': 'Dans', 'icon': Icons.nightlife_rounded},
    {'name': 'Yoga', 'icon': Icons.self_improvement_rounded},
    {'name': 'Oyun', 'icon': Icons.sports_esports_rounded},
    {'name': 'Teknoloji', 'icon': Icons.laptop_mac_rounded},
    {'name': 'Yazılım', 'icon': Icons.code_rounded},
    {'name': 'Kripto', 'icon': Icons.currency_bitcoin_rounded},
    {'name': 'Tenis', 'icon': Icons.sports_tennis_rounded},
    {'name': 'Futbol', 'icon': Icons.sports_soccer_rounded},
    {'name': 'Basketbol', 'icon': Icons.sports_basketball_rounded},
    {'name': 'Hayvanlar', 'icon': Icons.pets_rounded},
    {'name': 'Podcast', 'icon': Icons.podcasts_rounded},
    {'name': 'Girişimcilik', 'icon': Icons.rocket_launch_rounded},
    {'name': 'Moda', 'icon': Icons.checkroom_rounded},
    {'name': 'Konser', 'icon': Icons.theater_comedy_rounded},
  ];

  static final List<String> all =
      items.map((e) => e['name'] as String).toList(growable: false);
}
