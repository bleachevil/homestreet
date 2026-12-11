import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/content_tables.dart';
import '../../services/iap_catalog.dart';
import '../../domain/economy.dart';
import '../../domain/models.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';

class ShopsScreen extends StatelessWidget {
  const ShopsScreen({super.key, required this.household, required this.member});

  final Household household;
  final Member member;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: S.tr('family_reward_shop')),
              Tab(text: S.tr('game_shop')),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  children: [
                    for (final r in household.rewards)
                      ListTile(
                        title: Text(S.tr(r.titleKey)),
                        subtitle: Text('${r.costCoins}'),
                        trailing: FilledButton(
                          onPressed: () {
                            EconomyEngine.redeemFamilyReward(household, member, r);
                            state.save();
                          },
                          child: const Text('Redeem'),
                        ),
                      ),
                  ],
                ),
                ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(S.tr('shop_purchase_promise')),
                    ),
                    for (final item in ContentTables.gameShopItems)
                      ListTile(
                        title: Text(S.tr(item['titleKey'] as String)),
                        subtitle: Text('${item['price']}'),
                        trailing: FilledButton(
                          onPressed: () {
                            EconomyEngine.purchaseGameShop(
                              member,
                              item['price'] as int,
                            );
                            state.save();
                          },
                          child: const Text('Buy'),
                        ),
                      ),
                    for (final p in IapCatalog.products)
                      ListTile(
                        title: Text(S.tr(p['titleKey'] as String)),
                        subtitle: Text('\$${p['priceUsd']} · ${p['id']}'),
                        trailing: FilledButton(
                          onPressed: () async {
                            await IapCatalog.initPurchases();
                            await IapCatalog.queryProducts();
                            final id = p['id'] as String;
                            final detail = IapCatalog.details
                                .where((d) => d.id == id)
                                .firstOrNull;
                            if (detail != null) await IapCatalog.buy(detail);
                          },
                          child: const Text('Buy'),
                        ),
                      ),
                    ListTile(
                      title: Text(S.tr('restore_purchases')),
                      onTap: () => IapCatalog.restore(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}