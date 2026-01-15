// lib/screens/item_creation_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BagTypeManager {
  static final CollectionReference _bagTypesRef =
      FirebaseFirestore.instance.collection('bag_types');

  static Stream<List<BagType>> streamBagTypes() {
    return _bagTypesRef.orderBy('weightKg').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => BagType.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList());
  }

  static Future<void> addBagType(BagType bag) async {
    await _bagTypesRef.doc(bag.id).set(bag.toMap());
  }

  static Future<void> updateBagType(BagType bag) async {
    await _bagTypesRef.doc(bag.id).update(bag.toMap());
  }

  static Future<void> deleteBagType(String id) async {
    await _bagTypesRef.doc(id).delete();
  }
}

class BagType {
  final String id;
  final String name;        // e.g., "Jumbo Sack"
  final int weightKg;
  final double volumeM3;
  final bool isActive;

  BagType({
    required this.id,
    required this.name,
    required this.weightKg,
    required this.volumeM3,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'weightKg': weightKg,
        'volumeM3': volumeM3,
        'isActive': isActive,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory BagType.fromMap(String id, Map<String, dynamic> map) {
    return BagType(
      id: id,
      name: map['name'] ?? 'Unknown',
      weightKg: map['weightKg'] ?? 20,
      volumeM3: (map['volumeM3'] ?? 0.06).toDouble(),
      isActive: map['isActive'] ?? true,
    );
  }

  BagType copyWith({
    String? name,
    int? weightKg,
    double? volumeM3,
    bool? isActive,
  }) {
    return BagType(
      id: id,
      name: name ?? this.name,
      weightKg: weightKg ?? this.weightKg,
      volumeM3: volumeM3 ?? this.volumeM3,
      isActive: isActive ?? this.isActive,
    );
  }
}

class ItemCreationScreen extends StatefulWidget {
  const ItemCreationScreen({Key? key}) : super(key: key);

  @override
  State<ItemCreationScreen> createState() => _ItemCreationScreenState();
}

class _ItemCreationScreenState extends State<ItemCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController();
  final _volumeController = TextEditingController();

  bool _isSaving = false;

  void _showAddEditDialog({BagType? existing}) async {
    if (existing != null) {
      _nameController.text = existing.name;
      _weightController.text = existing.weightKg.toString();
      _volumeController.text = existing.volumeM3.toStringAsFixed(3);
    } else {
      _nameController.clear();
      _weightController.clear();
      _volumeController.text = "0.060";
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? "Add New Bag Type" : "Edit Bag Type"),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: "Bag Name (e.g., Jumbo Sack)"),
                  validator: (v) => v!.trim().isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _weightController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Weight (kg)"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _volumeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: "Volume (m³)"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: Text(existing == null ? "Add" : "Update"),
          ),
        ],
      ),
    );

    if (result == true) {
      setState(() => _isSaving = true);
      try {
        final bag = BagType(
          id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text.trim(),
          weightKg: int.parse(_weightController.text),
          volumeM3: double.parse(_volumeController.text),
        );

        if (existing == null) {
          await BagTypeManager.addBagType(bag);
        } else {
          await BagTypeManager.updateBagType(bag);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Bag type saved!"), backgroundColor: Colors.green),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      } finally {
        setState(() => _isSaving = false);
      }
    }
  }

  void _deleteBagType(BagType bag) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Bag Type?"),
        content: Text("Remove ${bag.name} (${bag.weightKg}kg) permanently?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await BagTypeManager.deleteBagType(bag.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${bag.name} deleted"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Bag Types"),
        backgroundColor: const Color(0xFF1A5F3A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: const Color(0xFF1A5F3A),
        icon: const Icon(Icons.add_box),
        label: const Text("Add New Type"),
      ),
      body: StreamBuilder<List<BagType>>(
        stream: BagTypeManager.streamBagTypes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final bagTypes = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bagTypes.length,
            itemBuilder: (context, index) {
              final bag = bagTypes[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF1A5F3A),
                    child: Text("${bag.weightKg}", style: const TextStyle(color: Colors.white)),
                  ),
                  title: Text(bag.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${bag.weightKg} kg • ${bag.volumeM3.toStringAsFixed(3)} m³"),
                  trailing: PopupMenuButton(
                    onSelected: (value) {
                      if (value == "edit") _showAddEditDialog(existing: bag);
                      if (value == "delete") _deleteBagType(bag);
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: "edit", child: Text("Edit")),
                      const PopupMenuItem(value: "delete", child: Text("Delete", style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}