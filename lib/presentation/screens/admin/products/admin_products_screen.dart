import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:dio/dio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../domain/entities/product.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';
import '../../../widgets/common/coffee_image.dart';
import '../../../../core/utils/price_formatter.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFromApi());
  }

  Future<void> _loadFromApi() async {
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.adminProducts);
      final list = (resp.data['data'] as List)
          .map((j) => _mapProduct(j as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      context.read<AdminProvider>().syncProducts(list);
    } catch (_) {
      if (mounted) {
        final products = context.read<ProductProvider>().all;
        context.read<AdminProvider>().syncProducts(products);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Product _mapProduct(Map<String, dynamic> j) {
    NutritionalInfo? nutri;
    if (j['nutritionalInfo'] is Map<String, dynamic>) {
      nutri = NutritionalInfo.fromJson(j['nutritionalInfo'] as Map<String, dynamic>);
    }
    return Product(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String? ?? '',
      price: (j['price'] as num).toDouble(),
      imageUrl: j['imageUrl'] as String? ?? '',
      category: _mapCat(j['category'] as String),
      rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
      sizes: (j['sizes'] as List).map((s) => s.toString()).toList(),
      isPopular: (j['isPopular'] as bool?) ?? false,
      stock: (j['stock'] as num?)?.toInt() ?? 0,
      isActive: (j['isActive'] as bool?) ?? true,
      nutritionalInfo: nutri,
    );
  }

  ProductCategory _mapCat(String raw) {
    switch (raw) {
      case 'HOT_COFFEE': return ProductCategory.hotCoffee;
      case 'COLD_COFFEE': return ProductCategory.coldCoffee;
      default: return ProductCategory.other;
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => context.go(AppRoutes.adminDashboard),
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('PRODUCTOS (${admin.totalProducts})',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
        actions: [
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 22),
            ),
            onPressed: _loadFromApi,
          ),
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) =>
                  AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.add_circle_outline,
                  color: Colors.white, size: 26),
            ),
            onPressed: () => _showAddDialog(context, admin),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNav(
          current: 3, badge: admin.pendingCount),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold))
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: admin.products.length,
              itemBuilder: (_, i) =>
                  _ProductAdminCard(product: admin.products[i], admin: admin),
            ),
    ));
  }

  void _showAddDialog(BuildContext context, AdminProvider admin) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _AddProductSheet(admin: admin),
    );
  }
}

// ── Tarjeta de producto en lista admin ────────────────────────────────────────
class _ProductAdminCard extends StatefulWidget {
  final Product product;
  final AdminProvider admin;
  const _ProductAdminCard({required this.product, required this.admin});

  @override
  State<_ProductAdminCard> createState() => _ProductAdminCardState();
}

class _ProductAdminCardState extends State<_ProductAdminCard> {
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          CoffeeImage(
            url: p.imageUrl,
            width: 70,
            height: 70,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(p.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.goldContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _catLabel(p.category),
                        style: const TextStyle(
                            color: AppColors.goldDark,
                            fontSize: 10,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    ShaderMask(
                      shaderCallback: (b) =>
                          AppColors.goldGradient.createShader(b),
                      child: const Icon(Icons.star_rounded,
                          size: 12, color: Colors.white),
                    ),
                    const SizedBox(width: 3),
                    Text(
                        p.reviewCount == 0
                            ? 'Sin reseñas'
                            : p.rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint)),
                    const Spacer(),
                    Text(PriceFormatter.format(p.price),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.gold)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Stock: ',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    _StockBtn(
                      icon: Icons.remove,
                      onTap: widget.admin.getStock(widget.product.id) > 0
                          ? () => _changeStock(context, -1)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('${widget.admin.getStock(widget.product.id)}',
                          style: GoogleFonts.bebasNeue(
                              fontSize: 18,
                              color: widget.admin.getStock(widget.product.id) == 0
                                  ? AppColors.error
                                  : AppColors.textPrimary)),
                    ),
                    _StockBtn(
                        icon: Icons.add,
                        onTap: () => _changeStock(context, 1)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _toggleActive(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: p.isActive
                              ? AppColors.success.withOpacity(0.1)
                              : AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          p.isActive
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 16,
                          color: p.isActive
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _showEditSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.mountainBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.edit_outlined,
                            size: 16, color: AppColors.mountainBlue),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _confirmDelete(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.delete_outline_rounded,
                            size: 16, color: AppColors.error),
                      ),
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

  String _catLabel(ProductCategory cat) {
    switch (cat) {
      case ProductCategory.hotCoffee: return 'Caliente';
      case ProductCategory.coldCoffee: return 'Frío';
      case ProductCategory.other: return 'Otro';
    }
  }

  Future<void> _changeStock(BuildContext context, int delta) async {
    final p = widget.product;
    final newStock = (widget.admin.getStock(p.id) + delta).clamp(0, 999);
    if (delta > 0) {
      widget.admin.incrementStock(p.id);
    } else {
      widget.admin.decrementStock(p.id);
    }
    try {
      final api = context.read<ApiClient>();
      await api.patch(ApiEndpoints.updateStock(p.id), data: {'stock': newStock});
      widget.admin.editProduct(p.copyWith(stock: newStock));
    } catch (_) {
      if (delta > 0) {
        widget.admin.decrementStock(p.id);
      } else {
        widget.admin.incrementStock(p.id);
      }
    }
  }

  Future<void> _toggleActive(BuildContext context) async {
    final p = widget.product;
    try {
      final api = context.read<ApiClient>();
      await api.patch(ApiEndpoints.toggleActive(p.id), data: {});
      widget.admin.editProduct(p.copyWith(isActive: !p.isActive));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${p.name} ${p.isActive ? "desactivado" : "activado"}'),
          backgroundColor: p.isActive ? AppColors.error : AppColors.success,
        ));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('No se pudo cambiar el estado del producto'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  void _showEditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _EditProductSheet(
          admin: widget.admin, product: widget.product),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar producto',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: Text(
            '¿Deseas eliminar "${widget.product.name}" del catálogo?',
            style: const TextStyle(
                color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final api = context.read<ApiClient>();
                await api.delete('/products/${widget.product.id}');
                widget.admin.removeProduct(widget.product.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('${widget.product.name} eliminado del catálogo'),
                    backgroundColor: AppColors.espresso,
                  ));
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Error al eliminar el producto'),
                    backgroundColor: AppColors.error,
                  ));
                }
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

class _StockBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _StockBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          gradient: onTap != null ? AppColors.goldGradient : null,
          color: onTap == null ? AppColors.divider : null,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(icon,
            size: 14,
            color: onTap != null ? Colors.white : AppColors.textHint),
      ),
    );
  }
}

// ── Hoja para añadir producto ─────────────────────────────────────────────────
class _AddProductSheet extends StatefulWidget {
  final AdminProvider admin;
  const _AddProductSheet({required this.admin});

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _descCtrl    = TextEditingController();
  final _priceCtrl   = TextEditingController();
  // Nutricional
  final _calCtrl     = TextEditingController();
  final _protCtrl    = TextEditingController();
  final _carbsCtrl   = TextEditingController();
  final _fatCtrl     = TextEditingController();
  final _fiberCtrl   = TextEditingController();
  final _sugarCtrl   = TextEditingController();
  final _allergenCtrl = TextEditingController();
  List<String> _allergens = [];

  ProductCategory _category = ProductCategory.hotCoffee;
  File? _imageFile;
  String? _uploadedImageUrl;
  bool _uploading = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _descCtrl.dispose(); _priceCtrl.dispose();
    _calCtrl.dispose(); _protCtrl.dispose(); _carbsCtrl.dispose();
    _fatCtrl.dispose(); _fiberCtrl.dispose(); _sugarCtrl.dispose();
    _allergenCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80, maxWidth: 800);
    if (picked == null) return;
    setState(() { _imageFile = File(picked.path); _uploading = true; _uploadedImageUrl = null; });
    try {
      final api = context.read<ApiClient>();
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(picked.path, filename: picked.name),
      });
      final resp = await api.post(ApiEndpoints.uploadProductImage, data: formData);
      final url = (resp.data['data'] as Map<String, dynamic>?)?['url']
          ?? resp.data['url'] as String?;
      if (url == null || url.isEmpty) throw Exception('URL vacía');
      setState(() => _uploadedImageUrl = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error al subir imagen: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ));
        setState(() { _imageFile = null; _uploadedImageUrl = null; });
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _addAllergen() {
    final val = _allergenCtrl.text.trim();
    if (val.isEmpty || _allergens.contains(val)) return;
    setState(() { _allergens.add(val); _allergenCtrl.clear(); });
  }

  Map<String, dynamic>? _buildNutritionalInfo() {
    final cal   = double.tryParse(_calCtrl.text);
    final prot  = double.tryParse(_protCtrl.text);
    final carbs = double.tryParse(_carbsCtrl.text);
    final fat   = double.tryParse(_fatCtrl.text);
    final fiber = double.tryParse(_fiberCtrl.text);
    final sugar = double.tryParse(_sugarCtrl.text);
    if (cal == null && prot == null && carbs == null &&
        fat == null && fiber == null && sugar == null && _allergens.isEmpty) {
      return null;
    }
    return {
      if (cal   != null) 'calories': cal,
      if (prot  != null) 'protein':  prot,
      if (carbs != null) 'carbs':    carbs,
      if (fat   != null) 'fat':      fat,
      if (fiber != null) 'fiber':    fiber,
      if (sugar != null) 'sugar':    sugar,
      if (_allergens.isNotEmpty) 'allergens': _allergens,
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;

    final name     = _nameCtrl.text.trim();
    final desc     = _descCtrl.text.trim();
    final price    = double.tryParse(_priceCtrl.text.replaceAll('.', '')) ?? 0;
    final imageUrl = _uploadedImageUrl ??
        'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=400';
    final nutri    = _buildNutritionalInfo();

    String catStr;
    switch (_category) {
      case ProductCategory.hotCoffee:  catStr = 'HOT_COFFEE'; break;
      case ProductCategory.coldCoffee: catStr = 'COLD_COFFEE'; break;
      default:                         catStr = 'OTHER';
    }

    setState(() => _saving = true);
    try {
      final api  = context.read<ApiClient>();
      final body = {
        'name': name,
        'description': desc,
        'price': price,
        'imageUrl': imageUrl,
        'category': catStr,
        'sizes': ['180ml', '250ml', '350ml'],
        'stock': 10,
        if (nutri != null) 'nutritionalInfo': nutri,
      };
      final resp = await api.post(ApiEndpoints.products, data: body);

      final j = resp.data['data'] as Map<String, dynamic>? ?? {};
      NutritionalInfo? nutriEntity;
      if (nutri != null) {
        nutriEntity = NutritionalInfo(
          calories:  nutri['calories'] as double?,
          protein:   nutri['protein']  as double?,
          carbs:     nutri['carbs']    as double?,
          fat:       nutri['fat']      as double?,
          fiber:     nutri['fiber']    as double?,
          sugar:     nutri['sugar']    as double?,
          allergens: List<String>.from(nutri['allergens'] ?? []),
        );
      }
      final newProduct = Product(
        id: j['id'] as String? ?? const Uuid().v4(),
        name: name, description: desc, price: price,
        imageUrl: imageUrl, category: _category,
        rating: 0.0, reviewCount: 0,
        sizes: ['180ml', '250ml', '350ml'],
        stock: 10,
        nutritionalInfo: nutriEntity,
      );

      widget.admin.addProduct(newProduct);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$name agregado al catálogo'),
        backgroundColor: AppColors.espresso,
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error al crear producto: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Nuevo Producto',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 24, color: AppColors.textPrimary, letterSpacing: 1.5)),
              const SizedBox(height: 20),
              _field('Nombre del producto', _nameCtrl,
                  validator: (v) => v!.isEmpty ? 'Requerido' : null),
              const SizedBox(height: 12),
              _field('Descripción', _descCtrl, maxLines: 3,
                  validator: (v) => v!.isEmpty ? 'Requerido' : null),
              const SizedBox(height: 12),
              _field('Precio (ej: 5.000)', _priceCtrl,
                  type: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _CopInputFormatter(),
                  ],
                  validator: (v) => v!.isEmpty ? 'Requerido' : null),
              const SizedBox(height: 16),
              _ImagePickerWidget(
                  imageFile: _imageFile, uploading: _uploading, onPick: _pickImage),
              const SizedBox(height: 16),
              const Text('Categoría',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              _categoryRow(),
              const SizedBox(height: 16),
              _NutritionalFormSection(
                calCtrl: _calCtrl, protCtrl: _protCtrl, carbsCtrl: _carbsCtrl,
                fatCtrl: _fatCtrl, fiberCtrl: _fiberCtrl, sugarCtrl: _sugarCtrl,
                allergenCtrl: _allergenCtrl, allergens: _allergens,
                onAddAllergen: _addAllergen,
                onRemoveAllergen: (a) => setState(() => _allergens.remove(a)),
              ),
              const SizedBox(height: 24),
              _saveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryRow() {
    return Row(
      children: ProductCategory.values.map((cat) {
        final labels = {
          ProductCategory.hotCoffee: 'Caliente',
          ProductCategory.coldCoffee: 'Frío',
          ProductCategory.other: 'Otro',
        };
        final sel = _category == cat;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _category = cat),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: sel ? AppColors.goldGradient : null,
                color: sel ? null : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: Text(labels[cat]!,
                  style: TextStyle(
                      color: sel ? Colors.white : AppColors.textSecondary,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                      fontSize: 12))),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _saveButton() {
    return SizedBox(
      width: double.infinity, height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(14)),
        child: ElevatedButton(
          onPressed: (_saving || _uploading) ? null : _save,
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
          child: _saving
              ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Guardar Producto',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
      ),
    );
  }

  Widget _field(String hint, TextEditingController ctrl,
      {int maxLines = 1, TextInputType type = TextInputType.text,
      List<TextInputFormatter>? inputFormatters,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl, maxLines: maxLines,
      keyboardType: type, inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(hintText: hint),
    );
  }
}

// ── Hoja para editar producto ─────────────────────────────────────────────────
class _EditProductSheet extends StatefulWidget {
  final AdminProvider admin;
  final Product product;
  const _EditProductSheet({required this.admin, required this.product});

  @override
  State<_EditProductSheet> createState() => _EditProductSheetState();
}

class _EditProductSheetState extends State<_EditProductSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  // Nutricional
  late final TextEditingController _calCtrl;
  late final TextEditingController _protCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _fiberCtrl;
  late final TextEditingController _sugarCtrl;
  final _allergenCtrl = TextEditingController();
  late List<String> _allergens;

  late ProductCategory _category;
  File? _imageFile;
  String? _uploadedImageUrl;
  bool _uploading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    final n = p.nutritionalInfo;
    _nameCtrl   = TextEditingController(text: p.name);
    _descCtrl   = TextEditingController(text: p.description);
    _priceCtrl  = TextEditingController(
        text: _CopInputFormatter._format(p.price.toInt()));
    _calCtrl    = TextEditingController(text: n?.calories?.toString() ?? '');
    _protCtrl   = TextEditingController(text: n?.protein?.toString()  ?? '');
    _carbsCtrl  = TextEditingController(text: n?.carbs?.toString()    ?? '');
    _fatCtrl    = TextEditingController(text: n?.fat?.toString()      ?? '');
    _fiberCtrl  = TextEditingController(text: n?.fiber?.toString()    ?? '');
    _sugarCtrl  = TextEditingController(text: n?.sugar?.toString()    ?? '');
    _allergens  = List<String>.from(n?.allergens ?? []);
    _category   = p.category;
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _descCtrl.dispose(); _priceCtrl.dispose();
    _calCtrl.dispose(); _protCtrl.dispose(); _carbsCtrl.dispose();
    _fatCtrl.dispose(); _fiberCtrl.dispose(); _sugarCtrl.dispose();
    _allergenCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80, maxWidth: 800);
    if (picked == null) return;
    setState(() { _imageFile = File(picked.path); _uploading = true; });
    try {
      final dio = Dio();
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(picked.path, filename: picked.name),
      });
      final resp = await dio.post(
          '${ApiEndpoints.baseUrl}/products/upload-image', data: formData);
      final url = resp.data['data']?['url'] ?? resp.data['url'];
      setState(() => _uploadedImageUrl = url as String?);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error al subir imagen. Intenta de nuevo.'),
          backgroundColor: AppColors.error,
        ));
        setState(() => _imageFile = null);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _addAllergen() {
    final val = _allergenCtrl.text.trim();
    if (val.isEmpty || _allergens.contains(val)) return;
    setState(() { _allergens.add(val); _allergenCtrl.clear(); });
  }

  Map<String, dynamic>? _buildNutritionalInfo() {
    final cal   = double.tryParse(_calCtrl.text);
    final prot  = double.tryParse(_protCtrl.text);
    final carbs = double.tryParse(_carbsCtrl.text);
    final fat   = double.tryParse(_fatCtrl.text);
    final fiber = double.tryParse(_fiberCtrl.text);
    final sugar = double.tryParse(_sugarCtrl.text);
    if (cal == null && prot == null && carbs == null &&
        fat == null && fiber == null && sugar == null && _allergens.isEmpty) {
      return null;
    }
    return {
      if (cal   != null) 'calories': cal,
      if (prot  != null) 'protein':  prot,
      if (carbs != null) 'carbs':    carbs,
      if (fat   != null) 'fat':      fat,
      if (fiber != null) 'fiber':    fiber,
      if (sugar != null) 'sugar':    sugar,
      if (_allergens.isNotEmpty) 'allergens': _allergens,
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_saving) return;

    final p        = widget.product;
    final name     = _nameCtrl.text.trim();
    final desc     = _descCtrl.text.trim();
    final price    = double.tryParse(_priceCtrl.text.replaceAll('.', '')) ?? p.price;
    final imageUrl = _uploadedImageUrl ?? p.imageUrl;
    final nutri    = _buildNutritionalInfo();

    String catStr;
    switch (_category) {
      case ProductCategory.hotCoffee:  catStr = 'HOT_COFFEE'; break;
      case ProductCategory.coldCoffee: catStr = 'COLD_COFFEE'; break;
      default:                         catStr = 'OTHER';
    }

    setState(() => _saving = true);
    try {
      final api  = context.read<ApiClient>();
      final body = <String, dynamic>{
        'name': name, 'description': desc,
        'price': price, 'imageUrl': imageUrl, 'category': catStr,
        if (nutri != null) 'nutritionalInfo': nutri,
      };
      await api.patch('/products/${p.id}', data: body);

      NutritionalInfo? nutriEntity;
      if (nutri != null) {
        nutriEntity = NutritionalInfo(
          calories:  nutri['calories'] as double?,
          protein:   nutri['protein']  as double?,
          carbs:     nutri['carbs']    as double?,
          fat:       nutri['fat']      as double?,
          fiber:     nutri['fiber']    as double?,
          sugar:     nutri['sugar']    as double?,
          allergens: List<String>.from(nutri['allergens'] ?? []),
        );
      }
      widget.admin.editProduct(p.copyWith(
        name: name, description: desc, price: price,
        imageUrl: imageUrl, category: _category,
        nutritionalInfo: nutriEntity,
        clearNutritionalInfo: nutri == null,
      ));

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$name actualizado'),
        backgroundColor: AppColors.espresso,
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error al actualizar: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Editar Producto',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 24, color: AppColors.textPrimary, letterSpacing: 1.5)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameCtrl,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
                decoration: const InputDecoration(hintText: 'Nombre del producto'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl, maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
                decoration: const InputDecoration(hintText: 'Descripción'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _CopInputFormatter(),
                ],
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
                decoration: const InputDecoration(hintText: 'Precio (ej: 5.000)'),
              ),
              const SizedBox(height: 16),
              _ImagePickerWidget(
                imageFile: _imageFile, uploading: _uploading,
                onPick: _pickImage, existingUrl: widget.product.imageUrl,
              ),
              const SizedBox(height: 16),
              const Text('Categoría',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: ProductCategory.values.map((cat) {
                  final labels = {
                    ProductCategory.hotCoffee: 'Caliente',
                    ProductCategory.coldCoffee: 'Frío',
                    ProductCategory.other: 'Otro',
                  };
                  final sel = _category == cat;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _category = cat),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: sel ? AppColors.goldGradient : null,
                          color: sel ? null : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(child: Text(labels[cat]!,
                            style: TextStyle(
                                color: sel ? Colors.white : AppColors.textSecondary,
                                fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                                fontSize: 12))),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              _NutritionalFormSection(
                calCtrl: _calCtrl, protCtrl: _protCtrl, carbsCtrl: _carbsCtrl,
                fatCtrl: _fatCtrl, fiberCtrl: _fiberCtrl, sugarCtrl: _sugarCtrl,
                allergenCtrl: _allergenCtrl, allergens: _allergens,
                onAddAllergen: _addAllergen,
                onRemoveAllergen: (a) => setState(() => _allergens.remove(a)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 50,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(14)),
                  child: ElevatedButton(
                    onPressed: (_saving || _uploading) ? null : _save,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: _saving
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Guardar cambios',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sección de información nutricional (compartida entre Add y Edit) ───────────
class _NutritionalFormSection extends StatelessWidget {
  final TextEditingController calCtrl, protCtrl, carbsCtrl,
      fatCtrl, fiberCtrl, sugarCtrl, allergenCtrl;
  final List<String> allergens;
  final VoidCallback onAddAllergen;
  final void Function(String) onRemoveAllergen;

  const _NutritionalFormSection({
    required this.calCtrl, required this.protCtrl, required this.carbsCtrl,
    required this.fatCtrl, required this.fiberCtrl, required this.sugarCtrl,
    required this.allergenCtrl, required this.allergens,
    required this.onAddAllergen, required this.onRemoveAllergen,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: ShaderMask(
            shaderCallback: (b) => AppColors.goldGradient.createShader(b),
            child: const Icon(Icons.restaurant_menu_outlined, color: Colors.white, size: 20),
          ),
          title: const Text('Información nutricional',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: const Text('Opcional — visible en el detalle del producto',
              style: TextStyle(fontSize: 11, color: AppColors.textHint)),
          children: [
            // Fila 1: calorías y proteínas
            Row(children: [
              Expanded(child: _nutriField('Calorías (kcal)', calCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _nutriField('Proteínas (g)', protCtrl)),
            ]),
            const SizedBox(height: 10),
            // Fila 2: carbohidratos y grasas
            Row(children: [
              Expanded(child: _nutriField('Carbohidratos (g)', carbsCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _nutriField('Grasas (g)', fatCtrl)),
            ]),
            const SizedBox(height: 10),
            // Fila 3: fibra y azúcar
            Row(children: [
              Expanded(child: _nutriField('Fibra (g)', fiberCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _nutriField('Azúcar (g)', sugarCtrl)),
            ]),
            const SizedBox(height: 14),
            // Alérgenos
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Alérgenos',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: allergenCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => onAddAllergen(),
                  decoration: const InputDecoration(
                    hintText: 'Ej: Gluten, Lácteos…',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAddAllergen,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 18),
                ),
              ),
            ]),
            if (allergens.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6, runSpacing: 6,
                children: allergens.map((a) => Chip(
                  label: Text(a, style: const TextStyle(fontSize: 12)),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () => onRemoveAllergen(a),
                  backgroundColor: AppColors.goldContainer,
                  labelStyle: const TextStyle(color: AppColors.goldDark),
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                )).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _nutriField(String hint, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
      decoration: InputDecoration(
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
    );
  }
}

// ── Formatter: separador de miles con punto (COP) ─────────────────────────────
class _CopInputFormatter extends TextInputFormatter {
  static String _format(int value) {
    final str = value.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buf.write('.');
      buf.write(str[i]);
      count++;
    }
    return buf.toString().split('').reversed.join();
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('.', '');
    if (digits.isEmpty) return newValue.copyWith(text: '');
    final formatted = _format(int.tryParse(digits) ?? 0);
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ── Widget reutilizable para seleccionar imagen de galería ────────────────────
class _ImagePickerWidget extends StatelessWidget {
  final File? imageFile;
  final bool uploading;
  final VoidCallback onPick;
  final String? existingUrl;

  const _ImagePickerWidget({
    required this.imageFile, required this.uploading,
    required this.onPick, this.existingUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Imagen del producto',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: uploading ? null : onPick,
          child: Container(
            height: 130, width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider, width: 1.5),
            ),
            child: uploading
                ? const Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.gold, strokeWidth: 2),
                      SizedBox(height: 8),
                      Text('Subiendo imagen...',
                          style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                    ],
                  ))
                : imageFile != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(13),
                        child: Image.file(imageFile!, fit: BoxFit.cover,
                            width: double.infinity, height: 130))
                    : existingUrl != null && existingUrl!.isNotEmpty
                        ? Stack(children: [
                            ClipRRect(borderRadius: BorderRadius.circular(13),
                              child: Image.network(existingUrl!, fit: BoxFit.cover,
                                  width: double.infinity, height: 130,
                                  errorBuilder: (_, __, ___) => _placeholder())),
                            Positioned(bottom: 8, right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: Colors.black54,
                                    borderRadius: BorderRadius.circular(8)),
                                child: const Text('Cambiar imagen',
                                    style: TextStyle(color: Colors.white, fontSize: 11)),
                              )),
                          ])
                        : _placeholder(),
          ),
        ),
      ],
    );
  }

  Widget _placeholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 36, color: AppColors.textHint),
        SizedBox(height: 8),
        Text('Toca para seleccionar de la galería',
            style: TextStyle(fontSize: 12, color: AppColors.textHint)),
      ],
    );
  }
}
