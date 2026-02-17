import 'package:flutter/material.dart';
import 'package:probafluttersam1/presentation/screens/order.dart';
import 'productc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';
import 'dart:async';

class BasketScreen extends StatefulWidget {
  final outProductsList;
  const BasketScreen({super.key, required this.outProductsList});

  @override
  State<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends State<BasketScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> products = [];
  List<dynamic> filterProducts = [];
  final _searchController = TextEditingController();
  double sumOfPrice = 0;
  Timer? _searchDebounceTimer;  
  final Map<int, Timer> _saveTimers = {};

  @override
  void initState() {
    super.initState();
    _loadData();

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
    } catch (e) {
      if (mounted) _showMessage('Нет подключения к интернету');
      return true;
    }
  }

  void _showMessage(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _updateTotalPrice() {
    if (!mounted) return;
    
    setState(() {
      sumOfPrice = 0;
      for (var item in products) {
        if (item.isBuckaet) {
          sumOfPrice += (item.countInBucket * item.price);
        }
      }
      sumOfPrice = (sumOfPrice * 100).round() / 100;
    });
  }

  Future<void> _loadData() async {
    final inter = await _checkInter();
    if (inter || !mounted) return;

    setState(() {
      List<dynamic> mezh = widget.outProductsList;
      products = mezh.where((p) => p.isBuckaet).toList();
      filterProducts = List.from(products);
      _updateTotalPrice();
    });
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

    _updateTotalPrice();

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
        _updateTotalPrice();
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

    _updateTotalPrice();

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
      appBar: AppHeader(
        title: 'Корзина',
        onBack: () => Navigator.pop(context, true),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SearchField(
              onChanged: _filterProducts,
              controller: _searchController,
            ),
          ),
        ),
      ),
      body: (filterProducts.isEmpty && _searchController.text.isNotEmpty)
          ? const Center(child: Text('Не удалось ничего найти'))
          : ListView.builder(
              itemCount: filterProducts.length,
              itemBuilder: (context, index) {
                final product = filterProducts[index];
                return Card(
                  margin: EdgeInsets.all(8),
                  child: ListTile(
                    leading: const Icon(Icons.image, size: 40),
                    title: Text(product.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Цена: ${product.price} руб. | Количество: ${product.count} шт.'),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            IconButton(onPressed: () => _toggleWish(product), 
                              icon: Icon(product.isWish ? AppIcons.favorite : AppIcons.nonFavorite, color: product.isWish ? Colors.red : null), 
                              padding: EdgeInsets.zero),
                            IconButton(onPressed: () => _toggleBucket(product), 
                              icon: Icon(product.isBuckaet ? AppIcons.bucket : AppIcons.addBucket, color: product.isBuckaet ? Colors.blue : null), 
                              padding: EdgeInsets.zero),
                            if (product.isBuckaet) ... [
                              SizedBox(width: 8),
                              Row(
                                children: [
                                  IconButton(onPressed: () => _plusMinusCountBuck(product, false), 
                                    icon: Icon(AppIcons.delete), iconSize: 15, padding: EdgeInsets.symmetric(horizontal: 4)),
                                  Text('${product.countInBucket}'),
                                  IconButton(onPressed: () => _plusMinusCountBuck(product, true), 
                                    icon: Icon(AppIcons.add), iconSize: 15, padding: EdgeInsets.symmetric(horizontal: 4))
                                ],
                              )
                            ]
                          ],
                        )
                      ],
                    ),
                    trailing: null,
                  ),
                );
              },
            ),
      bottomNavigationBar: products.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppTheme.padding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Итого к оплате: \t ${sumOfPrice.toStringAsFixed(2)} руб.', style: AppTheme.h1),
                  const SizedBox(height: 12),
                  PrimaryButton(onPressed: () async {
                    final inter = await _checkInter();
                     if (inter) return;
                      
                    Navigator.push(context, MaterialPageRoute(builder: (_) => OrderScreen(
                      sumOfPrice: sumOfPrice,
                      products: products)));
                    },
                    text: 'Перейти к оформлению',
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 300),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('В вашей корзине\nпока что ничего нет.', style: AppTheme.h1)
                ],
              )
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