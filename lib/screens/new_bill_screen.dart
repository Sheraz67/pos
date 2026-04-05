import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class NewBillScreen extends StatefulWidget {
  final Bill? linkedBill;
  final Bill? editBill;

  const NewBillScreen({super.key, this.linkedBill, this.editBill});

  bool get isEditMode => editBill != null;

  @override
  State<NewBillScreen> createState() => _NewBillScreenState();
}

class _NewBillScreenState extends State<NewBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _invoiceNoController = TextEditingController();
  final _splNoController = TextEditingController();
  final _priceController = TextEditingController();
  final _qtyController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  List<Item> _allItems = [];
  List<Item> _searchResults = [];
  bool _showSearchResults = false;
  Item? _selectedItem;

  @override
  void initState() {
    super.initState();
    _allItems = DatabaseService.getAllItems();
    if (widget.isEditMode) {
      final bill = widget.editBill!;
      _selectedDate = bill.date;
      _nameController.text = bill.customerName;
      if (bill.items.isNotEmpty) {
        final item = bill.items.first;
        _invoiceNoController.text = item.itemId;
        _splNoController.text = item.unit;
        _priceController.text = item.price.toStringAsFixed(0);
        _qtyController.text = item.quantity.toStringAsFixed(0);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _invoiceNoController.dispose();
    _splNoController.dispose();
    _priceController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
      });
      return;
    }
    final lowerQuery = query.toLowerCase();
    setState(() {
      _searchResults = _allItems
          .where((item) =>
              item.name.toLowerCase().contains(lowerQuery) ||
              item.invoiceNo.toLowerCase().contains(lowerQuery) ||
              item.splNo.toLowerCase().contains(lowerQuery))
          .toList();
      _showSearchResults = _searchResults.isNotEmpty;
    });
  }

  void _selectProduct(Item item) {
    setState(() {
      _selectedItem = item;
      _searchController.text = item.name;
      _nameController.text = item.name;
      _invoiceNoController.text = item.invoiceNo;
      _splNoController.text = item.splNo;
      _showSearchResults = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveSale() async {
    if (!_formKey.currentState!.validate()) return;

    final price = double.parse(_priceController.text.trim());
    final qty = double.parse(_qtyController.text.trim());
    final total = price * qty;
    final uuid = const Uuid();

    final billItem = BillItem(
      id: uuid.v4(),
      itemId: _invoiceNoController.text.trim(),
      itemName: _nameController.text.trim(),
      unit: _splNoController.text.trim(),
      quantity: qty,
      price: price,
      amount: total,
    );

    if (widget.isEditMode) {
      final existingBill = widget.editBill!;
      final updatedBill = Bill(
        id: existingBill.id,
        customerName: _nameController.text.trim(),
        date: _selectedDate,
        items: [billItem],
        subtotal: total,
        discount: 0,
        total: total,
        received: total,
        remaining: 0,
        status: 'paid',
      );
      await DatabaseService.saveBill(updatedBill);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sale updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, updatedBill);
      }
    } else {
      final name = _nameController.text.trim();
      final splNo = _splNoController.text.trim();

      // Check if sale with same name and SPL No already exists
      final allBills = DatabaseService.getAllBills();
      final existing = allBills.where((b) {
        if (b.items.isEmpty) return false;
        final item = b.items.first;
        return b.customerName == name && item.unit == splNo;
      });

      bool isUpdate = false;

      if (existing.isNotEmpty) {
        // Update existing sale — add qty, keep latest price
        final existingBill = existing.first;
        final existingItem = existingBill.items.first;
        final newQty = existingItem.quantity + qty;
        final newTotal = newQty * price;

        final updatedItem = BillItem(
          id: existingItem.id,
          itemId: _invoiceNoController.text.trim(),
          itemName: name,
          unit: splNo,
          quantity: newQty,
          price: price,
          amount: newTotal,
        );

        final updatedBill = Bill(
          id: existingBill.id,
          customerName: name,
          date: _selectedDate,
          items: [updatedItem],
          subtotal: newTotal,
          discount: 0,
          total: newTotal,
          received: newTotal,
          remaining: 0,
          status: 'paid',
        );
        await DatabaseService.saveBill(updatedBill);
        isUpdate = true;
      } else {
        final bill = Bill(
          id: uuid.v4(),
          customerName: name,
          date: _selectedDate,
          items: [billItem],
          subtotal: total,
          discount: 0,
          total: total,
          received: total,
          remaining: 0,
          status: 'paid',
        );
        await DatabaseService.saveBill(bill);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isUpdate
                ? 'Sale quantity updated successfully'
                : 'Sale added successfully'),
            backgroundColor: Colors.green,
          ),
        );
        // Clear form for next entry
        setState(() {
          _searchController.clear();
          _nameController.clear();
          _invoiceNoController.clear();
          _splNoController.clear();
          _priceController.clear();
          _qtyController.clear();
          _selectedDate = DateTime.now();
          _selectedItem = null;
          _searchResults = [];
          _showSearchResults = false;
          _allItems = DatabaseService.getAllItems();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          widget.isEditMode ? 'Edit Sale' : 'Add Sale',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1a3a6e),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Search from stock
                TextField(
                  controller: _searchController,
                  onChanged: _onSearch,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Search Product from Stock',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _onSearch('');
                              setState(() {
                                _selectedItem = null;
                                _nameController.clear();
                                _invoiceNoController.clear();
                                _splNoController.clear();
                              });
                            },
                          )
                        : null,
                  ),
                ),
                if (_showSearchResults)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _searchResults[index];
                        return ListTile(
                          dense: true,
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Invoice: ${item.invoiceNo}  |  SPL: ${item.splNo}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                          trailing: Text(
                            'Price: ${item.price.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () => _selectProduct(item),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 15),
                // Date picker
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.grey),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('dd/MM/yyyy').format(_selectedDate),
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                        const Text(
                          'Date',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                // Name (auto-filled)
                TextFormField(
                  controller: _nameController,
                  readOnly: _selectedItem != null,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Name',
                    prefixIcon: const Icon(Icons.inventory_2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                // Invoice No (auto-filled)
                TextFormField(
                  controller: _invoiceNoController,
                  readOnly: _selectedItem != null,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Invoice No',
                    prefixIcon: const Icon(Icons.receipt),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter invoice number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                // SPL No (auto-filled)
                TextFormField(
                  controller: _splNoController,
                  readOnly: _selectedItem != null,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'SPL No',
                    prefixIcon: const Icon(Icons.tag),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter SPL number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                // Price
                TextFormField(
                  controller: _priceController,
                  style: const TextStyle(fontSize: 16),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Price',
                    prefixIcon: const Icon(Icons.attach_money),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter price';
                    }
                    if (double.tryParse(value.trim()) == null) {
                      return 'Please enter a valid price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                // Qty
                TextFormField(
                  controller: _qtyController,
                  style: const TextStyle(fontSize: 16),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Qty',
                    prefixIcon: const Icon(Icons.numbers),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter quantity';
                    }
                    if (double.tryParse(value.trim()) == null) {
                      return 'Please enter a valid quantity';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                // Save button
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: _saveSale,
                    icon: const Icon(Icons.save, size: 28),
                    label: Text(
                      widget.isEditMode ? 'Update' : 'Save',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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

// Data class for bill item row (kept for compatibility)
class BillItemData {
  final String id;
  String? itemId;
  String? itemName;
  String? unit;
  double quantity;
  double price;
  double amount;

  BillItemData({
    required this.id,
    this.itemId,
    this.itemName,
    this.unit,
    this.quantity = 1,
    this.price = 0,
    this.amount = 0,
  });
}
