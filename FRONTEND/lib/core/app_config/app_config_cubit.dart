import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_client.dart';
import '../branches/restaurant_branch.dart';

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

  /// Typical preparation time set in the dashboard; 0 = not shown.
  final int prepMinutes;

  const AppConfig({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.announcement = '',
    this.supportEmail = defaultSupportEmail,
    this.supportPhone = defaultSupportPhone,
    this.businessHours = '',
    this.branches = RestaurantBranch.defaults,
    this.prepMinutes = 0,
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
            .map((b) => RestaurantBranch.fromJson(Map<String, dynamic>.from(b)))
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
      prepMinutes: (j['prepMinutes'] is num) ? (j['prepMinutes'] as num).toInt() : 0,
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
