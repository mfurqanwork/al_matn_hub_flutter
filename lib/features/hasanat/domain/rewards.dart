import 'deed.dart';
import 'habit_goals.dart';
import 'habit_streak.dart';

enum ArtKind { avatar, banner, freeze }

class ShopItem {
  const ShopItem(this.id, this.title, this.kind, this.price, [this.badge]);
  final String id;
  final String title;
  final ArtKind kind;
  final int price;
  final String? badge;
  String get asset => 'assets/rewards/$id.svg';
}

const freeze = ShopItem('freeze', 'Extra freeze', ArtKind.freeze, 50);
const catalog = [
  ShopItem('star', 'First light', ArtKind.avatar, 0),
  ShopItem('jade', 'Jade lattice', ArtKind.avatar, 50),
  ShopItem('moon', 'Crescent', ArtKind.avatar, 50),
  ShopItem('mosaic', 'Zellij', ArtKind.avatar, 50),
  ShopItem('arch', 'Golden arch', ArtKind.avatar, 50),
  ShopItem('beacon', 'Lantern', ArtKind.avatar, 150),
  ShopItem('opal', 'Opal star', ArtKind.avatar, 150),
  ShopItem('dome', 'Azure dome', ArtKind.avatar, 150),
  ShopItem('compass', 'Compass', ArtKind.avatar, 150),
  ShopItem('sunrise', 'Daybreak', ArtKind.avatar, 0, 'morning7'),
  ShopItem('inlay', 'Pearl inlay', ArtKind.avatar, 0, 'hadith100'),
  ShopItem('seal', 'Gilded seal', ArtKind.avatar, 0, 'khatm'),
  ShopItem('courtyard', 'Courtyard', ArtKind.banner, 0),
  ShopItem('andalus', 'Andalus', ArtKind.banner, 100),
  ShopItem('twilight', 'Twilight', ArtKind.banner, 100),
  ShopItem('arches', 'Arcade', ArtKind.banner, 100),
  ShopItem('horizon', 'Golden horizon', ArtKind.banner, 250),
  ShopItem('midnight', 'Midnight', ArtKind.banner, 250),
  ShopItem('serene', 'Still waters', ArtKind.banner, 0, 'streak30'),
  ShopItem('palace', 'Palace of light', ArtKind.banner, 0, 'hisnul'),
];

typedef Purchase = ({String id, String day, int cost});

/// One durable snapshot. Each purchase keeps its original price. Bonuses,
/// freeze use and unlocks are keyed by date or id to make retries harmless.
class Rewards {
  const Rewards({
    this.orders = const [],
    this.used = const {},
    this.bonuses = const {},
    this.earned = const {},
    this.avatar = 'star',
    this.banner = 'courtyard',
    this.celebrate = true,
    this.checkedBefore = '',
  });

  final List<Purchase> orders;
  final Set<String> used;
  final Set<String> bonuses;
  final Map<String, String> earned;
  final String avatar;
  final String banner;
  final bool celebrate;
  final String checkedBefore;

  int get held => orders.where((p) => p.id == freeze.id).length - used.length;
  int get spent => orders.fold(0, (sum, p) => sum + p.cost);
  int balance(List<Deed> deeds) =>
      deeds.fold<int>(bonuses.length * 5, (sum, d) => sum + d.n) - spent;
  bool owns(ShopItem item) =>
      item.kind != ArtKind.freeze &&
      (item.badge != null
          ? earned.containsKey(item.badge)
          : item.price == 0 || orders.any((p) => p.id == item.id));

  Rewards buy(ShopItem item, List<Deed> deeds, String day) {
    if (owns(item) || item.badge != null || balance(deeds) < item.price) {
      return this;
    }
    if (item.kind == ArtKind.freeze && held >= 3) return this;
    return copy(orders: [...orders, (id: item.id, day: day, cost: item.price)]);
  }

  Rewards equip(ShopItem item) {
    if (!owns(item)) return this;
    return item.kind == ArtKind.avatar
        ? copy(avatar: item.id)
        : copy(banner: item.id);
  }

  Rewards settle(List<Deed> deeds, HabitGoals goals, String today) {
    final byDay = groupDeeds(deeds);
    final extra = {...used};
    if (held > 0 && checkedBefore.compareTo(today) < 0) {
      final stock = orders.where((p) => p.id == freeze.id).toList();
      dayHistory(
        byDay,
        goals,
        today,
        used,
        useExtra: (day) {
          if (day.compareTo(checkedBefore) < 0 ||
              extra.length >= stock.length ||
              stock[extra.length].day.compareTo(day) > 0) {
            return false;
          }
          return extra.add(day);
        },
      );
    }
    final met = minimumMet(minimumProgress(byDay[today] ?? [], goals));
    if (checkedBefore.compareTo(today) >= 0 &&
        (!met || bonuses.contains(today))) {
      return this;
    }
    return copy(
      used: extra,
      checkedBefore: checkedBefore.compareTo(today) < 0 ? today : checkedBefore,
      bonuses: {...bonuses, if (met) today},
    );
  }

  Rewards copy({
    List<Purchase>? orders,
    Set<String>? used,
    Set<String>? bonuses,
    Map<String, String>? earned,
    String? avatar,
    String? banner,
    bool? celebrate,
    String? checkedBefore,
  }) => Rewards(
    orders: orders ?? this.orders,
    used: used ?? this.used,
    bonuses: bonuses ?? this.bonuses,
    earned: earned ?? this.earned,
    avatar: avatar ?? this.avatar,
    banner: banner ?? this.banner,
    celebrate: celebrate ?? this.celebrate,
    checkedBefore: checkedBefore ?? this.checkedBefore,
  );

  Map<String, dynamic> toJson() => {
    'orders': [
      for (final p in orders) {'id': p.id, 'day': p.day, 'cost': p.cost},
    ],
    'used': used.toList(),
    'bonuses': bonuses.toList(),
    'earned': earned,
    'avatar': avatar,
    'banner': banner,
    'celebrate': celebrate,
    'checkedBefore': checkedBefore,
  };

  factory Rewards.fromJson(Map<String, dynamic> data) => Rewards(
    orders: [
      for (final p in data['orders'] as List)
        (
          id: p['id'] as String,
          day: p['day'] as String,
          cost: p['cost'] as int,
        ),
    ],
    used: Set<String>.from(data['used'] as List),
    bonuses: Set<String>.from(data['bonuses'] as List),
    earned: Map<String, String>.from(data['earned'] as Map),
    avatar: data['avatar'] as String,
    banner: data['banner'] as String,
    celebrate: data['celebrate'] as bool,
    checkedBefore: data['checkedBefore'] as String,
  );
}
