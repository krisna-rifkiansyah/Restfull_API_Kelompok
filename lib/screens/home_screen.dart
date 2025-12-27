import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';
import '../helpers/pdf_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Panggil data saat aplikasi pertama kali dibuka
  @override
  void initState() {
    super.initState();
    // Microtask agar tidak error saat build belum selesai
    Future.microtask(() =>
        Provider.of<TransactionProvider>(context, listen: false)
            .getAllTransactions());
  }

  // Fungsi helper format rupiah
  String formatRupiah(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  // Fungsi Menampilkan Dialog Tambah Data
  void _showFormDialog(BuildContext context, {TransactionModel? transaction}) {
    // Jika 'transaction' ada isinya, berarti mode EDIT. Jika null, mode TAMBAH.
    final isEdit = transaction != null;
    
    final titleController = TextEditingController(text: isEdit ? transaction.title : '');
    final amountController = TextEditingController(text: isEdit ? transaction.amount.toString() : '');
    String type = isEdit ? transaction.type : 'EXPENSE';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(isEdit ? "Edit Transaksi" : "Tambah Transaksi"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: "Judul")),
              TextField(controller: amountController, decoration: const InputDecoration(labelText: "Nominal"), keyboardType: TextInputType.number),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: "EXPENSE", child: Text("Pengeluaran")),
                  DropdownMenuItem(value: "INCOME", child: Text("Pemasukan")),
                ],
                onChanged: (value) => type = value!,
              )
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
            ElevatedButton(
              onPressed: () {
                if (titleController.text.isEmpty || amountController.text.isEmpty) return;

                final data = TransactionModel(
                  id: isEdit ? transaction.id : '', // ID lama jika edit
                  title: titleController.text,
                  amount: double.parse(amountController.text),
                  type: type,
                  date: isEdit ? transaction.date : DateTime.now(), // Tanggal lama jika edit
                );

                if (isEdit) {
                  // Panggil fungsi UPDATE
                  Provider.of<TransactionProvider>(context, listen: false)
                      .updateTransaction(transaction.id, data);
                } else {
                  // Panggil fungsi CREATE
                  Provider.of<TransactionProvider>(context, listen: false)
                      .addTransaction(data);
                }
                Navigator.pop(context);
              },
              child: const Text("Simpan"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Expense Tracker"),
        actions: [
          // Tombol Print PDF
          Consumer<TransactionProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: const Icon(Icons.print),
                onPressed: () {
                  if (provider.transactions.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Tidak ada data untuk dicetak")),
                    );
                  } else {
                    // Panggil fungsi Helper
                    PdfHelper.generateAndPrint(provider.transactions);
                  }
                },
              );
            },
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              // --- KOTAK DASHBOARD SALDO ---
              Card(
                margin: const EdgeInsets.all(16),
                color: Colors.blueAccent,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text("Sisa Saldo", style: TextStyle(color: Colors.white)),
                      Text(formatRupiah(provider.totalBalance),
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Masuk: ${formatRupiah(provider.totalIncome)}", style: const TextStyle(color: Colors.white70)),
                          Text("Keluar: ${formatRupiah(provider.totalExpense)}", style: const TextStyle(color: Colors.white70)),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              
              // --- LIST TRANSAKSI ---
              Expanded(
                child: provider.transactions.isEmpty
                    ? const Center(child: Text("Belum ada data"))
                    : ListView.builder(
                        itemCount: provider.transactions.length,
                        itemBuilder: (context, index) {
                          final item = provider.transactions[index];
                          final isExpense = item.type == 'EXPENSE';

                          return Dismissible(
                            key: Key(item.id),
                            // ... kode background dismissible tetap sama ...
                            onDismissed: (direction) {
                              provider.deleteTransaction(item.id);
                            },
                            child: ListTile(
                              // --- UPDATE LOGIC: Klik item untuk EDIT ---
                              onTap: () => _showFormDialog(context, transaction: item),
                              
                              leading: CircleAvatar(
                                backgroundColor: isExpense ? Colors.red[100] : Colors.green[100],
                                child: Icon(isExpense ? Icons.arrow_downward : Icons.arrow_upward,
                                    color: isExpense ? Colors.red : Colors.green),
                              ),
                              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(DateFormat('dd MMM yyyy').format(item.date)),
                              trailing: Text(formatRupiah(item.amount),
                                  style: TextStyle(color: isExpense ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        // Panggil dialog tanpa parameter untuk mode TAMBAH
        onPressed: () => _showFormDialog(context), 
        child: const Icon(Icons.add),
      ),
    );
  }
}