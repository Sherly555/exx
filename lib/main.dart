import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductListWithEdit extends StatefulWidget {
  const ProductListWithEdit({super.key});
  @override
  State<ProductListWithEdit> createState() => _ProductListWithEditState();
}

class _ProductListWithEditState extends State<ProductListWithEdit> {
  // Show edit dialog with prefilled values
  Future<void> _showEditDialog(BuildContext ctx, QueryDocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final nameCtrl = TextEditingController(text: data['name']?.toString() ?? '');
    final qtyCtrl = TextEditingController(text: (data['quantity'] ?? '').toString());
    final priceCtrl = TextEditingController(text: (data['price'] ?? '').toString()); // or category

    final _formKey = GlobalKey<FormState>();
    bool loading = false;

    await showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Product'),
            content: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter name' : null,
                    ),
                    TextFormField(
                      controller: qtyCtrl,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter quantity';
                        return int.tryParse(v) == null ? 'Enter valid integer' : null;
                      },
                    ),
                    TextFormField(
                      controller: priceCtrl,
                      decoration: const InputDecoration(labelText: 'Price'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter price';
                        return double.tryParse(v) == null ? 'Enter valid number' : null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: loading ? null : () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (!_formKey.currentState!.validate()) return;
                        setState(() => loading = true);
                        try {
                          final docRef = FirebaseFirestore.instance.collection('products').doc(doc.id);
                          final updated = {
                            'name': nameCtrl.text.trim(),
                            'quantity': int.parse(qtyCtrl.text.trim()),
                            'price': double.parse(priceCtrl.text.trim()), // or 'category'
                          };
                          await docRef.update(updated);
                          Navigator.of(dialogCtx).pop(); // close dialog on success
                        } on FirebaseException catch (e) {
                          // show error
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Update failed: ${e.message}')),
                          );
                        } finally {
                          setState(() => loading = false);
                        }
                      },
                child: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Update'),
              ),
            ],
          );
        });
      },
    );

    // dispose controllers to avoid leaks
    nameCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance.collection('products').orderBy('name').snapshots();
    return Scaffold(
      appBar: AppBar(title: const Text('Products (Edit Demo)')),
      body: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) return const Center(child: Text('No products found'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;
              return ListTile(
                title: Text(data['name']?.toString() ?? ''),
                subtitle: Text('Qty: ${data['quantity'] ?? ''}  Price: ${data['price'] ?? ''}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showEditDialog(context, d),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Confirm delete'),
                          content: const Text('Delete this product?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(_, false), child: const Text('No')),
                            ElevatedButton(onPressed: () => Navigator.pop(_, true), child: const Text('Yes')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        try {
                          await FirebaseFirestore.instance.collection('products').doc(d.id).delete();
                        } on FirebaseException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: ${e.message}')));
                        }
                      }
                    },
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
