import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../bloc/pos_bloc.dart';
import '../../models/pos_models.dart';
import '../category_style.dart';
import 'payment_sheet.dart';

/// The current order panel. Docked on tablet/desktop, shown in a bottom
/// sheet on mobile (`isSheet: true`).
class CartPane extends StatelessWidget {
  const CartPane({super.key, this.isSheet = false});

  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: isSheet
            ? null
            : const Border(left: BorderSide(color: AppColors.border)),
      ),
      // Material (not Container) so ink splashes stay visible on white.
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            if (isSheet) const _SheetHandle(),
            _CartHeader(isSheet: isSheet),
            const _OrderTypeSelector(),
            const Divider(),
            const Expanded(child: _CartList()),
            _CartSummary(isSheet: isSheet),
          ],
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ───────────────────────── Header ─────────────────────────

class _CartHeader extends StatelessWidget {
  const _CartHeader({required this.isSheet});

  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PosBloc, PosState>(
      buildWhen: (prev, curr) =>
          prev.orderNumber != curr.orderNumber || prev.cart != curr.cart,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current Order',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#${state.orderNumber} · ${state.itemCount} items',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (state.cart.isNotEmpty)
                TextButton.icon(
                  onPressed: () =>
                      context.read<PosBloc>().add(const PosCartCleared()),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                ),
              if (isSheet)
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ───────────────────────── Order type ─────────────────────────

class _OrderTypeSelector extends StatelessWidget {
  const _OrderTypeSelector();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PosBloc, PosState>(
      buildWhen: (prev, curr) => prev.orderType != curr.orderType,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (final type in OrderType.values)
                  Expanded(
                    child: _OrderTypeOption(
                      label: type.label,
                      selected: type == state.orderType,
                      onTap: () => context
                          .read<PosBloc>()
                          .add(PosOrderTypeChanged(type)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrderTypeOption extends StatelessWidget {
  const _OrderTypeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Items ─────────────────────────

class _CartList extends StatelessWidget {
  const _CartList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PosBloc, PosState>(
      buildWhen: (prev, curr) => prev.cart != curr.cart,
      builder: (context, state) {
        if (state.cart.isEmpty) return const _EmptyCart();

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: state.cart.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = state.cart[index];
            return Dismissible(
              key: ValueKey(item.product.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              ),
              onDismissed: (_) => context
                  .read<PosBloc>()
                  .add(PosItemRemoved(item.product.id)),
              child: _CartItemTile(item: item),
            );
          },
        );
      },
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(item.product.category);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withAlpha(28),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.product.icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  rupiah(item.total),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _QtyStepper(item: item),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PosBloc>();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            onTap: () => bloc.add(PosQuantityChanged(item.product.id, -1)),
          ),
          SizedBox(
            width: 26,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            onTap: () => bloc.add(PosQuantityChanged(item.product.id, 1)),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 32,
        height: 32,
        child: Icon(icon, size: 18),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 52, color: AppColors.textMuted),
            SizedBox(height: 12),
            Text(
              'No items yet',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            SizedBox(height: 4),
            Text(
              'Tap a menu item to add it to the order.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Summary ─────────────────────────

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.isSheet});

  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PosBloc, PosState>(
      buildWhen: (prev, curr) => prev.cart != curr.cart,
      builder: (context, state) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SummaryRow(label: 'Subtotal', value: rupiah(state.subtotal)),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Tax (${(PosState.taxRate * 100).round()}%)',
                  value: rupiah(state.tax),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),
                _SummaryRow(
                  label: 'Total',
                  value: rupiah(state.total),
                  emphasized: true,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: state.cart.isEmpty
                        ? null
                        : () => _charge(context, state.total, isSheet),
                    child: Text('Charge ${rupiah(state.total)}'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> _charge(BuildContext context, int total, bool isSheet) async {
  final bloc = context.read<PosBloc>();
  final method = await showPaymentSheet(context, total: total);
  if (method == null || !context.mounted) return;

  // Close the cart sheet first, so the success dialog lands on the main screen.
  if (isSheet) Navigator.of(context).pop();
  bloc.add(PosCheckoutConfirmed(method));
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: emphasized ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
            fontSize: emphasized ? 16 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
            fontSize: emphasized ? 20 : 14,
            color: emphasized ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
