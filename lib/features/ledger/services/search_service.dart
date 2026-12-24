import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/transaction.dart';
import '../providers/transactions_provider.dart';

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void updateQuery(String val) => state = val;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

class SelectedCategoriesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => [];
  void toggle(String category) {
    if (state.contains(category)) {
      state = state.where((c) => c != category).toList();
    } else {
      state = [...state, category];
    }
  }
}

final selectedCategoriesProvider = NotifierProvider<SelectedCategoriesNotifier, List<String>>(SelectedCategoriesNotifier.new);

final filteredTransactionsProvider = Provider<List<Transaction>>((ref) {
  final query = ref.watch(searchQueryProvider).toLowerCase();
  final selectedCategories = ref.watch(selectedCategoriesProvider);
  final transactionsAsync = ref.watch(transactionsProvider);

  return transactionsAsync.when(
    data: (transactions) {
      return transactions.where((tx) {
        final matchesQuery = query.isEmpty ||
            tx.category.toLowerCase().contains(query) ||
            (tx.note?.toLowerCase().contains(query) ?? false);
        
        final matchesCategory = selectedCategories.isEmpty ||
            selectedCategories.contains(tx.category);

        return matchesQuery && matchesCategory;
      }).toList();
    },
    loading: () => [],
    error: (err, stack) => [],
  );
});
