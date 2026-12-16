import 'dart:convert';
import 'dart:developer';

import 'package:customer/constant/constant.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/utils/preferences.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('cart.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY'; // ✅ Fixed: Added PRIMARY KEY
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
    CREATE TABLE cart_products (
      id $idType,
      category_id $textType,
      name $textType,
      photo $textType,
      price $textType,
      discountPrice $textType,
      vendorID $textType,
      quantity $intType,
      extras_price TEXT,
      extras TEXT,
      variant_info TEXT,
      taxSetting TEXT
    )
    ''');
    print('✅ Table cart_products created with PRIMARY KEY'); // Debugging
  }

  static const String _cartOwnerKey = 'cart_owner_user_id';

  Future<void> insertCartProduct(CartProductModel product) async {
    try {
      log('📝 Inserting product to cart: ${product.name}');
      final db = await instance.database;
      
      // Prepare data with proper serialization and non-null defaults for NOT NULL columns
      final data = product.toJson();
      data['id'] = (data['id'] ?? '').toString();
      data['category_id'] = (data['category_id'] ?? '').toString();
      data['name'] = (data['name'] ?? '').toString();
      data['photo'] = (data['photo'] ?? '').toString();
      data['price'] = (data['price'] ?? '0').toString();
      data['discountPrice'] = (data['discountPrice'] ?? '0').toString();
      data['vendorID'] = (data['vendorID'] ?? '').toString();
      data['quantity'] = product.quantity ?? 1;
      data['variant_info'] = product.variantInfo != null ? jsonEncode(product.variantInfo!.toJson()) : null;
      data['extras'] = product.extras != null ? jsonEncode(product.extras) : jsonEncode([]);
      data['taxSetting'] = product.taxSetting != null ? jsonEncode(product.taxSetting!.map((e) => e.toJson()).toList()) : jsonEncode([]);
      data['extras_price'] = product.extrasPrice ?? '0';
      
      await db.insert(
        'cart_products',
        data,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      final uid = Preferences.getString(Preferences.userId);
      if (uid.isNotEmpty) {
        await Preferences.setString(_cartOwnerKey, uid);
      }
      
      log('✅ Product added to cart successfully: ${product.id}');
    } catch (e) {
      log('❌ Error inserting product to cart: $e');
      rethrow;
    }
  }

  Future<List<CartProductModel>> fetchCartProducts() async {
    final db = await instance.database;
    final ownerId = Preferences.getString(_cartOwnerKey);
    final currentId = Preferences.getString(Preferences.userId);
    if (ownerId.isNotEmpty && currentId.isNotEmpty && ownerId != currentId) {
      cartItem.clear();
      await db.delete('cart_products');
      await Preferences.setString(_cartOwnerKey, currentId);
      return [];
    }
    final maps = await db.query('cart_products');
    return List.generate(maps.length, (i) {
      return CartProductModel.fromJson(maps[i]);
    });
  }

  Future<void> updateCartProduct(CartProductModel product) async {
    final db = await instance.database;

    final Map<String, dynamic> data = {
      'id': product.id,
      'category_id': product.categoryId,
      'name': product.name,
      'photo': product.photo,
      'price': product.price,
      'discountPrice': product.discountPrice,
      'vendorID': product.vendorID,
      'quantity': product.quantity,
      'extras_price': product.extrasPrice,
      'variant_info': jsonEncode(product.variantInfo ?? {}),
      'extras': jsonEncode(product.extras ?? []),
      'taxSetting': jsonEncode(product.taxSetting ?? []),
    };

    await db.update(
      'cart_products',
      data,
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<void> deleteCartProduct(String id) async {
    final db = await instance.database;
    await db.delete(
      'cart_products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }

  Future<void> deleteAllCartProducts() async {
    final db = await database;
    cartItem.clear();
    await db.delete('cart_products');
    await Preferences.clearKeyData(_cartOwnerKey);
  }

  /// Clear database and force recreation (useful for fixing schema issues)
  Future<void> clearAndRecreateDatabase() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'cart.db');
      
      // Close existing connection
      if (_database != null) {
        await _database!.close();
        _database = null;
      }
      
      // Delete the database file
      await deleteDatabase(path);
      log('✅ Database deleted successfully');
      
      // Reinitialize
      _database = await _initDB('cart.db');
      cartItem.clear();
      log('✅ Database recreated successfully');
    } catch (e) {
      log('❌ Error recreating database: $e');
      rethrow;
    }
  }
}
