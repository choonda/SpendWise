import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:decimal/decimal.dart';
import '../../../core/models/asset_snapshot.dart';
import '../../../core/repositories/asset_snapshot_repository.dart';
import '../../../core/repositories/exchange_rate_repository.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../accounts/providers/accounts_provider.dart';

class SnapshotEntryScreen extends ConsumerStatefulWidget {
  const SnapshotEntryScreen({super.key});

  @override
  ConsumerState<SnapshotEntryScreen> createState() => _SnapshotEntryScreenState();
}

class _SnapshotEntryScreenState extends ConsumerState<SnapshotEntryScreen> {
  final Map<String, TextEditingController> _controllers = {};
  bool _isSaving = false;

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Snapshot'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveSnapshots,
            ),
        ],
      ),
      body: AutofillGroup(
        child: accountsAsync.when(
          data: (accounts) {
            if (accounts.isEmpty) {
              return const Center(child: Text('No accounts found. Create an account first.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: accounts.length,
              itemBuilder: (context, index) {
                final account = accounts[index];
                final controller = _controllers.putIfAbsent(
                  account.id,
                  () => TextEditingController(text: account.balance.toString()),
                );

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: controller,
                          decoration: InputDecoration(
                            labelText: 'Current Balance (${account.currency})',
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.transactionAmount],
                          restorationId: 'snapshot_${account.id}_field',
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }

  Future<void> _saveSnapshots() async {
    setState(() => _isSaving = true);
    try {
      final repository = ref.read(assetSnapshotRepositoryProvider);
      final exchangeRateRepo = ref.read(exchangeRateRepositoryProvider);
      final accounts = ref.read(accountsProvider).value ?? [];
      final now = DateTime.now();

      for (var account in accounts) {
        final rawValue = _controllers[account.id]?.text ?? '0';
        final amountRaw = Decimal.tryParse(rawValue) ?? Decimal.zero;
        
        final rate = await exchangeRateRepo.getRate(account.currency);
        final amountInMYR = amountRaw * rate;
        
        final snapshot = AssetSnapshot(
          id: UuidGenerator.generate(),
          accountId: account.id,
          amountRaw: amountRaw,
          currency: account.currency,
          amountInMYR: amountInMYR,
          createdAt: now,
        );

        await repository.create(snapshot);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Snapshots saved successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save snapshots: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
