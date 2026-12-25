import 'package:flutter/material.dart';

enum AccountType { bank, cash, card }

enum TxnKind { income, expense, transfer }

int _id = DateTime.now().microsecondsSinceEpoch;
String newId() => '${_id++}';

String _day(DateTime d) => d.toIso8601String();
DateTime _date(Object? s) => DateTime.parse(s as String);

class Account {
  Account({String? id, required this.name, required this.type, this.opening = 0, this.limit = 0, this.statementDay = 1, this.dueDay = 1, this.last4 = '', this.shortName = '', this.icon, this.color, this.paidStatement, this.dueAmount, this.dueFor}) : id = id ?? newId();
  final String id, name, last4, shortName;
  final AccountType type;
  final int opening, limit, statementDay, dueDay;
  final int? icon, color;
  final DateTime? paidStatement;
  final int? dueAmount;
  final DateTime? dueFor;

  Account paid(DateTime? statement) => Account.fromJson({...toJson(), 'paidStatement': statement?.toIso8601String()});
  Account billed(int amount, DateTime statement) => Account.fromJson({...toJson(), 'dueAmount': amount, 'dueFor': statement.toIso8601String(), 'paidStatement': null});

  String get label => shortName.isEmpty ? name : shortName;
  String get numbered => type == AccountType.card && last4.isNotEmpty ? '$label •• $last4' : label;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'short': shortName, 'type': type.name, 'opening': opening, 'limit': limit, 'statementDay': statementDay, 'dueDay': dueDay, 'last4': last4, 'icon': icon, 'color': color, 'paidStatement': paidStatement?.toIso8601String(), 'dueAmount': dueAmount, 'dueFor': dueFor?.toIso8601String()};
  factory Account.fromJson(Map<String, Object?> j) => Account(
      id: j['id'] as String, name: j['name'] as String, type: AccountType.values.byName(j['type'] as String),
      opening: j['opening'] as int, limit: j['limit'] as int, statementDay: j['statementDay'] as int, dueDay: j['dueDay'] as int, last4: j['last4'] as String, shortName: j['short'] as String? ?? '', icon: j['icon'] as int?, color: j['color'] as int?, paidStatement: j['paidStatement'] == null ? null : _date(j['paidStatement']), dueAmount: j['dueAmount'] as int?, dueFor: j['dueFor'] == null ? null : _date(j['dueFor']));
}

class Txn {
  Txn({String? id, required this.kind, required this.amount, required this.date, required this.accountId, this.toAccountId, this.category = 'Other', this.sub = '', this.note = '', this.salary = false}) : id = id ?? newId();
  final String id, accountId, category, sub, note;
  final String? toAccountId;
  final TxnKind kind;
  final int amount;
  final DateTime date;
  final bool salary;

  Map<String, Object?> toJson() => {'id': id, 'kind': kind.name, 'amount': amount, 'date': _day(date), 'accountId': accountId, 'toAccountId': toAccountId, 'category': category, 'sub': sub, 'note': note, 'salary': salary};
  factory Txn.fromJson(Map<String, Object?> j) => Txn(
      id: j['id'] as String, kind: TxnKind.values.byName(j['kind'] as String), amount: j['amount'] as int, date: _date(j['date']),
      accountId: j['accountId'] as String, toAccountId: j['toAccountId'] as String?, category: j['category'] as String, sub: j['sub'] as String, note: j['note'] as String, salary: j['salary'] as bool);
}

class Bill {
  Bill({String? id, required this.name, required this.amount, required this.due, this.everyMonths = 1, int? anchorDay, required this.accountId, this.autopay = false, this.subscription = false, this.paidOn})
      : id = id ?? newId(),
        anchorDay = anchorDay ?? due.day;
  final String id, name, accountId;
  final int amount, everyMonths, anchorDay;
  final DateTime due;
  final DateTime? paidOn;
  final bool autopay, subscription;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'amount': amount, 'due': _day(due), 'everyMonths': everyMonths, 'anchorDay': anchorDay, 'accountId': accountId, 'autopay': autopay, 'subscription': subscription, 'paidOn': paidOn == null ? null : _day(paidOn!)};
  factory Bill.fromJson(Map<String, Object?> j) => Bill(
      id: j['id'] as String, name: j['name'] as String, amount: j['amount'] as int, due: _date(j['due']), everyMonths: j['everyMonths'] as int,
      anchorDay: j['anchorDay'] as int, accountId: j['accountId'] as String, autopay: j['autopay'] as bool, subscription: j['subscription'] as bool,
      paidOn: j['paidOn'] == null ? null : _date(j['paidOn']));
}

enum RepeatUnit { day, week, month, year }

class Recurring {
  Recurring({String? id, required this.kind, required this.amount, required this.accountId, this.toAccountId, this.category = 'Other', this.sub = '', this.note = '', required this.start, this.every = 1, this.unit = RepeatUnit.month, this.endsOn, this.endsAfter, this.autoConfirm = false, this.done = 0})
      : id = id ?? newId();
  final String id, accountId, category, sub, note;
  final String? toAccountId;
  final TxnKind kind;
  final RepeatUnit unit;
  final int amount, every, done;
  final int? endsAfter;
  final DateTime start;
  final DateTime? endsOn;
  final bool autoConfirm;

  DateTime get pending {
    final n = done * every;
    final month = unit == RepeatUnit.month ? start.month + n : start.month;
    final year = unit == RepeatUnit.year ? start.year + n : start.year;
    if (unit == RepeatUnit.day || unit == RepeatUnit.week) return DateTime(start.year, start.month, start.day + n * (unit == RepeatUnit.week ? 7 : 1));
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, start.day > last ? last : start.day);
  }

  DateTime? get next => (endsAfter != null && done >= endsAfter!) || (endsOn != null && pending.isAfter(endsOn!)) ? null : pending;

  Recurring advanced() => copyWith(done: done + 1);
  Recurring copyWith({String? category, String? sub, int? done}) => Recurring(
      id: id, kind: kind, amount: amount, accountId: accountId, toAccountId: toAccountId, category: category ?? this.category, sub: sub ?? this.sub, note: note,
      start: start, every: every, unit: unit, endsOn: endsOn, endsAfter: endsAfter, autoConfirm: autoConfirm, done: done ?? this.done);

  Map<String, Object?> toJson() => {'id': id, 'kind': kind.name, 'amount': amount, 'accountId': accountId, 'toAccountId': toAccountId, 'category': category, 'sub': sub, 'note': note, 'start': _day(start), 'every': every, 'unit': unit.name, 'endsOn': endsOn == null ? null : _day(endsOn!), 'endsAfter': endsAfter, 'autoConfirm': autoConfirm, 'done': done};
  factory Recurring.fromJson(Map<String, Object?> j) => Recurring(
      id: j['id'] as String, kind: TxnKind.values.byName(j['kind'] as String), amount: j['amount'] as int, accountId: j['accountId'] as String,
      toAccountId: j['toAccountId'] as String?, category: j['category'] as String, sub: j['sub'] as String, note: j['note'] as String,
      start: _date(j['start']), every: j['every'] as int, unit: RepeatUnit.values.byName(j['unit'] as String),
      endsOn: j['endsOn'] == null ? null : _date(j['endsOn']), endsAfter: j['endsAfter'] as int?, autoConfirm: j['autoConfirm'] as bool, done: j['done'] as int);
}

const appColors = [
  Color(0xFF6366F1), Color(0xFFEF4444), Color(0xFFEC4899), Color(0xFF0EA5E9), Color(0xFF22C55E), Color(0xFF66768E),
  Color(0xFF10B981), Color(0xFFF43F5E), Color(0xFFE32750), Color(0xFFF59E0B), Color(0xFF8B5CF6), Color(0xFFF97316),
  Color(0xFFD946EF), Color(0xFF3B82F6), Color(0xFF06B6D4), Color(0xFF14B8A6), Color(0xFFEF590C), Color(0xFF516178),
  Color(0xFF059C6D), Color(0xFFA855F7), Color(0xFF346DEC), Color(0xFF5B52E6), Color(0xFFDC2F7C), Color(0xFF64748B),
  Color(0xFFA78BFA), Color(0xFF973BEA), Color(0xFF2563EB), Color(0xFF16A34A), Color(0xFFDC2626), Color(0xFF475569),
  Color(0xFFC026D3), Color(0xFFEAB308), Color(0xFF059669), Color(0xFF16A84C), Color(0xFFE879F9), Color(0xFF22D3EE),
  Color(0xFFDC3737), Color(0xFFF65656), Color(0xFFFA566C), Color(0xFFDB2F7F), Color(0xFFF05AA8), Color(0xFFC42AD8),
  Color(0xFFE66AF6), Color(0xFF983AEA), Color(0xFFB975F9), Color(0xFF8243EA), Color(0xFFA07EF8), Color(0xFF7583F7),
  Color(0xFF336EEB), Color(0xFF61A4F9), Color(0xFF028AD1), Color(0xFF31B9F6), Color(0xFF0897B9), Color(0xFF1DD1EC),
  Color(0xFF0D9C90), Color(0xFF2CCFBD), Color(0xFF059A6C), Color(0xFF31D196), Color(0xFF15A84C), Color(0xFF45DE7F),
  Color(0xFF68A90D), Color(0xFF84CC16), Color(0xFF99E322), Color(0xFFD87706), Color(0xFFF9BE1F), Color(0xFFFA8F37),
  Color(0xFF5E5E69), Color(0xFF71717A), Color(0xFF9B9BA5), Color(0xFF8E9DB4),
];

const iconNames = [
  'dining', 'home', 'shopping', 'car', 'bills', 'other', 'family', 'giving', 'leisure', 'motorbike',
  'savings', 'group', 'work', 'salary', 'gift', 'bank', 'cash', 'card', 'wallet', 'grocery',
  'cafe', 'flight', 'bus', 'health', 'school', 'pets', 'stroller', 'fitness', 'phone', 'wifi',
  'bolt', 'water', 'checkroom', 'computer', 'handyman', 'target', 'storefront', 'alarm', 'cart', 'shipping',
  'taxi', 'takeoff', 'house', 'paint', 'call', 'globe', 'heart', 'receipt', 'fuel', 'parking',
  'thumb', 'theaters', 'game', 'beach', 'face', 'emoji', 'infinity', 'soup', 'repeat', 'movie',
  'music', 'train', 'chart', 'grill', 'orbit',
];

const appIcons = [
  Icons.local_dining_rounded, Icons.home_rounded, Icons.local_mall_rounded, Icons.directions_car_rounded,
  Icons.request_quote_rounded, Icons.more_horiz_rounded, Icons.volunteer_activism_rounded, Icons.sentiment_dissatisfied_rounded,
  Icons.auto_awesome_rounded, Icons.two_wheeler_rounded, Icons.savings_rounded, Icons.groups_rounded,
  Icons.work_rounded, Icons.payments_rounded, Icons.card_giftcard_rounded, Icons.account_balance_rounded,
  Icons.payments_rounded, Icons.credit_card_rounded, Icons.account_balance_wallet_rounded, Icons.local_grocery_store_rounded,
  Icons.local_cafe_rounded, Icons.flight_rounded, Icons.directions_bus_rounded, Icons.local_hospital_rounded,
  Icons.school_rounded, Icons.pets_rounded, Icons.child_friendly_rounded, Icons.fitness_center_rounded,
  Icons.phone_android_rounded, Icons.wifi_rounded, Icons.bolt_rounded, Icons.water_drop_rounded,
  Icons.checkroom_rounded, Icons.computer_rounded, Icons.handyman_rounded, Icons.track_changes_rounded,
  Icons.storefront_rounded, Icons.alarm_rounded, Icons.shopping_cart_rounded, Icons.local_shipping_rounded,
  Icons.local_taxi_rounded, Icons.flight_takeoff_rounded, Icons.house_rounded, Icons.format_paint_rounded,
  Icons.call_rounded, Icons.public_rounded, Icons.favorite_rounded, Icons.receipt_rounded,
  Icons.local_gas_station_rounded, Icons.local_parking_rounded, Icons.thumb_up_rounded, Icons.theaters_rounded,
  Icons.sports_esports_rounded, Icons.beach_access_rounded, Icons.face_rounded, Icons.emoji_emotions_rounded,
  Icons.all_inclusive_rounded, Icons.soup_kitchen_rounded, Icons.autorenew_rounded, Icons.movie_rounded,
  Icons.music_note_rounded, Icons.train_rounded, Icons.bar_chart_rounded, Icons.outdoor_grill_rounded, Icons.motion_photos_on_rounded,
  Icons.restaurant_rounded, Icons.fastfood_rounded, Icons.lunch_dining_rounded, Icons.local_pizza_rounded,
  Icons.ramen_dining_rounded, Icons.bakery_dining_rounded, Icons.icecream_rounded, Icons.cake_rounded,
  Icons.local_bar_rounded, Icons.liquor_rounded, Icons.coffee_maker_rounded, Icons.kitchen_rounded,
  Icons.egg_rounded, Icons.set_meal_rounded, Icons.shopping_bag_rounded, Icons.redeem_rounded,
  Icons.diamond_rounded, Icons.watch_rounded, Icons.chair_rounded, Icons.bed_rounded,
  Icons.light_rounded, Icons.tv_rounded, Icons.headphones_rounded, Icons.camera_alt_rounded,
  Icons.print_rounded, Icons.toys_rounded, Icons.sell_rounded, Icons.discount_rounded,
  Icons.electric_bike_rounded, Icons.pedal_bike_rounded, Icons.directions_bike_rounded, Icons.airport_shuttle_rounded,
  Icons.subway_rounded, Icons.directions_boat_rounded, Icons.sailing_rounded, Icons.hotel_rounded,
  Icons.luggage_rounded, Icons.map_rounded, Icons.explore_rounded, Icons.hiking_rounded,
  Icons.park_rounded, Icons.forest_rounded, Icons.medical_services_rounded, Icons.medication_rounded,
  Icons.vaccines_rounded, Icons.monitor_heart_rounded, Icons.psychology_rounded, Icons.spa_rounded,
  Icons.self_improvement_rounded, Icons.content_cut_rounded, Icons.dry_cleaning_rounded, Icons.local_laundry_service_rounded,
  Icons.shower_rounded, Icons.cleaning_services_rounded, Icons.sports_soccer_rounded, Icons.sports_cricket_rounded,
  Icons.sports_tennis_rounded, Icons.sports_basketball_rounded, Icons.pool_rounded, Icons.golf_course_rounded,
  Icons.casino_rounded, Icons.palette_rounded, Icons.brush_rounded, Icons.piano_rounded,
  Icons.mic_rounded, Icons.celebration_rounded, Icons.nightlife_rounded, Icons.festival_rounded,
  Icons.menu_book_rounded, Icons.auto_stories_rounded, Icons.science_rounded, Icons.calculate_rounded,
  Icons.business_center_rounded, Icons.laptop_mac_rounded, Icons.router_rounded, Icons.cloud_rounded,
  Icons.subscriptions_rounded, Icons.live_tv_rounded, Icons.newspaper_rounded, Icons.paid_rounded,
  Icons.currency_rupee_rounded, Icons.currency_exchange_rounded, Icons.trending_up_rounded, Icons.trending_down_rounded,
  Icons.sync_alt_rounded, Icons.request_page_rounded, Icons.gavel_rounded, Icons.security_rounded,
  Icons.shield_rounded, Icons.lock_rounded, Icons.verified_rounded, Icons.family_restroom_rounded,
  Icons.elderly_rounded, Icons.child_care_rounded, Icons.people_rounded, Icons.person_rounded,
  Icons.handshake_rounded, Icons.church_rounded, Icons.temple_hindu_rounded, Icons.mosque_rounded,
  Icons.construction_rounded, Icons.plumbing_rounded, Icons.electrical_services_rounded, Icons.roofing_rounded,
  Icons.yard_rounded, Icons.grass_rounded, Icons.local_florist_rounded, Icons.agriculture_rounded,
  Icons.build_rounded, Icons.settings_rounded, Icons.star_rounded, Icons.bookmark_rounded,
  Icons.flag_rounded, Icons.lightbulb_rounded, Icons.rocket_launch_rounded, Icons.emoji_events_rounded,
  Icons.mood_rounded, Icons.help_rounded, Icons.category_rounded,
  Icons.wallet_rounded, Icons.credit_score_rounded, Icons.money_rounded, Icons.local_atm_rounded,
  Icons.payment_rounded, Icons.attach_money_rounded, Icons.euro_rounded, Icons.currency_pound_rounded,
  Icons.currency_bitcoin_rounded, Icons.contactless_rounded, Icons.insights_rounded, Icons.leaderboard_rounded,
  Icons.show_chart_rounded, Icons.candlestick_chart_rounded, Icons.pie_chart_rounded, Icons.percent_rounded,
  Icons.point_of_sale_rounded, Icons.receipt_long_rounded, Icons.price_check_rounded, Icons.toll_rounded,
  Icons.shopping_basket_rounded, Icons.smart_display_rounded, Icons.photo_camera_rounded, Icons.maps_home_work_rounded,
  Icons.mail_rounded, Icons.power_rounded, Icons.ac_unit_rounded, Icons.local_fire_department_rounded,
  Icons.thermostat_rounded, Icons.mode_fan_off_rounded, Icons.door_front_door_rounded, Icons.vpn_key_rounded,
  Icons.shopping_cart_checkout_rounded, Icons.hardware_rounded, Icons.sports_motorsports_rounded, Icons.electric_scooter_rounded,
  Icons.ev_station_rounded, Icons.car_repair_rounded, Icons.wb_sunny_rounded, Icons.sports_bar_rounded,
  Icons.wine_bar_rounded, Icons.local_drink_rounded, Icons.sports_martial_arts_rounded, Icons.smoking_rooms_rounded,
  Icons.bedtime_rounded, Icons.diversity_3_rounded, Icons.theater_comedy_rounded, Icons.confirmation_number_rounded,
  Icons.factory_rounded, Icons.location_city_rounded, Icons.event_note_rounded, Icons.verified_user_rounded,
  Icons.thumb_down_rounded,
];
const iconWords = 'local_dining home local_mall directions_car request_quote more_horiz volunteer_activism sentiment_dissatisfied auto_awesome two_wheeler savings groups work payments card_giftcard account_balance payments credit_card account_balance_wallet local_grocery_store local_cafe flight directions_bus local_hospital school pets child_friendly fitness_center phone_android wifi bolt water_drop checkroom computer handyman track_changes storefront alarm shopping_cart local_shipping local_taxi flight_takeoff house format_paint call public favorite receipt local_gas_station local_parking thumb_up theaters sports_esports beach_access face emoji_emotions all_inclusive soup_kitchen autorenew movie music_note train bar_chart outdoor_grill motion_photos_on restaurant fastfood lunch_dining local_pizza ramen_dining bakery_dining icecream cake local_bar liquor coffee_maker kitchen egg set_meal shopping_bag redeem diamond watch chair bed light tv headphones camera_alt print toys sell discount electric_bike pedal_bike directions_bike airport_shuttle subway directions_boat sailing hotel luggage map explore hiking park forest medical_services medication vaccines monitor_heart psychology spa self_improvement content_cut dry_cleaning local_laundry_service shower cleaning_services sports_soccer sports_cricket sports_tennis sports_basketball pool golf_course casino palette brush piano mic celebration nightlife festival menu_book auto_stories science calculate business_center laptop_mac router cloud subscriptions live_tv newspaper paid currency_rupee currency_exchange trending_up trending_down sync_alt request_page gavel security shield lock verified family_restroom elderly child_care people person handshake church temple_hindu mosque construction plumbing electrical_services roofing yard grass local_florist agriculture build settings star bookmark flag lightbulb rocket_launch emoji_events mood help category wallet credit_score money local_atm payment attach_money euro currency_pound currency_bitcoin contactless insights leaderboard show_chart candlestick_chart pie_chart percent point_of_sale receipt_long price_check toll shopping_basket smart_display photo_camera maps_home_work mail power ac_unit local_fire_department thermostat mode_fan_off door_front_door vpn_key shopping_cart_checkout hardware sports_motorsports electric_scooter ev_station car_repair wb_sunny sports_bar wine_bar local_drink sports_martial_arts smoking_rooms bedtime diversity_3 theater_comedy confirmation_number factory location_city event_note verified_user thumb_down';

const iconGroups = [
  ('Finance', [
    Icons.account_balance_wallet_rounded, Icons.wallet_rounded, Icons.account_balance_rounded, Icons.credit_card_rounded,
    Icons.credit_score_rounded, Icons.payments_rounded, Icons.money_rounded, Icons.local_atm_rounded,
    Icons.payment_rounded, Icons.savings_rounded, Icons.lock_rounded, Icons.paid_rounded,
    Icons.attach_money_rounded, Icons.euro_rounded, Icons.currency_pound_rounded, Icons.currency_rupee_rounded,
    Icons.currency_bitcoin_rounded, Icons.contactless_rounded, Icons.card_giftcard_rounded, Icons.request_quote_rounded,
    Icons.insights_rounded, Icons.leaderboard_rounded, Icons.show_chart_rounded, Icons.candlestick_chart_rounded,
    Icons.pie_chart_rounded, Icons.percent_rounded, Icons.currency_exchange_rounded, Icons.point_of_sale_rounded,
    Icons.calculate_rounded, Icons.receipt_long_rounded, Icons.receipt_rounded, Icons.price_check_rounded,
    Icons.toll_rounded,
  ]),
  ('Shopping', [
    Icons.shopping_cart_rounded, Icons.local_mall_rounded, Icons.shopping_basket_rounded, Icons.storefront_rounded,
    Icons.sell_rounded, Icons.checkroom_rounded, Icons.dry_cleaning_rounded, Icons.shopping_bag_rounded,
    Icons.diamond_rounded, Icons.brush_rounded, Icons.phone_android_rounded, Icons.laptop_mac_rounded,
    Icons.smart_display_rounded, Icons.headphones_rounded, Icons.photo_camera_rounded, Icons.watch_rounded,
    Icons.local_shipping_rounded, Icons.redeem_rounded, Icons.public_rounded,
  ]),
  ('Home & Utilities', [
    Icons.home_rounded, Icons.house_rounded, Icons.maps_home_work_rounded, Icons.chair_rounded,
    Icons.bed_rounded, Icons.kitchen_rounded, Icons.lightbulb_rounded, Icons.light_rounded,
    Icons.call_rounded, Icons.wifi_rounded, Icons.mail_rounded, Icons.bolt_rounded,
    Icons.power_rounded, Icons.water_drop_rounded, Icons.ac_unit_rounded, Icons.local_fire_department_rounded,
    Icons.thermostat_rounded, Icons.mode_fan_off_rounded, Icons.cleaning_services_rounded, Icons.door_front_door_rounded,
    Icons.vpn_key_rounded, Icons.shopping_cart_checkout_rounded, Icons.hardware_rounded, Icons.local_florist_rounded,
    Icons.grass_rounded, Icons.content_cut_rounded, Icons.format_paint_rounded, Icons.handyman_rounded,
    Icons.plumbing_rounded, Icons.construction_rounded, Icons.yard_rounded,
  ]),
  ('Transport & Travel', [
    Icons.directions_car_rounded, Icons.directions_bus_rounded, Icons.train_rounded, Icons.directions_bike_rounded,
    Icons.two_wheeler_rounded, Icons.sports_motorsports_rounded, Icons.electric_scooter_rounded, Icons.local_taxi_rounded,
    Icons.flight_rounded, Icons.flight_takeoff_rounded, Icons.directions_boat_rounded, Icons.local_gas_station_rounded,
    Icons.ev_station_rounded, Icons.local_parking_rounded, Icons.toll_rounded, Icons.car_repair_rounded,
    Icons.luggage_rounded, Icons.hotel_rounded, Icons.beach_access_rounded, Icons.park_rounded,
    Icons.forest_rounded, Icons.wb_sunny_rounded, Icons.public_rounded, Icons.sailing_rounded,
    Icons.explore_rounded, Icons.subway_rounded, Icons.pedal_bike_rounded, Icons.map_rounded,
    Icons.hiking_rounded,
  ]),
  ('Food & Drinks', [
    Icons.restaurant_rounded, Icons.local_dining_rounded, Icons.local_pizza_rounded, Icons.fastfood_rounded,
    Icons.local_cafe_rounded, Icons.sports_bar_rounded, Icons.wine_bar_rounded, Icons.liquor_rounded,
    Icons.local_drink_rounded, Icons.icecream_rounded, Icons.soup_kitchen_rounded, Icons.bakery_dining_rounded,
    Icons.lunch_dining_rounded, Icons.outdoor_grill_rounded, Icons.ramen_dining_rounded, Icons.cake_rounded,
    Icons.local_bar_rounded, Icons.coffee_maker_rounded, Icons.egg_rounded, Icons.set_meal_rounded,
    Icons.local_grocery_store_rounded,
  ]),
  ('Health & Lifestyle', [
    Icons.fitness_center_rounded, Icons.hiking_rounded, Icons.sports_martial_arts_rounded, Icons.self_improvement_rounded,
    Icons.spa_rounded, Icons.favorite_rounded, Icons.volunteer_activism_rounded, Icons.local_hospital_rounded,
    Icons.medication_rounded, Icons.smoking_rooms_rounded, Icons.vaccines_rounded, Icons.child_care_rounded,
    Icons.child_friendly_rounded, Icons.pets_rounded, Icons.medical_services_rounded, Icons.monitor_heart_rounded,
    Icons.psychology_rounded, Icons.shower_rounded, Icons.local_laundry_service_rounded, Icons.bedtime_rounded,
    Icons.auto_awesome_rounded, Icons.groups_rounded, Icons.diversity_3_rounded, Icons.family_restroom_rounded,
    Icons.face_rounded, Icons.elderly_rounded, Icons.emoji_emotions_rounded, Icons.sentiment_dissatisfied_rounded,
  ]),
  ('Entertainment', [
    Icons.sports_esports_rounded, Icons.music_note_rounded, Icons.movie_rounded, Icons.theaters_rounded,
    Icons.theater_comedy_rounded, Icons.sports_soccer_rounded, Icons.sports_basketball_rounded, Icons.sports_tennis_rounded,
    Icons.sports_cricket_rounded, Icons.menu_book_rounded, Icons.palette_rounded, Icons.celebration_rounded,
    Icons.cake_rounded, Icons.confirmation_number_rounded, Icons.casino_rounded, Icons.piano_rounded,
    Icons.mic_rounded, Icons.nightlife_rounded, Icons.festival_rounded, Icons.live_tv_rounded,
    Icons.pool_rounded, Icons.golf_course_rounded,
  ]),
  ('Work', [
    Icons.work_rounded, Icons.school_rounded, Icons.factory_rounded, Icons.location_city_rounded,
    Icons.construction_rounded, Icons.science_rounded, Icons.rocket_launch_rounded, Icons.event_note_rounded,
    Icons.alarm_rounded, Icons.track_changes_rounded, Icons.business_center_rounded, Icons.computer_rounded,
    Icons.router_rounded, Icons.cloud_rounded, Icons.build_rounded, Icons.settings_rounded,
  ]),
  ('Other', [
    Icons.verified_user_rounded, Icons.bookmark_rounded, Icons.all_inclusive_rounded, Icons.thumb_up_rounded,
    Icons.thumb_down_rounded, Icons.category_rounded, Icons.more_horiz_rounded, Icons.star_rounded,
    Icons.flag_rounded, Icons.help_rounded, Icons.autorenew_rounded, Icons.bar_chart_rounded,
    Icons.motion_photos_on_rounded, Icons.tv_rounded, Icons.camera_alt_rounded, Icons.print_rounded,
    Icons.toys_rounded, Icons.discount_rounded, Icons.electric_bike_rounded, Icons.airport_shuttle_rounded,
    Icons.auto_stories_rounded, Icons.subscriptions_rounded, Icons.newspaper_rounded, Icons.trending_up_rounded,
    Icons.trending_down_rounded, Icons.sync_alt_rounded, Icons.request_page_rounded, Icons.gavel_rounded,
    Icons.security_rounded, Icons.shield_rounded, Icons.verified_rounded, Icons.people_rounded,
    Icons.person_rounded, Icons.handshake_rounded, Icons.church_rounded, Icons.temple_hindu_rounded,
    Icons.mosque_rounded, Icons.electrical_services_rounded, Icons.roofing_rounded, Icons.agriculture_rounded,
    Icons.emoji_events_rounded, Icons.mood_rounded,
  ]),
];

const pickerColors = [
  Color(0xFFDC3737), Color(0xFFEF4444), Color(0xFFF65656),
  Color(0xFFE32750), Color(0xFFF43F5E), Color(0xFFFA566C),
  Color(0xFFDB2F7F), Color(0xFFEC4899), Color(0xFFF05AA8),
  Color(0xFFC42AD8), Color(0xFFD946EF), Color(0xFFE66AF6),
  Color(0xFF983AEA), Color(0xFFA855F7), Color(0xFFB975F9),
  Color(0xFF8243EA), Color(0xFF8B5CF6), Color(0xFFA07EF8),
  Color(0xFF5B52E6), Color(0xFF6366F1), Color(0xFF7583F7),
  Color(0xFF336EEB), Color(0xFF3B82F6), Color(0xFF61A4F9),
  Color(0xFF028AD1), Color(0xFF0EA5E9), Color(0xFF31B9F6),
  Color(0xFF0897B9), Color(0xFF06B6D4), Color(0xFF1DD1EC),
  Color(0xFF0D9C90), Color(0xFF14B8A6), Color(0xFF2CCFBD),
  Color(0xFF059A6C), Color(0xFF10B981), Color(0xFF31D196),
  Color(0xFF15A84C), Color(0xFF22C55E), Color(0xFF45DE7F),
  Color(0xFF68A90D), Color(0xFF84CC16), Color(0xFF99E322),
  Color(0xFFD87706), Color(0xFFF59E0B), Color(0xFFF9BE1F),
  Color(0xFFEF590C), Color(0xFFF97316), Color(0xFFFA8F37),
  Color(0xFF5E5E69), Color(0xFF71717A), Color(0xFF9B9BA5),
  Color(0xFF516178), Color(0xFF66768E), Color(0xFF8E9DB4),
];


enum Period { day, week, month, year, once }

class Budget {
  Budget({String? id, required this.name, required this.limit, this.icon = 35, this.color = 0, this.period = Period.month, this.every = 1, DateTime? start, this.end, this.accounts = const {}, this.categories = const {}})
      : id = id ?? newId(),
        start = start ?? DateTime(DateTime.now().year, DateTime.now().month);
  final String id, name;
  final int limit, icon, color, every;
  final Period period;
  final DateTime start;
  final DateTime? end;
  final Set<String> accounts, categories;

  Budget withCategories(Set<String> next) =>
      Budget(id: id, name: name, limit: limit, icon: icon, color: color, period: period, every: every, start: start, end: end, accounts: accounts, categories: next);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'limit': limit, 'icon': icon, 'color': color, 'period': period.name, 'every': every, 'start': _day(start), 'end': end == null ? null : _day(end!), 'accounts': [...accounts], 'categories': [...categories]};
  factory Budget.fromJson(Map<String, Object?> j) {
    final limit = j['limit'] as int;
    if (j['name'] == null) {
      final category = j['category'] as String;
      final known = categoryOf(category);
      return Budget(id: category, name: category, limit: limit, icon: known.iconIndex, color: known.colorIndex, categories: {category});
    }
    return Budget(
        id: j['id'] as String, name: j['name'] as String, limit: limit, icon: j['icon'] as int, color: j['color'] as int,
        period: Period.values.byName(j['period'] as String), every: j['every'] as int, start: _date(j['start']), end: j['end'] == null ? null : _date(j['end']),
        accounts: {...(j['accounts'] as List).cast<String>()}, categories: {...(j['categories'] as List).cast<String>()});
  }
}

List<Budget> defaultBudgets() {
  Budget budget(int n, String name, int rupees, int icon, int color, Set<String> categories) =>
      Budget(id: 'koin-b$n', name: name, limit: rupees * 100, icon: icon, color: color, start: DateTime(2026), categories: categories);
  return [
    budget(1, 'Monthly total', 30000, 35, 17, {}),
    budget(2, 'Food', 8000, 0, 1, {'Food & Drinks'}),
    budget(3, 'Transport', 3000, 22, 14, {'Transport'}),
    budget(4, 'Shopping', 4000, 2, 2, {'Shopping'}),
    budget(5, 'Bills', 3000, 4, 9, {'Bills'}),
    budget(6, 'Entertainment', 2000, 59, 10, {'Entertainment'}),
  ];
}

class Category {
  const Category(this.name, this.iconIndex, this.colorIndex, [this.subs = const [], this.styles = const {}]);
  final String name;
  final int iconIndex, colorIndex;
  final List<String> subs;
  final Map<String, List<int>> styles;
  IconData get icon => appIcons[iconIndex];
  Color get color => appColors[colorIndex];
  int subIcon(String sub) => styles[sub]?[0] ?? iconIndex;
  int subColor(String sub) => styles[sub]?[1] ?? colorIndex;
  IconData iconFor(String sub) => appIcons[subIcon(sub)];
  Color colorFor(String sub) => appColors[subColor(sub)];

  Category copyWith({String? name, int? iconIndex, int? colorIndex, List<String>? subs, Map<String, List<int>>? styles}) =>
      Category(name ?? this.name, iconIndex ?? this.iconIndex, colorIndex ?? this.colorIndex, subs ?? this.subs, styles ?? this.styles);

  Map<String, Object?> toJson() => {'name': name, 'icon': iconIndex, 'color': colorIndex, 'subs': subs, 'styles': styles};
  factory Category.fromJson(Map<String, Object?> j) => Category(j['name'] as String, j['icon'] as int, j['color'] as int, (j['subs'] as List).cast<String>(), {
        for (final e in ((j['styles'] as Map?) ?? const {}).entries) e.key as String: (e.value as List).cast<int>(),
      });
}

const defaultExpenseCategories = [
  Category('Food & Drinks', 0, 1, ['Groceries', 'Restaurant', 'Snacks', 'Delivery']),
  Category('Transport', 22, 14, ['Fuel', 'Public transport', 'Taxi', 'Parking']),
  Category('Shopping', 2, 2, ['Clothing', 'Electronics', 'Household']),
  Category('Housing', 1, 0, ['Rent', 'Maintenance']),
  Category('Bills', 4, 9, ['Electricity', 'Water', 'Gas', 'Internet', 'Phone']),
  Category('Health', 23, 7, ['Medicine', 'Doctor', 'Fitness']),
  Category('Education', 24, 3, ['Fees', 'Books']),
  Category('Entertainment', 59, 10, ['Movies', 'Subscriptions', 'Hobbies']),
  Category('Travel', 21, 6, ['Flights', 'Hotels']),
  Category('Family', 156, 12, ['Kids', 'Gifts', 'Donations']),
  Category('Personal care', 112, 15),
  Category('Insurance', 153, 13, ['Health', 'Vehicle', 'Life']),
  Category('Other', 5, 5),
];

const defaultIncomeCategories = [
  Category('Salary', 13, 4),
  Category('Business', 137, 3),
  Category('Interest', 10, 6),
  Category('Gifts', 14, 12),
  Category('Refunds', 146, 14),
  Category('Other', 5, 5),
];

List<Category> expenseCategories = [...defaultExpenseCategories];
List<Category> incomeCategories = [...defaultIncomeCategories];

Category categoryOf(String name) =>
    expenseCategories.where((c) => c.name == name).firstOrNull ?? incomeCategories.where((c) => c.name == name).firstOrNull ?? expenseCategories.firstWhere((c) => c.name == 'Other');
