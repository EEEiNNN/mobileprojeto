import 'package:flutter/material.dart';
import 'package:projetointegrador/screens/checkout_screen.dart'; // Importa a nova tela
import '../services/api_service.dart';

class CartScreen extends StatefulWidget {
  final int userId;
  const CartScreen({Key? key, required this.userId}) : super(key: key);

  @override
  _CartScreenState createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final ApiService _apiService = ApiService();
  late Future<Map<String, dynamic>> _cartFuture;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  void _loadCart() {
    setState(() {
      _cartFuture = _apiService.getCart(widget.userId);
    });
  }

  void _removeItem(dynamic item) async {
    try {
      await _apiService.removeFromCart(widget.userId, int.parse(item['id'].toString()));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produto removido com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
      _loadCart();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao remover produto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- NOVA FUNÇÃO PARA NAVEGAR PARA O CHECKOUT ---
  void _goToCheckout(double total) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CheckoutScreen(
          userId: widget.userId,
          total: total,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Carrinho'),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _cartFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.black));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Erro ao carregar o carrinho:\n${snapshot.error}", textAlign: TextAlign.center));
          }
          if (!snapshot.hasData || (snapshot.data!['items'] as List).isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.remove_shopping_cart_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text("Seu carrinho está vazio.", style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          final cartData = snapshot.data!;
          final items = cartData['items'] as List;
          final total = double.tryParse(cartData['total'].toString()) ?? 0.0;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final String imagePath = item['imagem'] ?? '';
                    String imageUrl;
                    if (imagePath.startsWith('http')) {
                      imageUrl = imagePath;
                    } else {
                      imageUrl = '${ApiService.imagesBaseUrl}/$imagePath';
                    }

                    return Dismissible(
                      key: Key(item['id'].toString()),
                      direction: DismissDirection.endToStart,
                      onDismissed: (direction) {
                        _removeItem(item);
                      },
                      background: Container(
                        color: Colors.red,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.centerRight,
                        child: const Icon(Icons.delete_outline, color: Colors.white),
                      ),
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: ListTile(
                            leading: SizedBox(
                              width: 60,
                              height: 60,
                              child: Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported)),
                            ),
                            title: Text(item['nome'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("Quantidade: ${item['quantidade']}"),
                            trailing: Text("R\$ ${item['subtotal']}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Total:", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text("R\$ ${total.toStringAsFixed(2)}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        // --- AÇÃO DO BOTÃO ATUALIZADA ---
                        onPressed: () => _goToCheckout(total),
                        child: const Text("Finalizar Compra"),
                      ),
                    ),
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }
}

