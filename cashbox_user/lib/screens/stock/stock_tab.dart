import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/product_model.dart';
import '../../services/shop_firestore_service.dart';

class StockTab extends StatelessWidget {
  final String uid;
  const StockTab({super.key, required this.uid});

  void _openProductDialog(BuildContext context, {ProductModel? product}) {
    final l10n = context.read<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final buyCtrl = TextEditingController(text: product?.buyPrice.toString() ?? '');
    final sellCtrl = TextEditingController(text: product?.sellPrice.toString() ?? '');
    final qtyCtrl = TextEditingController(text: product?.stockQty.toString() ?? '0');
    final unitCtrl = TextEditingController(text: product?.unit ?? 'pcs');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('add_product')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: l10n.t('product_name')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: buyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.t('buy_price')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: sellCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.t('sell_price')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.t('stock_qty')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: unitCtrl,
                decoration: InputDecoration(labelText: l10n.t('unit')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await shop.saveProduct(
                uid: uid,
                productId: product?.id,
                name: nameCtrl.text,
                buyPrice: double.tryParse(buyCtrl.text) ?? 0,
                sellPrice: double.tryParse(sellCtrl.text) ?? 0,
                stockQty: int.tryParse(qtyCtrl.text) ?? 0,
                unit: unitCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(l10n.t('save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();

    return Scaffold(
      body: StreamBuilder<List<ProductModel>>(
        stream: shop.watchProducts(uid),
        builder: (context, snap) {
          final products = snap.data ?? [];
          final totalValue = products.fold<double>(0, (s, p) => s + p.stockValue);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  color: AppTheme.primaryDark,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.t('total_stock_value'),
                            style: const TextStyle(color: Colors.white70)),
                        Text(
                          l10n.taka(totalValue),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: products.isEmpty
                    ? Center(child: Text(l10n.t('no_data')))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: products.length,
                        itemBuilder: (_, i) {
                          final p = products[i];
                          final low = p.stockQty <= 5;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              onTap: () => _openProductDialog(context, product: p),
                              title: Text(p.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                '${l10n.t('buy_price')}: ${l10n.taka(p.buyPrice)} • '
                                '${l10n.t('sell_price')}: ${l10n.taka(p.sellPrice)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: p.stockQty > 0
                                        ? () => shop.adjustStock(uid, p.id, -1)
                                        : null,
                                  ),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${p.stockQty} ${p.unit}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: low ? AppTheme.giveRed : AppTheme.primary,
                                        ),
                                      ),
                                      if (low)
                                        Text(l10n.t('low_stock'),
                                            style: const TextStyle(
                                                fontSize: 10, color: AppTheme.giveRed)),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => shop.adjustStock(uid, p.id, 1),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductDialog(context),
        icon: const Icon(Icons.add_box_outlined),
        label: Text(l10n.t('add_product')),
      ),
    );
  }
}
