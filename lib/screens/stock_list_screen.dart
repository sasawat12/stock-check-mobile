import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:stock_check_mobile/models/stock_models.dart';
import 'package:stock_check_mobile/services/api_service.dart';

class StockListScreen extends StatefulWidget {
  final ApiService apiService;
  final UserSession session;
  final VoidCallback onLogout;
  final VoidCallback? onOpenHistory;

  const StockListScreen({
    super.key,
    required this.apiService,
    required this.session,
    required this.onLogout,
    this.onOpenHistory,
  });

  @override
  State<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends State<StockListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Product> _products = [];
  bool _isLoading = true;
  bool _lowStockOnly = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadProducts);
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await widget.apiService.getProducts(
        search: _searchController.text,
        lowStockOnly: _lowStockOnly,
      );
      if (!mounted) return;
      setState(() {
        _products = items;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        widget.onLogout();
        return;
      }
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openMovementDialog(Product product, String movementType) async {
    final messenger = ScaffoldMessenger.of(context);
    final resultMessage = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _MovementDialog(
        apiService: widget.apiService,
        product: product,
        movementType: movementType,
        onUnauthorized: widget.onLogout,
      ),
    );

    if (resultMessage != null && mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(resultMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowStockCount = _products.where((p) => p.isLowStock).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'รายการสต็อกสินค้า',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'ผู้ใช้: ${widget.session.username} (${widget.session.role})',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (widget.onOpenHistory != null)
            IconButton(
              onPressed: widget.onOpenHistory,
              tooltip: 'ประวัติรับเข้า-เบิกออก',
              icon: const Icon(Icons.history),
            ),
          IconButton(
            onPressed: _loadProducts,
            tooltip: 'รีเฟรชข้อมูล',
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: widget.onLogout,
            tooltip: 'ออกจากระบบ',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  onSubmitted: (_) => _loadProducts(),
                  decoration: InputDecoration(
                    hintText: 'ค้นหารหัส SKU หรือชื่อสินค้า...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _loadProducts();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilterChip(
                      selected: _lowStockOnly,
                      avatar: Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: _lowStockOnly
                            ? Colors.red.shade900
                            : Colors.orange.shade800,
                      ),
                      label: const Text('เฉพาะของใกล้หมด'),
                      selectedColor: Colors.red.shade100,
                      onSelected: (selected) {
                        setState(() {
                          _lowStockOnly = selected;
                        });
                        _loadProducts();
                      },
                    ),
                    const Spacer(),
                    Text(
                      'แสดง ${_products.length} รายการ (ใกล้หมด $lowStockCount)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: Colors.red.shade400),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade700),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadProducts,
                icon: const Icon(Icons.refresh),
                label: const Text('ลองใหม่อีกครั้ง'),
              ),
            ],
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadProducts,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Icon(Icons.inbox_outlined, size: 56, color: Colors.grey),
            SizedBox(height: 12),
            Center(child: Text('ไม่พบรายการสินค้าตามเงื่อนไขที่ค้นหา')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return _buildProductCard(product);
        },
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final isLow = product.isLowStock;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isLow ? Colors.red.shade300 : Colors.grey.shade300,
          width: isLow ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    product.sku,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey.shade800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    product.categoryName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isLow ? Colors.red.shade100 : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isLow
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        size: 14,
                        color: isLow
                            ? Colors.red.shade800
                            : Colors.green.shade800,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isLow ? 'ใกล้หมด!' : 'ปกติ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isLow
                              ? Colors.red.shade800
                              : Colors.green.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'คงเหลือ: ',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                Text(
                  '${product.quantity} ${product.unit}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isLow ? Colors.red.shade700 : Colors.teal.shade800,
                  ),
                ),
                const Spacer(),
                Text(
                  'เกณฑ์ขั้นต่ำ: ${product.minStock} ${product.unit}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _openMovementDialog(product, 'IN'),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('รับเข้า (IN)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openMovementDialog(product, 'OUT'),
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                    label: const Text('เบิกออก (OUT)'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MovementDialog extends StatefulWidget {
  final ApiService apiService;
  final Product product;
  final String movementType;
  final VoidCallback onUnauthorized;

  const _MovementDialog({
    required this.apiService,
    required this.product,
    required this.movementType,
    required this.onUnauthorized,
  });

  @override
  State<_MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends State<_MovementDialog> {
  final _qtyController = TextEditingController(text: '1');
  final _noteController = TextEditingController();

  bool _submitting = false;
  String? _dialogError;

  bool get _isInbound => widget.movementType == 'IN';

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final qty = int.tryParse(_qtyController.text.trim());
    if (qty == null || qty <= 0) {
      setState(() {
        _dialogError = 'กรุณาระบุจำนวนเป็นตัวเลขจำนวนเต็มมากกว่า 0';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _dialogError = null;
    });

    try {
      final message = await widget.apiService.createMovement(
        productId: widget.product.id,
        movementType: widget.movementType,
        quantity: qty,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(message);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        Navigator.of(context).pop();
        widget.onUnauthorized();
        return;
      }
      setState(() {
        _dialogError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dialogError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isInbound ? 'รับสินค้าเข้าคลัง (IN)' : 'เบิกสินค้าออกจากคลัง (OUT)',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.product.sku} — ${widget.product.name}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'คงเหลือปัจจุบัน: ${widget.product.quantity} ${widget.product.unit}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const SizedBox(height: 16),
            if (_dialogError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _dialogError!,
                  style: TextStyle(color: Colors.red.shade800, fontSize: 13),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'จำนวน (${widget.product.unit})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'หมายเหตุ (ไม่บังคับ)',
                hintText: _isInbound
                    ? 'เช่น รับของผ่านแอปมือถือ'
                    : 'เช่น เบิกใช้งานหน้างาน',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isInbound ? 'ยืนยันรับเข้า' : 'ยืนยันเบิกออก'),
        ),
      ],
    );
  }
}