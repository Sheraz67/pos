import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/item.dart';
import '../services/database_service.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _splNoController = TextEditingController();
  final _invoiceNoController = TextEditingController();
  final _nameController = TextEditingController();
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
  }

  @override
  void dispose() {
    _searchController.dispose();
    _splNoController.dispose();
    _invoiceNoController.dispose();
    _nameController.dispose();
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
          .where((item) => item.name.toLowerCase().contains(lowerQuery))
          .toList();
      _showSearchResults = _searchResults.isNotEmpty;
    });
  }

  void _selectProduct(Item item) {
    setState(() {
      _selectedItem = item;
      _searchController.text = item.name;
      _nameController.text = item.name;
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

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final splNo = _splNoController.text.trim();
    final newQty = double.parse(_qtyController.text.trim());

    // Check if product with same name and SPL No already exists
    final existing = _allItems.where(
      (item) => item.name == name && item.splNo == splNo,
    );

    if (existing.isNotEmpty) {
      // Update existing product's quantity
      final existingItem = existing.first;
      existingItem.qty += newQty;
      existingItem.date = _selectedDate;
      existingItem.invoiceNo = _invoiceNoController.text.trim();
      existingItem.price = double.parse(_priceController.text.trim());
      await DatabaseService.saveItem(existingItem);
    } else {
      // Create new product
      final id = const Uuid().v4();
      final item = Item(
        id: id,
        splNo: splNo,
        date: _selectedDate,
        invoiceNo: _invoiceNoController.text.trim(),
        name: name,
        price: double.parse(_priceController.text.trim()),
        qty: newQty,
      );
      await DatabaseService.saveItem(item);
    }

    final isUpdate = existing.isNotEmpty;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isUpdate
              ? 'Product quantity updated successfully'
              : 'Product added successfully'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Add Product',
          style: TextStyle(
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
                            'SPL: ${item.splNo}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
                // Name (auto-filled from search)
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
                      return 'Please enter product name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                // Invoice No
                TextFormField(
                  controller: _invoiceNoController,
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
                // SPL No (auto-filled from search)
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
                // Quantity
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
                    onPressed: _saveProduct,
                    icon: const Icon(Icons.save, size: 28),
                    label: const Text(
                      'Save',
                      style: TextStyle(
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
