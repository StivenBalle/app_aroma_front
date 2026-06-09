import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/address.dart';
import '../../providers/address_provider.dart';
import '../../widgets/common/custom_button.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AddressProvider>().load();
    });
  }

  void _showAddDialog() => _showFormSheet(context);

  void _showFormSheet(BuildContext context, {UserAddress? address}) {
    final labelCtrl = TextEditingController(text: address?.label ?? '');
    final addressCtrl = TextEditingController(text: address?.address ?? '');
    bool isDefault = address?.isDefault ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.all(Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              Text(address == null ? 'Nueva dirección' : 'Editar dirección',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 24,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.5)),
              const SizedBox(height: 20),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Etiqueta (Casa, Trabajo…)',
                  prefixIcon: Icon(Icons.label_outline_rounded,
                      color: AppColors.gold, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Dirección completa',
                  prefixIcon: Icon(Icons.location_on_outlined,
                      color: AppColors.gold, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              // Toggle dirección principal
              GestureDetector(
                onTap: () => setModal(() => isDefault = !isDefault),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: isDefault ? AppColors.goldGradient : null,
                        color: isDefault ? null : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: isDefault
                                ? AppColors.gold
                                : AppColors.divider,
                            width: 2),
                      ),
                      child: isDefault
                          ? const Icon(Icons.check_rounded,
                              size: 14, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    const Text('Establecer como dirección principal',
                        style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: address == null ? 'Guardar dirección' : 'Guardar cambios',
                onPressed: () async {
                  final lbl = labelCtrl.text.trim();
                  final addr = addressCtrl.text.trim();
                  if (addr.isEmpty) return;
                  final provider = context.read<AddressProvider>();
                  if (address == null) {
                    await provider.create(
                      label: lbl.isEmpty ? 'Dirección' : lbl,
                      address: addr,
                      isDefault: isDefault,
                    );
                  } else {
                    await provider.update(address.id,
                        label: lbl.isEmpty ? address.label : lbl,
                        address: addr);
                    if (isDefault && !address.isDefault) {
                      await provider.setDefault(address.id);
                    }
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addrProvider = context.watch<AddressProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Mis direcciones',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 1.5)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.add_location_alt_outlined,
                  color: Colors.white, size: 24),
            ),
            onPressed: _showAddDialog,
          ),
        ],
      ),
      body: addrProvider.loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold))
          : addrProvider.addresses.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_off_outlined,
                          size: 64, color: AppColors.textHint),
                      const SizedBox(height: 12),
                      const Text('Sin direcciones guardadas',
                          style: TextStyle(
                              color: AppColors.textHint, fontSize: 15)),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 60),
                        child: PrimaryButton(
                          label: 'Agregar dirección',
                          onPressed: _showAddDialog,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: addrProvider.addresses.length,
                  itemBuilder: (_, i) {
                    final addr = addrProvider.addresses[i];
                    return _AddressCard(
                      address: addr,
                      onSetDefault: () => addrProvider.setDefault(addr.id),
                      onDelete: () async {
                        final ok = await addrProvider.delete(addr.id);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Error al eliminar dirección'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                      onEdit: () => _showFormSheet(context, address: addr),
                    );
                  },
                ),
    );
  }
}

// ── Tarjeta de dirección ──────────────────────────────────────────────────────
class _AddressCard extends StatelessWidget {
  final UserAddress address;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _AddressCard({
    required this.address,
    required this.onSetDefault,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final icon = _iconForLabel(address.label);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: address.isDefault
            ? Border.all(color: AppColors.gold, width: 1.5)
            : null,
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: address.isDefault ? AppColors.goldGradient : null,
              color: address.isDefault ? null : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                color: address.isDefault ? Colors.white : AppColors.gold,
                size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(address.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: AppColors.goldGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Principal',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(address.address,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppColors.textHint, size: 20),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            onSelected: (val) {
              if (val == 'edit') onEdit();
              if (val == 'default') onSetDefault();
              if (val == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(children: [
                  Icon(Icons.edit_outlined,
                      size: 18, color: AppColors.mountainBlue),
                  SizedBox(width: 10),
                  Text('Editar dirección'),
                ]),
              ),
              if (!address.isDefault)
                const PopupMenuItem(
                  value: 'default',
                  child: Row(children: [
                    Icon(Icons.check_circle_outline_rounded,
                        size: 18, color: AppColors.gold),
                    SizedBox(width: 10),
                    Text('Establecer como principal'),
                  ]),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete_outline_rounded,
                      size: 18, color: AppColors.error),
                  SizedBox(width: 10),
                  Text('Eliminar',
                      style: TextStyle(color: AppColors.error)),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _iconForLabel(String label) {
    final l = label.toLowerCase();
    if (l.contains('casa') || l.contains('home')) return Icons.home_outlined;
    if (l.contains('trabajo') || l.contains('work') || l.contains('oficina')) {
      return Icons.work_outline_rounded;
    }
    return Icons.location_on_outlined;
  }
}
