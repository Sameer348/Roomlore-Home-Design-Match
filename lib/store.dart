import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'rooms/rooms.dart';

/// Settings and progress. Everything stays on this device.
class Store extends ChangeNotifier {
  Store(this._p) {
    Object? raw;
    try {
      raw = jsonDecode(_p.getString('save') ?? '{}');
    } on Object {
      raw = null; // unreadable save: start fresh
    }
    final m = raw is Map ? raw : const {};
    int num0(String k, int d, int hi) => m[k] is int ? (m[k] as int).clamp(0, hi) : d;
    _coins = num0('coins', 0, 9999999);
    _level = num0('level', 0, 9999999);
    _hammers = num0('hammers', 3, 999);
    _shuffles = num0('shuffles', 3, 999);
    _told = num0('told', 0, rooms.length * 2);
    final s = m['styles'];
    _styles = [
      for (var r = 0; r < rooms.length; r++) [
        for (var n = 0; n < slotsPerRoom; n++)
          if (s is String && s.length == rooms.length * slotsPerRoom) (int.tryParse(s[r * slotsPerRoom + n]) ?? undone).clamp(0, undone) else undone,
      ]
    ];
  }
  final SharedPreferences _p;
  late int _coins, _level, _hammers, _shuffles, _told;
  late List<List<int>> _styles;

  int get coins => _coins;
  int get level => _level;
  int get hammers => _hammers;
  int get shuffles => _shuffles;

  /// How many story scenes have been seen: an opening and a closing one for each room.
  int get told => _told;
  List<int> styles(int room) => List.unmodifiable(_styles[room]);
  int done(int room) => _styles[room].where((s) => s != undone).length;
  bool finished(int room) => done(room) == slotsPerRoom;
  bool isOpen(int room) => room == 0 || finished(room - 1);

  /// The room being worked on now; the last one when all are finished.
  int get current => [for (var r = 0; r < rooms.length; r++) if (!finished(r)) r, rooms.length - 1].first;
  bool get allDone => finished(rooms.length - 1);

  /// One write for everything, so coins and rooms can never disagree.
  void _save() {
    _p.setString('save', jsonEncode({'coins': _coins, 'level': _level, 'hammers': _hammers, 'shuffles': _shuffles, 'told': _told, 'styles': _styles.expand((s) => s).join()})).ignore();
    notifyListeners();
  }

  void win(int reward) {
    _coins += reward;
    _level++;
    _save();
  }

  bool spend(int cost) {
    if (_coins < cost) return false;
    _coins -= cost;
    _save();
    return true;
  }

  /// Pays for a job the first time; changing the style later is free.
  bool decorate(int room, int slot, int style) {
    final first = _styles[room][slot] == undone;
    if (first && (_coins < costs[slot] || !isOpen(room))) return false;
    if (first) _coins -= costs[slot];
    _styles[room][slot] = style;
    if (first && finished(room)) {
      _hammers++;
      _shuffles++;
    }
    _save();
    return true;
  }

  void useHammer() {
    _hammers--;
    _save();
  }

  void useShuffle() {
    _shuffles--;
    _save();
  }

  void tell() {
    _told++;
    _save();
  }

  bool _b(String k, bool d) => _p.get(k) is bool ? _p.getBool(k)! : d;
  void _set(String k, bool v) {
    _p.setBool(k, v).ignore();
    notifyListeners();
  }

  bool get sfx => _b('sfx', true);
  set sfx(bool v) => _set('sfx', v);
  bool get music => _b('music', true);
  set music(bool v) => _set('music', v);
  bool get buzz => _b('buzz', true);
  set buzz(bool v) => _set('buzz', v);

  /// No shaking and fewer sparks.
  bool get calm => _b('calm', false);
  set calm(bool v) => _set('calm', v);

  void reset() {
    _coins = _level = _told = 0;
    _hammers = _shuffles = 3;
    _styles = [for (final _ in rooms) List.filled(slotsPerRoom, undone)];
    _save();
  }
}
