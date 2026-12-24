import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/account.dart';
import '../../../core/models/fixed_deposit.dart';
import '../../../core/repositories/fixed_deposit_repository.dart';
import '../../../core/utils/currency_converter.dart';

class FixedDepositDetailsScreen extends ConsumerWidget {
  final Account account;

  const FixedDepositDetailsScreen({super.key, required this.account});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${account.name} - Fixed Deposits'),
      ),
      body: FutureBuilder<List<FixedDeposit>>(
        future: ref.read(fixedDepositRepositoryProvider).getByAccountId(account.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final fds = snapshot.data ?? [];

          if (fds.isEmpty) {
            return const Center(child: Text('No fixed deposits found for this account.'));
          }

          return ListView.builder(
            itemCount: fds.length,
            itemBuilder: (context, index) {
              final fd = fds[index];
              final daysLeft = fd.expiryDate.difference(DateTime.now()).inDays;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(
                    '${account.currency} ${CurrencyConverter.format(fd.amount)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Interest Rate: ${fd.interestRate}%'),
                      Text('Expiry: ${fd.expiryDate.toString().split(' ')[0]} ($daysLeft days left)'),
                    ],
                  ),
                  trailing: fd.isNotified 
                      ? const Icon(Icons.notifications_active, color: Colors.green)
                      : const Icon(Icons.notifications_none),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Build Add Fixed Deposit form
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
