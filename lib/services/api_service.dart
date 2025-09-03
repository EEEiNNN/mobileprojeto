import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class ApiService {
  static const String _ip = "10.10.142.5";
  static const String _baseUrl = "http://$_ip/php/php/projeto/api";

  static const String imagesBaseUrl = "http://$_ip/php/php/projeto";

  Future<http.Response> login(String email, String password) async {
    return await http.post(
      Uri.parse('$_baseUrl/login.php'),
      body: {'email': email, 'senha': password,},
    ).timeout(const Duration(seconds: 10));
  }

  Future<List<dynamic>> getProducts() async {
    final response = await http.get(Uri.parse('$_baseUrl/produtos.php')).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'success') {
        return data['products'];
      } else {
        throw Exception('API de produtos retornou um erro: ${data['message']}');
      }
    } else {
      throw Exception('Falha ao conectar com o servidor (Código: ${response.statusCode}). Resposta: ${response.body}');
    }
  }

  Future<void> placeOrder(int userId, double total, Map<String, String> address) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/finalizar_pedido.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'user_id': userId,
        'total': total,
        'address': address,
      }),
    ).timeout(const Duration(seconds: 15));

    final data = json.decode(response.body);
    if (response.statusCode != 200 || data['status'] != 'success') {
      throw Exception(data['message'] ?? 'Erro desconhecido ao finalizar o pedido.');
    }
  }

  // --- NOVO MÉTODO PARA BUSCAR O PAYLOAD DO PIX ---
  Future<String> getPixPayload({required double total}) async {
    final response = await http.get(Uri.parse('$_baseUrl/gerar_pix.php?total=$total'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'success' && data['payload'] != null) {
        return data['payload'];
      } else {
        throw Exception('API do PIX retornou um erro: ${data['message']}');
      }
    } else {
      throw Exception('Falha ao conectar com a API do PIX (Código: ${response.statusCode})');
    }
  }

  // Manter os outros métodos...
  Future<Map<String, dynamic>> getCart(int userId) async {
    final response = await http.get(Uri.parse('$_baseUrl/carrinho.php?user_id=$userId')).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final data = json.decode(response.body);
      throw Exception('Falha ao buscar carrinho: ${data['message'] ?? 'Erro desconhecido'}');
    }
  }

  Future<void> removeFromCart(int userId, int productId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/carrinho.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'user_id': userId, 'product_id': productId}),
    ).timeout(const Duration(seconds: 10));

    final data = json.decode(response.body);
    if (response.statusCode != 200 || data['status'] != 'success') {
      throw Exception('Falha ao remover do carrinho: ${data['message'] ?? 'Erro desconhecido'}');
    }
  }

  Future<void> addToCart(int userId, int productId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/carrinho.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({ 'user_id': userId, 'product_id': productId }),
    ).timeout(const Duration(seconds: 10));

    final data = json.decode(response.body);
    if (response.statusCode != 200 || data['status'] != 'success') {
      throw Exception('Falha ao adicionar ao carrinho: ${data['message'] ?? 'Erro desconhecido'}');
    }
  }

  Future<Map<String, dynamic>> getProductDetails(int productId) async {
    final response = await http.get(Uri.parse('$_baseUrl/produto_detalhe.php?id=$productId')).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == 'success') {
        return data['product'];
      } else {
        throw Exception('API de detalhes retornou um erro: ${data['message']}');
      }
    } else {
      throw Exception('Falha ao carregar detalhes do produto. Resposta do servidor: ${response.body}');
    }
  }
}