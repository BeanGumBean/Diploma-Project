import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:probafluttersam1/presentation/screens/productc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';
import 'dart:async';

class WishListScreen extends StatefulWidget {
  final outProductsList;
  const WishListScreen({super.key, required this.outProductsList});

  @override
  State<WishListScreen> createState() => _WishListScreenState();
}

class _WishListScreenState extends State<WishListScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> products = [];
  List<dynamic> filterProducts = [];
  final _searchController = TextEditingController();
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
    }
    catch (e) {
      if (mounted) _showMessage('Нет подключения к интернету');
      return true;
    }
  }

  void _showMessage(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadData() async {
    final inter = await _checkInter();
    if (inter || !mounted) return;

    setState(() {
      List<dynamic> mezh = widget.outProductsList;
      products = mezh.where((p) => p.isWish).toList();
      filterProducts = List.from(products);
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
      appBar: AppHeader(title: 'Список желаемого', onBack: () => Navigator.pop(context, true), bottom: 
        PreferredSize(preferredSize: const Size.fromHeight(60), child: Padding(
          padding: const EdgeInsetsGeometry.symmetric(horizontal: 16, vertical: 8),
          child: SearchField(onChanged: _filterProducts, controller: _searchController)
        ))
      ),
      body: (filterProducts.isEmpty && _searchController.text.isNotEmpty) ? const Center(child: Text('Не удалось ничего найти')) : 
        GridView.builder(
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
      bottomNavigationBar: products.isEmpty ? Padding(
        padding: const EdgeInsets.symmetric(vertical: 300),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Список желаемого пуст.', style: AppTheme.h1)
          ],
        ),
      ) : null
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