import 'package:material_ui/material_ui.dart';

import '../../../app/app_scope.dart';
import '../../../core/result.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../market/presentation/feed_status_button.dart';
import '../../market/presentation/quote_row.dart';
import '../../trading/presentation/order_ticket_screen.dart';
import '../application/watchlist_controller.dart';
import '../domain/watchlist.dart';
import 'stock_picker_sheet.dart';
import 'watchlist_name_dialog.dart';

enum _MenuAction { create, rename, delete }

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final selected = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              const FeedStatusButton(),
              PopupMenuButton<_MenuAction>(
                tooltip: 'Watchlist actions',
                onSelected: (action) => switch (action) {
                  _MenuAction.create => _create(context),
                  _MenuAction.rename => _rename(context, selected!),
                  _MenuAction.delete => _delete(context, selected!),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _MenuAction.create,
                    enabled: controller.canCreate,
                    child: const ListTile(leading: Icon(Icons.playlist_add), title: Text('New watchlist')),
                  ),
                  if (selected != null) ...[
                    const PopupMenuItem(
                      value: _MenuAction.rename,
                      child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Rename')),
                    ),
                    const PopupMenuItem(
                      value: _MenuAction.delete,
                      child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete')),
                    ),
                  ],
                ],
              ),
            ],
          ),
          floatingActionButton: selected == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _pickStocks(context, selected),
                  icon: const Icon(Icons.add),
                  label: const Text('Add stocks'),
                ),
          body: selected == null
              ? EmptyState(
                  icon: Icons.bookmarks_outlined,
                  title: 'No watchlists',
                  message: 'Create a watchlist to track the stocks you care about.',
                  action: FilledButton.icon(
                    onPressed: () => _create(context),
                    icon: const Icon(Icons.playlist_add),
                    label: const Text('Create watchlist'),
                  ),
                )
              : Column(
                  children: [
                    _WatchlistTabs(controller: controller, onCreate: () => _create(context)),
                    Expanded(
                      child: selected.symbols.isEmpty
                          ? EmptyState(
                              icon: Icons.playlist_add,
                              title: '${selected.name} is empty',
                              message: 'Add stocks to see their live prices here.',
                              action: OutlinedButton.icon(
                                onPressed: () => _pickStocks(context, selected),
                                icon: const Icon(Icons.add),
                                label: const Text('Add stocks'),
                              ),
                            )
                          : _WatchlistBody(key: ValueKey(selected.id), watchlist: selected),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _create(BuildContext context) async {
    final controller = AppScope.of(context).watchlists;
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      validate: controller.validateName,
      initialName: 'Watchlist ${controller.watchlists.length + 1}',
    );
    if (name == null) return;
    final result = await controller.create(name);
    if (context.mounted) _report(context, result);
  }

  Future<void> _rename(BuildContext context, Watchlist list) async {
    final controller = AppScope.of(context).watchlists;
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      validate: (name) => controller.validateName(name, excludingId: list.id),
      initialName: list.name,
    );
    if (name == null) return;
    final result = await controller.rename(list.id, name);
    if (context.mounted) _report(context, result);
  }

  Future<void> _delete(BuildContext context, Watchlist list) async {
    final controller = AppScope.of(context).watchlists;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${list.name}"?'),
        content: Text(
          list.symbols.isEmpty
              ? 'This watchlist is empty.'
              : 'It contains ${list.symbols.length} stocks. Your holdings are not affected.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await controller.delete(list.id);
    if (context.mounted) _report(context, result);
  }

  Future<void> _pickStocks(BuildContext context, Watchlist list) async {
    final controller = AppScope.of(context).watchlists;
    final chosen = await showStockPicker(context, watchlistName: list.name, initiallySelected: list.symbols);
    if (chosen == null) return;
    final result = await controller.setSymbols(list.id, chosen);
    if (context.mounted) _report(context, result);
  }
}

void _report(BuildContext context, Result<Object?> result) {
  final error = result.errorOrNull;
  if (error == null) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.controller, required this.onCreate});

  final WatchlistController controller;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final selectedId = controller.selected?.id;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          for (final list in controller.watchlists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${list.name} (${list.symbols.length})'),
                selected: list.id == selectedId,
                onSelected: (_) => controller.select(list.id),
              ),
            ),
          if (controller.canCreate)
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('New'),
              onPressed: onCreate,
            ),
        ],
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({super.key, required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    final theme = Theme.of(context);
    return Column(
      children: [
        const QuoteColumnHeader(),
        const Divider(),
        Expanded(
          child: ReorderableListView.builder(
            key: PageStorageKey('watchlist-${watchlist.id}'),
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: watchlist.symbols.length,
            onReorderItem: (from, to) async {
              final result = await controller.move(watchlist.id, from, to);
              if (context.mounted) _report(context, result);
            },
            itemBuilder: (context, index) {
              final symbol = watchlist.symbols[index];
              // Keyed by symbol so a row keeps its own price subscription
              // (and flash state) wherever it is dragged.
              return Dismissible(
                key: ValueKey('${watchlist.id}/$symbol'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: theme.colorScheme.errorContainer,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
                ),
                onDismissed: (_) => _remove(context, symbol, index),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
                  ),
                  child: QuoteRow(
                    symbol: symbol,
                    onTap: () => openOrderTicket(context, symbol),
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Icon(Icons.drag_indicator, color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _remove(BuildContext context, String symbol, int index) async {
    final controller = AppScope.of(context).watchlists;
    final messenger = ScaffoldMessenger.of(context);
    final result = await controller.removeSymbol(watchlist.id, symbol);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.errorOrNull ?? '$symbol removed from ${watchlist.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.insertSymbol(watchlist.id, symbol, index),
        ),
      ),
    );
  }
}
