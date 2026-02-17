import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:probafluttersam1/presentation/screens/basket.dart';
import 'package:probafluttersam1/presentation/screens/wishlist.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import '../app_roter.dart';
import 'dart:io';
import 'dart:async';

class Product {
  final int id;
  final String name;
  final double price;
  final int count;
  bool isWish;
  bool isBuckaet;
  int countInBucket;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.count,
    this.isWish = false,
    this.isBuckaet = false,
    required this.countInBucket
  });
}

class ProductcScreen extends StatefulWidget {
  const ProductcScreen({super.key});
  @override
  State<ProductcScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductcScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> products = [];
  List<dynamic> filterProducts = [];
  final _searchController = TextEditingController();
  bool isLoading = true;
  Timer? _searchDebounceTimer;  
  final Map<int, Timer> _saveTimers = {};

  @override
  void initState() {
    super.initState();
    _loadProducts();

    _searchController.addListener(() {
      _searchDebounceTimer?.cancel();
      _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) {
          _filterProducts(_searchController.text);
        }
      });
    });
  }

  Future<bool> _checkInter() async {
    try {
      await InternetAddress.lookup('google.com');
      return false;
    }
    catch (e) {
      if (mounted) _showMessage('Нет подключения к интернету');
      return true;
    }
  }

  void _showMessage(String msg){
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
  
  Future<void> _loadProducts() async {
    try {
      final inter = await _checkInter();
      if (inter){
        return;
      }

      final userId = supabase.auth.currentUser?.id;

      final productsList = await supabase.from('Products').select();
      final wishList = await supabase.from('WishList').select('product_id').eq('user_id', userId.toString());
      final bucketList = await supabase.from('BucketShop').select('product_id, count').eq('user_id', userId.toString());

      final wishListIds = (wishList as List).map((item) => item['product_id'] as int).toSet();

      final bucketMap = {
        for (var item in bucketList) item['product_id']: item['count']
      };

      final fList = (productsList as List).map((item) {
        return Product(id: item['id'], name: item['Name'], price: (item['Price'] as num).toDouble(), count: item['Count'], isWish: wishListIds.contains(item['id']), isBuckaet: bucketMap.containsKey(item['id']), countInBucket: bucketMap[item['id']] ?? 0);
      }).toList();

      setState(() {
        products = fList;
        filterProducts = List.from(products);
        isLoading = false;
      });
    } catch (e) {
      _showMessage('Ошибка при загрузке: $e');
    }
  }

  Future<void> _logout() async {
    final inter = await _checkInter();
    if (inter){
      return;
    }

    await supabase.auth.signOut();
    Navigator.pushNamedAndRemoveUntil(context, AppRouter.login, (route) => false);
  }

  void _filterProducts(String search) {
    if (!mounted) return;
    
    setState(() {
      if (search.isEmpty) {
        filterProducts = List.from(products);
      } else {
        final searchText = search.toLowerCase();
        filterProducts = products.where((product) {
          final productName = product.name?.toLowerCase() ?? '';
          return productName.contains(searchText);
        }).toList();
      }
    });
  }

  Future<void> _toggleWish(Product product) async {
    if (!mounted) return;
    final inter = await _checkInter();
    if (inter) return;

    final wasWish = product.isWish;
    setState(() {
      product.isWish = !product.isWish;
    });

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      if (!wasWish) {
        await supabase.from('WishList').insert({'user_id': userId, 'product_id': product.id});
      } 
      else {
        await supabase.from('WishList').delete().eq('user_id', userId.toString()).eq('product_id', product.id);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          product.isWish = wasWish;
        });
      }
    }
  }

  Future<void> _toggleBucket(Product product) async {
    if (!mounted) return;
    final inter = await _checkInter();
    if (inter) return;

    final wasInBucket = product.isBuckaet;
    final oldCount = product.countInBucket;
    
    setState(() {
      product.isBuckaet = !product.isBuckaet;
      product.countInBucket = product.isBuckaet ? 1 : 0;
    });

    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      if (!wasInBucket) {
        await supabase.from('BucketShop').insert({'user_id': userId, 'product_id': product.id, 'count': 1});
      } 
      else {
        await supabase.from('BucketShop').delete().eq('user_id', userId.toString()).eq('product_id', product.id);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          product.isBuckaet = wasInBucket;
          product.countInBucket = oldCount;
        });
      }
    }
  }

  Future<void> _plusMinusCountBuck(Product product, bool znak) async {
    if (!mounted) return;
    final inter = await _checkInter();
    if (inter) return;

    if (znak && product.countInBucket >= product.count) {
      _showMessage('Это максимальное кол-во товара');
      return;
    }
    if (!znak && product.countInBucket <= 1) {
      _showMessage('Нельзя выставить значение кол-ва меньше нуля');
      return;
    }
    
    setState(() {
      if (znak) {
        product.countInBucket += 1;
      } else {
        product.countInBucket -= 1;
      }
    });

    _saveTimers[product.id]?.cancel();

    _saveTimers[product.id] = Timer(const Duration(milliseconds: 500), () async {
      try {
        final userId = supabase.auth.currentUser?.id;
        if (userId == null) return;

        await supabase.from('BucketShop').update({'count': product.countInBucket}).eq('user_id', userId.toString()).eq('product_id', product.id);
      } catch (e) {
        //
      } finally {
        if (_saveTimers[product.id]?.isActive == false) {
          _saveTimers.remove(product.id);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Главная', style: AppTheme.h1),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(60), child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SearchField(controller: _searchController, onChanged: _filterProducts)  
        )
        )
      ),

      drawer: Drawer(
        backgroundColor: AppTheme.backgroundColor,
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.transparent),
              child: Text('Меню', style: TextStyle(color: AppTheme.textPrimary, fontSize: 22)),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Профиль', style: AppTheme.body),
              onTap: () {Navigator.pushNamed(context, AppRouter.profile);},
            ),
            ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Желаемое', style: AppTheme.body),
              onTap: () async {
                final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => WishListScreen(outProductsList: products,)));
                if (res == true) {
                  setState(() {
                    _loadProducts();
                  });
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: const Text('Корзина', style: AppTheme.body),
              onTap: () async {
                final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => BasketScreen(outProductsList: products,)));
                if (res == true) {
                  setState(() {
                    _loadProducts();
                  });
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('История заказов', style: AppTheme.body),
              onTap: () => Navigator.pushNamed(context, AppRouter.history),
            ),
            ListTile(
              leading: const Icon(Icons.message),
              title: const Text('Olezha', style: AppTheme.body),
              onTap: () => Navigator.pushNamed(context, AppRouter.ai)
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Выйти', style: AppTheme.body),
              onTap: _logout,
            )
          ],
        ),
      ),

      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : (filterProducts.isEmpty && _searchController.text.isNotEmpty) 
            ? const Center(child: Text('Не удалось ничего найти')) 
            : GridView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: filterProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.65, 
                ),
                itemBuilder: (context, index) {
                  final product = filterProducts[index];
                  return Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CachedNetworkImage(
                                imageUrl: "https://via.placeholder.com/200x200.png?text=${product.name}",
                                placeholder: (context, url) => Container(color: Colors.grey[200]),
                                errorWidget: (context, url, error) => Container(
                                  color: Colors.grey[100],
                                  child: Icon(Icons.broken_image, color: Colors.grey[400], size: 40),
                                ),
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Material(
                                  color: Colors.transparent,
                                  child: IconButton(
                                    onPressed: () => _toggleWish(product),
                                    icon: Icon(
                                      product.isWish ? AppIcons.favorite : AppIcons.nonFavorite,
                                      color: product.isWish ? Colors.red : Colors.white,
                                    ),
                                    iconSize: 24,
                                    splashRadius: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${product.price.toStringAsFixed(0)} руб.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      product.name ?? 'Без названия',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[800],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '${product.count} шт.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600], 
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (product.isBuckaet)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      icon: const Icon(AppIcons.delete, size: 22),
                                      onPressed: () => _plusMinusCountBuck(product, false),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                    Text(
                                      '${product.countInBucket} шт',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    IconButton(
                                      icon: const Icon(AppIcons.add, size: 22),
                                      onPressed: () => _plusMinusCountBuck(product, true),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  child: PrimaryButton(onPressed: () => _toggleBucket(product), text: 'В корзину'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

    );
  }

  @override
  void dispose() {
    final changesToSave = <Map<String, dynamic>>[];
    _saveTimers.forEach((productId, timer) {
      if (timer.isActive) {
        timer.cancel();
      
        final product = products.firstWhere(
          (p) => p.id == productId,
          orElse: () => null,
        );
      
        if (product != null && product.isBuckaet) {
          changesToSave.add({
            'productId': productId,
            'count': product.countInBucket,
          });
        }
      }
    });
    if (changesToSave.isNotEmpty) {
      _saveAllChangesBatch(changesToSave);
    }
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveAllChangesBatch(List<Map<String, dynamic>> changes) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      for (var change in changes) {
        await supabase.from('BucketShop').update({'count': change['count']})
            .eq('user_id', userId.toString())
            .eq('product_id', change['productId']);
      }
    } catch (e) {
      debugPrint('Ошибка при финальном сохранении на экране Корзина: ${e.toString()}');
    }
  }
}