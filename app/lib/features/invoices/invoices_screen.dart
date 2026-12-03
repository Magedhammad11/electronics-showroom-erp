import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/invoice.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/invoice_repository.dart';
import '../../router/route_paths.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/status_chip.dart';

/// Invoices list with search + payment/status/source/date filters.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  String _search = '';
  String? _payment;
  String? _status;
  String? _source;
  DateTimeRange? _range;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final repo = ref.read(invoiceRepositoryProvider);
    final filter = InvoiceFilter(
      search: _search,
      paymentMethod: _payment,
      status: _status,
      source: _source,
      from: _range?.start,
      to: _range?.end,
    );
    return AppPage(
      title: l.navInvoices,
      body: Column(
        children: [
          FilterBar(
            children: [
              SizedBox(
                width: 320,
                child: SearchField(hint: l.searchInvoices, onChanged: (v) => setState(() => _search = v)),
              ),
              FilterDropdown<String>(
                label: l.paymentMethod,
                value: _payment,
                width: 170,
                items: {for (final m in PaymentMethod.all) m: l.paymentLabel(m)},
                onChanged: (v) => setState(() => _payment = v),
              ),
              FilterDropdown<String>(
                label: l.status,
                value: _status,
                width: 150,
                items: {for (final s in InvoiceStatus.all) s: l.invoiceStatusLabel(s)},
                onChanged: (v) => setState(() => _status = v),
              ),
              FilterDropdown<String>(
                label: l.source,
                value: _source,
                width: 150,
                items: {for (final s in InvoiceSource.all) s: l.invoiceSourceLabel(s)},
                onChanged: (v) => setState(() => _source = v),
              ),
              DateRangeButton(range: _range, onChanged: (r) => setState(() => _range = r)),
            ],
          ),
          Expanded(
            child: PagedListView<Invoice>(
              filterKey: Object.hash(_search, _payment, _status, _source, _range),
              emptyMessage: l.noInvoices,
              fetch: (page) => repo.list(page: page, filter: filter),
              itemBuilder: (context, inv) => ContentWidth(
                maxWidth: 960,
                child: Card(
                  child: ListTile(
                    onTap: () => context.push(RoutePaths.invoiceDetail(inv.id)),
                    leading: CircleAvatar(
                      child: Icon(inv.source == InvoiceSource.pos ? Icons.point_of_sale : Icons.receipt_long),
                    ),
                    title: Text(inv.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${inv.customerName ?? l.walkInCustomer} · ${l.paymentLabel(inv.paymentMethod)}\n${f.dateTime(inv.createdAt)}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(f.money(inv.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        InvoiceStatusChip(status: inv.status),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
