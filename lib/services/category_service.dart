import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/category.dart';

class CategoryService {
  final _col = FirebaseFirestore.instance.collection(Col.categories);

  Stream<List<Category>> watchAll() => _col
      .orderBy('sortOrder')
      .snapshots()
      .map((s) => s.docs.map(Category.fromDoc).toList());

  Future<void> create(Category c) => _col.add(c.toMap());

  Future<void> update(Category c) => _col.doc(c.id).update(c.toMap());

  Future<void> delete(String id) => _col.doc(id).delete();
}