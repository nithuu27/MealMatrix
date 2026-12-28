import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/domain/dashboard_summary.dart';
import '../data/budget_service.dart';

/// Budget Management dashboard strictly separating actual paid expenses from
/// estimated recipe/shopping costs.
class BudgetDashboardScreen extends StatefulWidget {
  const BudgetDashboardScreen({
    super.key,
    required this.familyId,
    required this.service,
    this.currencyCode = 'INR',
    this.onChanged,
  });

  final String familyId;
  final BudgetService service;
  final String currencyCode;
  final VoidCallback? onChanged;

  @override
  State<BudgetDashboardScreen> createState() => _BudgetDashboardScreenState();
}

class _BudgetDashboardScreenState extends State<BudgetDashboardScreen> {
  BudgetReport? _report;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final BudgetReport report =
        await widget.service.loadReport(familyId: widget.familyId);
    if (!mounted) return;
    setState(() {
      _report = report;
      _loading = false;
    });
  }

  Future<void> _setupBudgetSheet() async {
    final TextEditingController limitCtrl = TextEditingController(
      text: _report?.budget == null
          ? ''
          : ((_report!.limitMinor) / 100).toStringAsFixed(0),
    );
    await showMmBottomSheet<void>(
      context: context,
      title: 'Set Monthly Budget',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MmTextField(
            label: 'Monthly Budget Limit',
            controller: limitCtrl,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.md),
          MmPrimaryButton(
            label: 'Save Budget',
            onPressed: () async {
              final double? major = double.tryParse(limitCtrl.text.trim());
              if (major == null || major < 0) return;
              final DateTime now = DateTime.now();
              final String start =
                  '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
              await widget.service.setBudget(
                familyId: widget.familyId,
                periodType: 'monthly',
                periodStartIso: start,
                limitMinor: (major * 100).round(),
                currencyCode: widget.currencyCode,
              );
              if (!mounted) return;
              Navigator.of(context).pop();
              await _load();
              widget.onChanged?.call();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addExpenseSheet() async {
    final TextEditingController amountCtrl = TextEditingController();
    final TextEditingController descCtrl = TextEditingController();
    String category = 'produce';

    await showMmBottomSheet<void>(
      context: context,
      title: 'Record Actual Expense',
      subtitle: 'Track money actually spent (separate from estimates)',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MmTextField(
              label: 'Amount Paid',
              controller: amountCtrl,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'produce', child: Text('Vegetables & Produce')),
                DropdownMenuItem(value: 'grains', child: Text('Grains & Rice')),
                DropdownMenuItem(value: 'dairy', child: Text('Dairy')),
                DropdownMenuItem(value: 'protein', child: Text('Protein / Meat')),
                DropdownMenuItem(value: 'spices', child: Text('Spices & Oils')),
                DropdownMenuItem(value: 'pantry', child: Text('Pantry / Other')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => category = v);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            MmTextField(label: 'Description', controller: descCtrl),
            const SizedBox(height: AppSpacing.md),
            MmPrimaryButton(
              label: 'Save Expense',
              onPressed: () async {
                final double? major = double.tryParse(amountCtrl.text.trim());
                if (major == null || major <= 0) return;
                final DateTime now = DateTime.now();
                final String dateIso =
                    '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
                await widget.service.addExpense(
                  familyId: widget.familyId,
                  amountMinor: (major * 100).round(),
                  category: category,
                  purchaseDateIso: dateIso,
                  description: descCtrl.text.trim().isEmpty
                      ? 'Grocery purchase'
                      : descCtrl.text,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                await _load();
                widget.onChanged?.call();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BudgetReport? report = _report;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget'),
        actions: [
          IconButton(
            tooltip: 'Set Budget',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _setupBudgetSheet,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpenseSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: _loading || report == null
          ? const MmLoadingState(message: 'Loading budget...')
          : SafeArea(
              child: MmResponsiveContainer(
                maxWidth: 760,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 88),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (report.alertLevel != BudgetAlertLevel.none) ...[
                        Container(
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: colors.warningContainer,
                            borderRadius: AppRadius.borderMd,
                            border: Border.all(
                              color: report.alertLevel ==
                                      BudgetAlertLevel.exceeded
                                  ? context.colorScheme.error
                                  : colors.goldAccent,
                            ),
                          ),
                          child: Text(
                            switch (report.alertLevel) {
                              BudgetAlertLevel.exceeded =>
                                'Warning: Actual spending has exceeded your monthly budget.',
                              BudgetAlertLevel.reached =>
                                'Notice: You have reached your monthly budget limit.',
                              BudgetAlertLevel.approaching =>
                                'Heads up: You have used over 85% of your monthly budget.',
                              BudgetAlertLevel.none => '',
                            },
                            style: context.textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      MmDashboardCard(
                        title: 'Remaining Budget',
                        value: report.budget == null
                            ? 'Not set'
                            : DashboardDataLoader.formatMoney(
                                report.remainingMinor,
                                widget.currencyCode,
                              ),
                        subtitle:
                            'Actual spent: ${DashboardDataLoader.formatMoney(report.actualSpentMinor, widget.currencyCode)}',
                        icon: Icons.account_balance_wallet_outlined,
                        variant: MmCardVariant.accent,
                        onTap: _setupBudgetSheet,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (report.budget != null)
                        LinearProgressIndicator(
                          value: report.ratio,
                          minHeight: 8,
                          borderRadius: AppRadius.borderPill,
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      const MmSectionHeading(title: 'Expense History'),
                      const SizedBox(height: AppSpacing.xs),
                      if (report.expenses.isEmpty)
                        const MmEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No Expenses Recorded',
                          message: 'Log actual grocery purchases to track your real spending.',
                        )
                      else
                        ...report.expenses.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                            child: Card(
                              child: ListTile(
                                title: Text(e.description),
                                subtitle: Text('${e.purchaseDateIso} • ${e.category}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      DashboardDataLoader.formatMoney(
                                        e.amountMinor,
                                        widget.currencyCode,
                                      ),
                                      style: context.textTheme.titleSmall,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                      onPressed: () async {
                                        await widget.service.deleteExpense(
                                          widget.familyId,
                                          e.id,
                                        );
                                        await _load();
                                        widget.onChanged?.call();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
