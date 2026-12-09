import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'restaurant_branch.dart';

/// The branch the customer picks up from. The list of branches comes from the
/// admin dashboard (via AppConfigCubit → [setBranches]).
class BranchCubit extends Cubit<RestaurantBranch> {
  BranchCubit() : super(RestaurantBranch.defaults.first);

  static const _prefsKey = 'selected_branch_id';

  List<RestaurantBranch> _branches = RestaurantBranch.defaults;
  List<RestaurantBranch> get branches => _branches;

  String? _savedId;

  RestaurantBranch _byId(String id) =>
      _branches.firstWhere((b) => b.id == id, orElse: () => _branches.first);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _savedId = prefs.getString(_prefsKey);
    if (_savedId != null) emit(_byId(_savedId!));
  }

  /// Called whenever the server's branch list changes. Keeps the customer's
  /// choice if that branch still exists, otherwise falls back to the first.
  void setBranches(List<RestaurantBranch> list) {
    if (list.isEmpty) return;
    _branches = List.unmodifiable(list);
    final next = _byId(_savedId ?? state.id);
    if (next != state) emit(next);
  }

  Future<void> select(String id) async {
    if (state.id == id) return;
    final branch = _byId(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, branch.id);
    _savedId = branch.id;
    emit(branch);
  }
}
