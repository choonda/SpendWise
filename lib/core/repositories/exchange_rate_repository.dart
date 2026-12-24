import 'package:flutter/foundation.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sqflite/sqflite.dart';
import '../models/exchange_rate.dart';
import '../persistence/database_helper.dart';
import '../services/currency_service.dart';
import '../utils/uuid_generator.dart';

final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) => ExchangeRateRepository());

class ExchangeRateRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  final CurrencyService _currencyService = CurrencyService();

  static const List<String> supportedCurrencies = ['MYR', 'USD', 'SGD'];

  // In-memory web fallback
  static final List<ExchangeRate> _webRates = [];

  Decimal _fallbackRate(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'USD':
        return Decimal.parse('4.40');
      case 'SGD':
        return Decimal.parse('3.25');
      default:
        return Decimal.one;
    }
  }

  /// Gets the rate for [currencyCode] to MYR.
  /// Checks local cache first (within 24h) unless [forceRefresh] is true, otherwise fetches from API.
  Future<Decimal> getRate(String currencyCode, {bool forceRefresh = false}) async {
    final code = currencyCode.toUpperCase();
    if (code == 'MYR') return Decimal.one;

    final cached = await _getLocalRate(code);
    if (!forceRefresh && cached != null) {
      final now = DateTime.now();
      if (now.difference(cached.updatedAt).inHours < 24) {
        return cached.rateToMYR;
      }
    }

    // Fetch live rate from Frankfurter API (works on mobile and web)
    final newRate = await _currencyService.getLatestRate(code);
    if (newRate != null) {
      final exchangeRate = ExchangeRate(
        id: cached?.id ?? UuidGenerator.generate(),
        currencyCode: code,
        rateToMYR: newRate,
        updatedAt: DateTime.now(),
      );
      await _saveRate(exchangeRate);
      return newRate;
    }

    // Fallback to cached rate if API fails, then static default
    return cached?.rateToMYR ?? _fallbackRate(code);
  }

  /// Fetches rates to MYR for all supported currencies in parallel.
  Future<Map<String, Decimal>> getAllRates({bool forceRefresh = false}) async {
    final foreignCodes = supportedCurrencies.where((c) => c != 'MYR').toList();
    final fetched = await Future.wait(
      foreignCodes.map((c) => getRate(c, forceRefresh: forceRefresh)),
    );
    final map = <String, Decimal>{'MYR': Decimal.one};
    for (int i = 0; i < foreignCodes.length; i++) {
      map[foreignCodes[i]] = fetched[i];
    }
    return map;
  }

  /// Returns the most recent exchange rate update timestamp, if any.
  Future<DateTime?> getLastUpdated() async {
    if (kIsWeb) {
      if (_webRates.isEmpty) return null;
      return _webRates
          .map((r) => r.updatedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('exchange_rates');
    if (maps.isEmpty) return null;
    DateTime? latest;
    for (final map in maps) {
      final dt = DateTime.tryParse(map['updated_at'] as String);
      if (dt != null && (latest == null || dt.isAfter(latest))) {
        latest = dt;
      }
    }
    return latest;
  }

  Future<ExchangeRate?> _getLocalRate(String currencyCode) async {
    if (kIsWeb) {
      try {
        return _webRates.firstWhere((r) => r.currencyCode == currencyCode);
      } catch (_) {
        return null;
      }
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'exchange_rates',
      where: 'currency_code = ?',
      whereArgs: [currencyCode],
    );

    if (maps.isNotEmpty) {
      return ExchangeRate.fromJson(maps[0]);
    }
    return null;
  }

  Future<void> _saveRate(ExchangeRate rate) async {
    if (kIsWeb) {
      _webRates.removeWhere((r) => r.currencyCode == rate.currencyCode);
      _webRates.add(rate);
      return;
    }
    final db = await _dbHelper.database;
    await db.insert(
      'exchange_rates',
      rate.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> hasOldRates() async {
    if (kIsWeb) return false;
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('exchange_rates');
    final now = DateTime.now();
    for (var map in maps) {
      final updatedAt = DateTime.parse(map['updated_at'] as String);
      if (now.difference(updatedAt).inHours >= 24) {
        return true;
      }
    }
    return false;
  }
}
