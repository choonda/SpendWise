import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/search_service.dart';
import '../../../core/utils/currency_converter.dart';
import '../../../core/models/transaction.dart';
import 'transaction_details_screen.dart';

class TransactionHistoryScreen extends ConsumerWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(filteredTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search categories or notes...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (val) => ref.read(searchQueryProvider.notifier).updateQuery(val),
            ),
          ),
        ),
      ),
      body: ListView.builder(
        itemCount: transactions.length,
        itemBuilder: (context, index) {
          final tx = transactions[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: tx.type == TransactionType.income 
                  ? Colors.green.withValues(alpha: 0.1) 
                  : Colors.red.withValues(alpha: 0.1),
              child: Icon(
                tx.type == TransactionType.income ? Icons.arrow_downward : Icons.arrow_upward,
                color: tx.type == TransactionType.income ? Colors.green : Colors.red,
              ),
            ),
            title: Text(tx.category),
            subtitle: Text(tx.note ?? tx.createdAt.toString().split(' ')[0]),
            trailing: Text(
              '${tx.currency} ${CurrencyConverter.format(tx.amount)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: tx.type == TransactionType.income ? Colors.green : Colors.red,
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TransactionDetailsScreen(transaction: tx),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
