import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_client.dart';
import '../branches/restaurant_branch.dart';

/// A message the admin sent to every customer (Settings → Message to all
/// customers). Shown once per [id].
class Broadcast extends Equatable {
  final int id;
  final String title;
  final String body;

  const Broadcast({required this.id, required this.title, required this.body});

  static Broadcast? fromJson(dynamic j) {
    if (j is! Map) return null;
    final id = j['id'] is num ? (j['id'] as num).toInt() : 0;
    final title = j['title']?.toString().trim() ?? '';
    final body = j['body']?.toString().trim() ?? '';
    if (id <= 0 || (title.isEmpty && body.isEmpty)) return null;
    return Broadcast(id: id, title: title, body: body);
  }

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body};

  @override
  List<Object?> get props => [id, title, body];
}

/// Everything the admin dashboard controls outside the menu: maintenance mode,
/// the announcement line, support contacts and the branch list.
class AppConfig extends Equatable {
  static const defaultSupportEmail = 'adam.nd.evee@gmail.com';
  static const defaultSupportPhone = '+7 (987) 291-33-66';

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String announcement;
  final String supportEmail;
  final String supportPhone;
  final String businessHours;
  final List<RestaurantBranch> branches;

  /// Typical preparation time set in the dashboard; 0 = ready right away.
  final int prepMinutes;

  /// Smallest cart (before discounts) that can be ordered; 0 = no limit.
  final int minOrder;

  /// Versions below this must update before using the app; '' = off.
  final String minAppVersion;

  /// Current message to all customers, if any.
  final Broadcast? broadcast;

  const AppConfig({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.announcement = '',
    this.supportEmail = defaultSupportEmail,
    this.supportPhone = defaultSupportPhone,
    this.businessHours = '',
    this.branches = RestaurantBranch.defaults,
    this.prepMinutes = 0,
    this.minOrder = 0,
    this.minAppVersion = '',
    this.broadcast,
  });

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    String s(String k, [String fallback = '']) {
      final v = j[k]?.toString().trim() ?? '';
      return v.isEmpty ? fallback : v;
    }

    final rawBranches = j['branches'];
    final branches = rawBranches is List
        ? rawBranches
              .whereType<Map>()
              .map(
                (b) => RestaurantBranch.fromJson(Map<String, dynamic>.from(b)),
              )
              .toList()
        : <RestaurantBranch>[];

    return AppConfig(
      maintenanceMode: j['maintenanceMode'] == true,
      maintenanceMessage: s('maintenanceMessage'),
      announcement: s('announcement'),
      supportEmail: s('supportEmail', defaultSupportEmail),
      supportPhone: s('supportPhone', defaultSupportPhone),
      businessHours: s('businessHours'),
      branches: branches.isEmpty ? RestaurantBranch.defaults : branches,
      prepMinutes: (j['prepMinutes'] is num)
          ? (j['prepMinutes'] as num).toInt()
          : 0,
      minOrder: (j['minOrder'] is num) ? (j['minOrder'] as num).toInt() : 0,
      minAppVersion: s('minAppVersion'),
      broadcast: Broadcast.fromJson(j['broadcast']),
    );
  }

  Map<String, dynamic> toJson() => {
    'maintenanceMode': maintenanceMode,
    'maintenanceMessage': maintenanceMessage,
    'announcement': announcement,
    'supportEmail': supportEmail,
    'supportPhone': supportPhone,
    'businessHours': businessHours,
    'branches': branches.map((b) => b.toJson()).toList(),
    'prepMinutes': prepMinutes,
    'minOrder': minOrder,
    'minAppVersion': minAppVersion,
    'broadcast': broadcast?.toJson(),
  };

  @override
  List<Object?> get props => [
    maintenanceMode,
    maintenanceMessage,
    announcement,
    supportEmail,
    supportPhone,
    businessHours,
    branches,
    prepMinutes,
    minOrder,
    minAppVersion,
    broadcast,
  ];
}

class AppConfigCubit extends Cubit<AppConfig> {
  AppConfigCubit() : super(const AppConfig());

  static const _cacheKey = 'app_config_cache';
  bool _fetching = false;

  /// Last known config, so the app starts with the right branches offline.
  Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        emit(AppConfig.fromJson(Map<String, dynamic>.from(jsonDecode(raw))));
      }
    } catch (e) {
      debugPrint('App config cache unreadable: $e');
    }
  }

  /// Pulls the latest config. Silent on failure — the last one stays.
  Future<void> refresh() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final res = await dio.get('/app/config');
      final next = AppConfig.fromJson(Map<String, dynamic>.from(res.data));
      if (next != state) {
        emit(next);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(next.toJson()));
      }
    } catch (e) {
      debugPrint('App config refresh failed: $e');
    } finally {
      _fetching = false;
    }
  }
}
