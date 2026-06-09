import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../presentation/providers/admin/admin_provider.dart';
import '../../../presentation/providers/cart_provider.dart';
import '../common/coffee_image.dart';
import '../../../core/utils/price_formatter.dart';

class CartItemWidget extends StatelessWidget {
  final CartItem item;

  const CartItemWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          CoffeeImage(
            url: item.product.imageUrl,
            width: 72,
            height: 72,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    // Botón eliminar con confirmación
                    GestureDetector(
                      onTap: () => _confirmDelete(context, cart),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Tamaño: ${item.selectedSize}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textHint),
                ),
                if (item.hasCustomization) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.customizationSummary,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.gold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      PriceFormatter.format(item.subtotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    _QuantityControl(item: item),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, CartProvider cart) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Eliminar producto',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          '¿Deseas eliminar "${item.product.name}" del carrito?',
          style: const TextStyle(
              color: AppColors.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              cart.removeItem(item.id);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final CartItem item;
  const _QuantityControl({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    // El stock real viene del API cuando se cargó el producto.
    // Si el admin lo ha actualizado en esta sesión (AdminProvider), esa es la fuente más fresca.
    final adminProvider = context.read<AdminProvider>();
    final adminStock = adminProvider.getStock(item.product.id);
    // getStock devuelve el stock del producto si está en _products, o 0 si no lo encuentra.
    // Usamos el mayor de ambos para no bloquear si adminStock no está inicializado.
    final stock = adminStock > 0 ? adminStock : item.product.stock;
    final atMin = item.quantity <= 1;
    final atMax = stock > 0 && item.quantity >= stock;

    return Row(
      children: [
        _btn(
          icon: Icons.remove,
          onTap: atMin ? null : () => cart.decrement(item.id),
          filled: false,
          disabled: atMin,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            '${item.quantity}',
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
        _btn(
          icon: Icons.add,
          onTap: atMax
              ? null
              : () => cart.increment(item.id, maxQuantity: stock),
          filled: !atMax,
          disabled: atMax,
        ),
      ],
    );
  }

  Widget _btn({
    required IconData icon,
    required VoidCallback? onTap,
    required bool filled,
    bool disabled = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          gradient: filled && !disabled ? AppColors.goldGradient : null,
          color: disabled
              ? AppColors.divider
              : filled
                  ? null
                  : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: filled && !disabled
              ? Colors.white
              : disabled
                  ? AppColors.textHint
                  : AppColors.textPrimary,
        ),
      ),
    );
  }
}
