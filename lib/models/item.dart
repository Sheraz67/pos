import 'package:hive/hive.dart';

class Item extends HiveObject {
  String id;
  String splNo;
  DateTime date;
  String invoiceNo;
  String name;
  double price;
  double qty;

  Item({
    required this.id,
    required this.splNo,
    required this.date,
    required this.invoiceNo,
    required this.name,
    required this.price,
    required this.qty,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'splNo': splNo,
      'date': date.toIso8601String(),
      'invoiceNo': invoiceNo,
      'name': name,
      'price': price,
      'qty': qty,
    };
  }

  factory Item.fromMap(Map<String, dynamic> map) {
    return Item(
      id: map['id'],
      splNo: map['splNo'] ?? '',
      date: DateTime.parse(map['date']),
      invoiceNo: map['invoiceNo'],
      name: map['name'],
      price: (map['price'] as num).toDouble(),
      qty: (map['qty'] as num).toDouble(),
    );
  }
}

class ItemAdapter extends TypeAdapter<Item> {
  @override
  final int typeId = 0;

  @override
  Item read(BinaryReader reader) {
    final map = reader.readMap().cast<String, dynamic>();
    return Item.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Item obj) {
    writer.writeMap(obj.toMap());
  }
}
